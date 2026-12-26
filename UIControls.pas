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
      //Hint := Hint + ' (' + ShortCutToText(TAction(AAction).ShortCut) + ')';
      Hint := Hint + ' (' + IntToStr(AImageIndex) + ')';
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
