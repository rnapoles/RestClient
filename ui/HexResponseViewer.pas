unit HexResponseViewer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, Grids, StdCtrls,
  UITheme, ResponseContent, ResponseViewerIntf, ContentClassifier;

type
  { offset / hex / ASCII view; only the visible rows are formatted }
  THexResponseViewer = class(TComponent, IResponseViewer)
  private
    FGrid: TDrawGrid;
    FData: RawByteString;
    procedure DrawCell(Sender: TObject; ACol, ARow: Integer; ARect: TRect;
      AState: TGridDrawState);
    function CellText(ACol, ARow: Integer): string;
    procedure FitColumns;
  public
    constructor CreateIn(AOwner: TComponent; AParent: TWinControl);
    function TryShow(const AContent: TResponseContent): Boolean;
    procedure Clear;
    procedure ApplyTheme;
    procedure SetActive(AActive: Boolean);
  end;

implementation

const
  BytesPerRow = 16;

constructor THexResponseViewer.CreateIn(AOwner: TComponent; AParent: TWinControl);
begin
  inherited Create(AOwner);
  FGrid := TDrawGrid.Create(Self);
  FGrid.Parent := AParent;
  FGrid.Align := alClient;
  FGrid.BorderStyle := bsNone;
  FGrid.ColCount := 3;
  FGrid.FixedCols := 0;
  FGrid.FixedRows := 0;
  FGrid.RowCount := 0;
  FGrid.Options := [goRowSelect];
  FGrid.DefaultDrawing := False;
  FGrid.ScrollBars := ssAutoBoth;
  FGrid.Font.Name := MonoFont;
  FGrid.Font.Size := 10;
  FGrid.Visible := False;
  FGrid.OnDrawCell := @DrawCell;
end;

function THexResponseViewer.TryShow(const AContent: TResponseContent): Boolean;
begin
  Result := TContentClassifier.IsBinary(AContent.Body);
  if not Result then Exit;
  FData := AContent.Body;
  FGrid.RowCount := (Length(FData) + BytesPerRow - 1) div BytesPerRow;
  FGrid.Row := 0;
  FitColumns;
  FGrid.Invalidate;
end;

procedure THexResponseViewer.FitColumns;
var
  CharWidth: Integer;
begin
  FGrid.Canvas.Font.Assign(FGrid.Font);
  CharWidth := FGrid.Canvas.TextWidth('0');
  FGrid.ColWidths[0] := CharWidth * 10;
  FGrid.ColWidths[1] := CharWidth * (BytesPerRow * 3 + 2);
  FGrid.ColWidths[2] := CharWidth * (BytesPerRow + 2);
  FGrid.DefaultRowHeight := FGrid.Canvas.TextHeight('0') + 4;
end;

function THexResponseViewer.CellText(ACol, ARow: Integer): string;
var
  I, First: Integer;
begin
  First := ARow * BytesPerRow + 1;
  if ACol = 0 then Exit(IntToHex(First - 1, 8));
  Result := '';
  for I := First to First + BytesPerRow - 1 do
  begin
    if I > Length(FData) then Break;
    if ACol = 1 then
      Result := Result + IntToHex(Ord(FData[I]), 2) + ' '
    else if FData[I] in [#32..#126] then
      Result := Result + FData[I]
    else
      Result := Result + '.';
  end;
end;

procedure THexResponseViewer.DrawCell(Sender: TObject; ACol, ARow: Integer;
  ARect: TRect; AState: TGridDrawState);
begin
  if gdSelected in AState then
    FGrid.Canvas.Brush.Color := Palette[tcSelected]
  else
    FGrid.Canvas.Brush.Color := Palette[tcSurface];
  FGrid.Canvas.FillRect(ARect);
  if ACol = 0 then
    FGrid.Canvas.Font.Color := Palette[tcMuted]
  else
    FGrid.Canvas.Font.Color := Palette[tcText];
  FGrid.Canvas.TextRect(ARect, ARect.Left + 4, ARect.Top + 2, CellText(ACol, ARow));
end;

procedure THexResponseViewer.Clear;
begin
  FData := '';
  FGrid.RowCount := 0;
end;

procedure THexResponseViewer.ApplyTheme;
begin
  FGrid.Color := Palette[tcSurface];
  StyleNativeWindow(FGrid);
  FGrid.Invalidate;
end;

procedure THexResponseViewer.SetActive(AActive: Boolean);
begin
  FGrid.Visible := AActive;
end;

end.
