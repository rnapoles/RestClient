(* HttpFileInterpolator - expands double-brace expressions in text.

  Resolution order for an expression:
  0. a "# @prompt" of the request being resolved: its answer, or the text as written
     while it is unanswered. It beats a file variable of the same name, also inside
     the values of the variables the request uses
  1. the name of a file variable ........... replaced by its resolved value
  2. $function arg ... ..................... registered function is called;
                                             quotes group arguments with blanks
  3. request.(request|response).(body|headers).selector
                                             see HttpFileReferences. Request
                                             scope is read from the file itself,
                                             response scope from the response
                                             store; a response that was not
                                             stored yet leaves the text as is
  4. object.Property[.Property] ............ registered object (RTTI)
  Anything else (request or environment variables of the HTTP client) is left
  untouched and reported as a warning (rule Placeholder). Problems are added to the error list and leave the expression
  as written. Replacement is single pass: replaced text is never rescanned. *)
unit HttpFileInterpolator;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
{$H+}{$X+}

interface

uses
  SysUtils, StrUtils, HttpFileAST, HttpFileFunctions, HttpFileResponses,
  HttpFileScripting, HttpFileReferences, HttpFileSelectors, HttpFilePrompts;

type
  THttpInterpolator = class
  private
    FFile: THttpFile;
    FFunctions: THttpFunctionRegistry;
    FContext: THttpFunctionContext;
    FErrors: THttpParseErrorList;
    FResponses: THttpResponseStore; // may be nil
    FObjects: TScriptObjectRegistry; // may be nil
    FPromptValues: THttpPromptValueStore; // may be nil
    { the request being resolved when it declares prompts: they override variables }
    FScope: TEndpoint;
    FScopeIndex: Integer;
    FScopeDepth: Integer;
    FQuiet: Integer; // > 0: diagnostics are not reported (already reported once)
    FVariableDepth: Integer; // > 0: the text being expanded is the value of a variable
    FVariableState: array of Byte; // 0 = pending, 1 = resolving, 2 = done
    FEndpointState: array of Byte;
    function FindVariableIndex(const AName: string): Integer;
    function FindEndpointIndex(const AName: string): Integer;
    function ResolveVariable(AIndex: Integer): string;
    function ExpandVariableScoped(AIndex: Integer; const ARaw: string): string;
    function IsPromptName(const AName: string): Boolean; // declared by some request
    procedure Note(ARow, AColumn: Integer; const AMessage, AToken, ARule: string); overload;
    procedure Note(ASeverity: THttpSeverity; ARow, AColumn: Integer;
      const AMessage, AToken, ARule: string); overload;
    procedure ResolveEndpoint(AIndex: Integer);
    function EvaluateFunction(const AInner, ARaw: string; ARow, ACol: Integer): string;
    function EvaluateReference(const AInner, ARaw: string; ARow, ACol: Integer): string;
    function SelectFromResponse(const ARef: TRequestReference; out AValue: string): Boolean;
    function SelectFromRequest(const ARef: TRequestReference): string;
    procedure ParseCall(const AInner: string; out AName: string; out AArgs: THttpArgs);
    procedure Report(const AText: string; AIndex, ARow, ACol: Integer;
      const AMessage, AToken, ARule: string);
  public
    constructor Create(AFile: THttpFile; AFunctions: THttpFunctionRegistry;
      AContext: THttpFunctionContext; AErrors: THttpParseErrorList;
      AResponses: THttpResponseStore; AObjects: TScriptObjectRegistry;
      APromptValues: THttpPromptValueStore = nil);
    { ARow/ACol are the coordinates of the first character of AText. }
    function Expand(const AText: string; ARow, ACol: Integer): string;
    { Resolves every variable, then every endpoint. }
    procedure Apply;
  end;

implementation

