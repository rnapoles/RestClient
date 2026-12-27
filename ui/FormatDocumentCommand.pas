unit FormatDocumentCommand;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Math, Controls, Dialogs, HttpFileAST, HttpWorkspace,
  HttpDocumentFormatter;

type
  { use case: format the document of a workspace; one Undo restores it }
  TFormatDocumentCommand = class
  private
    function ConfirmLoss: Boolean;
    procedure ReplaceText(AWorkspace: THttpWorkspace; const AText: string);
  public
    procedure Execute(AWorkspace: THttpWorkspace);
  end;

implementation

procedure TFormatDocumentCommand.Execute(AWorkspace: THttpWorkspace);
var
  Formatter: THttpDocumentFormatter;
  Source, Formatted: string;
  Lossy: Boolean;
begin
  Source := AWorkspace.Editor.Lines.Text;
  Formatter := THttpDocumentFormatter.Create;
  try
    if not Formatter.TryFormat(Source, ExtractFilePath(AWorkspace.FilePath),
      Formatted, Lossy) then
    begin
      AWorkspace.Log('Cannot format: fix the parse errors first', hsWarning);
      Exit;
    end;
  finally
    Formatter.Free;
  end;

  if Formatted = TrimRight(Source) then
    AWorkspace.Log('The document is already formatted', hsInfo)
  else if (not Lossy) or ConfirmLoss then
    ReplaceText(AWorkspace, Formatted);
end;

function TFormatDocumentCommand.ConfirmLoss: Boolean;
begin
  Result := MessageDlg('Format document',
    'Formatting removes comments, scripts, extra titles and ignored directives.' +
    LineEnding + 'Continue?', mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

procedure TFormatDocumentCommand.ReplaceText(AWorkspace: THttpWorkspace;
  const AText: string);
var
  Line: Integer;
begin
  Line := AWorkspace.Editor.CaretY;
  AWorkspace.Editor.SelectAll;
  AWorkspace.Editor.SelText := AText; // unlike Lines.Text, this can be undone
  AWorkspace.Editor.CaretY := Min(Line, AWorkspace.Editor.Lines.Count);
  AWorkspace.Editor.CaretX := 1;
  AWorkspace.Parse;
end;

end.
