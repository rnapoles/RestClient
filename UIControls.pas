(* UIControls - small themed, keyboard accessible controls.
   All colours are read from UITheme.Palette when painting. *)
unit UIControls;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, ComCtrls, ActnList, ImgList, Forms,
  LCLType, LCLIntf, LCLProc, LMessages, UITheme;

type
  { flat button with hover, pressed, checked, disabled and focus states }
  TFlatButton = class(TCustomControl)
  private
    FHot, FDown: Boolean;
    FText: string;
    FImages: TCustomImageList;
    FImageIndex: Integer;
    FPrimary: Boolean;
    procedure CMEnabledChanged(var Message: TLMessage); message CM_ENABLEDCHANGED;
  protected
    procedure Paint; override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Setup(AAction: TBasicAction; const AText: string; AImages: TCustomImageList;
      AImageIndex: Integer; APrimary: Boolean = False);
    procedure FitWidth;
    procedure SetText(const AText: string);
  end;

  { themed tab strip driving a TPageControl whose own tabs are hidden }
  TTabStrip = class(TCustomControl)
  private
    FPages: TPageControl;
    FHot: Integer;
    function TabRect(AIndex: Integer): TRect;
    function TabAt(X: Integer): Integer;
    procedure Select(AIndex: Integer);
  protected
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Pages: TPageControl read FPages write FPages;
  end;

  { pane title; shows an accent bar while the keyboard focus is inside Pane }
  TPaneHeader = class(TCustomControl)
  private
    FPane: TWinControl;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Pane: TWinControl read FPane write FPane;
    property Caption;
  end;

procedure DrawFocusRing(ACanvas: TCanvas; const ARect: TRect);

implementation

procedure DrawFocusRing(ACanvas: TCanvas; const ARect: TRect);
var
  R: TRect;
begin
  R := ARect;
  ACanvas.Brush.Style := bsClear;
  ACanvas.Pen.Style := psSolid;
  ACanvas.Pen.Color := Palette[tcAccent];
  ACanvas.Pen.Width := 2;
  InflateRect(R, -1, -1);
  ACanvas.RoundRect(R, 8, 8);
  ACanvas.Pen.Width := 1;
  ACanvas.Brush.Style := bsSolid;
end;

{ TFlatButton }

constructor TFlatButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  TabStop := True;
  DoubleBuffered := True;
  Height := 32;
  Width := 80;
  FImageIndex := -1;
  ShowHint := True;
end;

procedure TFlatButton.Setup(AAction: TBasicAction; const AText: string;
  AImages: TCustomImageList; AImageIndex: Integer; APrimary: Boolean);
begin
  Action := AAction;
  FText := AText;
  FImages := AImages;
  FImageIndex := AImageIndex;
  FPrimary := APrimary;
  if AAction is TAction then
  begin
    Hint := TAction(AAction).Hint;
    if TAction(AAction).ShortCut <> 0 then
      Hint := Hint + ' (' + ShortCutToText(TAction(AAction).ShortCut) + ')';
  end;
  FitWidth;
end;

procedure TFlatButton.FitWidth;
var
  Bmp: Graphics.TBitmap;
  W: Integer;
begin
  Bmp := Graphics.TBitmap.Create;
  try
    Bmp.Canvas.Font.Assign(Font);
    W := Bmp.Canvas.TextWidth(FText) + Scale96ToForm(24);
    if (FImages <> nil) and (FImageIndex >= 0) then
      Inc(W, FImages.Width + Scale96ToForm(6));
    Width := W;
  finally
    Bmp.Free;
  end;
end;

procedure TFlatButton.SetText(const AText: string);
begin
  FText := AText;
  FitWidth;
  Invalidate;
end;

procedure TFlatButton.Paint;
var
  R: TRect;
  X, TextW: Integer;
  Back, Fore: TColor;
  Checked, HasImage: Boolean;
