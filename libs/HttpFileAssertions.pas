(* HttpFileAssertions - declarative checks on a response, written in the .http file:

      # @assert status == 200
      # @assert $isset(body.$.id)
      # @assert body.$.user.name == 'Ann' && headers.Content-Type contains 'json'
      GET {{baseUrl}}/users/1

  The lines above a request line belong to that request. They are checked
  after the request has run (TRequestExecutor); nothing is executed.

  Grammar
      expression = and { "||" and }
      and        = not { "&&" not }
      not        = "!" not | comparison
      comparison = operand [ ("==" | "!=" | "<" | "<=" | ">" | ">=" | contains | startsWith | endsWith) operand ]
      operand    = number | 'text' | "text" | true | false | null | {{template}}
                 | status | statusText | body | body.* | body.<JSONPath>
                 | headers.<Header Name>            (name is case-insensitive)
                 | $function(operand, ...) | ( expression )
  Values are typed: 7 == "7" is true (numbers compare as numbers), a missing
  JSONPath match or header is "missing": == and ordering are false, != is true.
  Several JSONPath matches form an array (compared by its JSON text).
  A whole expression passes when its value is true; an operand alone passes
  when it is not missing, null, false, 0 or empty.

  Built-in functions: $isset(x) $isempty(x) $count(x) $length(x) $type(x).
  Add your own with TAssertFunctionRegistry.RegisterFunction.

  {{variables}} are replaced before the check (see the interpolator); a
  placeholder that is still there when the check runs makes it fail.
  JSONPath is evaluated with TJSONPath. XPath is not supported. *)
unit HttpFileAssertions;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
{$H+}{$X+}

interface

uses
  SysUtils, Classes, StrUtils, HttpFileAST, HttpFileResponses,
  JSONPathJSON, JSONPathLexer, JSONPathQuery;

type
  EAssertError = class(Exception); // a problem while checking, not a failed check

  TAssertKind = (akMissing, akNull, akBoolean, akNumber, akString, akArray, akObject);

  TAssertValue = record
    Kind: TAssertKind;
    Text: string;     // the text form: string content, number text, true/false, JSON of arrays/objects
    Number: Double;   // akNumber
    Bool: Boolean;    // akBoolean
    Count: Integer;   // members of arrays/objects, matches of a multi-match path
  end;

  TAssertValueArray = array of TAssertValue;

  TAssertFunction = function(const AArgs: TAssertValueArray): TAssertValue;

  TAssertFunctionRegistry = class
  private
    FNames: TStringList;     // lower case name -> index into the arrays
    FHandlers: array of TAssertFunction;
    FMinArgs: array of Integer;
    FMaxArgs: array of Integer;
    function IndexOf(const AName: string): Integer;
  public
    constructor Create(AWithBuiltIns: Boolean = True);
    destructor Destroy; override;
    procedure RegisterBuiltIns;
    procedure RegisterFunction(const AName: string; AHandler: TAssertFunction;
      AMinArgs: Integer = 0; AMaxArgs: Integer = -1);
    function IsRegistered(const AName: string): Boolean;
    { raises EAssertError for an unknown function or a wrong argument count }
    function Call(const AName: string; const AArgs: TAssertValueArray): TAssertValue;
    { -1 / -1 when unknown }
    procedure ArgumentRange(const AName: string; out AMin, AMax: Integer);
  end;

  TAssertionResult = record
    Passed: Boolean;
    Expression: string;   // what was checked (placeholders replaced)
    Message: string;      // why it failed (empty when it passed)
    Row: Integer;         // of the "# @assert" line, 0 when not from a file
    Column: Integer;
  end;

  TAssertionResultArray = array of TAssertionResult;

  TAssertionEvaluator = class
  private
    FRegistry: TAssertFunctionRegistry;
  public
    { the registry is not owned }
    constructor Create(ARegistry: TAssertFunctionRegistry);
    { never raises: syntax problems and checking problems are failed results }
    function Evaluate(const AExpression: string; AResponse: THttpResponse): TAssertionResult;
    function EvaluateEndpoint(AEndpoint: TEndpoint; AResponse: THttpResponse): TAssertionResultArray;
  end;

{ values for custom functions to return }
function MakeStringValue(const AText: string): TAssertValue;
function MakeBoolValue(AValue: Boolean): TAssertValue;
function MakeNumberValue(AValue: Double): TAssertValue;

{ syntax check without a response; AOffset is the 1-based position of the problem }
function ValidateAssertion(const AExpression: string; ARegistry: TAssertFunctionRegistry;
  out AMessage: string; out AOffset: Integer): Boolean;

function AssertionFailureCount(const AResults: TAssertionResultArray): Integer;

implementation

type
  EAssertSyntax = class(Exception)
  public
    Offset: Integer;
    constructor CreateAt(const AMessage: string; AOffset: Integer);
  end;

constructor EAssertSyntax.CreateAt(const AMessage: string; AOffset: Integer);
begin
  inherited Create(AMessage);
  Offset := AOffset;
end;

{ ---------------------------------------------------------------- values }

function EmptyValue(AKind: TAssertKind): TAssertValue;
begin
  Result.Kind := AKind;
  Result.Text := '';
  Result.Number := 0;
  Result.Bool := False;
  Result.Count := 0;
end;

function BoolValue(AValue: Boolean): TAssertValue;
begin
  Result := EmptyValue(akBoolean);
  Result.Bool := AValue;
  if AValue then
    Result.Text := 'true'
  else
    Result.Text := 'false';
end;

function NumberValue(AValue: Double; const AText: string): TAssertValue;
begin
  Result := EmptyValue(akNumber);
  Result.Number := AValue;
  Result.Text := AText;
