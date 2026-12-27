unit DiagnosticsListView;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Controls, Graphics, StdCtrls, LCLType, HttpFileAST,
  UITheme, DiagnosticsColors;

type
  TDiagnosticSelectedEvent = procedure(ARow, AColumn: Integer) of object;

  { clickable list of diagnostics }
  TDiagnosticsListView = class(TCustomListBox)
  private
    FPositions: array of TPoint; // x = column, y = row
    FSeverities: array of THttpSeverity;
    FOnDiagnosticSelected: TDiagnosticSelectedEvent;
    procedure SelectCurrent;
  protected
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;
    procedure DrawItem(AIndex: Integer; ARect: TRect; AState: TOwnerDrawState); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure ShowDiagnostics(ADiagnostics: THttpParseErrorList);
    procedure ApplyTheme;
    property OnDiagnosticSelected: TDiagnosticSelectedEvent
      read FOnDiagnosticSelected write FOnDiagnosticSelected;
  end;

implementation

constructor TDiagnosticsListView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Style := lbOwnerDrawFixed;
  ItemHeight := 22;
  BorderStyle := bsNone;
end;

procedure TDiagnosticsListView.ShowDiagnostics(ADiagnostics: THttpParseErrorList);
var
  I: Integer;
  Item: THttpParseError;
begin
  SetLength(FPositions, ADiagnostics.Count);
  SetLength(FSeverities, ADiagnostics.Count);
  Items.BeginUpdate;
  try
    Items.Clear;
    for I := 0 to ADiagnostics.Count - 1 do
    begin
      Item := ADiagnostics[I];
      FPositions[I] := Point(Item.Column, Item.Row);
      FSeverities[I] := Item.Severity;
      if Item.Row > 0 then
        Items.Add(Format('[%d:%d] %s: %s',
          [Item.Row, Item.Column, SeverityName(Item.Severity), Item.Message]))
      else // no position, see TDiagnosticsController.AddAssertions
        Items.Add(Format('%s: %s', [SeverityName(Item.Severity), Item.Message]));
    end;
  finally
    Items.EndUpdate;
  end;
end;

procedure TDiagnosticsListView.ApplyTheme;
begin
  Color := Palette[tcSurface];
  StyleNativeWindow(Self);
  Invalidate;
end;

procedure TDiagnosticsListView.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if (Button = mbLeft) and (ItemAtPos(Point(X, Y), True) >= 0) then
  begin
    ItemIndex := ItemAtPos(Point(X, Y), True);
    SelectCurrent;
  end;
end;

procedure TDiagnosticsListView.KeyUp(var Key: Word; Shift: TShiftState);
begin
  inherited KeyUp(Key, Shift);
  if Key = VK_RETURN then
    SelectCurrent;
end;

procedure TDiagnosticsListView.SelectCurrent;
begin
  if (ItemIndex >= 0) and (ItemIndex <= High(FPositions)) and
     Assigned(FOnDiagnosticSelected) then
    FOnDiagnosticSelected(FPositions[ItemIndex].Y, FPositions[ItemIndex].X);
end;

procedure TDiagnosticsListView.DrawItem(AIndex: Integer; ARect: TRect;
  AState: TOwnerDrawState);
begin
  if odSelected in AState then
    Canvas.Brush.Color := Palette[tcSelected]
  else
    Canvas.Brush.Color := Palette[tcSurface];
  Canvas.FillRect(ARect);
  if (AIndex < 0) or (AIndex > High(FSeverities)) then
    Exit;
  Canvas.Font.Color := SeverityColor(FSeverities[AIndex]);
  Canvas.TextOut(ARect.Left + 8, ARect.Top + 2, Items[AIndex]);
end;

end.
