unit TabStrip;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, ComCtrls, LCLType, LCLIntf,
  UITheme, UIControls, CloseIconIntf, DrawnCloseIcon;

type
  TTabCloseEvent = procedure(AIndex: Integer) of object;

  { themed tab strip driving a TPageControl whose own tabs are hidden;
    tabs get a close icon when OnCloseTab is assigned }
  TTabStrip = class(TCustomControl)
  private
    FPages: TPageControl;
    FHot: Integer;
    FCloseIcon: ICloseIcon;
    FOnCloseTab: TTabCloseEvent;
    function CloseRect(const ATab: TRect): TRect;
    function ExtraWidth: Integer;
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
    property CloseIcon: ICloseIcon read FCloseIcon write FCloseIcon;
    property OnCloseTab: TTabCloseEvent read FOnCloseTab write FOnCloseTab;
  end;

implementation

{ TTabStrip }

constructor TTabStrip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  TabStop := True;
  DoubleBuffered := True;
  Height := 36;
  FHot := -1;
  FCloseIcon := TDrawnCloseIcon.Create;
end;

function TTabStrip.ExtraWidth: Integer;
begin
  Result := Scale96ToForm(28);
  if Assigned(FOnCloseTab) then
    Inc(Result, Scale96ToForm(20));
end;

function TTabStrip.CloseRect(const ATab: TRect): TRect;
var
  Size, Y: Integer;
begin
  Size := Scale96ToForm(14);
  Y := (ATab.Bottom - ATab.Top - Size) div 2;
  Result := Rect(ATab.Right - Size - Scale96ToForm(8), Y,
    ATab.Right - Scale96ToForm(8), Y + Size);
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
    Inc(Total, Canvas.TextWidth(FPages.Pages[I].Caption) + ExtraWidth);
  Limit := MaxInt;
  if (Total > Width) and (FPages.PageCount > 0) then
    Limit := Width div FPages.PageCount; // share the space when tabs do not fit
  X := 0;
  for I := 0 to AIndex do
  begin
    W := Canvas.TextWidth(FPages.Pages[I].Caption) + ExtraWidth;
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
    if Assigned(FOnCloseTab) then
      TR.Right := CloseRect(R).Left - 2;
    Canvas.TextRect(TR, TR.Left, TR.Top, FPages.Pages[I].Caption, Style);
    if Assigned(FOnCloseTab) and Assigned(FCloseIcon) then
      FCloseIcon.Draw(Canvas, CloseRect(R), Canvas.Font.Color);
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
var
  Index: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Button <> mbLeft then Exit;
  Index := TabAt(X);
  if (Index >= 0) and Assigned(FOnCloseTab) and
     PtInRect(CloseRect(TabRect(Index)), Point(X, Y)) then
  begin
    FHot := -1;
    FOnCloseTab(Index);
    Invalidate;
  end
  else
    Select(Index);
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


end.
