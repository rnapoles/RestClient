unit CloseIconIntf;

{$mode objfpc}{$H+}

interface

uses
  Classes, Graphics;

type
  ICloseIcon = interface
    ['{7C0B7E57-5C55-4E0C-9D0B-2A6E3C1F8A11}']
    procedure Draw(ACanvas: TCanvas; const ARect: TRect; AColor: TColor);
  end;

implementation

end.
