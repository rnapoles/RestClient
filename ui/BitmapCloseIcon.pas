unit BitmapCloseIcon;

{$mode objfpc}{$H+}

interface

uses
  Classes, Graphics, CloseIconIntf;

type
  { close icon taken from any TGraphic (bitmap, PNG ...), scaled to the tab }
  TBitmapCloseIcon = class(TInterfacedObject, ICloseIcon)
  private
    FPicture: TPicture;
  public
    constructor Create(AGraphic: TGraphic);
    destructor Destroy; override;
    procedure Draw(ACanvas: TCanvas; const ARect: TRect; AColor: TColor);
  end;

implementation

constructor TBitmapCloseIcon.Create(AGraphic: TGraphic);
begin
  inherited Create;
  FPicture := TPicture.Create;
  FPicture.Assign(AGraphic);
end;

destructor TBitmapCloseIcon.Destroy;
begin
  FPicture.Free;
  inherited Destroy;
end;

procedure TBitmapCloseIcon.Draw(ACanvas: TCanvas; const ARect: TRect; AColor: TColor);
begin
  ACanvas.StretchDraw(ARect, FPicture.Graphic);
end;

end.
