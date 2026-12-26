unit ExportPromptIntf;

{$mode objfpc}{$H+}

interface

type
  { the questions asked while code is written to disk }
  IExportPrompt = interface
    ['{C63E0B8A-714D-4A29-8F5C-92D1E4A7B305}']
    function SelectFolder(const AInitial: string; out AFolder: string): Boolean;
    function ConfirmOverwrite(const AFiles: string): Boolean;
  end;

implementation

end.