begin
  R := ClientRect;
  Canvas.Brush.Color := Palette[tcSurface];
  Canvas.FillRect(R);

  Checked := (Action is TAction) and TAction(Action).Checked;
  Back := Palette[tcSurface];
  Fore := Palette[tcText];
  if not Enabled then
    Fore := Palette[tcMuted]
  else if FPrimary then
  begin
    Back := Palette[tcAccent];
    Fore := Palette[tcAccentText];
  end
  else if FDown or Checked then
    Back := Palette[tcSelected]
  else if FHot then
    Back := Palette[tcHover];

  Canvas.Brush.Color := Back;
  Canvas.Pen.Color := Back;
  if FPrimary and Enabled and (FHot or FDown) then
    Canvas.Pen.Color := Palette[tcText];
  Canvas.RoundRect(R, 8, 8);

  Canvas.Font.Assign(Font);
  Canvas.Font.Color := Fore;
  TextW := Canvas.TextWidth(FText);
  HasImage := (FImages <> nil) and (FImageIndex >= 0);
  X := (Width - TextW) div 2;
  if HasImage then
  begin
    Dec(X, (FImages.Width + Scale96ToForm(6)) div 2);
    FImages.Draw(Canvas, X, (Height - FImages.Height) div 2, FImageIndex, Enabled);
    Inc(X, FImages.Width + Scale96ToForm(6));
  end;
  Canvas.Brush.Style := bsClear;
  Canvas.TextOut(X, (Height - Canvas.TextHeight('Ag')) div 2, FText);
  Canvas.Brush.Style := bsSolid;

  if Focused then
  begin
    if FPrimary then InflateRect(R, -2, -2);
    if FPrimary then
    begin
      Canvas.Brush.Style := bsClear;
      Canvas.Pen.Color := Fore;
      Canvas.RoundRect(R, 6, 6);
      Canvas.Brush.Style := bsSolid;
    end
    else
      DrawFocusRing(Canvas, R);
  end;
end;

procedure TFlatButton.CMEnabledChanged(var Message: TLMessage);
begin
  inherited;
  Invalidate;
end;

procedure TFlatButton.MouseEnter;
begin
  inherited MouseEnter;
  FHot := True;
  Invalidate;
end;

procedure TFlatButton.MouseLeave;
begin
  inherited MouseLeave;
  FHot := False;
  FDown := False;
  Invalidate;
end;

procedure TFlatButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FDown := Button = mbLeft;
  Invalidate;
end;

procedure TFlatButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  FDown := False;
  Invalidate;
end;

procedure TFlatButton.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if (Shift = []) and ((Key = VK_RETURN) or (Key = VK_SPACE)) and Enabled then
  begin
    Key := 0;
    Click;
  end;
end;

procedure TFlatButton.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TFlatButton.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

{ TTabStrip }

constructor TTabStrip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  TabStop := True;
  DoubleBuffered := True;
  Height := 36;
  FHot := -1;
end;

function TTabStrip.TabRect(AIndex: Integer): TRect;
var
  I, X, W, Total, Limit: Integer;
begin
  Result := Rect(0, 0, 0, 0);
  if FPages = nil then Exit;
  Canvas.Font.Assign(Font);
  Total := 0;
  for I := 0 to FPages.PageCount - 1 do
    Inc(Total, Canvas.TextWidth(FPages.Pages[I].Caption) + Scale96ToForm(28));
  Limit := MaxInt;
  if (Total > Width) and (FPages.PageCount > 0) then
    Limit := Width div FPages.PageCount; // share the space when tabs do not fit
  X := 0;
  for I := 0 to AIndex do
  begin
    W := Canvas.TextWidth(FPages.Pages[I].Caption) + Scale96ToForm(28);
    if W > Limit then W := Limit;
    Result := Rect(X, 0, X + W, Height);
    Inc(X, W);
  end;
end;

function TTabStrip.TabAt(X: Integer): Integer;
var
  I: Integer;
  R: TRect;
begin
  Result := -1;
  if FPages = nil then Exit;
  for I := 0 to FPages.PageCount - 1 do
  begin
    R := TabRect(I);
    if (X >= R.Left) and (X < R.Right) then Exit(I);
  end;
end;

