unit ExportContextIntf;

{$mode objfpc}{$H+}

interface

uses
  HttpFileAST;

type
  { what an export needs to know about the document being exported }
  IExportContext = interface
    ['{8B0C4E57-2A6D-4C1F-9E3B-5D7A1F62C9A4}']
    { parses the latest source; the result stays valid until the next call }
    function LoadFile: THttpFile;
    { request under the cursor, -1 when there is none }
    function SelectedIndex: Integer;
    function BaseName: string;
    function Directory: string; // empty for an unsaved document
    procedure Log(const AMessage: string; ASeverity: THttpSeverity);
  end;

implementation

end.