function IsWs(C: Char): Boolean;
begin
  Result := (C = ' ') or (C = #9) or (C = #10) or (C = #13);
end;

constructor THttpInterpolator.Create(AFile: THttpFile; AFunctions: THttpFunctionRegistry;
  AContext: THttpFunctionContext; AErrors: THttpParseErrorList;
  AResponses: THttpResponseStore; AObjects: TScriptObjectRegistry;
  APromptValues: THttpPromptValueStore);
var
  I: Integer;
begin
  inherited Create;
  FFile := AFile;
  FFunctions := AFunctions;
  FContext := AContext;
  FErrors := AErrors;
  FResponses := AResponses;
  FObjects := AObjects;
  FPromptValues := APromptValues;
  FScope := nil;
  FScopeIndex := -1;
  SetLength(FVariableState, Length(AFile.Variables));
  for I := 0 to High(FVariableState) do
    FVariableState[I] := 0;
  SetLength(FEndpointState, Length(AFile.Endpoints));
  for I := 0 to High(FEndpointState) do
    FEndpointState[I] := 0;
end;

procedure THttpInterpolator.Note(ARow, AColumn: Integer; const AMessage, AToken, ARule: string);
begin
  if FQuiet = 0 then
    FErrors.Add(ARow, AColumn, AMessage, AToken, ARule);
end;

procedure THttpInterpolator.Note(ASeverity: THttpSeverity; ARow, AColumn: Integer;
  const AMessage, AToken, ARule: string);
begin
  if FQuiet = 0 then
    FErrors.Add(ASeverity, ARow, AColumn, AMessage, AToken, ARule);
end;

procedure THttpInterpolator.Report(const AText: string; AIndex, ARow, ACol: Integer;
  const AMessage, AToken, ARule: string);
var
  K, R, C: Integer;
begin
  R := ARow;
  C := ACol;
  for K := 1 to AIndex - 1 do
    if AText[K] = #10 then
    begin
      Inc(R);
      C := 1;
    end
    else
      Inc(C);
  Note(R, C, AMessage, AToken, ARule);
end;

function THttpInterpolator.FindVariableIndex(const AName: string): Integer;
var
  I: Integer;
begin
  for I := High(FFile.Variables) downto 0 do
    if FFile.Variables[I].Name = AName then
    begin
      Result := I;
      Exit;
    end;
  Result := -1;
end;

function THttpInterpolator.FindEndpointIndex(const AName: string): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FFile.Endpoints) do
    if FFile.Endpoints[I].Name = AName then
    begin
      Result := I;
      Exit;
    end;
  Result := -1;
end;

function THttpInterpolator.ResolveVariable(AIndex: Integer): string;
var
  V: TVariable;
begin
  V := FFile.Variables[AIndex];
  case FVariableState[AIndex] of
    2: Result := V.Value;
    1:
      begin
        Note(V.Row, V.Column, 'Circular variable reference: ' + V.Name,
          '{{' + V.Name + '}}', 'VariableReference');
        Result := '{{' + V.Name + '}}';
      end;
  else
    begin
      FVariableState[AIndex] := 1;
      Inc(FVariableDepth);
      try
        V.Value := Expand(V.RawValue, V.Row, V.ValueColumn);
      finally
        Dec(FVariableDepth);
      end;
      FVariableState[AIndex] := 2;
      Result := V.Value;
    end;
  end;
end;

function THttpInterpolator.IsPromptName(const AName: string): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(FFile.Endpoints) do
    if FFile.Endpoints[I].IndexOfPrompt(AName) >= 0 then
    begin
      Result := True;
      Exit;
    end;
  Result := False;
end;

{ the text of a variable read in the scope of a request that declares prompts: a prompt
  of that name overrides it inside the value too, so nothing is cached }
function THttpInterpolator.ExpandVariableScoped(AIndex: Integer; const ARaw: string): string;
var
  V: TVariable;
begin
  if FScopeDepth >= 24 then
  begin
    Result := ARaw; // a loop of variables, reported by the global pass
    Exit;
  end;
  V := FFile.Variables[AIndex];
  Inc(FScopeDepth);
  Inc(FQuiet);
  try
    Result := Expand(V.RawValue, V.Row, V.ValueColumn);
  finally
    Dec(FQuiet);
    Dec(FScopeDepth);
  end;
end;

procedure THttpInterpolator.ResolveEndpoint(AIndex: Integer);
var
  E: TEndpoint;
  J: Integer;
  H: TRequestHeader;
  SavedScope: TEndpoint;
  SavedIndex, SavedDepth, SavedQuiet: Integer;