procedure TTabStrip.Select(AIndex: Integer);
begin
  if (FPages = nil) or (AIndex < 0) or (AIndex >= FPages.PageCount) then Exit;
  FPages.ActivePageIndex := AIndex;
  if Assigned(FPages.OnChange) then
    FPages.OnChange(FPages);
  Invalidate;
end;

procedure TTabStrip.Paint;
var
  I: Integer;
  R, TR: TRect;
  Style: TTextStyle;
begin
  Canvas.Brush.Color := Palette[tcSurfaceAlt];
  Canvas.FillRect(ClientRect);
  Canvas.Brush.Color := Palette[tcBorder];
  Canvas.FillRect(0, Height - 1, Width, Height);
  if FPages = nil then Exit;
  Style := Canvas.TextStyle;
  Style.Alignment := taCenter;
  Style.Layout := tlCenter;
  Style.EndEllipsis := True;
  Style.Opaque := False;
  for I := 0 to FPages.PageCount - 1 do
  begin
    R := TabRect(I);
    if I = FPages.ActivePageIndex then
      Canvas.Brush.Color := Palette[tcSurface]
    else if I = FHot then
      Canvas.Brush.Color := Palette[tcHover]
    else
      Canvas.Brush.Color := Palette[tcSurfaceAlt];
    Canvas.FillRect(R.Left, 0, R.Right, Height - 1);
    Canvas.Font.Assign(Font);
    if I = FPages.ActivePageIndex then
      Canvas.Font.Color := Palette[tcText]
    else
      Canvas.Font.Color := Palette[tcMuted];
    TR := R;
    InflateRect(TR, -4, 0);
    Canvas.TextRect(TR, TR.Left, TR.Top, FPages.Pages[I].Caption, Style);
    if I = FPages.ActivePageIndex then
    begin
      Canvas.Brush.Color := Palette[tcAccent];
      Canvas.FillRect(R.Left, Height - 3, R.Right, Height);
      if Focused then
      begin
        InflateRect(R, -2, -3);
        DrawFocusRing(Canvas, R);
      end;
    end;
  end;
end;

procedure TTabStrip.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  Hot: Integer;
begin
  inherited MouseMove(Shift, X, Y);
  Hot := TabAt(X);
  if Hot <> FHot then
  begin
    FHot := Hot;
    Invalidate;
  end;
end;

procedure TTabStrip.MouseLeave;
begin
  inherited MouseLeave;
  FHot := -1;
  Invalidate;
end;

procedure TTabStrip.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button = mbLeft then Select(TabAt(X));
end;

procedure TTabStrip.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if (FPages = nil) or (Shift <> []) then Exit;
  case Key of
    VK_LEFT: Select(FPages.ActivePageIndex - 1);
    VK_RIGHT: Select(FPages.ActivePageIndex + 1);
    VK_HOME: Select(0);
    VK_END: Select(FPages.PageCount - 1);
  else
    Exit;
  end;
  Key := 0;
end;

procedure TTabStrip.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TTabStrip.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

{ TPaneHeader }

constructor TPaneHeader.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Height := 36;
  Align := alTop;
  DoubleBuffered := True;
end;

procedure TPaneHeader.Paint;
var
  Active: TWinControl;
begin
  Canvas.Brush.Color := Palette[tcSurfaceAlt];
  Canvas.FillRect(ClientRect);
  Canvas.Brush.Color := Palette[tcBorder];
  Canvas.FillRect(0, Height - 1, Width, Height);
  Active := Screen.ActiveControl;
  if (FPane <> nil) and (Active <> nil) and
     ((Active = FPane) or FPane.IsParentOf(Active)) then
  begin
    Canvas.Brush.Color := Palette[tcAccent];
    Canvas.FillRect(0, 0, Width, 3);
  end;
  Canvas.Font.Assign(Font);
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := Palette[tcText];
  Canvas.Brush.Style := bsClear;
  Canvas.TextOut(Scale96ToForm(12), (Height - Canvas.TextHeight('Ag')) div 2, Caption);
  Canvas.Brush.Style := bsSolid;
end;

end.
