unit DialogFileNamePrompt;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Dialogs, FileNamePromptIntf;

type
  TDialogFileNamePrompt = class(TInterfacedObject, IFileNamePrompt)
  public
    function SelectSaveFile(const ATitle, ASuggestedName: string;
      out AFileName: string): Boolean;
  end;

implementation

function TDialogFileNamePrompt.SelectSaveFile(const ATitle, ASuggestedName: string;
  out AFileName: string): Boolean;
var
  Dialog: TSaveDialog;
begin
  AFileName := '';
  Dialog := TSaveDialog.Create(nil);
  try
    Dialog.Title := ATitle;
    Dialog.FileName := ASuggestedName;
    Dialog.DefaultExt := ExtractFileExt(ASuggestedName);
    Dialog.Filter := 'All Files (*.*)|*.*';
    Dialog.Options := Dialog.Options + [ofOverwritePrompt];
    Result := Dialog.Execute;
    if Result then
      AFileName := Dialog.FileName;
  finally
    Dialog.Free;
  end;
end;

end.
