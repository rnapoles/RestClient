unit DocumentSymbolSource;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, HttpFileAST, HttpFileParser, CompletionContext,
  CompletionItem, CompletionSourceIntf;

type
  // what a placeholder can refer to: variables, prompts, responses and functions
  TDocumentSymbolSource = class(TInterfacedObject, ICompletionSource)
  private
    procedure AddVariables(AFile: THttpFile; var AItems: TCompletionItems);
    procedure AddRequestSymbols(AFile: THttpFile; var AItems: TCompletionItems);
    procedure AddFunctions(var AItems: TCompletionItems);
  public
    procedure Collect(const AContext: TCompletionContext; ADocument: TStrings;
      var AItems: TCompletionItems);
  end;

implementation

const
  Close = '}}';

procedure TDocumentSymbolSource.AddVariables(AFile: THttpFile; var AItems: TCompletionItems);
var
  I: Integer;
  Variable: TVariable;
begin
  for I := 0 to High(AFile.Variables) do
  begin
    Variable := AFile.Variables[I];
    if AFile.FindVariable(Variable.Name) = Variable then // the last definition wins
      AItems.Add(Variable.Name, Variable.RawValue, Close);
  end;
end;

procedure TDocumentSymbolSource.AddRequestSymbols(AFile: THttpFile;
  var AItems: TCompletionItems);
var
  I, J: Integer;
  Endpoint: TEndpoint;
begin
  for I := 0 to High(AFile.Endpoints) do
  begin
    Endpoint := AFile.Endpoints[I];
    for J := 0 to High(Endpoint.Prompts) do
      AItems.Add(Endpoint.Prompts[J].Name, 'prompt', Close);
    // a reference cannot name a request whose title has spaces
    if (Endpoint.Name = '') or (Pos(' ', Endpoint.Name) > 0) then
      Continue;
    AItems.Add(Endpoint.Name + '.response.body.$.', 'JSON path of the response');
    AItems.Add(Endpoint.Name + '.response.body.*', 'whole response body', Close);
    AItems.Add(Endpoint.Name + '.response.headers.', 'response header');
  end;
end;

procedure TDocumentSymbolSource.AddFunctions(var AItems: TCompletionItems);
begin
  AItems.Add('$guid', 'new GUID', Close);
  AItems.Add('$timestamp', 'Unix time', Close);
  AItems.Add('$randomInt 1 100', 'random number', Close);
  AItems.Add('$datetime iso8601', 'UTC date and time', Close);
  AItems.Add('$localDatetime iso8601', 'local date and time', Close);
  AItems.Add('$dotenv ', 'value from .env');
end;

procedure TDocumentSymbolSource.Collect(const AContext: TCompletionContext;
  ADocument: TStrings; var AItems: TCompletionItems);
var
  Parser: THttpFileParser;
begin
  if AContext.Kind <> ckPlaceholder then
    Exit;
  // parsed on demand: the workspace parser only follows the text when it runs
  Parser := THttpFileParser.Create(ADocument.Text);
  try
    Parser.Parse;
    AddVariables(Parser.HttpFile, AItems);
    AddRequestSymbols(Parser.HttpFile, AItems);
  finally
    Parser.Free;
  end;
  AddFunctions(AItems);
end;

end.
