unit HttpDocumentFormatter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, HttpFileAST, HttpFileLexer, HttpFileParser, HttpFilePrinter;

type
  { turns .http source into the canonical layout of THttpFilePrinter; no UI }
  THttpDocumentFormatter = class
  private
    function IsDroppedContent(const AError: THttpParseError): Boolean;
    function HasDroppedLines(const ASource: string): Boolean;
    function LosesContent(const ASource: string; AErrors: THttpParseErrorList): Boolean;
  public
    { False when ASource has errors: printing it would drop the broken parts.
      ALossy is True when comments, scripts, titles or ignored directives
      are missing from AFormatted. }
    function TryFormat(const ASource, ABaseDirectory: string;
      out AFormatted: string; out ALossy: Boolean): Boolean;
  end;

implementation

function THttpDocumentFormatter.TryFormat(const ASource, ABaseDirectory: string;
  out AFormatted: string; out ALossy: Boolean): Boolean;
var
  Parser: THttpFileParser;
  Printer: THttpFilePrinter;
begin
  AFormatted := '';
  ALossy := False;
  Printer := nil;
  Parser := THttpFileParser.Create(ASource);
  try
    if ABaseDirectory <> '' then
      Parser.BaseDirectory := ABaseDirectory;
    Parser.Parse;
    Result := not Parser.Errors.HasErrors;
    if not Result then
      Exit;
    Printer := THttpFilePrinter.Create;
    Printer.LineBreak := LineEnding;
    AFormatted := TrimRight(Printer.Print(Parser.HttpFile));
    ALossy := LosesContent(ASource, Parser.Errors);
  finally
    Printer.Free;
    Parser.Free;
  end;
end;

function THttpDocumentFormatter.IsDroppedContent(const AError: THttpParseError): Boolean;
begin
  Result := (AError.Rule = 'Prompt') or (AError.Rule = 'Assertion') or
    (AError.Rule = 'MetaName');
end;

{ comments, scripts, and "### title" lines replaced by an explicit "# @name" }
function THttpDocumentFormatter.HasDroppedLines(const ASource: string): Boolean;
var
  Lexer: THttpFileLexer;
  Token: THttpToken;
  HasTitle: Boolean;
begin
  Result := False;
  HasTitle := False;
  Lexer := THttpFileLexer.Create(ASource);
  try
    repeat
      Token := Lexer.NextToken;
      case Token.Kind of
        tkComment, tkScript: Result := True;
        tkSeparator: HasTitle := Token.Value <> '';
        tkMetaName: Result := HasTitle;
        tkRequestLine: HasTitle := False;
      end;
    until Result or (Token.Kind = tkEOF);
  finally
    Lexer.Free;
  end;
end;

function THttpDocumentFormatter.LosesContent(const ASource: string;
  AErrors: THttpParseErrorList): Boolean;
var
  I: Integer;
begin
  for I := 0 to AErrors.Count - 1 do
    if IsDroppedContent(AErrors[I]) then
      Exit(True);
  Result := HasDroppedLines(ASource);
end;

end.