end;

function StringValue(const AText: string): TAssertValue;
begin
  Result := EmptyValue(akString);
  Result.Text := AText;
end;

function InvariantSettings: TFormatSettings;
begin
  {$IFDEF FPC}
  Result := DefaultFormatSettings;
  {$ELSE}
  Result := TFormatSettings.Create;
  {$ENDIF}
  Result.DecimalSeparator := '.';
end;

function TryToNumber(const AText: string; out ANumber: Double): Boolean;
begin
  ANumber := 0;
  Result := (Trim(AText) <> '') and TryStrToFloat(Trim(AText), ANumber, InvariantSettings);
end;

function ValueFromJson(AJson: TJSONValue): TAssertValue;
begin
  case AJson.Kind of
    jkNull: Result := EmptyValue(akNull);
    jkBoolean: Result := BoolValue(AJson.BoolValue);
    jkNumber: Result := NumberValue(AJson.NumberValue, AJson.AsString);
    jkString: Result := StringValue(AJson.StringValue);
    jkArray:
      begin
        Result := EmptyValue(akArray);
        Result.Text := AJson.AsString;
        Result.Count := AJson.Count;
      end;
  else
    Result := EmptyValue(akObject);
    Result.Text := AJson.AsString;
    Result.Count := AJson.Count;
  end;
end;

function IsTruthy(const AValue: TAssertValue): Boolean;
begin
  case AValue.Kind of
    akBoolean: Result := AValue.Bool;
    akNumber: Result := AValue.Number <> 0;
    akString: Result := AValue.Text <> '';
    akArray, akObject: Result := AValue.Count > 0;
  else
    Result := False; // missing, null
  end;
end;

function Describe(const AValue: TAssertValue): string;
begin
  case AValue.Kind of
    akMissing: Result := '(missing)';
    akNull: Result := 'null';
    akString: Result := '''' + AValue.Text + '''';
  else
    Result := AValue.Text;
  end;
end;

type
  TCompareOp = (coEq, coNe, coLt, coLe, coGt, coGe, coContains, coStartsWith, coEndsWith);
  TOrder = (orEqual, orLess, orGreater, orDifferent, orMissing);

function CompareValues(const A, B: TAssertValue): TOrder;
var
  NA, NB: Double;
  Cmp: Integer;
  AIsNumber, BIsNumber: Boolean;
begin
  if (A.Kind = akMissing) or (B.Kind = akMissing) then
    Result := orMissing
  else if (A.Kind = akNull) and (B.Kind = akNull) then
    Result := orEqual
  else if (A.Kind = akNull) or (B.Kind = akNull) then
    Result := orDifferent
  else if (A.Kind = akNumber) or (B.Kind = akNumber) then
  begin
    if A.Kind = akNumber then
    begin
      NA := A.Number;
      AIsNumber := True;
    end
    else
      AIsNumber := TryToNumber(A.Text, NA);
    if B.Kind = akNumber then
    begin
      NB := B.Number;
      BIsNumber := True;
    end
    else
      BIsNumber := TryToNumber(B.Text, NB);
    if not (AIsNumber and BIsNumber) then
      Result := orDifferent
    else if NA < NB then
      Result := orLess
    else if NA > NB then
      Result := orGreater
    else
      Result := orEqual;
  end
  else if (A.Kind = akBoolean) or (B.Kind = akBoolean) then
  begin
    if SameText(A.Text, B.Text) then
      Result := orEqual
    else
      Result := orDifferent; // booleans have no order
  end
  else
  begin
    Cmp := CompareStr(A.Text, B.Text);
    if Cmp < 0 then
      Result := orLess
    else if Cmp > 0 then
      Result := orGreater
    else
      Result := orEqual;
  end;
end;

function ApplyCompare(AOp: TCompareOp; const A, B: TAssertValue): Boolean;
var
  Order: TOrder;
begin
  case AOp of
    coContains:
      Result := (A.Kind <> akMissing) and (B.Kind <> akMissing) and (Pos(B.Text, A.Text) > 0);
    coStartsWith:
      Result := (A.Kind <> akMissing) and (B.Kind <> akMissing) and (B.Text <> '') and
        (Copy(A.Text, 1, Length(B.Text)) = B.Text);
    coEndsWith:
      Result := (A.Kind <> akMissing) and (B.Kind <> akMissing) and (B.Text <> '') and
        (Length(A.Text) >= Length(B.Text)) and
        (Copy(A.Text, Length(A.Text) - Length(B.Text) + 1, MaxInt) = B.Text);
  else
    Order := CompareValues(A, B);
    case AOp of
      coEq: Result := Order = orEqual;
      coNe: Result := Order <> orEqual;
      coLt: Result := Order = orLess;
      coLe: Result := (Order = orLess) or (Order = orEqual);
      coGt: Result := Order = orGreater;
    else
      Result := (Order = orGreater) or (Order = orEqual); // coGe
    end;
  end;
end;

function MakeStringValue(const AText: string): TAssertValue;
begin
  Result := StringValue(AText);
end;

function MakeBoolValue(AValue: Boolean): TAssertValue;
begin
  Result := BoolValue(AValue);
end;

function MakeNumberValue(AValue: Double): TAssertValue;
begin
  Result := NumberValue(AValue, FloatToStr(AValue, InvariantSettings));
end;

{ ---------------------------------------------------------------- functions }

function FnIsSet(const AArgs: TAssertValueArray): TAssertValue;
begin
  Result := BoolValue(not (AArgs[0].Kind in [akMissing, akNull]));