begin
  FEndpointState[AIndex] := 1;
  E := FFile.Endpoints[AIndex];
  SavedScope := FScope;
  SavedIndex := FScopeIndex;
  SavedDepth := FScopeDepth;
  SavedQuiet := FQuiet;
  if Length(E.Prompts) > 0 then
  begin
    FScope := E;
    FScopeIndex := AIndex;
  end
  else
    FScope := nil;
  FScopeDepth := 0;
  FQuiet := 0;
  try
    E.Url := Expand(E.RawUrl, E.Row, E.UrlColumn);
    for J := 0 to High(E.RequestHeaders) do
    begin
      H := E.RequestHeaders[J];
      H.Value := Expand(H.RawValue, H.Row, H.ValueColumn);
    end;
    for J := 0 to High(E.Assertions) do
      E.Assertions[J].Expression := Expand(E.Assertions[J].RawExpression,
        E.Assertions[J].Row, E.Assertions[J].ExpressionColumn);
    if E.RawBodyFilePath <> '' then
      E.BodyFilePath := Expand(E.RawBodyFilePath, E.BodyRow, E.BodyFileColumn)
    else
      E.RequestBody := Expand(E.RawRequestBody, E.BodyRow, 1);
  finally
    FScope := SavedScope;
    FScopeIndex := SavedIndex;
    FScopeDepth := SavedDepth;
    FQuiet := SavedQuiet;
  end;
  FEndpointState[AIndex] := 2;
end;

procedure THttpInterpolator.ParseCall(const AInner: string; out AName: string;
  out AArgs: THttpArgs);
var
  I, L, Start: Integer;
  Q: Char;
