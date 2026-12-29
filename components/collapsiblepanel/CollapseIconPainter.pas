(* CollapseIconPainter - draws the image based and default button icons.
   Priority: bitmap, then image list, then the built-in chevron. *)
unit CollapseIconPainter;

{$mode objfpc}{$H+}

interface

uses
  Types, Math, Graphics, CollapseIcons, CollapseIconContext;

type
  TCollapseIconPainter = class
  private
    class function TryDrawBitmap(ACanvas: TCanvas; const ARect: TRect;
      ABitmap: TBitmap; APPI: Integer): Boolean;
    class function TryDrawImage(ACanvas: TCanvas; const ARect: TRect;
      AIcons: TCollapseIcons; const AContext: TCollapseIconContext;
      AScaleFactor: Double): Boolean;
    class procedure DrawChevron(ACanvas: TCanvas; const ARect: TRect;
      const AContext: TCollapseIconContext);
  public
    class procedure Draw(ACanvas: TCanvas; const ARect: TRect; AIcons: TCollapseIcons;
      const AContext: TCollapseIconContext; AScaleFactor: Double);
  end;

implementation

class procedure TCollapseIconPainter.Draw(ACanvas: TCanvas; const ARect: TRect;
  AIcons: TCollapseIcons; const AContext: TCollapseIconContext; AScaleFactor: Double);
var
  Bitmap: TBitmap;
begin
  if AContext.Minimized then
    Bitmap := AIcons.RestoreBitmap
  else
    Bitmap := AIcons.MinimizeBitmap;
  if TryDrawBitmap(ACanvas, ARect, Bitmap, AContext.PPI) then
    Exit;
  if TryDrawImage(ACanvas, ARect, AIcons, AContext, AScaleFactor) then
    Exit;
  DrawChevron(ACanvas, ARect, AContext);
end;

{ scaled for the DPI, shrunk to fit, never distorted }
class function TCollapseIconPainter.TryDrawBitmap(ACanvas: TCanvas; const ARect: TRect;
  ABitmap: TBitmap; APPI: Integer): Boolean;
var
  Scale: Double;
  W, H: Integer;
  Target: TRect;
begin
  Result := not ABitmap.Empty;
  if not Result then
    Exit;
  Scale := Min(APPI / 96, Min(ARect.Width / ABitmap.Width, ARect.Height / ABitmap.Height));
  W := Max(1, Round(ABitmap.Width * Scale));
  H := Max(1, Round(ABitmap.Height * Scale));
  Target := Bounds(ARect.Left + (ARect.Width - W) div 2,
    ARect.Top + (ARect.Height - H) div 2, W, H);
  ACanvas.StretchDraw(Target, ABitmap);
end;

class function TCollapseIconPainter.TryDrawImage(ACanvas: TCanvas; const ARect: TRect;
  AIcons: TCollapseIcons; const AContext: TCollapseIconContext;
  AScaleFactor: Double): Boolean;
var
  Index: Integer;
begin
  if AContext.Minimized then
    Index := AIcons.RestoreImageIndex
  else
    Index := AIcons.MinimizeImageIndex;
  Result := (AIcons.Images <> nil) and (Index >= 0) and (Index < AIcons.Images.Count);
  if not Result then
    Exit;
  with AIcons.Images.ResolutionForPPI[AIcons.ImagesWidth, AContext.PPI, AScaleFactor] do
    Draw(ACanvas, ARect.Left + (ARect.Width - Width) div 2,
      ARect.Top + (ARect.Height - Height) div 2, Index, AContext.Enabled);
end;

class procedure TCollapseIconPainter.DrawChevron(ACanvas: TCanvas; const ARect: TRect;
  const AContext: TCollapseIconContext);
var
  Half, CX, CY, Rise: Integer;
begin
  Half := Max(3, Min(ARect.Width, ARect.Height) div 4);
  CX := (ARect.Left + ARect.Right) div 2;
  CY := (ARect.Top + ARect.Bottom) div 2;
  Rise := Half div 2;
  if AContext.Minimized then
    Rise := -Rise; // points up: "restore"
  ACanvas.Pen.Color := AContext.Color;
  ACanvas.Pen.Style := psSolid;
  ACanvas.Pen.Width := Max(1, Round(1.6 * AContext.PPI / 96));
  ACanvas.Polyline([Point(CX - Half, CY - Rise), Point(CX, CY + Rise),
    Point(CX + Half, CY - Rise)]);
  ACanvas.Pen.Width := 1;
end;

end.
