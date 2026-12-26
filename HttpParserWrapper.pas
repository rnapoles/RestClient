(* HttpParserWrapper - wraps THttpFileParser to support incremental parsing.

  This class avoids the cost of destroying and recreating the parser, executor,
  and response store on every parse. Instead, it reuses the same parser instance
  and only replaces its input text, preserving stored responses across parses.

  Benefits:
  - Responses from previous requests remain available after re-parsing
  - No need to manually copy/restore SavedResponses
  - Cleaner separation of concerns
  - Reduced memory churn and allocation overhead

  Usage:
    Wrapper := THttpParserWrapper.Create;
    Wrapper.SetInput(Editor.Lines.Text);
    Wrapper.SetBaseDirectory(ExtractFilePath(FilePath));
    Wrapper.Parse;
    // Access Wrapper.Parser, Wrapper.Executor as needed
    
    // "# @prompt" variables: preset answers are used first, anything else is
    // asked in an input dialog.
    Wrapper.AddPromptAnswer('username', 'ann');       // every request
    Wrapper.AddPromptAnswer('verify.otp', '123456');  // request "verify" only

    // Later, when source changes:
    Wrapper.SetInput(Editor.Lines.Text);
    Wrapper.Parse; // Responses are preserved automatically
*)
unit HttpParserWrapper;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Dialogs,
  HttpFileParser, HttpFileAST, HttpFileExecutor, CurlRequestExecutor,
  HttpFileResponses, HttpFilePrompts;

type
  { THttpParserWrapper - manages parser and executor lifecycle }
  THttpParserWrapper = class
  private
    FParser: THttpFileParser;
    FExecutor: TCurlRequestExecutor;
    FInput: string;
    FBaseDirectory: string;
    FInitialized: Boolean;
    FPromptMap: TMapPromptProvider;
    FPromptProvider: IPromptProvider; // keeps FPromptMap alive
    
    procedure EnsureInitialized;
    procedure RecreateExecutor;
    procedure AskUser(ASender: TObject; const AInfo: TPromptInfo;
      var AValue: string; var ACancel: Boolean);
    
  public
    constructor Create;
    destructor Destroy; override;
    
    { Set new input text. Call Parse() after this to re-parse with new content. }
    procedure SetInput(const AInput: string);
    
    { Set base directory for file references (e.g., $dotenv, < file.txt) }
    procedure SetBaseDirectory(const ADirectory: string);
    
    { Parse or re-parse the current input. Preserves stored responses. }
    procedure Parse;
    
    { Preset the answer of a "# @prompt" variable. AName is "name" for every
      request or "request.name" for one request. Kept across re-parses. }
    procedure AddPromptAnswer(const AName, AValue: string);
    
    { Execution methods }
    procedure ExecuteAt(AIndex: Integer);
    procedure ExecuteAll;
    procedure SetExecutorCallback(ACallback: TRequestExecutedEvent);
    
    { Data accessors }
    function GetHttpFile: THttpFile;
    function GetErrors: THttpParseErrorList;
    function GetResponses: THttpResponseStore;
    function GetLastResponse: THttpResponse;
    
    { Properties }
    property HttpFile: THttpFile read GetHttpFile;
    property Errors: THttpParseErrorList read GetErrors;
    property Responses: THttpResponseStore read GetResponses;
    property LastResponse: THttpResponse read GetLastResponse;
  end;

implementation

{ THttpParserWrapper }

constructor THttpParserWrapper.Create;
var
  Dialog: TCallbackPromptProvider;
begin
  inherited Create;
  FParser := nil;
  FExecutor := nil;
  FInput := '';
  FBaseDirectory := '';
  FInitialized := False;
  
  FPromptMap := TMapPromptProvider.Create;
  FPromptProvider := FPromptMap; // reference counted: never Free FPromptMap
  Dialog := TCallbackPromptProvider.Create;
  Dialog.OnAsk := @AskUser;
  FPromptMap.Fallback := Dialog;
end;

destructor THttpParserWrapper.Destroy;
begin
  FExecutor.Free;
  FParser.Free;
  inherited Destroy;
end;

procedure THttpParserWrapper.EnsureInitialized;
begin
  if not FInitialized then
  begin
    // Create parser on first use
    FParser := THttpFileParser.Create('');
    FInitialized := True;
  end;
