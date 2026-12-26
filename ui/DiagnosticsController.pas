unit DiagnosticsController;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, SynEdit, HttpFileAST, UITheme,
  DiagnosticsAnalyzer, DiagnosticsMarker, DiagnosticsListView;

type
  { keeps the editor marks and the problem list in step with the editor text }
  TDiagnosticsController = class(TComponent)
  private
    FEditor: TSynEdit;
    FAnalyzer: IDiagnosticsAnalyzer;
    FDiagnostics: THttpParseErrorList;
    FMarker: TDiagnosticsMarker;
    FListView: TDiagnosticsListView;
    FSplitter: TSplitter;
    FDelay: TTimer;
    FBaseDirectory: string;
    procedure CreateListView(AContainer: TWinControl);
    procedure CreateDelayTimer;
    procedure DelayElapsed(Sender: TObject);
    procedure ShowList(AVisible: Boolean);
    procedure GoToPosition(ARow, AColumn: Integer);
  public
    { the list is docked at the bottom of AContainer }
    constructor Create(AOwner: TComponent; AEditor: TSynEdit;
      AContainer: TWinControl; const AAnalyzer: IDiagnosticsAnalyzer); reintroduce;
    destructor Destroy; override;
    { analyzes now }
    procedure Refresh;
    { analyzes once the typing pauses }
    procedure ScheduleRefresh;
    procedure ApplyTheme;
    property BaseDirectory: string read FBaseDirectory write FBaseDirectory;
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
  FMarker := TDiagnosticsMarker.Create(Self, AEditor);
  CreateListView(AContainer);
  CreateDelayTimer;
end;

destructor TDiagnosticsController.Destroy;
begin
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
    FAnalyzer.Analyze(FEditor.Lines.Text, FBaseDirectory, FDiagnostics);
  except
    on E: Exception do
      FDiagnostics.Add(hsError, 1, 1, 'Analysis failed: ' + E.Message, '', 'Analyzer');
  end;
  FMarker.Mark(FDiagnostics);
  FListView.ShowDiagnostics(FDiagnostics);
  ShowList(FDiagnostics.Count > 0);
end;

procedure TDiagnosticsController.ScheduleRefresh;
begin
  // restart the countdown on every keystroke
  FDelay.Enabled := False;
  FDelay.Enabled := True;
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
  FEditor.LogicalCaretXY := Point(AColumn, ARow); // parser columns are byte based
  FEditor.EnsureCursorPosVisible;
  if FEditor.CanSetFocus then
    FEditor.SetFocus;
end;

end.
