unit HttpDiagnosticsAnalyzer;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, HttpFileAST, HttpFileParser, HttpFileLinter, DiagnosticsAnalyzer,
  EnvironmentHttpFileParser, EnvironmentSettings;

type
  { Parser errors plus linter warnings. Uses its own parser, so analyzing
    never disturbs the parser and responses that requests are run with. }
  THttpDiagnosticsAnalyzer = class(TInterfacedObject, IDiagnosticsAnalyzer)
  private
    function IsReportedAt(AList: THttpParseErrorList; ARow, AColumn: Integer): Boolean;
    procedure MergeDiagnostics(ASource, ATarget: THttpParseErrorList);
    procedure Lint(AParser: THttpFileParser; ADiagnostics: THttpParseErrorList);
  public
    procedure Analyze(const ASource, ABaseDirectory: string;
      const AEnvironment: TEnvironmentSettings;
      ADiagnostics: THttpParseErrorList);
  end;

implementation

procedure THttpDiagnosticsAnalyzer.Analyze(const ASource, ABaseDirectory: string;
      const AEnvironment: TEnvironmentSettings;
  ADiagnostics: THttpParseErrorList);
var
  Parser: THttpFileParser;
begin
  ADiagnostics.Clear;
  Parser := TEnvironmentHttpFileParser.Create(ASource);
  try
    TEnvironmentHttpFileParser(Parser).Configure(AEnvironment);
    if ABaseDirectory <> '' then
      Parser.BaseDirectory := ABaseDirectory;
    Parser.Parse;
    Lint(Parser, ADiagnostics);
    MergeDiagnostics(Parser.Errors, ADiagnostics);
  finally
    Parser.Free;
  end;
end;

function THttpDiagnosticsAnalyzer.IsReportedAt(AList: THttpParseErrorList;
  ARow, AColumn: Integer): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to AList.Count - 1 do
    if (AList[I].Row = ARow) and (AList[I].Column = AColumn) then
      Exit(True);
end;

{ adds every parser error, and the parser warnings the linter did not already
  report at the same position }
procedure THttpDiagnosticsAnalyzer.MergeDiagnostics(ASource, ATarget: THttpParseErrorList);
var
  I: Integer;
  Item: THttpParseError;
begin
  for I := 0 to ASource.Count - 1 do
  begin
    Item := ASource[I];
    if (Item.Severity <> hsError) and IsReportedAt(ATarget, Item.Row, Item.Column) then
      Continue;
    ATarget.AddRange(Item.Severity, Item.Row, Item.Column, Item.EndRow,
      Item.EndColumn, Item.Message, Item.Token, Item.Rule);
  end;
  ATarget.SortByPosition;
end;

procedure THttpDiagnosticsAnalyzer.Lint(AParser: THttpFileParser;
  ADiagnostics: THttpParseErrorList);
var
  Linter: THttpFileLinter;
begin
  Linter := THttpFileLinter.Create(AParser.Functions, AParser.Scripting);
  try
    Linter.Lint(AParser.HttpFile, ADiagnostics);
  finally
    Linter.Free;
  end;
end;

end.