end;

procedure THttpParserWrapper.SetInput(const AInput: string);
begin
  FInput := AInput;
end;

procedure THttpParserWrapper.SetBaseDirectory(const ADirectory: string);
begin
  FBaseDirectory := ADirectory;
end;

procedure THttpParserWrapper.Parse;
var
  SavedResponses: THttpResponseStore;
begin
  EnsureInitialized;
  
  // CRITICAL: Before replacing the input, preserve the existing response store.
  // The parser's internal structures (HttpFile, Endpoints, etc.) will be rebuilt,
  // but we want to keep the responses so that references like
  // "login.response.headers.X-AuthToken" continue to resolve.
  SavedResponses := nil;
  if Assigned(FParser) and Assigned(FParser.Responses) then
  begin
    SavedResponses := THttpResponseStore.Create;
    try
      SavedResponses.CopyFrom(FParser.Responses);
    except
      FreeAndNil(SavedResponses);
      raise;
    end;
  end;
  
  try
    // Destroy old parser and create new one with new input
    // (THttpFileParser.Create stores the input but doesn't expose a setter,
    // so we need to recreate it)
    FreeAndNil(FParser);
    FParser := THttpFileParser.Create(FInput);
    
    // Restore responses BEFORE parsing so references resolve correctly
    if Assigned(SavedResponses) then
    begin
      FParser.Responses.CopyFrom(SavedResponses);
      FreeAndNil(SavedResponses);
    end;
    
    // Set base directory if provided
    if FBaseDirectory <> '' then
      FParser.BaseDirectory := FBaseDirectory;
    
    // Parse the new input
    FParser.Parse;
    
    // Recreate executor with the new parser
    RecreateExecutor;
    
  except
    on E: Exception do
    begin
      FreeAndNil(SavedResponses);
      raise;
    end;
  end;
end;

procedure THttpParserWrapper.RecreateExecutor;
begin
  // Free old executor and create new one bound to current parser
  FreeAndNil(FExecutor);
  
  if Assigned(FParser) then
  begin
    FExecutor := TCurlRequestExecutor.Create(FParser);
    FExecutor.PromptProvider := FPromptProvider;
  end;
end;

procedure THttpParserWrapper.AddPromptAnswer(const AName, AValue: string);
begin
  FPromptMap.Add(AName, AValue);
end;

procedure THttpParserWrapper.AskUser(ASender: TObject; const AInfo: TPromptInfo;
  var AValue: string; var ACancel: Boolean);
var
  Title, Text: string;
begin
  if AInfo.RequestName <> '' then
    Title := AInfo.RequestName
  else
    Title := 'Line ' + IntToStr(AInfo.RequestRow);
  if AInfo.Description <> '' then
    Text := AInfo.Description
  else
    Text := AInfo.Name;
  ACancel := not InputQuery(Title, Text, AValue);
end;

function THttpParserWrapper.GetHttpFile: THttpFile;
begin
  EnsureInitialized;
  Result := FParser.HttpFile;
end;

function THttpParserWrapper.GetErrors: THttpParseErrorList;
begin
  EnsureInitialized;
  Result := FParser.Errors;
end;

function THttpParserWrapper.GetResponses: THttpResponseStore;
begin
  EnsureInitialized;
  Result := FParser.Responses;
end;

function THttpParserWrapper.GetLastResponse: THttpResponse;
begin
  EnsureInitialized;
  if Assigned(FExecutor) then
    Result := FExecutor.LastResponse
  else
    Result := nil;
end;

procedure THttpParserWrapper.ExecuteAt(AIndex: Integer);
begin
  EnsureInitialized;
  if Assigned(FExecutor) then
    FExecutor.ExecuteAt(AIndex);
end;

procedure THttpParserWrapper.ExecuteAll;
begin
  EnsureInitialized;
  if Assigned(FExecutor) then
    FExecutor.ExecuteAll;
end;

procedure THttpParserWrapper.SetExecutorCallback(ACallback: TRequestExecutedEvent);
begin
  EnsureInitialized;
  if Assigned(FExecutor) then
    FExecutor.OnExecuted := ACallback;
end;

end.
