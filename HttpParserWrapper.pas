(* HttpParserWrapper - the UI's view of one document: the parsed file, its stored
  responses and the source of answers for "# @prompt". Requests are executed
  elsewhere (execution/RequestRunThread) on a snapshot of this data.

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
    // Access Wrapper.HttpFile, Wrapper.Errors as needed
    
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
  SysUtils, Classes,
  HttpFileParser, HttpFileAST, EnvironmentHttpFileParser, EnvironmentSettings,
  HttpFileResponses, HttpFilePrompts, DialogPromptProvider;

type
  { THttpParserWrapper - manages the parser lifecycle }
  THttpParserWrapper = class
  private
    FParser: THttpFileParser;
    FInput: string;
    FBaseDirectory: string;
    FEnvironment: TEnvironmentSettings;
    FInitialized: Boolean;
    FPromptMap: TMapPromptProvider;
    FPromptProvider: IPromptProvider; // keeps FPromptMap alive
    
    procedure EnsureInitialized;
    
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
    
    { keeps a received response so that later requests can refer to it }
    procedure StoreResponse(const AName: string; AResponse: THttpResponse);
    
    { Data accessors }
    function GetHttpFile: THttpFile;
    function GetErrors: THttpParseErrorList;
    function GetResponses: THttpResponseStore;
    
    { Properties }
    property HttpFile: THttpFile read GetHttpFile;
    property Errors: THttpParseErrorList read GetErrors;
    property Responses: THttpResponseStore read GetResponses;
    property Source: string read FInput;
    property BaseDirectory: string read FBaseDirectory;
    property PromptProvider: IPromptProvider read FPromptProvider;
    { applies from the next Parse }
    property Environment: TEnvironmentSettings read FEnvironment write FEnvironment;
  end;

implementation

{ THttpParserWrapper }

constructor THttpParserWrapper.Create;
begin
  inherited Create;
  FParser := nil;
  FInput := '';
  FBaseDirectory := '';
  FInitialized := False;
  
  FPromptMap := TMapPromptProvider.Create;
  FPromptProvider := FPromptMap; // reference counted: never Free FPromptMap
  FPromptMap.Fallback := TDialogPromptProvider.Create;
end;

destructor THttpParserWrapper.Destroy;
begin
  FParser.Free;
  inherited Destroy;
end;

procedure THttpParserWrapper.EnsureInitialized;
begin
  if not FInitialized then
  begin
    // Create parser on first use
    FParser := TEnvironmentHttpFileParser.Create('');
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
    FParser := TEnvironmentHttpFileParser.Create(FInput);
    TEnvironmentHttpFileParser(FParser).Configure(FEnvironment);
    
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
    
  except
    on E: Exception do
    begin
      FreeAndNil(SavedResponses);
      raise;
    end;
  end;
end;

procedure THttpParserWrapper.AddPromptAnswer(const AName, AValue: string);
begin
  FPromptMap.Add(AName, AValue);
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

procedure THttpParserWrapper.StoreResponse(const AName: string; AResponse: THttpResponse);
begin
  EnsureInitialized;
  if AName = '' then
    Exit; // nothing can refer to an unnamed request
  FParser.Responses.Put(AName).Assign(AResponse);
  FParser.Parse;
end;

end.
