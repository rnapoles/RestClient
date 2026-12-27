unit TestResultsView;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ComCtrls, Graphics, LCLType,
  UITheme, TestReport;

type
  TTestLineEvent = procedure(ALine: Integer) of object;

  { shows a TTestReport: a summary line above one row per assertion }
  TTestResultsView = class(TCustomPanel)
  private
    FSummary: TLabel;
    FList: TListView;
    FStatus: TTestStatus;
    FOnLineSelected: TTestLineEvent;
    function StatusColor(AStatus: TTestStatus): TColor;
    procedure AddColumn(const ACaption: string; AWidth: Integer);
    procedure ListCustomDrawItem(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure ListDblClick(Sender: TObject);
    procedure ListKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    constructor Create(AOwner: TComponent); override;
    procedure ShowReport(AReport: TTestReport);
    procedure ApplyTheme;
    property List: TListView read FList;
    { double click or Enter on a row that knows its "# @assert" line }
    property OnLineSelected: TTestLineEvent read FOnLineSelected write FOnLineSelected;
  end;

implementation

const
  StatusNames: array[TTestStatus] of string = ('Passed', 'Failed', 'No assertions', 'Error');

constructor TTestResultsView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;

  FSummary := TLabel.Create(Self);
  FSummary.Parent := Self;
  FSummary.Align := alTop;
  FSummary.BorderSpacing.Around := 8;
  FSummary.Font.Style := [fsBold];

  FList := TListView.Create(Self);
  FList.Parent := Self;
  FList.Align := alClient;
  FList.BorderStyle := bsNone;
  FList.ViewStyle := vsReport;
  FList.ReadOnly := True;
  FList.RowSelect := True;
  FList.ScrollBars := ssAutoBoth;
  AddColumn('Result', 130);
  AddColumn('Request', 280);
  AddColumn('Assertion', 320);
  AddColumn('Details', 500);
  FList.Column[3].AutoSize := True;
  FList.OnCustomDrawItem := @ListCustomDrawItem;
  FList.OnDblClick := @ListDblClick;
  FList.OnKeyDown := @ListKeyDown;
end;

procedure TTestResultsView.AddColumn(const ACaption: string; AWidth: Integer);
var
  Column: TListColumn;
begin
  Column := FList.Columns.Add;
  Column.Caption := ACaption;
  Column.Width := AWidth;
end;

procedure TTestResultsView.ShowReport(AReport: TTestReport);
var
  I: Integer;
  Entry: TTestEntry;
  Item: TListItem;
begin
  FStatus := AReport.Status;
  FSummary.Caption := AReport.Summary;
  FSummary.Font.Color := StatusColor(FStatus);
  FList.Items.BeginUpdate;
  try
    FList.Items.Clear;
    for I := 0 to AReport.Count - 1 do
    begin
      Entry := AReport[I];
      Item := FList.Items.Add;
      Item.Caption := StatusNames[Entry.Status];
      Item.SubItems.Add(Entry.Request);
      Item.SubItems.Add(Entry.Assertion);
      Item.SubItems.Add(Entry.Details);
      // status and line travel with the row
      Item.Data := Pointer(PtrUInt(Entry.Line * 4 + Ord(Entry.Status)));
    end;
  finally
    FList.Items.EndUpdate;
  end;
end;

function TTestResultsView.StatusColor(AStatus: TTestStatus): TColor;
const
  Colors: array[TTestStatus] of TThemeColor = (tcSuccess, tcError, tcMuted, tcError);
begin
  Result := Palette[Colors[AStatus]];
end;

procedure TTestResultsView.ApplyTheme;
begin
  Color := Palette[tcSurface];
  FSummary.Font.Color := StatusColor(FStatus);
  FList.Color := Palette[tcSurface];
  FList.Font.Color := Palette[tcText];
  StyleNativeWindow(FList);
  FList.Invalidate;
end;

procedure TTestResultsView.ListCustomDrawItem(Sender: TCustomListView;
  Item: TListItem; State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  Sender.Canvas.Font.Color := StatusColor(TTestStatus(PtrUInt(Item.Data) mod 4));
  DefaultDraw := True;
end;

procedure TTestResultsView.ListDblClick(Sender: TObject);
var
  Line: Integer;
begin
  if FList.Selected = nil then
    Exit;
  Line := PtrUInt(FList.Selected.Data) div 4;
  if (Line > 0) and Assigned(FOnLineSelected) then
    FOnLineSelected(Line);
end;

procedure TTestResultsView.ListKeyDown(Sender: TObject; var Key: Word;
  Shift: TShiftState);
begin
  if (Key <> VK_RETURN) or (Shift <> []) then
    Exit;
  ListDblClick(Sender);
  Key := 0;
end;

end.