end;

function FnIsEmpty(const AArgs: TAssertValueArray): TAssertValue;
begin
  case AArgs[0].Kind of
    akMissing, akNull: Result := BoolValue(True);
    akString: Result := BoolValue(AArgs[0].Text = '');
    akArray, akObject: Result := BoolValue(AArgs[0].Count = 0);
  else
    Result := BoolValue(False);
  end;
end;

function FnCount(const AArgs: TAssertValueArray): TAssertValue;
var
  N: Integer;
begin
  case AArgs[0].Kind of
    akMissing: N := 0;
    akArray, akObject: N := AArgs[0].Count;
  else
    N := 1;
  end;
  Result := NumberValue(N, IntToStr(N));
end;

function FnLength(const AArgs: TAssertValueArray): TAssertValue;
var
  N: Integer;
begin
  case AArgs[0].Kind of
    akMissing, akNull: N := 0;
    akArray, akObject: N := AArgs[0].Count;
  else
    N := Length(AArgs[0].Text);
  end;
  Result := NumberValue(N, IntToStr(N));
end;

function FnType(const AArgs: TAssertValueArray): TAssertValue;
const
  Names: array[TAssertKind] of string =
    ('missing', 'null', 'boolean', 'number', 'string', 'array', 'object');
begin
  Result := StringValue(Names[AArgs[0].Kind]);
end;

constructor TAssertFunctionRegistry.Create(AWithBuiltIns: Boolean);
begin
  inherited Create;
  FNames := TStringList.Create;
  FNames.CaseSensitive := False;
  if AWithBuiltIns then
    RegisterBuiltIns;
end;

destructor TAssertFunctionRegistry.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

procedure TAssertFunctionRegistry.RegisterBuiltIns;
begin
  RegisterFunction('isset', FnIsSet, 1, 1);
  RegisterFunction('isempty', FnIsEmpty, 1, 1);
  RegisterFunction('count', FnCount, 1, 1);
  RegisterFunction('length', FnLength, 1, 1);
  RegisterFunction('type', FnType, 1, 1);
end;

function TAssertFunctionRegistry.IndexOf(const AName: string): Integer;
var
  I: Integer;
begin
  I := FNames.IndexOf(AName);
  if I < 0 then
    Result := -1
  else
    Result := Integer(NativeInt(FNames.Objects[I]));
end;

procedure TAssertFunctionRegistry.RegisterFunction(const AName: string;
  AHandler: TAssertFunction; AMinArgs, AMaxArgs: Integer);
var
  Idx, NamePos: Integer;
begin
  Idx := IndexOf(AName);
  if Idx < 0 then
  begin
    Idx := System.Length(FHandlers);
    SetLength(FHandlers, Idx + 1);
    SetLength(FMinArgs, Idx + 1);
    SetLength(FMaxArgs, Idx + 1);
    NamePos := FNames.Add(AName);
    FNames.Objects[NamePos] := TObject(NativeInt(Idx));
  end;
  FHandlers[Idx] := AHandler;
  FMinArgs[Idx] := AMinArgs;
  FMaxArgs[Idx] := AMaxArgs;
end;

function TAssertFunctionRegistry.IsRegistered(const AName: string): Boolean;
begin
  Result := IndexOf(AName) >= 0;
end;

procedure TAssertFunctionRegistry.ArgumentRange(const AName: string; out AMin, AMax: Integer);
var
  Idx: Integer;
begin
  Idx := IndexOf(AName);
  if Idx < 0 then
  begin
    AMin := -1;
    AMax := -1;
  end
  else
  begin
    AMin := FMinArgs[Idx];
    AMax := FMaxArgs[Idx];
  end;
end;

function TAssertFunctionRegistry.Call(const AName: string;
  const AArgs: TAssertValueArray): TAssertValue;
var
  Idx: Integer;
begin
  Idx := IndexOf(AName);
  if Idx < 0 then
    raise EAssertError.CreateFmt('Unknown function "$%s"', [AName]);
  if (System.Length(AArgs) < FMinArgs[Idx]) or
     ((FMaxArgs[Idx] >= 0) and (System.Length(AArgs) > FMaxArgs[Idx])) then
    raise EAssertError.CreateFmt('Wrong number of arguments for "$%s"', [AName]);
  Result := FHandlers[Idx](AArgs);
end;

{ ---------------------------------------------------------------- environment }

type
  TAssertEnvironment = class
  private
    FResponse: THttpResponse;
    FDocument: TJSONValue;
    FDocumentTried: Boolean;
    FDocumentError: string;
  public
    constructor Create(AResponse: THttpResponse);
    destructor Destroy; override;
    function Json: TJSONValue; // raises EAssertError when the body is not JSON
    function SelectBody(const ASelector: string): TAssertValue;
    function SelectHeader(const AName: string): TAssertValue;
    property Response: THttpResponse read FResponse;
  end;

constructor TAssertEnvironment.Create(AResponse: THttpResponse);
begin
  inherited Create;
  FResponse := AResponse;
end;

destructor TAssertEnvironment.Destroy;
begin
  FDocument.Free;
  inherited Destroy;
end;

function TAssertEnvironment.Json: TJSONValue;
begin
  if not FDocumentTried then
  begin
    FDocumentTried := True;
    try
      FDocument := ParseJSON(FResponse.Body);
    except
      on E: EJSONPathJSONError do
        FDocumentError := E.Message;
    end;
  end;
  if FDocument = nil then
    raise EAssertError.Create('The response body is not valid JSON: ' + FDocumentError);
  Result := FDocument;
end;

