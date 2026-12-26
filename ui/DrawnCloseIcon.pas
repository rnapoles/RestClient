unit DrawnCloseIcon;

{$mode objfpc}{$H+}

interface

uses
  Classes, Graphics, CloseIconIntf;

type
  { default icon: a cross in the given colour }
  TDrawnCloseIcon = class(TInterfacedObject, ICloseIcon)
  public
    procedure Draw(ACanvas: TCanvas; const ARect: TRect; AColor: TColor);
  end;

implementation

procedure TDrawnCloseIcon.Draw(ACanvas: TCanvas; const ARect: TRect; AColor: TColor);
var
  M: Integer;
begin
  M := (ARect.Right - ARect.Left) div 4;
  ACanvas.Pen.Color := AColor;
  ACanvas.Pen.Width := 2;
  ACanvas.Line(ARect.Left + M, ARect.Top + M, ARect.Right - M, ARect.Bottom - M);
  ACanvas.Line(ARect.Right - M, ARect.Top + M, ARect.Left + M, ARect.Bottom - M);
  ACanvas.Pen.Width := 1;
end;

end.
