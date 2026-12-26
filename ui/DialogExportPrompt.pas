unit DialogExportPrompt;

{$mode objfpc}{$H+}

interface

uses
  Dialogs, Controls, ExportPromptIntf;

type
  TDialogExportPrompt = class(TInterfacedObject, IExportPrompt)
  public
    function SelectFolder(const AInitial: string; out AFolder: string): Boolean;
    function ConfirmOverwrite(const AFiles: string): Boolean;
  end;

implementation

function TDialogExportPrompt.SelectFolder(const AInitial: string; out AFolder: string): Boolean;
begin
  Result := SelectDirectory('Generate code into', AInitial, AFolder);
end;

function TDialogExportPrompt.ConfirmOverwrite(const AFiles: string): Boolean;
begin
  Result := MessageDlg('Overwrite files', 'Replace these existing files?' + LineEnding + AFiles,
    mtConfirmation, [mbYes, mbNo], 0) = mrYes;
end;

end.