function TAssertEnvironment.SelectBody(const ASelector: string): TAssertValue;
var
  Path: TJSONPath;
  Matches: TJSONPathResult;
begin
  if (ASelector = '') or (ASelector = '*') then
  begin
    Result := StringValue(FResponse.Body);
    Exit;
  end;
  Path := nil;
  Matches := nil;
  try
    try
      Path := TJSONPath.Create(ASelector);
    except
      on E: EJSONPathParseException do
        raise EAssertError.Create('Invalid JSONPath "' + ASelector + '": ' + E.Message);
    end;
    Matches := Path.Evaluate(Json);
    if Matches.Count = 0 then
      Result := EmptyValue(akMissing)
    else if Matches.Count = 1 then
      Result := ValueFromJson(Matches.Values[0])
    else
    begin
      Result := EmptyValue(akArray);
      Result.Text := Matches.ToJSONText;
      Result.Count := Matches.Count;
    end;
  finally
    Matches.Free;
    Path.Free;
  end;
end;

function TAssertEnvironment.SelectHeader(const AName: string): TAssertValue;
var
  Value: string;
begin
  if FResponse.FindHeader(AName, Value) then
    Result := StringValue(Value)
  else
    Result := EmptyValue(akMissing);
end;

{ ---------------------------------------------------------------- tree }

type
  TAssertNode = class
  public
    function Eval(AEnv: TAssertEnvironment): TAssertValue; virtual; abstract;
    { why a false result is false; empty when there is nothing to add }
    function Explain(AEnv: TAssertEnvironment): string; virtual;
  end;

  TAssertTree = class // owns every node: a failed parse frees the half built tree
  private
    FNodes: TList;
  public
    Root: TAssertNode;
    constructor Create;
    destructor Destroy; override;
    function Add(ANode: TAssertNode): TAssertNode;
  end;

  TValueNode = class(TAssertNode)
  private
    FValue: TAssertValue;
  public
    constructor Create(const AValue: TAssertValue);
    function Eval(AEnv: TAssertEnvironment): TAssertValue; override;
  end;

  TTemplateNode = class(TAssertNode)
  private
    FRaw: string;
  public
    constructor Create(const ARaw: string);
    function Eval(AEnv: TAssertEnvironment): TAssertValue; override;
  end;

  TStatusNode = class(TAssertNode)
  private
    FText: Boolean;
  public
    constructor Create(AText: Boolean);
    function Eval(AEnv: TAssertEnvironment): TAssertValue; override;
  end;

  TBodyNode = class(TAssertNode)
  private
    FSelector: string;
  public
    constructor Create(const ASelector: string);
    function Eval(AEnv: TAssertEnvironment): TAssertValue; override;
  end;

  THeaderNode = class(TAssertNode)
  private
    FName: string;
  public
    constructor Create(const AName: string);
    function Eval(AEnv: TAssertEnvironment): TAssertValue; override;
  end;

  TCallNode = class(TAssertNode)
  private
    FName: string;
    FRegistry: TAssertFunctionRegistry;
    FArgs: array of TAssertNode;
  public
    constructor Create(const AName: string; ARegistry: TAssertFunctionRegistry);
    procedure AddArgument(AArgument: TAssertNode);
    function Eval(AEnv: TAssertEnvironment): TAssertValue; override;
  end;

  TNotNode = class(TAssertNode)
  private
    FOperand: TAssertNode;
  public
    constructor Create(AOperand: TAssertNode);
    function Eval(AEnv: TAssertEnvironment): TAssertValue; override;
  end;

  TLogicNode = class(TAssertNode)
  private
    FIsAnd: Boolean;
    FLeft, FRight: TAssertNode;
  public
    constructor Create(AIsAnd: Boolean; ALeft, ARight: TAssertNode);
    function Eval(AEnv: TAssertEnvironment): TAssertValue; override;
  end;

  TCompareNode = class(TAssertNode)
  private
    FOp: TCompareOp;
    FLeft, FRight: TAssertNode;
  public
    constructor Create(AOp: TCompareOp; ALeft, ARight: TAssertNode);
    function Eval(AEnv: TAssertEnvironment): TAssertValue; override;
    function Explain(AEnv: TAssertEnvironment): string; override;
  end;

function TAssertNode.Explain(AEnv: TAssertEnvironment): string;
begin
  Result := '';
end;

constructor TAssertTree.Create;
begin
  inherited Create;
  FNodes := TList.Create;
end;

destructor TAssertTree.Destroy;
var
  I: Integer;
begin
  for I := 0 to FNodes.Count - 1 do
    TAssertNode(FNodes[I]).Free;
  FNodes.Free;
  inherited Destroy;
end;

function TAssertTree.Add(ANode: TAssertNode): TAssertNode;
begin
  FNodes.Add(ANode);
  Result := ANode;
end;

constructor TValueNode.Create(const AValue: TAssertValue);
begin
  inherited Create;
  FValue := AValue;
end;

function TValueNode.Eval(AEnv: TAssertEnvironment): TAssertValue;
begin
  Result := FValue;
end;

constructor TTemplateNode.Create(const ARaw: string);
begin
  inherited Create;
  FRaw := ARaw;
end;

function TTemplateNode.Eval(AEnv: TAssertEnvironment): TAssertValue;
begin
  raise EAssertError.CreateFmt('Unresolved placeholder %s', [FRaw]);
end;

constructor TStatusNode.Create(AText: Boolean);
begin
  inherited Create;
  FText := AText;
end;

function TStatusNode.Eval(AEnv: TAssertEnvironment): TAssertValue;
begin
  if FText then
    Result := StringValue(AEnv.Response.StatusText)
  else
    Result := NumberValue(AEnv.Response.StatusCode, IntToStr(AEnv.Response.StatusCode));
