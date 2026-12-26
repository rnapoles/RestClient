(* HttpFilePrompts - values a person is asked for when a request is sent.

      # @prompt username
      # @prompt refCode Your reference code on the web page
      POST https://{{host}}/verify/{{refCode}}

  The parser only records the prompts of a request (TEndpoint.Prompts). WHO asks
  and HOW is decided by an IPromptProvider that the caller supplies, so the same
  file works in a console program, a desktop program, a test or a CI job:

    TConsolePromptProvider   reads the answers from the console
    TCallbackPromptProvider  calls an event handler: show your own dialog there
    TMapPromptProvider       preset answers (command line options, tests, CI)
                             with an optional fallback provider
    your own class           implement IPromptProvider (see docs/prompts.md)

  An answer lives only while its request is sent (THttpPromptValueStore, keyed by the
  index of the request): it overrides a file variable of the same name inside
  that request and is never kept for other requests. *)
unit HttpFilePrompts;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
{$H+}{$X+}

interface

uses
  SysUtils, Classes;

type
  { what is being asked, and for which request }
  TPromptInfo = record
    RequestName: string;    // empty for an unnamed request
    RequestIndex: Integer;  // 0-based position of the request in the file
    RequestRow: Integer;    // line of the request line
    Name: string;           // the variable to fill
    Description: string;    // text after the name in the "# @prompt" line, may be empty
  end;

  IPromptProvider = interface
    ['{4D2E8C1A-6B37-4F0D-A5C9-1E7B3F90D264}']
    { Returns the answer in AValue, or False when the person cancelled
      (the request is then not sent). An empty answer is a valid answer. }
    function Ask(const AInfo: TPromptInfo; out AValue: string): Boolean;
  end;

  { handler for TCallbackPromptProvider; set ACancel to cancel }
  TPromptEvent = procedure(ASender: TObject; const AInfo: TPromptInfo;
    var AValue: string; var ACancel: Boolean) of object;

  { optional base class: reference counting and the label to show }
  TPromptProvider = class(TInterfacedObject, IPromptProvider)
  protected
    { the description when there is one, otherwise the variable name }
    function PromptLabel(const AInfo: TPromptInfo): string;
  public
    function Ask(const AInfo: TPromptInfo; out AValue: string): Boolean; virtual; abstract;
  end;

  { preset answers; "name" answers every request, "request.name" only that request }
  TMapPromptProvider = class(TPromptProvider)
  private
    FNames: TStringList;
    FValues: TStringList;
    FFallback: IPromptProvider;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const AName, AValue: string);
    function Ask(const AInfo: TPromptInfo; out AValue: string): Boolean; override;
    { asked for names that have no preset answer; nil = cancel instead }
    property Fallback: IPromptProvider read FFallback write FFallback;
  end;

  TCallbackPromptProvider = class(TPromptProvider)
  private
    FOnAsk: TPromptEvent;
  public
    function Ask(const AInfo: TPromptInfo; out AValue: string): Boolean; override;
    { without a handler every prompt is cancelled }
    property OnAsk: TPromptEvent read FOnAsk write FOnAsk;
  end;

  { writes "request / label: " to the console and reads one line; the end of the
    input cancels. Override WriteText / ReadAnswer to change where it talks. }
  TConsolePromptProvider = class(TPromptProvider)
  protected
    procedure WriteText(const AText: string); virtual;
    function ReadAnswer(out AAnswer: string): Boolean; virtual;
  public
    function Ask(const AInfo: TPromptInfo; out AValue: string): Boolean; override;
  end;

  { answers of the request being sent, by request index; never persisted }
  THttpPromptValueStore = class
  private
    FIndexes: array of Integer;
    FNames: array of string;
    FValues: array of string;
    function IndexOf(ARequestIndex: Integer; const AName: string): Integer;
  public
    procedure Put(ARequestIndex: Integer; const AName, AValue: string);
    function TryGet(ARequestIndex: Integer; const AName: string; out AValue: string): Boolean;
    function Has(ARequestIndex: Integer): Boolean;
    procedure Clear(ARequestIndex: Integer);
    procedure ClearAll;
  end;

implementation

{ TPromptProvider }

function TPromptProvider.PromptLabel(const AInfo: TPromptInfo): string;
begin
  if AInfo.Description <> '' then
    Result := AInfo.Description
  else
    Result := AInfo.Name;
end;

{ TMapPromptProvider }

constructor TMapPromptProvider.Create;
begin
  inherited Create;
  FNames := TStringList.Create;
  FNames.CaseSensitive := True;
  FValues := TStringList.Create;
