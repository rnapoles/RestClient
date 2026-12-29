unit DiagnosticsController;

{$mode objfpc}{$H+}

interface

uses
  EnvironmentSettings, Classes, SysUtils, Controls, ExtCtrls, SynEdit, HttpFileAST,
  HttpFileAssertions, UITheme,
  DiagnosticsAnalyzer, DiagnosticsMarker, DiagnosticsListView;

type
  { keeps the editor marks and the problem list in step with the editor text and
    with the assertion results of the latest run }
  TDiagnosticsController = class(TComponent)
  private
    FEditor: TSynEdit;
    FAnalyzer: IDiagnosticsAnalyzer;
    FDiagnostics: THttpParseErrorList; // what is shown: analysis and assertions
    FAnalysis: THttpParseErrorList;
    FAssertions: THttpParseErrorList;
    FTextChanged: Boolean; // since the assertion results were last cleared
    FMarker: TDiagnosticsMarker;
    FListView: TDiagnosticsListView;
    FSplitter: TSplitter;
    FDelay: TTimer;
    FBaseDirectory: string;
    FEnvironment: TEnvironmentSettings;
    procedure CreateListView(AContainer: TWinControl);
    procedure CreateDelayTimer;
    procedure DelayElapsed(Sender: TObject);
    procedure ShowList(AVisible: Boolean);
    procedure Present;
    procedure Append(ASource: THttpParseErrorList);
    procedure GoToPosition(ARow, AColumn: Integer);
  public
    { the list is docked at the bottom of AContainer }
    constructor Create(AOwner: TComponent; AEditor: TSynEdit;
      AContainer: TWinControl; const AAnalyzer: IDiagnosticsAnalyzer); reintroduce;
    destructor Destroy; override;
    { analyzes now }
    procedure Refresh;
    { call on every text change: drops the assertion results, whose lines may
      have moved, and analyzes once the typing pauses }
    procedure ScheduleRefresh;
    { call when a run starts }
    procedure ClearAssertions;
    { adds the "# @assert" results of one executed request }
    procedure AddAssertions(const ARequestName: string;
      const AResults: TAssertionResultArray);
    procedure ApplyTheme;
    property BaseDirectory: string read FBaseDirectory write FBaseDirectory;
    property Environment: TEnvironmentSettings read FEnvironment write FEnvironment;
  end;

implementation

const
  RefreshDelayMs = 400;
  ListHeight = 120;

constructor TDiagnosticsController.Create(AOwner: TComponent; AEditor: TSynEdit;
  AContainer: TWinControl; const AAnalyzer: IDiagnosticsAnalyzer);
begin
  inherited Create(AOwner);
  FEditor := AEditor;
  FAnalyzer := AAnalyzer;
  FDiagnostics := THttpParseErrorList.Create;
  FAnalysis := THttpParseErrorList.Create;
  FAssertions := THttpParseErrorList.Create;
  FMarker := TDiagnosticsMarker.Create(Self, AEditor);
  CreateListView(AContainer);
  CreateDelayTimer;
end;

destructor TDiagnosticsController.Destroy;
begin
  FAssertions.Free;
  FAnalysis.Free;
  FDiagnostics.Free;
  inherited Destroy;
end;

procedure TDiagnosticsController.CreateListView(AContainer: TWinControl);
begin
  FListView := TDiagnosticsListView.Create(Self);
  FListView.Parent := AContainer;
  FListView.Align := alBottom;
  FListView.Height := ListHeight;
  FListView.OnDiagnosticSelected := @GoToPosition;

  FSplitter := TSplitter.Create(Self);
  FSplitter.Parent := AContainer;
  FSplitter.Align := alBottom;
  FSplitter.Height := 3;

  ShowList(False);
end;

procedure TDiagnosticsController.CreateDelayTimer;
begin
  FDelay := TTimer.Create(Self);
  FDelay.Enabled := False;
  FDelay.Interval := RefreshDelayMs;
  FDelay.OnTimer := @DelayElapsed;
end;

procedure TDiagnosticsController.Refresh;
begin
  FDelay.Enabled := False;
  try
    FAnalyzer.Analyze(FEditor.Lines.Text, FBaseDirectory, FEnvironment, FAnalysis);
  except
    on E: Exception do
      FAnalysis.Add(hsError, 1, 1, 'Analysis failed: ' + E.Message, '', 'Analyzer');
  end;
  Present;
end;

procedure TDiagnosticsController.ScheduleRefresh;
begin
  FTextChanged := True;
  if FAssertions.Count > 0 then
  begin
    FAssertions.Clear;
    Present;
  end;
  // restart the countdown on every keystroke
  FDelay.Enabled := False;
  FDelay.Enabled := True;
end;

procedure TDiagnosticsController.ClearAssertions;
begin
  FTextChanged := False;
  FAssertions.Clear;
  Present;
end;

procedure TDiagnosticsController.AddAssertions(const ARequestName: string;
  const AResults: TAssertionResultArray);
var
  I, Row, Column: Integer;
  Severity: THttpSeverity;
  Text: string;
begin
  if Length(AResults) = 0 then
    Exit;
  for I := 0 to High(AResults) do
  begin
    if AResults[I].Passed then
    begin
      Severity := hsInfo;
      Text := 'Assertion passed: ' + AResults[I].Expression;
    end
    else
    begin
      Severity := hsError;
      Text := 'Assertion failed: ' + AResults[I].Expression + ' - ' + AResults[I].Message;
    end;
    if ARequestName <> '' then
      Text := '"' + ARequestName + '" ' + Text;
    Row := AResults[I].Row;
    Column := AResults[I].Column;
    if FTextChanged then
    begin
      // edited while the request ran: the line is no longer known
      Row := 0;
      Column := 0;
    end;
    FAssertions.Add(Severity, Row, Column, Text, '', 'Assertion');
  end;
  Present;
end;

procedure TDiagnosticsController.Present;
begin
  FDiagnostics.Clear;
  Append(FAnalysis);
  Append(FAssertions);
  FDiagnostics.SortByPosition;
  FMarker.Mark(FDiagnostics);
  FListView.ShowDiagnostics(FDiagnostics);
  ShowList(FDiagnostics.Count > 0);
end;

procedure TDiagnosticsController.Append(ASource: THttpParseErrorList);
var
  I: Integer;
  Item: THttpParseError;
begin
  for I := 0 to ASource.Count - 1 do
  begin
    Item := ASource[I];
    FDiagnostics.AddRange(Item.Severity, Item.Row, Item.Column, Item.EndRow,
      Item.EndColumn, Item.Message, Item.Token, Item.Rule);
  end;
end;

procedure TDiagnosticsController.ApplyTheme;
begin
  FSplitter.Color := Palette[tcBorder];
  FListView.ApplyTheme;
  FEditor.Invalidate;
end;

procedure TDiagnosticsController.DelayElapsed(Sender: TObject);
begin
  Refresh;
end;

procedure TDiagnosticsController.ShowList(AVisible: Boolean);
begin
  FListView.Visible := AVisible;
  FSplitter.Visible := AVisible;
  if AVisible then
    FSplitter.Top := FListView.Top - FSplitter.Height; // stays above the list
end;

procedure TDiagnosticsController.GoToPosition(ARow, AColumn: Integer);
begin
  if ARow <= 0 then
    Exit;
  FEditor.LogicalCaretXY := Point(AColumn, ARow); // parser columns are byte based
  FEditor.EnsureCursorPosVisible;
  if FEditor.CanSetFocus then
    FEditor.SetFocus;
end;

end.