end;

constructor TBodyNode.Create(const ASelector: string);
begin
  inherited Create;
  FSelector := ASelector;
end;

function TBodyNode.Eval(AEnv: TAssertEnvironment): TAssertValue;
begin
  Result := AEnv.SelectBody(FSelector);
end;

constructor THeaderNode.Create(const AName: string);
begin
  inherited Create;
  FName := AName;
end;

function THeaderNode.Eval(AEnv: TAssertEnvironment): TAssertValue;
begin
  Result := AEnv.SelectHeader(FName);
end;

constructor TCallNode.Create(const AName: string; ARegistry: TAssertFunctionRegistry);
begin
  inherited Create;
  FName := AName;
  FRegistry := ARegistry;
end;

procedure TCallNode.AddArgument(AArgument: TAssertNode);
begin
  SetLength(FArgs, System.Length(FArgs) + 1);
  FArgs[High(FArgs)] := AArgument;
end;

function TCallNode.Eval(AEnv: TAssertEnvironment): TAssertValue;
var
  Values: TAssertValueArray;
  I: Integer;
begin
  Values := nil;
  SetLength(Values, System.Length(FArgs));
  for I := 0 to High(FArgs) do
    Values[I] := FArgs[I].Eval(AEnv);
  Result := FRegistry.Call(FName, Values);
end;

constructor TNotNode.Create(AOperand: TAssertNode);
begin
  inherited Create;
  FOperand := AOperand;
end;

function TNotNode.Eval(AEnv: TAssertEnvironment): TAssertValue;
begin
  Result := BoolValue(not IsTruthy(FOperand.Eval(AEnv)));
end;

constructor TLogicNode.Create(AIsAnd: Boolean; ALeft, ARight: TAssertNode);
begin
  inherited Create;
  FIsAnd := AIsAnd;
  FLeft := ALeft;
  FRight := ARight;
end;

function TLogicNode.Eval(AEnv: TAssertEnvironment): TAssertValue;
begin
  if FIsAnd then
    Result := BoolValue(IsTruthy(FLeft.Eval(AEnv)) and IsTruthy(FRight.Eval(AEnv)))
  else
    Result := BoolValue(IsTruthy(FLeft.Eval(AEnv)) or IsTruthy(FRight.Eval(AEnv)));
end;

constructor TCompareNode.Create(AOp: TCompareOp; ALeft, ARight: TAssertNode);
begin
  inherited Create;
  FOp := AOp;
  FLeft := ALeft;
  FRight := ARight;
end;

function TCompareNode.Eval(AEnv: TAssertEnvironment): TAssertValue;
begin
  Result := BoolValue(ApplyCompare(FOp, FLeft.Eval(AEnv), FRight.Eval(AEnv)));
end;

function TCompareNode.Explain(AEnv: TAssertEnvironment): string;
begin
  Result := 'left: ' + Describe(FLeft.Eval(AEnv)) + ', right: ' + Describe(FRight.Eval(AEnv));
end;

{ ---------------------------------------------------------------- tokenizer }

type
  TTokenKind = (ttEnd, ttNumber, ttString, ttWord, ttCall, ttSelector, ttTemplate, ttOp,
    ttLParen, ttRParen, ttComma);

  TToken = record
    Kind: TTokenKind;
    Text: string;     // number/string content, word, function name, operator, selector path
    Scope: string;    // selector: body or headers
    Offset: Integer;  // 1-based
  end;

  TTokenizer = class
  private
    FText: string;
    FPos: Integer;
    function Peek(AOffset: Integer = 0): Char;
    function ReadString(AQuote: Char): string;
    function ReadSelectorPath: string;
    function IsWordChar(C: Char): Boolean;
  public
    constructor Create(const AText: string);
    function Next: TToken;
  end;

constructor TTokenizer.Create(const AText: string);
begin
  inherited Create;
  FText := AText;
  FPos := 1;
end;

function TTokenizer.Peek(AOffset: Integer): Char;
begin
  if FPos + AOffset <= Length(FText) then
    Result := FText[FPos + AOffset]
  else
    Result := #0;
end;

function TTokenizer.IsWordChar(C: Char): Boolean;
begin
  Result := ((C >= 'a') and (C <= 'z')) or ((C >= 'A') and (C <= 'Z')) or
    ((C >= '0') and (C <= '9')) or (C = '_');
end;

function TTokenizer.ReadString(AQuote: Char): string;
var
  Start: Integer;
