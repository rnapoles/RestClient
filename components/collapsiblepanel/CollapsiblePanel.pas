(* CollapsiblePanel - a panel with a header that minimizes to it and restores.

     Panel := TCollapsiblePanel.Create(Self);
     Panel.Parent := Form;
     Panel.Align := alBottom;
     Panel.Caption := 'Output';
     Panel.Splitter := BottomSplitter;   // optional
     View.Parent := Panel;               // any control, typically alClient *)
unit CollapsiblePanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, Controls, ExtCtrls, Graphics, Forms,
  LCLType, LCLIntf, LCLProc, LMessages,
  CollapseIcons, CollapseIconContext, CollapseIconPainter, CollapseIconProviderIntf;

const
  DefaultHeaderHeight = 28;

type
  TCollapseStateChangingEvent = procedure(Sender: TObject; AMinimizing: Boolean;
    var AAllow: Boolean) of object;
  TCollapseDrawIconEvent = procedure(Sender: TObject; ACanvas: TCanvas;
    const ARect: TRect; const AContext: TCollapseIconContext;
    var AHandled: Boolean) of object;

  TCollapsiblePanel = class(TCustomPanel)
  private
    FMinimized: Boolean;
    FExpandedHeight: Integer;
    FHeaderHeight: Integer;
    FHeaderColor: TColor;
    FHoverColor: TColor;
    FIcons: TCollapseIcons;
    FIconProvider: ICollapseIconProvider;
    FSplitter: TCustomSplitter;
    FHiddenContent: TFPList;
    FHot: Boolean;
    FPressed: Boolean;
    FOnStateChanging: TCollapseStateChangingEvent;
    FOnStateChanged: TNotifyEvent;
    FOnDrawIcon: TCollapseDrawIconEvent;
    function CanCollapse: Boolean;
    function CollapsedHeight: Integer;
    function HeaderRect: TRect;
    function ButtonRect: TRect;
    function GetExpandedHeight: Integer;
    function IsExpandedHeightStored: Boolean;
    procedure SetExpandedHeight(AValue: Integer);
    procedure SetMinimized(AValue: Boolean);
    procedure SetHeaderHeight(AValue: Integer);
    procedure SetHeaderColor(AValue: TColor);
    procedure SetHoverColor(AValue: TColor);
    procedure SetIcons(AValue: TCollapseIcons);
    procedure SetIconProvider(const AValue: ICollapseIconProvider);
    procedure SetSplitter(AValue: TCustomSplitter);
    procedure SetHot(AValue: Boolean);
    procedure Collapse;
    procedure Expand;
    procedure ResizeHeight(AHeight: Integer);
    procedure HideContent;
    procedure ShowContent;
    procedure SyncSplitter;
    procedure IconsChanged(Sender: TObject);
    procedure DrawButton;
    procedure CMVisibleChanged(var Message: TLMessage); message CM_VISIBLECHANGED;
    procedure CMEnabledChanged(var Message: TLMessage); message CM_ENABLEDCHANGED;
    procedure CMDesignHitTest(var Message: TLMMouse); message CM_DESIGNHITTEST;
  protected
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure AdjustClientRect(var ARect: TRect); override;
    procedure ChangeBounds(ALeft, ATop, AWidth, AHeight: Integer; KeepBase: Boolean); override;
    procedure SetAlign(Value: TAlign); override;
    procedure DoAutoAdjustLayout(const AMode: TLayoutAdjustmentPolicy;
      const AXProportion, AYProportion: Double); override;
    procedure Paint; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Minimize;
    procedure Restore;
    procedure Toggle;
    { consulted after OnDrawIcon and before the images }
    property IconProvider: ICollapseIconProvider read FIconProvider write SetIconProvider;
  published
    property Minimized: Boolean read FMinimized write SetMinimized default False;
    { the height Restore returns to }
    property ExpandedHeight: Integer read GetExpandedHeight write SetExpandedHeight
      stored IsExpandedHeightStored;
    property HeaderHeight: Integer read FHeaderHeight write SetHeaderHeight
      default DefaultHeaderHeight;
    property HeaderColor: TColor read FHeaderColor write SetHeaderColor default clBtnFace;
    property HoverColor: TColor read FHoverColor write SetHoverColor default clBtnHighlight;
    property Icons: TCollapseIcons read FIcons write SetIcons;
    { optional sibling splitter: disabled while minimized, follows Visible }
    property Splitter: TCustomSplitter read FSplitter write SetSplitter;
    property OnStateChanging: TCollapseStateChangingEvent read FOnStateChanging
      write FOnStateChanging;
    property OnStateChanged: TNotifyEvent read FOnStateChanged write FOnStateChanged;
    property OnDrawIcon: TCollapseDrawIconEvent read FOnDrawIcon write FOnDrawIcon;

    property Align;
    property Anchors;
    property BorderSpacing;
    property BorderWidth;
    property Caption;
    property Color;
    property Constraints;
    property Enabled;
    property Font;
    property ParentColor;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property OnClick;
    property OnDblClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnResize;
  end;

implementation

constructor TCollapsiblePanel.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHiddenContent := TFPList.Create;
  FHeaderHeight := DefaultHeaderHeight;
  FHeaderColor := clBtnFace;
  FHoverColor := clBtnHighlight;
  FIcons := TCollapseIcons.Create(Self, @IconsChanged);
  ControlStyle := ControlStyle + [csAcceptsControls];
  BevelOuter := bvNone;
  DoubleBuffered := True;
  TabStop := True;
  Width := 300;
  Height := 200;
  FExpandedHeight := Height;
end;

destructor TCollapsiblePanel.Destroy;
begin
  Splitter := nil;
  FreeAndNil(FIcons);
  FreeAndNil(FHiddenContent);
  inherited Destroy;
end;

procedure TCollapsiblePanel.Loaded;
begin
  inherited Loaded;
  if FMinimized then
  begin
    HideContent;
    ResizeHeight(CollapsedHeight);
  end;
  SyncSplitter;
end;

procedure TCollapsiblePanel.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation <> opRemove then
    Exit;
  if AComponent = FSplitter then
    FSplitter := nil;
  if (FIcons <> nil) and (AComponent = FIcons.Images) then
    FIcons.Images := nil;
end;

{ ---- state ---- }

function TCollapsiblePanel.CanCollapse: Boolean;
begin
  // with other alignments the parent dictates the height
  Result := Align in [alNone, alTop, alBottom, alCustom];
end;

function TCollapsiblePanel.CollapsedHeight: Integer;
begin
  Result := FHeaderHeight + 2 * BorderWidth;
end;

procedure TCollapsiblePanel.Minimize;
begin
  Minimized := True;
end;

procedure TCollapsiblePanel.Restore;
begin
  Minimized := False;
end;

procedure TCollapsiblePanel.Toggle;
begin
  Minimized := not Minimized;
end;

procedure TCollapsiblePanel.SetMinimized(AValue: Boolean);
var
  Allow: Boolean;
begin
  if FMinimized = AValue then
    Exit;
  if csLoading in ComponentState then
  begin
    FMinimized := AValue; // applied in Loaded
    Exit;
  end;
  if AValue and not CanCollapse then
    Exit;
  Allow := True;
  if Assigned(FOnStateChanging) then
    FOnStateChanging(Self, AValue, Allow);
  if not Allow then
    Exit;
  if AValue then
    Collapse
  else
    Expand;
  SyncSplitter;
  Invalidate;
  if Assigned(FOnStateChanged) then
    FOnStateChanged(Self);
end;

procedure TCollapsiblePanel.Collapse;
begin
  FExpandedHeight := Height;
  FMinimized := True;
  HideContent;
  ResizeHeight(CollapsedHeight);
end;

procedure TCollapsiblePanel.Expand;
var
  Target: Integer;
begin
  FMinimized := False;
  Target := Max(FExpandedHeight, CollapsedHeight);
  // the form may have shrunk meanwhile
  if (Parent <> nil) and Parent.HandleAllocated and (Parent.ClientHeight > CollapsedHeight) then
    Target := Min(Target, Parent.ClientHeight);
  ResizeHeight(Target);
  ShowContent;
end;

{ a bottom docked panel keeps its bottom edge, so it never swaps places with siblings }
procedure TCollapsiblePanel.ResizeHeight(AHeight: Integer);
var
  Container: TWinControl;
  NewTop: Integer;
begin
  Container := Parent;
  NewTop := Top;
  if (Align = alBottom) or ((Align = alNone) and (akBottom in Anchors) and
     not (akTop in Anchors)) then
    NewTop := Top + Height - AHeight;
  if Container <> nil then
    Container.DisableAlign;
  try
    SetBounds(Left, NewTop, Width, AHeight);
  finally
    if Container <> nil then
      Container.EnableAlign;
  end;
  ReAlign;
end;

procedure TCollapsiblePanel.ChangeBounds(ALeft, ATop, AWidth, AHeight: Integer;
  KeepBase: Boolean);
begin
  if FMinimized and CanCollapse and not (csLoading in ComponentState) then
    AHeight := CollapsedHeight;
  inherited ChangeBounds(ALeft, ATop, AWidth, AHeight, KeepBase);
end;

procedure TCollapsiblePanel.SetAlign(Value: TAlign);
begin
  if not (csLoading in ComponentState) and not (Value in [alNone, alTop, alBottom, alCustom]) then
    Restore;
  inherited SetAlign(Value);
end;

{ Hidden at run time only, so the content cannot take the focus. At design time
  Visible is streamed and must not be touched. }
procedure TCollapsiblePanel.HideContent;
var
  I: Integer;
  Form: TCustomForm;
begin
  if csDesigning in ComponentState then
    Exit;
  Form := GetParentForm(Self);
  if (Form <> nil) and (Form.ActiveControl <> nil) and
     (Form.ActiveControl <> Self) and IsParentOf(Form.ActiveControl) then
  begin
    if CanFocus then
      SetFocus
    else
      Form.ActiveControl := nil;
  end;
  FHiddenContent.Clear;
  for I := 0 to ControlCount - 1 do
    if Controls[I].Visible then
    begin
      FHiddenContent.Add(Controls[I]);
      Controls[I].Visible := False;
    end;
end;

procedure TCollapsiblePanel.ShowContent;
var
  I: Integer;
begin
  // walking Controls skips anything freed while minimized
  for I := 0 to ControlCount - 1 do
    if FHiddenContent.IndexOf(Controls[I]) >= 0 then
      Controls[I].Visible := True;
  FHiddenContent.Clear;
end;

{ ---- properties ---- }

function TCollapsiblePanel.GetExpandedHeight: Integer;
begin
  if FMinimized then
    Result := FExpandedHeight
  else
    Result := Height;
end;

function TCollapsiblePanel.IsExpandedHeightStored: Boolean;
begin
  Result := FMinimized;
end;

procedure TCollapsiblePanel.SetExpandedHeight(AValue: Integer);
begin
  FExpandedHeight := Max(0, AValue);
  if not FMinimized and not (csLoading in ComponentState) then
    Height := FExpandedHeight;
end;

procedure TCollapsiblePanel.SetHeaderHeight(AValue: Integer);
begin
  AValue := Max(12, AValue);
  if FHeaderHeight = AValue then
    Exit;
  FHeaderHeight := AValue;
  if FMinimized and not (csLoading in ComponentState) then
    ResizeHeight(CollapsedHeight)
  else
    ReAlign;
  Invalidate;
end;

procedure TCollapsiblePanel.SetHeaderColor(AValue: TColor);
begin
  if FHeaderColor = AValue then
    Exit;
  FHeaderColor := AValue;
  Invalidate;
end;

procedure TCollapsiblePanel.SetHoverColor(AValue: TColor);
begin
  if FHoverColor = AValue then
    Exit;
  FHoverColor := AValue;
  Invalidate;
end;

procedure TCollapsiblePanel.SetIcons(AValue: TCollapseIcons);
begin
  FIcons.Assign(AValue);
end;

procedure TCollapsiblePanel.SetIconProvider(const AValue: ICollapseIconProvider);
begin
  FIconProvider := AValue;
  Invalidate;
end;

procedure TCollapsiblePanel.IconsChanged(Sender: TObject);
begin
  Invalidate;
end;

procedure TCollapsiblePanel.SetSplitter(AValue: TCustomSplitter);
begin
  if FSplitter = AValue then
    Exit;
  if FSplitter <> nil then
  begin
    FSplitter.RemoveFreeNotification(Self);
    if not (csDestroying in FSplitter.ComponentState) then
      FSplitter.Enabled := True;
  end;
  FSplitter := AValue;
  if FSplitter <> nil then
    FSplitter.FreeNotification(Self);
  SyncSplitter;
end;

procedure TCollapsiblePanel.SyncSplitter;
begin
  if (FSplitter = nil) or
     (ComponentState * [csDesigning, csLoading, csDestroying] <> []) then
    Exit;
  FSplitter.Enabled := not FMinimized;
  FSplitter.Visible := Visible;
  if Visible and (Align = alBottom) then
    FSplitter.Top := Top - FSplitter.Height;
end;

procedure TCollapsiblePanel.CMVisibleChanged(var Message: TLMessage);
begin
  inherited;
  SyncSplitter;
end;

procedure TCollapsiblePanel.CMEnabledChanged(var Message: TLMessage);
begin
  inherited;
  Invalidate;
end;

{ ---- layout and painting ---- }

function TCollapsiblePanel.HeaderRect: TRect;
begin
  Result := Rect(BorderWidth, BorderWidth, ClientWidth - BorderWidth,
    BorderWidth + FHeaderHeight);
end;

function TCollapsiblePanel.ButtonRect: TRect;
var
  Header: TRect;
  Margin, Size: Integer;
begin
  Header := HeaderRect;
  Margin := Max(2, FHeaderHeight div 10);
  Size := FHeaderHeight - 2 * Margin;
  Result := Bounds(Header.Right - Size - Margin, Header.Top + Margin, Size, Size);
end;

procedure TCollapsiblePanel.AdjustClientRect(var ARect: TRect);
begin
  inherited AdjustClientRect(ARect);
  ARect.Top := Min(ARect.Top + FHeaderHeight, ARect.Bottom);
end;

procedure TCollapsiblePanel.DoAutoAdjustLayout(const AMode: TLayoutAdjustmentPolicy;
  const AXProportion, AYProportion: Double);
begin
  if AMode in [lapAutoAdjustWithoutHorizontalScrolling, lapAutoAdjustForDPI] then
  begin
    FHeaderHeight := Round(FHeaderHeight * AYProportion);
    FExpandedHeight := Round(FExpandedHeight * AYProportion);
  end;
  inherited DoAutoAdjustLayout(AMode, AXProportion, AYProportion);
end;

procedure TCollapsiblePanel.Paint;
var
  Header: TRect;
  TextArea: TRect;
  Style: TTextStyle;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  Canvas.FillRect(ClientRect);
  Header := HeaderRect;
  Canvas.Brush.Color := FHeaderColor;
  Canvas.FillRect(Header);

  TextArea := Header;
  Inc(TextArea.Left, Scale96ToForm(10));
  TextArea.Right := ButtonRect.Left - Scale96ToForm(4);
  Style := Default(TTextStyle);
  Style.Layout := tlCenter;
  Style.SingleLine := True;
  Style.Clipping := True;
  Style.EndEllipsis := True;
  Canvas.Font.Assign(Font);
  if not Enabled then
    Canvas.Font.Color := clGrayText;
  Canvas.Brush.Style := bsClear;
  Canvas.TextRect(TextArea, TextArea.Left, TextArea.Top, Caption, Style);
  Canvas.Brush.Style := bsSolid;
  DrawButton;
end;

procedure TCollapsiblePanel.DrawButton;
var
  Area: TRect;
  Context: TCollapseIconContext;
  Handled: Boolean;
begin
  Area := ButtonRect;
  Context.Minimized := FMinimized;
  Context.Hot := FHot;
  Context.Pressed := FPressed;
  Context.Enabled := Enabled and CanCollapse;
  Context.PPI := Font.PixelsPerInch;
  if not Context.Enabled then
    Context.Color := clGrayText
  else if Font.Color = clDefault then
    Context.Color := clBtnText
  else
    Context.Color := Font.Color;

  if Context.Enabled and (FHot or FPressed) then
  begin
    Canvas.Brush.Color := FHoverColor;
    Canvas.FillRect(Area);
  end;

  Handled := False;
  if Assigned(FOnDrawIcon) then
    FOnDrawIcon(Self, Canvas, Area, Context, Handled);
  if not Handled and (FIconProvider <> nil) then
    Handled := FIconProvider.DrawIcon(Canvas, Area, Context);
  if not Handled then
    TCollapseIconPainter.Draw(Canvas, Area, FIcons, Context, GetCanvasScaleFactor);

  if Focused then
  begin
    Canvas.Brush.Style := bsSolid;
    LCLIntf.SetBkColor(Canvas.Handle, ColorToRGB(FHeaderColor));
    LCLIntf.DrawFocusRect(Canvas.Handle, Area);
  end;
end;

{ ---- input ---- }

procedure TCollapsiblePanel.SetHot(AValue: Boolean);
begin
  if FHot = AValue then
    Exit;
  FHot := AValue;
  Invalidate;
end;

procedure TCollapsiblePanel.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  SetHot(PtInRect(ButtonRect, Point(X, Y)));
end;

procedure TCollapsiblePanel.MouseLeave;
begin
  inherited MouseLeave;
  SetHot(False);
end;

procedure TCollapsiblePanel.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button = mbLeft) and Enabled and PtInRect(ButtonRect, Point(X, Y)) then
  begin
    FPressed := True;
    Invalidate;
  end;