end;

destructor TMapPromptProvider.Destroy;
begin
  FValues.Free;
  FNames.Free;
  inherited Destroy;
end;

procedure TMapPromptProvider.Add(const AName, AValue: string);
var
  Idx: Integer;
begin
  Idx := FNames.IndexOf(AName);
  if Idx >= 0 then
    FValues[Idx] := AValue
  else
  begin
    FNames.Add(AName);
    FValues.Add(AValue);
  end;
end;

function TMapPromptProvider.Ask(const AInfo: TPromptInfo; out AValue: string): Boolean;
var
  Idx: Integer;
begin
  Idx := -1;
  if AInfo.RequestName <> '' then
    Idx := FNames.IndexOf(AInfo.RequestName + '.' + AInfo.Name); // the more specific answer first
  if Idx < 0 then
    Idx := FNames.IndexOf(AInfo.Name);
  if Idx >= 0 then
  begin
    AValue := FValues[Idx];
    Result := True;
  end
  else if FFallback <> nil then
    Result := FFallback.Ask(AInfo, AValue)
  else
  begin
    AValue := '';
    Result := False;
  end;
end;

{ TCallbackPromptProvider }

function TCallbackPromptProvider.Ask(const AInfo: TPromptInfo; out AValue: string): Boolean;
var
  Cancel: Boolean;
begin
  AValue := '';
  Cancel := not Assigned(FOnAsk);
  if not Cancel then
    FOnAsk(Self, AInfo, AValue, Cancel);
  Result := not Cancel;
end;

{ TConsolePromptProvider }

procedure TConsolePromptProvider.WriteText(const AText: string);
begin
  Write(AText);
  Flush(Output);
end;

function TConsolePromptProvider.ReadAnswer(out AAnswer: string): Boolean;
begin
  AAnswer := '';
  Result := not Eof(Input);
  if Result then
    ReadLn(AAnswer);
end;

function TConsolePromptProvider.Ask(const AInfo: TPromptInfo; out AValue: string): Boolean;
var
  Where: string;
begin
  if AInfo.RequestName <> '' then
    Where := AInfo.RequestName
  else
    Where := 'line ' + IntToStr(AInfo.RequestRow);
  WriteText('[' + Where + '] ' + PromptLabel(AInfo) + ': ');
  Result := ReadAnswer(AValue);
end;

{ THttpPromptValueStore }

function THttpPromptValueStore.IndexOf(ARequestIndex: Integer; const AName: string): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FIndexes) do
    if (FIndexes[I] = ARequestIndex) and (FNames[I] = AName) then
    begin
      Result := I;
      Exit;
    end;
  Result := -1;
end;

procedure THttpPromptValueStore.Put(ARequestIndex: Integer; const AName, AValue: string);
var
  Idx: Integer;
begin
  Idx := IndexOf(ARequestIndex, AName);
  if Idx < 0 then
  begin
    Idx := Length(FIndexes);
    SetLength(FIndexes, Idx + 1);
    SetLength(FNames, Idx + 1);
    SetLength(FValues, Idx + 1);
    FIndexes[Idx] := ARequestIndex;
    FNames[Idx] := AName;
  end;
  FValues[Idx] := AValue;
end;

function THttpPromptValueStore.TryGet(ARequestIndex: Integer; const AName: string;
  out AValue: string): Boolean;
var
  Idx: Integer;
begin
  Idx := IndexOf(ARequestIndex, AName);
  Result := Idx >= 0;
  if Result then
    AValue := FValues[Idx]
  else
    AValue := '';
end;

function THttpPromptValueStore.Has(ARequestIndex: Integer): Boolean;
var
  I: Integer;
begin
  for I := 0 to High(FIndexes) do
    if FIndexes[I] = ARequestIndex then
    begin
      Result := True;
      Exit;
    end;
  Result := False;
end;

procedure THttpPromptValueStore.Clear(ARequestIndex: Integer);
var
  I, J: Integer;
begin
  J := 0;
  for I := 0 to High(FIndexes) do
    if FIndexes[I] <> ARequestIndex then
    begin
      FIndexes[J] := FIndexes[I];
      FNames[J] := FNames[I];
      FValues[J] := FValues[I];
      Inc(J);
    end;
  SetLength(FIndexes, J);
  SetLength(FNames, J);
  SetLength(FValues, J);
end;

procedure THttpPromptValueStore.ClearAll;
begin
  FIndexes := nil;
  FNames := nil;
  FValues := nil;
end;

end.