begin
  Start := FPos;
  Inc(FPos); // opening quote
  Result := '';
  while FPos <= Length(FText) do
  begin
    if FText[FPos] = AQuote then
    begin
      Inc(FPos);
      Exit;
    end;
    if (FText[FPos] = '\') and (FPos < Length(FText)) then
    begin
      Inc(FPos);
      case FText[FPos] of
        'n': Result := Result + #10;
        't': Result := Result + #9;
      else
        Result := Result + FText[FPos];
      end;
    end
    else
      Result := Result + FText[FPos];
    Inc(FPos);
  end;
  raise EAssertSyntax.CreateAt('Unterminated string', Start);
end;

// reads the part after "body." / "headers." up to a blank, comma, closing parenthesis
// or operator that is outside brackets, quotes and double-brace templates
function TTokenizer.ReadSelectorPath: string;
var
  Start, Depth, Close: Integer;
  C, Quote: Char;
  Stop: Boolean;
begin
  Start := FPos;
  Depth := 0;
  Quote := #0;
  Stop := False;
  while (FPos <= Length(FText)) and not Stop do
  begin
    C := FText[FPos];
    if Quote <> #0 then
    begin
      if C = '\' then
        Inc(FPos)
      else if C = Quote then
        Quote := #0;
    end
    else if (C = '{') and (Peek(1) = '{') then
    begin
      Close := PosEx('}}', FText, FPos + 2);
      if Close = 0 then
        raise EAssertSyntax.CreateAt('Unterminated {{', FPos);
      FPos := Close + 1;
    end
    else if Depth > 0 then
    begin
      if (C = '''') or (C = '"') then
        Quote := C
      else if (C = '[') or (C = '(') then
        Inc(Depth)
      else if (C = ']') or (C = ')') then
        Dec(Depth);
    end
    else if C = '[' then
      Inc(Depth)
    else if (C = ' ') or (C = #9) or (C = ',') or (C = ')') or (C = '(') or (C = '=') or
            (C = '!') or (C = '<') or (C = '>') or (C = '&') or (C = '|') then
      Stop := True;
    if not Stop then
      Inc(FPos);
  end;
  Result := Copy(FText, Start, FPos - Start);
end;

function TTokenizer.Next: TToken;
var
  Start: Integer;
  C: Char;
  Word, Lower: string;
begin
  Result.Scope := '';
  Result.Text := '';
  while (FPos <= Length(FText)) and ((FText[FPos] = ' ') or (FText[FPos] = #9)) do
    Inc(FPos);
  Result.Offset := FPos;
  if FPos > Length(FText) then
  begin
    Result.Kind := ttEnd;
    Exit;
  end;
  C := FText[FPos];
  if C = '(' then
  begin
    Result.Kind := ttLParen;
    Inc(FPos);
  end
  else if C = ')' then
  begin
    Result.Kind := ttRParen;
    Inc(FPos);
  end
  else if C = ',' then
  begin
    Result.Kind := ttComma;
    Inc(FPos);
  end
  else if (C = '''') or (C = '"') then
  begin
    Result.Kind := ttString;
    Result.Text := ReadString(C);
  end
  else if (C = '{') and (Peek(1) = '{') then
  begin
    Start := FPos;
    FPos := PosEx('}}', FText, FPos + 2);
    if FPos = 0 then
      raise EAssertSyntax.CreateAt('Unterminated {{', Start);
    Inc(FPos, 2);
    Result.Kind := ttTemplate;
    Result.Text := Copy(FText, Start, FPos - Start);
  end
  else if ((C >= '0') and (C <= '9')) or ((C = '-') and (Peek(1) >= '0') and (Peek(1) <= '9')) then
  begin
    Start := FPos;
    Inc(FPos);
    while (FPos <= Length(FText)) and
          (((FText[FPos] >= '0') and (FText[FPos] <= '9')) or (FText[FPos] = '.') or
           (FText[FPos] = 'e') or (FText[FPos] = 'E') or
           (((FText[FPos] = '+') or (FText[FPos] = '-')) and
            ((FText[FPos - 1] = 'e') or (FText[FPos - 1] = 'E')))) do
      Inc(FPos);
    Result.Kind := ttNumber;
    Result.Text := Copy(FText, Start, FPos - Start);
  end
  else if C = '$' then
  begin
    Inc(FPos);
    Start := FPos;
    while (FPos <= Length(FText)) and IsWordChar(FText[FPos]) do
      Inc(FPos);
    if FPos = Start then
      raise EAssertSyntax.CreateAt('A function name must follow $', Result.Offset);
    Result.Kind := ttCall;
    Result.Text := Copy(FText, Start, FPos - Start);
  end
  else if IsWordChar(C) then
  begin
    Start := FPos;
    while (FPos <= Length(FText)) and IsWordChar(FText[FPos]) do
      Inc(FPos);
    Word := Copy(FText, Start, FPos - Start);
    Lower := LowerCase(Word);
    if ((Lower = 'body') or (Lower = 'headers')) and (Peek = '.') then
    begin
      Inc(FPos);
      Result.Kind := ttSelector;
      Result.Scope := Lower;
      Result.Text := ReadSelectorPath;
      if Result.Text = '' then
        raise EAssertSyntax.CreateAt('A selector is missing after "' + Word + '."', Result.Offset);
    end
    else
    begin
      Result.Kind := ttWord;
      Result.Text := Word;
    end;
  end
  else
  begin
    Result.Kind := ttOp;
    if (C = '=') and (Peek(1) = '=') then Result.Text := '=='
    else if (C = '!') and (Peek(1) = '=') then Result.Text := '!='
    else if (C = '<') and (Peek(1) = '=') then Result.Text := '<='
    else if (C = '>') and (Peek(1) = '=') then Result.Text := '>='
    else if (C = '&') and (Peek(1) = '&') then Result.Text := '&&'
    else if (C = '|') and (Peek(1) = '|') then Result.Text := '||'
    else if C = '<' then Result.Text := '<'
    else if C = '>' then Result.Text := '>'
    else if C = '!' then Result.Text := '!'
    else if C = '=' then
      raise EAssertSyntax.CreateAt('Use == to compare', FPos)
    else
      raise EAssertSyntax.CreateAt('Unexpected character "' + C + '"', FPos);
    Inc(FPos, Length(Result.Text));
  end;
end;

{ ---------------------------------------------------------------- parser }

type
  TAssertParser = class
  private
    FTokenizer: TTokenizer;
    FToken: TToken;
    FTree: TAssertTree;
    FRegistry: TAssertFunctionRegistry;
    procedure Advance;
    function IsOp(const AOp: string): Boolean;
    function ParseOr: TAssertNode;
    function ParseAnd: TAssertNode;
    function ParseNot: TAssertNode;
    function ParseComparison: TAssertNode;
    function ParsePrimary: TAssertNode;
    function ParseCall: TAssertNode;
    function ParseBodySelector(const APath: string; AOffset: Integer): TAssertNode;
    function CompareOpOf(out AOp: TCompareOp): Boolean;
  public
    constructor Create(const AText: string; ARegistry: TAssertFunctionRegistry);
    destructor Destroy; override;
    { the tree belongs to the caller }
    function Parse: TAssertTree;
  end;

constructor TAssertParser.Create(const AText: string; ARegistry: TAssertFunctionRegistry);
begin
  inherited Create;
  FTokenizer := TTokenizer.Create(AText);
  FRegistry := ARegistry;
end;

destructor TAssertParser.Destroy;
begin
  FTokenizer.Free;
  FTree.Free; // only left over when Parse failed
  inherited Destroy;
end;

procedure TAssertParser.Advance;
begin
  FToken := FTokenizer.Next;
end;

function TAssertParser.IsOp(const AOp: string): Boolean;
begin
  Result := (FToken.Kind = ttOp) and (FToken.Text = AOp);
end;

function TAssertParser.Parse: TAssertTree;
begin
  FTree := TAssertTree.Create;
  Advance;
  if FToken.Kind = ttEnd then
    raise EAssertSyntax.CreateAt('The assertion is empty', FToken.Offset);
  FTree.Root := ParseOr;
  if FToken.Kind <> ttEnd then
    raise EAssertSyntax.CreateAt('Unexpected "' + FToken.Text + '"', FToken.Offset);
  Result := FTree;
  FTree := nil;
end;

function TAssertParser.ParseOr: TAssertNode;
var
  Right: TAssertNode;
begin
  Result := ParseAnd;
  while IsOp('||') do
  begin
    Advance;
    Right := ParseAnd;
    Result := FTree.Add(TLogicNode.Create(False, Result, Right));
  end;
end;

function TAssertParser.ParseAnd: TAssertNode;
var
  Right: TAssertNode;
begin
  Result := ParseNot;
  while IsOp('&&') do
  begin
    Advance;
    Right := ParseNot;
    Result := FTree.Add(TLogicNode.Create(True, Result, Right));
  end;
end;

function TAssertParser.ParseNot: TAssertNode;
begin
  if IsOp('!') then
  begin
    Advance;
    Result := FTree.Add(TNotNode.Create(ParseNot));
  end
  else
    Result := ParseComparison;
end;

function TAssertParser.CompareOpOf(out AOp: TCompareOp): Boolean;
var
  Lower: string;
begin
  Result := True;
  if FToken.Kind = ttOp then
  begin
    if FToken.Text = '==' then AOp := coEq
    else if FToken.Text = '!=' then AOp := coNe
    else if FToken.Text = '<' then AOp := coLt
    else if FToken.Text = '<=' then AOp := coLe
    else if FToken.Text = '>' then AOp := coGt
    else if FToken.Text = '>=' then AOp := coGe
    else
      Result := False;
  end
  else if FToken.Kind = ttWord then
  begin
    Lower := LowerCase(FToken.Text);
    if Lower = 'contains' then AOp := coContains
    else if Lower = 'startswith' then AOp := coStartsWith
    else if Lower = 'endswith' then AOp := coEndsWith
    else
      Result := False;
  end
  else
    Result := False;
end;

function TAssertParser.ParseComparison: TAssertNode;
var
  Op: TCompareOp;
  Right: TAssertNode;
begin
  Result := ParsePrimary;
  if CompareOpOf(Op) then
  begin
    Advance;
    Right := ParsePrimary;
    Result := FTree.Add(TCompareNode.Create(Op, Result, Right));
  end;
end;

function TAssertParser.ParseBodySelector(const APath: string; AOffset: Integer): TAssertNode;
var
  Path: TJSONPath;
begin
  if Pos('{{', APath) > 0 then
  begin
    // the text is not final: it is checked when the check runs
  end
  else if APath = '*' then
  begin
  end
  else if APath[1] = '$' then
  begin
    try
      Path := TJSONPath.Create(APath);
      Path.Free;
    except
      on E: EJSONPathParseException do
        raise EAssertSyntax.CreateAt('Invalid JSONPath: ' + E.Message, AOffset);
    end;
  end
  else if (APath[1] = '/') then
    raise EAssertSyntax.CreateAt('XPath is not supported', AOffset)
  else
    raise EAssertSyntax.CreateAt('A body selector is * or a JSONPath starting with $', AOffset);
  Result := FTree.Add(TBodyNode.Create(APath));
end;

function TAssertParser.ParseCall: TAssertNode;
var
  Node: TCallNode;
  Name: string;
  Offset, MinArgs, MaxArgs, Count: Integer;
begin
  Name := FToken.Text;
  Offset := FToken.Offset;
  if not FRegistry.IsRegistered(Name) then
    raise EAssertSyntax.CreateAt('Unknown function "$' + Name + '"', Offset);
  Advance;
  if FToken.Kind <> ttLParen then
    raise EAssertSyntax.CreateAt('"(" expected after $' + Name, FToken.Offset);
  Advance;
  Node := TCallNode.Create(Name, FRegistry);
  FTree.Add(Node);
  Count := 0;
  if FToken.Kind <> ttRParen then
    while True do
    begin
      Node.AddArgument(ParseOr);
      Inc(Count);
      if FToken.Kind = ttComma then
        Advance
      else
        Break;
    end;
  if FToken.Kind <> ttRParen then
    raise EAssertSyntax.CreateAt('")" expected', FToken.Offset);
  Advance;
  FRegistry.ArgumentRange(Name, MinArgs, MaxArgs);
  if (Count < MinArgs) or ((MaxArgs >= 0) and (Count > MaxArgs)) then
    raise EAssertSyntax.CreateAt('Wrong number of arguments for $' + Name, Offset);
  Result := Node;
end;

function TAssertParser.ParsePrimary: TAssertNode;
var
  Number: Double;
  Lower: string;
  Offset: Integer;
begin
  Offset := FToken.Offset;
  case FToken.Kind of
    ttNumber:
      begin
        if not TryToNumber(FToken.Text, Number) then
          raise EAssertSyntax.CreateAt('"' + FToken.Text + '" is not a number', Offset);
        Result := FTree.Add(TValueNode.Create(NumberValue(Number, FToken.Text)));
        Advance;
      end;
    ttString:
      begin
        Result := FTree.Add(TValueNode.Create(StringValue(FToken.Text)));
        Advance;
      end;
    ttTemplate:
      begin
        Result := FTree.Add(TTemplateNode.Create(FToken.Text));
        Advance;
      end;
    ttSelector:
      begin
        if FToken.Scope = 'headers' then
          Result := FTree.Add(THeaderNode.Create(FToken.Text))
        else
          Result := ParseBodySelector(FToken.Text, Offset);
        Advance;
      end;
    ttCall:
      Result := ParseCall;
    ttLParen:
      begin
        Advance;
        Result := ParseOr;
        if FToken.Kind <> ttRParen then
          raise EAssertSyntax.CreateAt('")" expected', FToken.Offset);
        Advance;
      end;
    ttWord:
      begin
        Lower := LowerCase(FToken.Text);
        if Lower = 'true' then
          Result := FTree.Add(TValueNode.Create(BoolValue(True)))
        else if Lower = 'false' then
          Result := FTree.Add(TValueNode.Create(BoolValue(False)))
        else if Lower = 'null' then
          Result := FTree.Add(TValueNode.Create(EmptyValue(akNull)))
        else if Lower = 'status' then
          Result := FTree.Add(TStatusNode.Create(False))
        else if Lower = 'statustext' then
          Result := FTree.Add(TStatusNode.Create(True))
        else if Lower = 'body' then
          Result := FTree.Add(TBodyNode.Create('*'))
        else
          raise EAssertSyntax.CreateAt('Unknown name "' + FToken.Text + '"', Offset);
        Advance;
      end;
    ttEnd:
      raise EAssertSyntax.CreateAt('The assertion ends too early', Offset);
  else
    raise EAssertSyntax.CreateAt('Unexpected "' + FToken.Text + '"', Offset);
  end;
end;

{ ---------------------------------------------------------------- public }

function ValidateAssertion(const AExpression: string; ARegistry: TAssertFunctionRegistry;
  out AMessage: string; out AOffset: Integer): Boolean;
var
  Parser: TAssertParser;
  Tree: TAssertTree;
begin
  AMessage := '';
  AOffset := 1;
  Result := True;
  Parser := TAssertParser.Create(AExpression, ARegistry);
  try
    try
      Tree := Parser.Parse;
      Tree.Free;
    except
      on E: EAssertSyntax do
      begin
        Result := False;
        AMessage := E.Message;
        AOffset := E.Offset;
      end;
    end;
  finally
    Parser.Free;
  end;
end;

function AssertionFailureCount(const AResults: TAssertionResultArray): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(AResults) do
    if not AResults[I].Passed then
      Inc(Result);
end;

constructor TAssertionEvaluator.Create(ARegistry: TAssertFunctionRegistry);
begin
  inherited Create;
  FRegistry := ARegistry;
end;

function TAssertionEvaluator.Evaluate(const AExpression: string;
  AResponse: THttpResponse): TAssertionResult;
var
  Parser: TAssertParser;
  Tree: TAssertTree;
  Env: TAssertEnvironment;
  Value: TAssertValue;
begin
  Result.Passed := False;
  Result.Expression := AExpression;
  Result.Message := '';
  Result.Row := 0;
  Result.Column := 0;
  Parser := TAssertParser.Create(AExpression, FRegistry);
  try
    try
      Tree := Parser.Parse;
      try
        Env := TAssertEnvironment.Create(AResponse);
        try
          Value := Tree.Root.Eval(Env);
          Result.Passed := IsTruthy(Value);
          if not Result.Passed then
          begin
            Result.Message := Tree.Root.Explain(Env);
            if Result.Message = '' then
              Result.Message := 'the value is ' + Describe(Value);
          end;
        finally
          Env.Free;
        end;
      finally
        Tree.Free;
      end;
    except
      on E: EAssertSyntax do
        Result.Message := 'invalid assertion: ' + E.Message;
      on E: Exception do
        Result.Message := E.Message;
    end;
  finally
    Parser.Free;
  end;
end;

function TAssertionEvaluator.EvaluateEndpoint(AEndpoint: TEndpoint;
  AResponse: THttpResponse): TAssertionResultArray;
var
  I: Integer;
begin
  Result := nil;
  SetLength(Result, Length(AEndpoint.Assertions));
  for I := 0 to High(AEndpoint.Assertions) do
  begin
    Result[I] := Evaluate(AEndpoint.Assertions[I].Expression, AResponse);
    Result[I].Row := AEndpoint.Assertions[I].Row;
    Result[I].Column := AEndpoint.Assertions[I].Column;
  end;
end;

end.
