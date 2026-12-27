unit FileNamePromptIntf;

{$mode objfpc}{$H+}

interface

type
  { asks where a file is to be written }
  IFileNamePrompt = interface
    ['{8B2F6D14-93AE-4C57-B0E1-5A7C2D9F4E36}']
    function SelectSaveFile(const ATitle, ASuggestedName: string;
      out AFileName: string): Boolean;
  end;

implementation

end.
