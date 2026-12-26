unit ResponseViewerIntf;

{$mode objfpc}{$H+}

interface

uses
  ResponseContent;

type
  IResponseViewer = interface
    ['{B1E7C3A4-92D6-4F55-8E0B-6C1D2A9F4B73}']
    { loads the content, or returns False when this viewer cannot display it }
    function TryShow(const AContent: TResponseContent): Boolean;
    procedure Clear;
    procedure ApplyTheme;
    procedure SetActive(AActive: Boolean);
  end;

implementation

end.
