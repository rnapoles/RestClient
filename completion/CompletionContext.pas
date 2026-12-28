(* CompletionContext - what can be typed at the caret of a .http document.
   Pure text analysis: no editor and no parser involved. *)
unit CompletionContext;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TCompletionKind = (ckNone, ckMethod, ckVersion, ckDirective, ckHeaderName,
    ckHeaderValue, ckPlaceholder);

  TCompletionContext = record
    Kind: TCompletionKind;
    Prefix: string;           // the part of the word left of the caret
    StartColumn: Integer;     // 1-based byte column where Prefix starts
    HeaderName: string;       // ckHeaderValue only
    WordChars: set of Char;   // characters that extend the word while typing
    ForwardChars: set of Char; // replaced too when they follow the caret
  end;

{ ALine is 1-based, AColumn is the 1-based byte column of the caret }
function AnalyzeCompletionContext(ALines: TStrings; ALine, AColumn: Integer): TCompletionContext;

implementation

uses
  StrUtils;

type
  TSection = (seBeforeRequest, seHeaders, seBody);

const
  Alphanumeric = ['A'..'Z', 'a'..'z', '0'..'9'];

function IsRequestLine(const ALine: string): Boolean;
var
  Verb: string;
  P: Integer;
begin
  if AnsiStartsText('http://', ALine) or AnsiStartsText('https://', ALine) then
    Exit(True);
  P := Pos(' ', ALine);
  Verb := Copy(ALine, 1, P - 1);
  Result := (Verb <> '') and (Verb = UpperCase(Verb)) and (Verb[1] in ['A'..'Z']);
end;

{ the part of a request block that line ALine belongs to }
function SectionOf(ALines: TStrings; ALine: Integer): TSection;
var
  First, I: Integer;
  Text: string;
begin
  First := ALine - 1;
  while (First > 0) and not AnsiStartsStr('###', ALines[First - 1]) do
    Dec(First);
  Result := seBeforeRequest;
  for I := First to ALine - 2 do
  begin
    Text := Trim(ALines[I]);
    if (Result = seBeforeRequest) and IsRequestLine(Text) then
      Result := seHeaders
    else if (Result = seHeaders) and (Text = '') then
      Result := seBody;
  end;
end;

function FindPlaceholder(const ABefore: string; var AContext: TCompletionContext): Boolean;
var
  Open: Integer;
begin
  Open := RPos('{{', ABefore);
  Result := (Open > 0) and (PosEx('}}', ABefore, Open + 2) = 0);
  if not Result then
    Exit;
  AContext.Kind := ckPlaceholder;
  AContext.StartColumn := Open + 2;
  while (AContext.StartColumn <= Length(ABefore)) and (ABefore[AContext.StartColumn] = ' ') do
    Inc(AContext.StartColumn);
  AContext.WordChars := Alphanumeric + ['_', '$', '.', '-', '*', '[', ']'];
  AContext.ForwardChars := AContext.WordChars;
end;

procedure AnalyzeHeader(const ABefore: string; var AContext: TCompletionContext);
var
  Colon: Integer;
begin
  Colon := Pos(':', ABefore);
  if Colon = 0 then
  begin
    if Pos(' ', ABefore) > 0 then
      Exit;
    AContext.Kind := ckHeaderName;
    AContext.StartColumn := 1;
    AContext.WordChars := Alphanumeric + ['-', '_'];
    AContext.ForwardChars := AContext.WordChars;
  end
  else
  begin
    AContext.Kind := ckHeaderValue;
    AContext.HeaderName := Trim(Copy(ABefore, 1, Colon - 1));
    AContext.StartColumn := Colon + 1;
    while (AContext.StartColumn <= Length(ABefore)) and (ABefore[AContext.StartColumn] = ' ') do
      Inc(AContext.StartColumn);
    AContext.WordChars := Alphanumeric + ['-', '_', '/', '+', '.', '*', ';', '=', ','];
  end;
end;

procedure AnalyzeRequestPart(const ABefore: string; var AContext: TCompletionContext);
var
  Space: Integer;
  Last: string;
begin
  Space := RPos(' ', ABefore);
  if Space = 0 then
  begin
    AContext.Kind := ckMethod;
    AContext.StartColumn := 1;
    AContext.WordChars := Alphanumeric;
    AContext.ForwardChars := Alphanumeric;
    Exit;
  end;
  // "VERB url <version>"
  Last := Copy(ABefore, Space + 1, MaxInt);
  if IsRequestLine(ABefore) and (Pos(' ', Trim(Copy(ABefore, 1, Space))) > 0) and
     ((Last = '') or AnsiStartsText(Copy(Last, 1, 5), 'HTTP/')) then
  begin
    AContext.Kind := ckVersion;
    AContext.StartColumn := Space + 1;
    AContext.WordChars := Alphanumeric + ['/', '.'];
    AContext.ForwardChars := AContext.WordChars;
  end;
end;

procedure AnalyzeDirective(const ABefore: string; var AContext: TCompletionContext);
var
  At: Integer;
  Lead: string;
begin
  At := Pos('@', ABefore);
  if At = 0 then
    Exit;
  Lead := Trim(Copy(ABefore, 1, At - 1));
  if ((Lead <> '#') and (Lead <> '//')) or (PosEx(' ', ABefore, At) > 0) then
    Exit;
  AContext.Kind := ckDirective;
  AContext.StartColumn := At;
  AContext.WordChars := Alphanumeric + ['@'];
  AContext.ForwardChars := AContext.WordChars;
end;

function AnalyzeCompletionContext(ALines: TStrings; ALine, AColumn: Integer): TCompletionContext;
var
  Before: string;
  Section: TSection;
begin
  Result := Default(TCompletionContext);
  if (ALine < 1) or (ALine > ALines.Count + 1) then
    Exit;
  if ALine <= ALines.Count then
    Before := Copy(ALines[ALine - 1], 1, AColumn - 1)
  else
    Before := '';
  // the caret may stand past the end: SynEdit trims the space of "Accept: "
  Before := Before + StringOfChar(' ', AColumn - 1 - Length(Before));

  if not FindPlaceholder(Before, Result) then
  begin
    Section := SectionOf(ALines, ALine);
    if Section = seBody then
      Exit;
    if AnsiStartsStr('#', Before) or AnsiStartsStr('//', Before) then
      AnalyzeDirective(Before, Result)
    else if AnsiStartsStr('@', Before) then
      Exit // a variable declaration
    else if Section = seHeaders then
      AnalyzeHeader(Before, Result)
    else
      AnalyzeRequestPart(Before, Result);
  end;
  if Result.Kind <> ckNone then
    Result.Prefix := Copy(Before, Result.StartColumn, MaxInt);
end;

end.