end;

procedure TCollapsiblePanel.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Clicked: Boolean;
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (Button <> mbLeft) or not FPressed then
    Exit;
  Clicked := PtInRect(ButtonRect, Point(X, Y));
  FPressed := False;
  FHot := False; // the button moves away from the pointer
  Invalidate;
  if Clicked then
  begin
    Toggle;
    if csDesigning in ComponentState then
      OwnerFormDesignerModified(Self);
  end;
end;

procedure TCollapsiblePanel.DblClick;
var
  P: TPoint;
begin
  inherited DblClick;
  P := ScreenToClient(Mouse.CursorPos);
  // the button already reacts to each of the two clicks
  if Enabled and PtInRect(HeaderRect, P) and not PtInRect(ButtonRect, P) then
    Toggle;
end;

procedure TCollapsiblePanel.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  if not Focused then
    Exit;
  if (Shift = []) and ((Key = VK_SPACE) or (Key = VK_RETURN)) then
    Toggle
  else if (Shift = [ssCtrl]) and (Key = VK_DOWN) then
    Minimize
  else if (Shift = [ssCtrl]) and (Key = VK_UP) then
    Restore
  else
    Exit;
  Key := 0;
end;

procedure TCollapsiblePanel.DoEnter;
begin
  inherited DoEnter;
  Invalidate;
end;

procedure TCollapsiblePanel.DoExit;
begin
  inherited DoExit;
  Invalidate;
end;

procedure TCollapsiblePanel.CMDesignHitTest(var Message: TLMMouse);
begin
  // lets the button be clicked inside the form designer
  if FPressed or PtInRect(ButtonRect, Point(Message.XPos, Message.YPos)) then
    Message.Result := 1
  else
    Message.Result := 0;
end;

end.