begin
  L := Length(AInner);
  I := 2; // skip '$'
  Start := I;
  while (I <= L) and not IsWs(AInner[I]) do
    Inc(I);
  AName := Copy(AInner, Start, I - Start);
  SetLength(AArgs, 0);
  while True do
  begin
    while (I <= L) and IsWs(AInner[I]) do
      Inc(I);
    if I > L then
      Break;
    if (AInner[I] = '"') or (AInner[I] = '''') then
    begin
      Q := AInner[I];
      Inc(I);
      Start := I;
      while (I <= L) and (AInner[I] <> Q) do
        Inc(I);
      if I > L then
        raise EHttpFunctionError.Create('Unterminated quoted argument');
      SetLength(AArgs, Length(AArgs) + 1);
      AArgs[High(AArgs)] := Copy(AInner, Start, I - Start);
      Inc(I);
    end
    else
    begin
      Start := I;
      while (I <= L) and not IsWs(AInner[I]) do
        Inc(I);
      SetLength(AArgs, Length(AArgs) + 1);
      AArgs[High(AArgs)] := Copy(AInner, Start, I - Start);
    end;
  end;
end;

function THttpInterpolator.EvaluateFunction(const AInner, ARaw: string;
  ARow, ACol: Integer): string;
var
  Name: string;
  Args: THttpArgs;
begin
  try
    ParseCall(AInner, Name, Args);
    Result := FFunctions.Execute(Name, Args, FContext);
  except
    on E: Exception do
    begin
      Note(ARow, ACol, E.Message, ARaw, 'FunctionCall');
      Result := ARaw;
    end;
  end;
end;

function THttpInterpolator.SelectFromResponse(const ARef: TRequestReference;
  out AValue: string): Boolean;
var
  Response: THttpResponse;
begin
  AValue := '';
  Response := nil;
  if FResponses <> nil then
    Response := FResponses.Find(ARef.RequestName);
  Result := Response <> nil;
  if not Result then
    Exit; // not executed yet: the expression stays as written
  case ARef.Part of
    rpBody:
      AValue := SelectFromBody(Response.Body, ARef.Selector);
    rpHeaders:
      if not Response.FindHeader(ARef.Selector, AValue) then
        raise EHttpSelectorError.CreateFmt('Header "%s" not found in the response of "%s"',
          [ARef.Selector, ARef.RequestName]);
  end;
end;

function THttpInterpolator.SelectFromRequest(const ARef: TRequestReference): string;
var
  Idx: Integer;
  Target: TEndpoint;
  Header: TRequestHeader;
begin
  Idx := FindEndpointIndex(ARef.RequestName);
  if Idx < 0 then
    raise EHttpSelectorError.CreateFmt('Unknown request "%s"', [ARef.RequestName]);
  if FEndpointState[Idx] = 1 then
    raise EHttpSelectorError.CreateFmt('Circular reference to request "%s"', [ARef.RequestName]);
  if FEndpointState[Idx] = 0 then
    ResolveEndpoint(Idx);
  Target := FFile.Endpoints[Idx];
  case ARef.Part of
    rpBody:
      begin
        if Target.BodyFilePath <> '' then
          raise EHttpSelectorError.CreateFmt('The body of "%s" is a file reference', [ARef.RequestName]);
        Result := SelectFromBody(Target.RequestBody, ARef.Selector);
      end;
    rpHeaders:
      begin
        Header := Target.FindRequestHeader(ARef.Selector);
        if Header = nil then
          raise EHttpSelectorError.CreateFmt('Header "%s" not found in request "%s"',
            [ARef.Selector, ARef.RequestName]);
        Result := Header.Value;
      end;
  end;
end;

function THttpInterpolator.EvaluateReference(const AInner, ARaw: string;
  ARow, ACol: Integer): string;
var
  Ref: TRequestReference;
  Msg, Value: string;
  Resolved: Boolean;
begin
  Result := ARaw;
  case MatchRequestReference(FFile, AInner, Ref, Msg) of
    rmInvalid:
      Note(ARow, ACol, Msg, ARaw, 'RequestReference');
    rmValid:
      try
        if Ref.Scope = rsResponse then
        begin
          if SelectFromResponse(Ref, Value) then
            Result := Value;
        end
        else
          Result := SelectFromRequest(Ref);
      except
        on E: Exception do
        begin
          Note(ARow, ACol, E.Message, ARaw, 'RequestReference');
          Result := ARaw;
        end;
      end;
  else
    begin
      Resolved := False;
      if FObjects <> nil then
        try
          Resolved := FObjects.TryEvaluate(AInner, Value);
          if Resolved then
            Result := Value;
        except
          on E: EScriptError do
          begin
            Resolved := True; // reported here as an error, not as a placeholder
            Note(ARow, ACol, E.Message, ARaw, 'ScriptObject');
          end;
        end;
      // inside a variable's value a name that some request prompts for is not an error:
      // that request reads it from its prompt
      if (not Resolved) and not ((FVariableDepth > 0) and IsPromptName(AInner)) then
        Note(hsWarning, ARow, ACol,
          Format('Unresolved placeholder "%s", left as written', [AInner]),
          ARaw, 'Placeholder');
    end;
  end;
end;

function THttpInterpolator.Expand(const AText: string; ARow, ACol: Integer): string;
var
  I, RunStart, CloseAt, Idx, R, C, K, PromptAt: Integer;
  Inner, Raw, PromptValue: string;
begin
  Result := '';
  I := 1;
  RunStart := 1;
  while I <= Length(AText) do
  begin
    if (AText[I] = '{') and (I < Length(AText)) and (AText[I + 1] = '{') then
    begin
      Result := Result + Copy(AText, RunStart, I - RunStart);
      CloseAt := PosEx('}}', AText, I + 2);
      if CloseAt = 0 then
      begin
        Report(AText, I, ARow, ACol, 'Unterminated {{ expression', Copy(AText, I, 20),
          'Expression');
        Result := Result + Copy(AText, I, MaxInt);
        Exit;
      end;
      Raw := Copy(AText, I, CloseAt + 2 - I);
      Inner := Trim(Copy(AText, I + 2, CloseAt - I - 2));
      // coordinates of the opening braces
      R := ARow;
      C := ACol;
      for K := 1 to I - 1 do
        if AText[K] = #10 then
        begin
          Inc(R);
          C := 1;
        end
        else
          Inc(C);
      if Inner = '' then
        Result := Result + Raw
      else if Inner[1] = '$' then
        Result := Result + EvaluateFunction(Inner, Raw, R, C)
      else
      begin
        // a prompt of this request overrides a file variable of the same name
        PromptAt := -1;
        if FScope <> nil then
          PromptAt := FScope.IndexOfPrompt(Inner);
        if PromptAt >= 0 then
        begin
          if (FPromptValues <> nil) and FPromptValues.TryGet(FScopeIndex, Inner, PromptValue) then
            Result := Result + PromptValue
          else
            Result := Result + Raw; // not answered yet: stays as written, no warning
        end
        else
        begin
          Idx := FindVariableIndex(Inner);
          if Idx < 0 then
            Result := Result + EvaluateReference(Inner, Raw, R, C)
          else if FScope <> nil then
            Result := Result + ExpandVariableScoped(Idx, Raw)
          else
            Result := Result + ResolveVariable(Idx);
        end;
      end;
      I := CloseAt + 2;
      RunStart := I;
    end
    else
      Inc(I);
  end;
  Result := Result + Copy(AText, RunStart, MaxInt);
end;

procedure THttpInterpolator.Apply;
var
  I: Integer;
begin
  for I := 0 to High(FVariableState) do
    ResolveVariable(I);
  for I := 0 to High(FEndpointState) do
    if FEndpointState[I] = 0 then
      ResolveEndpoint(I);
end;

end.
