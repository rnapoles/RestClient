unit HttpWorkspace;

{$mode objfpc}{$H+}

interface

uses
  CollapsiblePanel,
  Classes, SysUtils, Controls, ExtCtrls, ComCtrls, laz.VirtualTrees, SynEdit,
  SynEditHighlighter, SynHighlighterHttp, SynHighlighterJSON, SynHighlighterXML, SynHighlighterHTML, Graphics, Forms, StdCtrls, Buttons,
  Menus, Dialogs, HttpFileParser, HttpFileAST,
  HttpFileResponses, HttpParserWrapper, StrUtils, Clipbrd,
  EnvironmentSettings, EnvironmentDirectoryLocator, WorkingDirectoryStore,
  UITheme, UIControls, TabStrip, SearchBar, TextSearchIntf,
  EditorSearch, SearchReplacePanel, RequestFilter, RequestNavigator,
  ResponseViewerHost, TextResponseViewer, ImageResponseViewer, HexResponseViewer,
  DiagnosticsController, HttpDiagnosticsAnalyzer, ResponseSnapshot,
  ExecutionListenerIntf, RequestResult, RequestRunThread, RunProgress,
  TestReport, TestResultsView,
  CompletionPopup, HttpVocabularySource, DocumentSymbolSource, TemplateExpander;

type
  TWorkspaceEvent = procedure(ASender: TObject) of object;
  TWorkspaceErrorEvent = procedure(ASender: TObject; const AMessage: string) of object;

  { THttpWorkspace - encapsulates one .http file with its editor, parser, executor, and UI }
  THttpWorkspace = class(TComponent, IExecutionListener)
  private
    FFilePath: string;
    FModified: Boolean;
    FParserWrapper: THttpParserWrapper;
    FLocator: TEnvironmentDirectoryLocator;
    FWorkingDirectories: TWorkingDirectoryStore; // not owned
    FEnvironment: TEnvironmentSettings;
    FEnvironmentDirectory: string; // cached search result
    FCurrentEndpointIndex: Integer;
    FIsExecuting: Boolean;
    FRun: TRequestRunThread;
    FProgress: TRunProgress;
    FProgressTimer: TTimer;
    FCompletedInRun: Integer;
    FAdvanceFrom: Integer;        // request to move on from after the run, or -1
    FLastRequestSucceeded: Boolean;
    
    // UI components
    FMainPanel: TPanel;
    FLeftPanel: TPanel;
    FRightPanel: TPanel;
    FHorizontalSplitter: TSplitter;
    FVerticalSplitter: TSplitter;
    
    // Left: Request Explorer
    FExplorerPanel: TPanel;
    FExplorerHeader: TPaneHeader;
    FTreeView: TLazVirtualStringTree;
    
    // Center: Source Editor
    FEditorPanel: TPanel;
    FEditorHeader: TPaneHeader;
    FEditor: TSynEdit;
    FHighlighter: TSynHttpSyn;
    FDiagnostics: TDiagnosticsController;

    // Right: Inspector
    FInspectorPanel: TPanel;
    FInspectorHeader: TPaneHeader;
    FInspectorTabs: TPageControl;
    FTabResponse: TTabSheet;
    FTabHeaders: TTabSheet;
    FTabRequest: TTabSheet;
    
    FResponseViewer: TResponseViewerHost;
    FFilterBar: TSearchBar;
    FSearchPanel: TSearchReplacePanel;
    FSearch: ITextSearch;
    FHeadersEditor: TSynEdit;
    FRequestEditor: TSynEdit;
    FDebugEditor: TListView;

    // Bottom: debug log and test results
    FBottomPanel: TCollapsiblePanel;
    FBottomStrip: TTabStrip;
    FTabTests: TTabSheet;
    FTestResults: TTestResultsView;
    FTestReport: TTestReport;
    FBottomView: TPageControl;
    FBottomSplitter: TSplitter;
    FTabLog: TTabSheet;
    FInspectorStrip: TTabStrip;
    FStatusCode: Integer;
    FShownResponse: TResponseSnapshot;


    FResponseStatus: TPanel;
    FStatusLabel: TLabel;
    
    // Events
    FOnModifiedChanged: TWorkspaceEvent;
    FOnStatusChanged: TWorkspaceEvent;
    FOnError: TWorkspaceErrorEvent;
    
    procedure InitializeUI;
    procedure ApplyRequestFilter(const AQuery: string);
    procedure SelectFirstMatch(const AQuery: string; ABackwards: Boolean);
    function AdjacentRequestIndex(ADirection: TNavigationDirection): Integer;
    function FindRequestNode(AIndex: Integer): PVirtualNode;
    procedure SelectRequestNode(ANode: PVirtualNode);
    procedure SetupColors;
    procedure SetupTreeView;
    procedure SetupEditor;
    procedure SetupInspector;
    procedure SetupBottomView;
    procedure SetEditorTitle(const ATitle: string);
    procedure ShowStatus(ACode: Integer; const AText: string);
    function StatusColor(ACode: Integer): TColor;
    procedure LogCustomDrawItem(Sender: TCustomListView; Item: TListItem;
      State: TCustomDrawState; var DefaultDraw: Boolean);
    procedure LogKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TreeViewDrawText(Sender: TBaseVirtualTree; TargetCanvas: TCanvas;
      Node: PVirtualNode; Column: TColumnIndex; const CellText: String;
      const CellRect: TRect; var DefaultDraw: Boolean);
    procedure TreeViewKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    
    procedure TreeViewGetText(Sender: TBaseVirtualTree; Node: PVirtualNode;
      Column: TColumnIndex; TextType: TVSTTextType; var CellText: String);
    procedure TreeViewChange(Sender: TBaseVirtualTree; Node: PVirtualNode);
    procedure TreeViewDblClick(Sender: TObject);
    procedure TreeViewInitNode(Sender: TBaseVirtualTree; ParentNode, Node: PVirtualNode;
      var InitialStates: TVirtualNodeInitStates);
    procedure TreeViewInitChildren(Sender: TBaseVirtualTree; Node: PVirtualNode;
      var ChildCount: Cardinal);
      
    procedure EditorChange(Sender: TObject);
    procedure EditorStatusChange(Sender: TObject; Changes: TSynStatusChanges);
    procedure StartRun(const AIndexes: array of Integer; AIsRunAll: Boolean);
    procedure RefreshTestResults;
    procedure AdvanceFrom(AIndex: Integer);
    procedure ProgressTick(Sender: TObject);
    procedure ShowRunWithoutResponse(const AReason: string);
    // IExecutionListener
    procedure RequestStarted(APosition, ATotal: Integer; const ATitle: string);
    procedure RequestCompleted(AResult: TRequestResult);
    procedure RunFinished(AOutcome: TRunOutcome; const AMessage: string);
    
    procedure SetFilePath(const AValue: string);
    procedure ApplyEnvironment;
    procedure RefreshEnvironmentDirectory;
    procedure SetModified(AValue: Boolean);
    
    procedure RebuildTree;
    procedure NavigateToLine(ALine: Integer);
    procedure ShowResponse(const AResponse: TResponseSnapshot);
    procedure ClearResponse;
    procedure NotifyStatusChanged;
    function StoredResponse(AEndpoint: TEndpoint): TResponseSnapshot;
    function ReceivedResponse(AResponse: THttpResponse): TResponseSnapshot;
    procedure AddDebugMessage(const AMessage: string; ASeverity: THttpSeverity = hsInfo);
    
    function GetNodeType(Node: PVirtualNode): Integer; // 0=root, 1=var, 2=endpoint, 3=error
    function GetNodeData(Node: PVirtualNode): Pointer;
    
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    
    procedure CreateNew;
    procedure LoadFromFile(const AFileName: string);
    function SaveToFile(const AFileName: string): Boolean;
    { shows unsaved text recovered from an earlier run }
    procedure RestoreDraft(const AFileName, AText: string);
    function Save: Boolean;
    
    procedure Parse;
    { AThenAdvance moves the cursor to the next request if this one succeeds }
    procedure ExecuteCurrentRequest(AThenAdvance: Boolean = False);
    procedure ExecuteAllRequests;
    procedure StopExecution;
    { stops a run and waits for its thread; call before closing the document }
    procedure AbortExecution;
    { what the running requests are doing; only meaningful while IsExecuting }
    function ExecutionStatus: string;
    function CanStop: Boolean;
    procedure ShowSearch(AWithReplace: Boolean);
    { hides the panel when the focus is in the source pane; False if there was nothing to do }
    function CloseSearch: Boolean;
    procedure FindAgain(ABackwards: Boolean);
    function GetEndpointIndexAtCursor: Integer; // -1 if cursor is not inside any endpoint
    { previous / next request relative to the cursor, skipping filtered ones }
    function CanSelectAdjacentRequest(ADirection: TNavigationDirection): Boolean;
    procedure SelectAdjacentRequest(ADirection: TNavigationDirection);
    procedure Log(const AMessage: string; ASeverity: THttpSeverity);
    { request selected in the Request Explorer, -1 when there is none }
    function ExplorerEndpointIndex: Integer;
    procedure SetExplorerPopup(AMenu: TPopupMenu);
    procedure SetLogPopup(AMenu: TPopupMenu);
    { copies the selected log lines }
    procedure CopyLog;
    procedure ClearLog;
    
    procedure ShowExplorer(AVisible: Boolean);
    procedure ShowInspector(AVisible: Boolean);
    procedure ShowDebugPanel(AVisible: Boolean);
    procedure ApplyTheme;
    procedure RefreshFocusCues;
    procedure FocusNextPane(ABackwards: Boolean);
    
    property FilePath: string read FFilePath write SetFilePath;
    property Modified: boolean read FModified write SetModified;
    property ParserWrapper: THttpParserWrapper read FParserWrapper;
    { folder whose environment files apply to this document }
    property EnvironmentDirectory: string read FEnvironmentDirectory;
    { '' = the document's folder }
    property WorkingDirectory: string read FEnvironment.WorkingDirectory;
    procedure UseWorkingDirectory(const ADirectory: string);
    property WorkingDirectories: TWorkingDirectoryStore write FWorkingDirectories;
    { re-parses when the environment changes }
    procedure UseEnvironment(const AName: string);
    property CurrentEndpointIndex: Integer read FCurrentEndpointIndex;
    property IsExecuting: Boolean read FIsExecuting;
    { the response the inspector shows; empty when it shows none }
    property ShownResponse: TResponseSnapshot read FShownResponse;
    
    property MainPanel: TPanel read FMainPanel;
    property Editor: TSynEdit read FEditor;
    
    property OnModifiedChanged: TWorkspaceEvent read FOnModifiedChanged write FOnModifiedChanged;
    property OnStatusChanged: TWorkspaceEvent read FOnStatusChanged write FOnStatusChanged;
    property OnError: TWorkspaceErrorEvent read FOnError write FOnError;
  end;

type
  PTreeNodeData = ^TTreeNodeData;
  TTreeNodeData = record
    NodeType: Integer; // 0=root, 1=variable, 2=endpoint, 3=error
    Index: Integer;    // index in Variables or Endpoints array
    Endpoint: TEndpoint;
    Variable: TVariable;
    Error: THttpParseError;
  end;

implementation

uses
  LCLType, LCLIntf, Math;

{ THttpWorkspace }

constructor THttpWorkspace.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFilePath := '';
  FModified := False;
  FCurrentEndpointIndex := -1;
  FIsExecuting := False;
  
  FParserWrapper := THttpParserWrapper.Create;
  FLocator := TEnvironmentDirectoryLocator.Create;
  FProgressTimer := TTimer.Create(Self);
  FProgressTimer.Enabled := False;
  FProgressTimer.Interval := 500;
  FProgressTimer.OnTimer := @ProgressTick;
  
  InitializeUI;
end;

destructor THttpWorkspace.Destroy;
begin
  AbortExecution;
  FParserWrapper.Free;
  FLocator.Free;
  FTestReport.Free;
  FResponseViewer.Free;
  inherited Destroy;
end;

procedure THttpWorkspace.InitializeUI;

  function NewPanel(AParent: TWinControl; AAlign: TAlign): TPanel;
  begin
    Result := TPanel.Create(Self);
    Result.Parent := AParent;
    Result.Align := AAlign;
    Result.BevelOuter := bvNone;
  end;

  function NewSplitter(AAlign: TAlign): TSplitter;
  begin
    Result := TSplitter.Create(Self);
    Result.Parent := FMainPanel;
    Result.Align := AAlign;
    Result.Width := 5;
    Result.Height := 5;
    Result.ResizeStyle := rsUpdate;
  end;

begin
  // Main container
  FMainPanel := TPanel.Create(Self);
  FMainPanel.Parent := nil;
  FMainPanel.Align := alClient;
  FMainPanel.BevelOuter := bvNone;

  SetupBottomView; // first, so it spans the full width

  // Left panel for explorer
  FLeftPanel := NewPanel(FMainPanel, alLeft);
  FLeftPanel.Width := 280;
  FHorizontalSplitter := NewSplitter(alLeft);
  FHorizontalSplitter.Left := FLeftPanel.Width + 1;

  // Right panel for inspector
  FRightPanel := NewPanel(FMainPanel, alRight);
  FRightPanel.Width := 440;
  FVerticalSplitter := NewSplitter(alRight);
  FVerticalSplitter.Left := 0;

  // Center panel for editor
  FEditorPanel := NewPanel(FMainPanel, alClient);

  SetupTreeView;
  SetupEditor;
  SetupInspector;
  ApplyTheme;
end;

procedure THttpWorkspace.SetupBottomView;

  procedure AddColumn(const ACaption: string; AWidth: Integer);
  var
    Col: TListColumn;
  begin
    Col := FDebugEditor.Columns.Add;
    Col.Caption := ACaption;
    Col.Width := AWidth;
  end;

begin
  FBottomPanel := TCollapsiblePanel.Create(Self);
  FBottomPanel.Parent := FMainPanel;
  FBottomPanel.Caption := 'Output';
  FBottomPanel.HeaderHeight := MulDiv(DefaultHeaderHeight, Screen.PixelsPerInch, 96);
  FBottomPanel.Height := 250;
  FBottomPanel.Top := 10000;
  FBottomPanel.Align := alBottom;

  FBottomStrip := TTabStrip.Create(Self);
  FBottomStrip.Parent := FBottomPanel;
  FBottomStrip.Align := alTop;

  FBottomView := TPageControl.Create(Self);
  FBottomView.Parent := FBottomPanel;
  FBottomView.Align := alClient;
  FBottomView.ShowTabs := False;
  FBottomView.TabStop := False;

  FBottomSplitter := TSplitter.Create(Self);
  FBottomSplitter.Parent := FMainPanel;
  FBottomSplitter.Height := 5;
  FBottomSplitter.Top := 0;
  FBottomSplitter.Align := alBottom;
  FBottomSplitter.ResizeStyle := rsUpdate;
  FBottomSplitter.MinSize := 80;
  FBottomPanel.Splitter := FBottomSplitter;

  FTabLog := TTabSheet.Create(Self);
  FTabLog.PageControl := FBottomView;
  FTabLog.Caption := 'Debug log';

  FDebugEditor := TListView.Create(Self);
  FDebugEditor.Parent := FTabLog;
  FDebugEditor.Align := alClient;
  FDebugEditor.BorderStyle := bsNone;
  FDebugEditor.ViewStyle := vsReport;
  FDebugEditor.ReadOnly := True;
  FDebugEditor.RowSelect := True;
  FDebugEditor.MultiSelect := True;
  FDebugEditor.ScrollBars := ssAutoBoth;
  AddColumn('Time', 90);
  AddColumn('Level', 80);
  AddColumn('Message', 900);
  FDebugEditor.OnCustomDrawItem := @LogCustomDrawItem;
  FDebugEditor.OnKeyDown := @LogKeyDown;
  FDebugEditor.Column[2].AutoSize := True; // long messages stay readable

  FTabTests := TTabSheet.Create(Self);
  FTabTests.PageControl := FBottomView;

  FTestReport := TTestReport.Create;
  FTestResults := TTestResultsView.Create(Self);
  FTestResults.Parent := FTabTests;
  FTestResults.Align := alClient;
  FTestResults.OnLineSelected := @NavigateToLine;
  RefreshTestResults;

  FBottomStrip.Pages := FBottomView;
  FBottomView.ActivePage := FTabLog;
end;

procedure THttpWorkspace.RefreshTestResults;
begin
  if FTestReport.FailedCount > 0 then
    FTabTests.Caption := Format('Test results (%d failed)', [FTestReport.FailedCount])
  else
    FTabTests.Caption := 'Test results';
  FTestResults.ShowReport(FTestReport);
  FBottomStrip.Invalidate;
end;

procedure THttpWorkspace.LogCustomDrawItem(Sender: TCustomListView; Item: TListItem;
  State: TCustomDrawState; var DefaultDraw: Boolean);
begin
  case PtrUInt(Item.Data) of
    Ord(hsError): Sender.Canvas.Font.Color := Palette[tcError];
    Ord(hsWarning): Sender.Canvas.Font.Color := Palette[tcWarning];
  else
    Sender.Canvas.Font.Color := Palette[tcText];
  end;
  DefaultDraw := True;
end;

procedure THttpWorkspace.CopyLog;
var
  I: Integer;
  Text: string;
begin
  Text := '';
  for I := 0 to FDebugEditor.Items.Count - 1 do
    with FDebugEditor.Items[I] do
      if Selected then
        Text := Text + Caption + #9 + SubItems[0] + #9 + SubItems[1] + LineEnding;
  if Text <> '' then
    Clipboard.AsText := Text;
end;

procedure THttpWorkspace.LogKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  I: Integer;
begin
  if (ssModifier in Shift) and (Key = VK_C) then
    CopyLog
  else if (ssModifier in Shift) and (Key = VK_A) then
    for I := 0 to FDebugEditor.Items.Count - 1 do
      FDebugEditor.Items[I].Selected := True
  else
    Exit;
  Key := 0;
end;

procedure THttpWorkspace.SetupTreeView;
begin
  FExplorerPanel := TPanel.Create(Self);
  FExplorerPanel.Parent := FLeftPanel;
  FExplorerPanel.Align := alClient;
  FExplorerPanel.BevelOuter := bvNone;

  FExplorerHeader := TPaneHeader.Create(Self);
  FExplorerHeader.Parent := FExplorerPanel;
  FExplorerHeader.Caption := 'Requests';

  FFilterBar := TSearchBar.CreateWithHint(Self, 'Filter requests');
  FFilterBar.Parent := FExplorerPanel;
  FFilterBar.Top := FExplorerHeader.Height;
  FFilterBar.Align := alTop;
  FFilterBar.OnQuery := @ApplyRequestFilter;
  FFilterBar.OnSearch := @SelectFirstMatch;

  // Tree view
  FTreeView := TLazVirtualStringTree.Create(Self);
  FTreeView.Parent := FExplorerPanel;
  FTreeView.Align := alClient;
  FTreeView.BorderStyle := bsNone;
  FTreeView.DefaultNodeHeight := 30;
  FTreeView.Indent := 16;
  FTreeView.Header.Options := FTreeView.Header.Options - [hoVisible];
  FTreeView.TreeOptions.PaintOptions := FTreeView.TreeOptions.PaintOptions +
    [toShowRoot, toHotTrack] - [toShowTreeLines, toThemeAware, toUseExplorerTheme];
  FTreeView.TreeOptions.SelectionOptions := FTreeView.TreeOptions.SelectionOptions + [toFullRowSelect, toRightClickSelect];
  FTreeView.NodeDataSize := SizeOf(TTreeNodeData);

  FTreeView.OnGetText := @TreeViewGetText;
  FTreeView.OnChange := @TreeViewChange;
  FTreeView.OnDblClick := @TreeViewDblClick;
  FTreeView.OnKeyDown := @TreeViewKeyDown;
  FTreeView.OnDrawText := @TreeViewDrawText;
  FTreeView.OnInitNode := @TreeViewInitNode;
  FTreeView.OnInitChildren := @TreeViewInitChildren;
  FExplorerHeader.Pane := FTreeView;
end;

procedure THttpWorkspace.TreeViewKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (Shift = []) then
  begin
    TreeViewDblClick(Sender);
    Key := 0;
  end;
end;

procedure THttpWorkspace.TreeViewDrawText(Sender: TBaseVirtualTree; TargetCanvas: TCanvas;
  Node: PVirtualNode; Column: TColumnIndex; const CellText: String;
  const CellRect: TRect; var DefaultDraw: Boolean);
var
  Data: PTreeNodeData;
begin
  Data := Sender.GetNodeData(Node);
  if Data = nil then Exit;
  case Data^.NodeType of
    0: begin
         TargetCanvas.Font.Color := Palette[tcMuted];
         TargetCanvas.Font.Style := [fsBold];
       end;
    3: TargetCanvas.Font.Color := Palette[tcError];
  else
    TargetCanvas.Font.Color := Palette[tcText];
  end;
end;

procedure THttpWorkspace.SetupEditor;
begin
  FEditorHeader := TPaneHeader.Create(Self);
  FEditorHeader.Parent := FEditorPanel;
  FEditorHeader.Caption := 'Source';

  // Editor
  FEditor := TSynEdit.Create(Self);
  FEditor.Parent := FEditorPanel;
  FEditor.Align := alClient;
  FEditor.Font.Size := 11;
  FEditor.Gutter.Visible := True;
  FEditor.TabWidth := 2;
  FEditor.OnChange := @EditorChange;
  FEditor.OnStatusChange := @EditorStatusChange;

  // HTTP file syntax highlighter
  FHighlighter := TSynHttpSyn.Create(Self);
  FEditor.Highlighter := FHighlighter;
  FEditorHeader.Pane := FEditor;
  FSearch := TEditorSearch.Create(FEditor);
  FSearchPanel := TSearchReplacePanel.CreateFor(Self, FSearch);
  FSearchPanel.Parent := FEditorPanel;
  FSearchPanel.Align := alBottom;

  FDiagnostics := TDiagnosticsController.Create(Self, FEditor, FEditorPanel,
    THttpDiagnosticsAnalyzer.Create);

  TTemplateExpander.Create(Self, FEditor, TCompletionPopup.Create(Self, FEditor,
    [THttpVocabularySource.Create, TDocumentSymbolSource.Create]));
end;

procedure THttpWorkspace.SetEditorTitle(const ATitle: string);
begin
  FEditorHeader.Caption := ATitle;
  FEditorHeader.Invalidate;
end;

procedure THttpWorkspace.SetupInspector;

  function NewTab(const ACaption: string): TTabSheet;
  begin
    Result := TTabSheet.Create(FInspectorTabs);
    Result.PageControl := FInspectorTabs;
    Result.Caption := ACaption;
  end;

  function NewViewer(AParent: TWinControl): TSynEdit;
  begin
    Result := TSynEdit.Create(Self);
    Result.Parent := AParent;
    Result.Align := alClient;
    Result.Font.Size := 10;
    Result.Gutter.Visible := False;
    Result.ReadOnly := True;
  end;

begin
  FInspectorHeader := TPaneHeader.Create(Self);
  FInspectorHeader.Parent := FRightPanel;
  FInspectorHeader.Caption := 'Inspector';

  // Response status panel
  FResponseStatus := TPanel.Create(Self);
  FResponseStatus.Parent := FRightPanel;
  FResponseStatus.Top := FInspectorHeader.Height;
  FResponseStatus.Align := alTop;
  FResponseStatus.Height := 36;
  FResponseStatus.BevelOuter := bvNone;
  FResponseStatus.Visible := False;

  FStatusLabel := TLabel.Create(Self);
  FStatusLabel.Parent := FResponseStatus;
  FStatusLabel.Align := alClient;
  FStatusLabel.Layout := tlCenter;
  FStatusLabel.BorderSpacing.Left := 8;
  FStatusLabel.Font.Style := [fsBold];
  FStatusLabel.Font.Size := 11;

  FInspectorStrip := TTabStrip.Create(Self);
  FInspectorStrip.Parent := FRightPanel;
  FInspectorStrip.Top := 1000;
  FInspectorStrip.Align := alTop;

  // Inspector pages (their tabs are drawn by FInspectorStrip)
  FInspectorTabs := TPageControl.Create(Self);
  FInspectorTabs.Parent := FRightPanel;
  FInspectorTabs.Align := alClient;
  FInspectorTabs.ShowTabs := False;
  FInspectorTabs.TabStop := False;
  FInspectorStrip.Pages := FInspectorTabs;

  FTabResponse := NewTab('Response');
  FResponseViewer := TResponseViewerHost.Create;
  FResponseViewer.Register(TImageResponseViewer.CreateIn(Self, FTabResponse));
  FResponseViewer.Register(THexResponseViewer.CreateIn(Self, FTabResponse));
  FResponseViewer.Register(TTextResponseViewer.CreateIn(Self, FTabResponse));

  FTabHeaders := NewTab('Headers');
  FHeadersEditor := NewViewer(FTabHeaders);

  FTabRequest := NewTab('Request');
  FRequestEditor := NewViewer(FTabRequest);

  FInspectorTabs.ActivePageIndex := 0;
  FInspectorHeader.Pane := FRightPanel;
end;

procedure THttpWorkspace.SetupColors;
var
  I: Integer;

  procedure Fill(APanel: TCustomPanel; AColor: TThemeColor);
  begin
    TPanel(APanel).Color := Palette[AColor];
    TPanel(APanel).Font.Color := Palette[tcText];
  end;

begin
  Fill(FMainPanel, tcBorder);
  Fill(FLeftPanel, tcSurface);
  Fill(FExplorerPanel, tcSurface);
  Fill(FEditorPanel, tcSurface);
  Fill(FRightPanel, tcSurface);
  Fill(FResponseStatus, tcSurface);
  FStatusLabel.Font.Color := StatusColor(FStatusCode);
  FHorizontalSplitter.Color := Palette[tcBorder];
  FVerticalSplitter.Color := Palette[tcBorder];
  FBottomSplitter.Color := Palette[tcBorder];
  for I := 0 to FInspectorTabs.PageCount - 1 do
    FInspectorTabs.Pages[I].Color := Palette[tcSurface];
  FTabLog.Color := Palette[tcSurface];
  FTabTests.Color := Palette[tcSurface];
  FBottomPanel.Color := Palette[tcSurface];
  FBottomPanel.HeaderColor := Palette[tcSurfaceAlt];
  FBottomPanel.HoverColor := Palette[tcHover];
  FBottomPanel.Font.Color := Palette[tcText];
  FTestResults.ApplyTheme;

  FTreeView.Color := Palette[tcSurface];
  FTreeView.Font.Color := Palette[tcText];
  FTreeView.Colors.BorderColor := Palette[tcSurface];
  FTreeView.Colors.FocusedSelectionColor := Palette[tcSelected];
  FTreeView.Colors.FocusedSelectionBorderColor := Palette[tcAccent];
  FTreeView.Colors.UnfocusedSelectionColor := Palette[tcHover];
  FTreeView.Colors.UnfocusedColor := Palette[tcHover];
  FTreeView.Colors.UnfocusedSelectionBorderColor := Palette[tcHover];
  FTreeView.Colors.SelectionTextColor := Palette[tcText];
  FTreeView.Colors.HotColor := Palette[tcAccent];

  FDebugEditor.Color := Palette[tcSurface];
  FDebugEditor.Font.Color := Palette[tcText];
  FDiagnostics.ApplyTheme;
end;

procedure THttpWorkspace.ApplyTheme;
begin
  SetupColors;
  StyleHighlighter(FHighlighter);
  StyleEditor(FEditor);
  FResponseViewer.ApplyTheme;
  FFilterBar.ApplyTheme;
  FSearchPanel.ApplyTheme;
  FEditor.HighlightAllColor.Background := Palette[tcSelected];
  StyleEditor(FHeadersEditor);
  StyleEditor(FRequestEditor);
  StyleNativeWindow(FTreeView);
  StyleNativeWindow(FEditor);
  StyleNativeWindow(FHeadersEditor);
  StyleNativeWindow(FRequestEditor);
  StyleNativeWindow(FDebugEditor);
  FTreeView.Invalidate;
  FDebugEditor.Invalidate;
  FInspectorStrip.Invalidate;
  FBottomStrip.Invalidate;
  RefreshFocusCues;
end;

procedure THttpWorkspace.RefreshFocusCues;
begin
  FExplorerHeader.Invalidate;
  FEditorHeader.Invalidate;
  FInspectorHeader.Invalidate;
  FBottomStrip.Invalidate;
end;

procedure THttpWorkspace.FocusNextPane(ABackwards: Boolean);
var
  Panes: array[0..3] of TWinControl;
  I, Current, Step: Integer;
  Active: TWinControl;
begin
  Panes[0] := FTreeView;
  Panes[1] := FEditor;
  Panes[2] := FInspectorStrip;
  if FBottomView.ActivePage = FTabTests then
    Panes[3] := FTestResults.List
  else
    Panes[3] := FDebugEditor;
  Active := Screen.ActiveControl;
  Current := 1;
  for I := 0 to 3 do
    if Active = Panes[I] then Current := I;
  if (Active <> nil) and FInspectorTabs.IsParentOf(Active) then Current := 2;
  if ABackwards then Step := 3 else Step := 1;
  for I := 1 to 3 do
  begin
    Current := (Current + Step) mod 4;
    if Panes[Current].CanFocus then
    begin
      Panes[Current].SetFocus;
      Break;
    end;
  end;
end;

function THttpWorkspace.StatusColor(ACode: Integer): TColor;
begin
  if (ACode >= 200) and (ACode < 300) then
    Result := Palette[tcSuccess]
  else if ACode >= 400 then
    Result := Palette[tcError]
  else
    Result := Palette[tcWarning];
end;

procedure THttpWorkspace.ShowStatus(ACode: Integer; const AText: string);
begin
  FStatusCode := ACode;
  FStatusLabel.Caption := Format('%d %s', [ACode, AText]);
  FStatusLabel.Font.Color := StatusColor(ACode);
  FResponseStatus.Visible := True;
end;

procedure THttpWorkspace.CreateNew;
begin
  FEnvironment.WorkingDirectory := '';
  FParserWrapper.Environment := FEnvironment;
  FDiagnostics.Environment := FEnvironment;
  FFilePath := '';
  FModified := False;
  FEditor.Lines.Clear;
  FEditor.Lines.Add('### New Request');
  FEditor.Lines.Add('GET https://api.example.com/users');
  FEditor.Lines.Add('Accept: application/json');
  FModified := False;
  Parse;
end;

procedure THttpWorkspace.LoadFromFile(const AFileName: string);
begin
  FEditor.Lines.LoadFromFile(AFileName);
  FFilePath := AFileName;
  if FWorkingDirectories <> nil then
    FEnvironment.WorkingDirectory := FWorkingDirectories.DirectoryOf(AFileName);
  FParserWrapper.Environment := FEnvironment;
  FDiagnostics.Environment := FEnvironment;
  FModified := False;
  
  SetEditorTitle('Source: ' + ExtractFileName(AFileName));
  Parse;
  
  if Assigned(FOnModifiedChanged) then
    FOnModifiedChanged(Self);
end;

procedure THttpWorkspace.RestoreDraft(const AFileName, AText: string);
begin
  FFilePath := AFileName;
  if FWorkingDirectories <> nil then
    FEnvironment.WorkingDirectory := FWorkingDirectories.DirectoryOf(AFileName);
  FParserWrapper.Environment := FEnvironment;
  FDiagnostics.Environment := FEnvironment;
  FEditor.Lines.Text := AText;
  FModified := True;
  if AFileName <> '' then
    SetEditorTitle('Source: ' + ExtractFileName(AFileName));
  Parse;
  if Assigned(FOnModifiedChanged) then
    FOnModifiedChanged(Self);
end;

function THttpWorkspace.SaveToFile(const AFileName: string): Boolean;
begin
  Result := False;
  try
    FEditor.Lines.SaveToFile(AFileName);
    FFilePath := AFileName;
    if FWorkingDirectories <> nil then
      FWorkingDirectories.Put(AFileName, FEnvironment.WorkingDirectory);
    RefreshEnvironmentDirectory;
    FModified := False;
    SetEditorTitle('Source: ' + ExtractFileName(AFileName));
    if Assigned(FOnModifiedChanged) then
      FOnModifiedChanged(Self);
    Result := True;
  except
    on E: Exception do
    begin
      if Assigned(FOnError) then
        FOnError(Self, 'Failed to save file: ' + E.Message);
    end;
  end;
end;

function THttpWorkspace.Save: Boolean;
begin
  if FFilePath = '' then
    Result := False
  else
    Result := SaveToFile(FFilePath);
end;

function THttpWorkspace.ExplorerEndpointIndex: Integer;
var
  Node: PVirtualNode;
  Data: PTreeNodeData;
begin
  Result := -1;
  Node := FTreeView.FocusedNode;
  if (Node = nil) or not FTreeView.Selected[Node] then
    Exit;
  Data := FTreeView.GetNodeData(Node);
  if Data^.NodeType = 2 then // Endpoint
    Result := Data^.Index;
end;

procedure THttpWorkspace.SetExplorerPopup(AMenu: TPopupMenu);
begin
  FTreeView.PopupMenu := AMenu;
end;

procedure THttpWorkspace.SetLogPopup(AMenu: TPopupMenu);
begin
  FDebugEditor.PopupMenu := AMenu;
end;

procedure THttpWorkspace.ClearLog;
begin
  FDebugEditor.Items.Clear;
end;

procedure THttpWorkspace.Log(const AMessage: string; ASeverity: THttpSeverity);
begin
  AddDebugMessage(AMessage, ASeverity);
end;

procedure THttpWorkspace.RefreshEnvironmentDirectory;
var
  DocumentDirectory: string;
begin
  DocumentDirectory := '';
  if FFilePath <> '' then
    DocumentDirectory := ExtractFilePath(ExpandFileName(FFilePath));
  FEnvironmentDirectory := FLocator.Locate(FEnvironment.WorkingDirectory, DocumentDirectory);
end;

procedure THttpWorkspace.ApplyEnvironment;
begin
  FParserWrapper.Environment := FEnvironment;
  FDiagnostics.Environment := FEnvironment;
  Parse;
end;

procedure THttpWorkspace.UseEnvironment(const AName: string);
begin
  if AName = FEnvironment.Name then
    Exit;
  FEnvironment.Name := AName;
  ApplyEnvironment;
end;

procedure THttpWorkspace.UseWorkingDirectory(const ADirectory: string);
begin
  if ADirectory = FEnvironment.WorkingDirectory then
    Exit;
  FEnvironment.WorkingDirectory := ADirectory;
  if FWorkingDirectories <> nil then
    FWorkingDirectories.Put(FFilePath, ADirectory);
  ApplyEnvironment;
end;

procedure THttpWorkspace.Parse;
var
  BaseDir: string;
  I: Integer;
  Err: THttpParseError;
begin
  AddDebugMessage('Parsing HTTP file...', hsInfo);
  
  try
    // Set new input text
    FParserWrapper.SetInput(FEditor.Lines.Text);

    // Set base directory if file has been saved
    FDiagnostics.BaseDirectory := '';
    if FFilePath <> '' then
    begin
      BaseDir := ExtractFilePath(ExpandFileName(FFilePath));
      FParserWrapper.SetBaseDirectory(BaseDir);
      FDiagnostics.BaseDirectory := BaseDir;
      AddDebugMessage('Base directory: ' + BaseDir, hsInfo);
    end;

    RefreshEnvironmentDirectory;
    AddDebugMessage('Environment directory: ' + FEnvironmentDirectory, hsInfo);

    FDiagnostics.Refresh;

    // Parse (this automatically preserves stored responses)
    FParserWrapper.Parse;

    // Report results
    if FParserWrapper.Errors.ErrorCount > 0 then
      AddDebugMessage(Format('Parse completed with %d error(s), %d warning(s)',
        [FParserWrapper.Errors.ErrorCount, FParserWrapper.Errors.WarningCount]), hsError)
    else if FParserWrapper.Errors.WarningCount > 0 then
      AddDebugMessage(Format('Parse completed with %d warning(s)',
        [FParserWrapper.Errors.WarningCount]), hsWarning)
    else
      AddDebugMessage(Format('Parse completed successfully. Found %d request(s), %d variable(s)',
        [Length(FParserWrapper.HttpFile.Endpoints), Length(FParserWrapper.HttpFile.Variables)]), hsInfo);

    // Log parse errors
    if FParserWrapper.Errors.Count > 0 then
    begin
      for I := 0 to FParserWrapper.Errors.Count - 1 do
      begin
        Err := FParserWrapper.Errors[I];
        AddDebugMessage(Format('[%d:%d] %s: %s',
          [Err.Row, Err.Column, UpperCase(SeverityName(Err.Severity)), Err.Message]),
          Err.Severity);
      end;
    end;
    
    RebuildTree;
    
    if Assigned(FOnStatusChanged) then
      FOnStatusChanged(Self);
      
  except
    on E: Exception do
    begin
      AddDebugMessage('Parse failed: ' + E.Message, hsError);
      if Assigned(FOnError) then
        FOnError(Self, 'Parse failed: ' + E.Message);
    end;
  end;
end;

function THttpWorkspace.GetEndpointIndexAtCursor: Integer;
var
  CursorLine, ScanLine, I: Integer;
  LineText: string;
  HttpFile: THttpFile;
begin
  Result := -1;
  HttpFile := FParserWrapper.HttpFile;
  if not Assigned(HttpFile) then
    Exit;
  if Length(HttpFile.Endpoints) = 0 then
    Exit;

  CursorLine := FEditor.CaretY; // 1-based

  // Scan upward from the cursor line to identify which endpoint block we are in.
  //
  // Endpoint.Row points to the HTTP verb line (e.g. "GET https://...").
  // The optional "### Name" separator and name-comment lines that INTRODUCE
  // an endpoint appear ABOVE its verb line, so a plain "Row <= cursor" test
  // incorrectly attributes those lines to the previous endpoint.
  //
  // Upward scan rules:
  //   - Hit a verb line (exact Row match) → cursor is in that endpoint's
  //     headers / body area → return that index.
  //   - Hit a "###" separator line → cursor is in the intro block of the
  //     next endpoint that follows the separator → return that index.
  //   - Reach line 1 without a match → cursor is before all endpoints (e.g.
  //     inside variable declarations) → return -1.
  ScanLine := CursorLine;
  while ScanLine >= 1 do
  begin
    // Resolve line text (Lines[] is 0-indexed)
    if ScanLine <= FEditor.Lines.Count then
      LineText := FEditor.Lines[ScanLine - 1]
    else
      LineText := '';

    // Check whether this line is the verb line of any known endpoint
    for I := 0 to High(HttpFile.Endpoints) do
    begin
      if HttpFile.Endpoints[I].Row = ScanLine then
      begin
        Result := I;
        Exit;
      end;
    end;

    // Check whether this line is a "###" request-separator
    if (Length(LineText) >= 3) and (Copy(LineText, 1, 3) = '###') then
    begin
      // The separator introduces the first endpoint whose verb line comes
      // after this separator.
      for I := 0 to High(HttpFile.Endpoints) do
      begin
        if HttpFile.Endpoints[I].Row > ScanLine then
        begin
          Result := I;
          Exit;
        end;
      end;
      // Separator with no endpoint below it
      Exit; // Result stays -1
    end;

    Dec(ScanLine);
  end;
  // Reached top of file with no endpoint or separator found
end;

procedure THttpWorkspace.ExecuteCurrentRequest(AThenAdvance: Boolean);
var
  IdxAtCursor: Integer;
begin
  if FIsExecuting then
  begin
    AddDebugMessage('A request is already running', hsWarning);
    Exit;
  end;
  if not Assigned(FParserWrapper.HttpFile) then
  begin
    AddDebugMessage('Parser not initialized', hsError);
    Exit;
  end;

  // ALWAYS use the current cursor position in FEditor to determine which endpoint to run.
  // This ensures that the request under the cursor is executed, regardless of any
  // previously selected endpoint from the tree view.
  IdxAtCursor := GetEndpointIndexAtCursor;
  if IdxAtCursor < 0 then
  begin
    AddDebugMessage(Format('Cursor at line %d is not inside any endpoint', [FEditor.CaretY]), hsWarning);
    Exit;
  end;

  // Update the current endpoint index based on cursor position
  FCurrentEndpointIndex := IdxAtCursor;
  AddDebugMessage(Format('Executing endpoint at cursor line %d (index %d)',
    [FEditor.CaretY, FCurrentEndpointIndex]), hsInfo);
  if AThenAdvance then
    FAdvanceFrom := IdxAtCursor
  else
    FAdvanceFrom := -1;
  StartRun([IdxAtCursor], False);
end;

procedure THttpWorkspace.ExecuteAllRequests;
var
  Indexes: array of Integer;
  I: Integer;
begin
  if FIsExecuting or not Assigned(FParserWrapper.HttpFile) then
    Exit;
  SetLength(Indexes, Length(FParserWrapper.HttpFile.Endpoints));
  if Length(Indexes) = 0 then
    Exit;
  for I := 0 to High(Indexes) do
    Indexes[I] := I;
  AddDebugMessage(Format('Executing all %d request(s)...', [Length(Indexes)]), hsInfo);
  FAdvanceFrom := -1;
  StartRun(Indexes, True);
end;

procedure THttpWorkspace.StartRun(const AIndexes: array of Integer; AIsRunAll: Boolean);
begin
  FTestReport.Start(Length(AIndexes), AIsRunAll);
  RefreshTestResults;
  try
    FreeAndNil(FRun); // the previous, finished run
    FRun := TRequestRunThread.Create(FParserWrapper.Source, FParserWrapper.BaseDirectory,
      FParserWrapper.Environment,      FParserWrapper.Responses, AIndexes, FParserWrapper.PromptProvider, Self);
  except
    on E: Exception do
    begin
      RunFinished(roFailed, E.Message);
      Exit;
    end;
  end;
  FIsExecuting := True;
  FCompletedInRun := 0;
  FLastRequestSucceeded := False;
  FDiagnostics.ClearAssertions;
  FProgress.Start(Length(AIndexes));
  FProgressTimer.Enabled := True;
  NotifyStatusChanged;
  FRun.Start;
end;

procedure THttpWorkspace.StopExecution;
begin
  if not CanStop then
    Exit;
  FProgress.Stopping := True;
  FRun.Terminate;
  AddDebugMessage('Stopping...', hsInfo);
  NotifyStatusChanged;
end;

procedure THttpWorkspace.AbortExecution;
begin
  FProgressTimer.Enabled := False;
  if FRun <> nil then
  begin
    FRun.Detach;
    FRun.WaitFor;
    FreeAndNil(FRun);
  end;
  FIsExecuting := False;
end;

function THttpWorkspace.CanStop: Boolean;
begin
  Result := FIsExecuting and not FProgress.Stopping;
end;

function THttpWorkspace.ExecutionStatus: string;
begin
  Result := FProgress.Describe;
end;

procedure THttpWorkspace.ProgressTick(Sender: TObject);
begin
  NotifyStatusChanged;
end;

procedure THttpWorkspace.RequestStarted(APosition, ATotal: Integer; const ATitle: string);
begin
  FProgress.Position := APosition;
  FTestReport.RequestStarted(ATitle);
  AddDebugMessage('Executing request: ' + ATitle, hsInfo);
  NotifyStatusChanged;
end;

procedure THttpWorkspace.RequestCompleted(AResult: TRequestResult);
begin
  Inc(FCompletedInRun);
  FLastRequestSucceeded := AResult.Succeeded;
  AddDebugMessage(Format('Request "%s" completed: %d %s', [AResult.Name,
    AResult.Response.StatusCode, AResult.Response.StatusText]), hsInfo);
  FParserWrapper.StoreResponse(AResult.Name, AResult.Response);
  FRequestEditor.Lines.Text := AResult.RequestText;
  ShowResponse(ReceivedResponse(AResult.Response));
  FDiagnostics.AddAssertions(AResult.Name, AResult.Assertions);
  FTestReport.RequestCompleted(AResult.Name, AResult.Response.StatusCode,
    AResult.Assertions);
  RefreshTestResults;
end;

procedure THttpWorkspace.RunFinished(AOutcome: TRunOutcome; const AMessage: string);
begin
  FIsExecuting := False;
  FProgressTimer.Enabled := False;
  FTestReport.Finish(AOutcome, AMessage);
  RefreshTestResults;
  if FTestReport.IsRunAll or FTestReport.HasAssertions then
  begin
    FBottomView.ActivePage := FTabTests;
    FBottomStrip.Invalidate;
  end;
  case AOutcome of
    roCompleted:
      if FProgress.Total > 1 then
        AddDebugMessage('All requests completed', hsInfo);
    roStopped:
      begin
        AddDebugMessage('Execution stopped', hsWarning);
        ShowRunWithoutResponse('(Request stopped)');
      end;
    roCancelled:
      AddDebugMessage(AMessage, hsWarning);
    roFailed:
      begin
        AddDebugMessage('Execution failed: ' + AMessage, hsError);
        ShowRunWithoutResponse('(Request failed: ' + AMessage + ')');
      end;
  end;
  NotifyStatusChanged;
  if (AOutcome = roFailed) and Assigned(FOnError) then
    FOnError(Self, 'Execution failed: ' + AMessage);
  if (AOutcome = roCompleted) and (FAdvanceFrom >= 0) then
    AdvanceFrom(FAdvanceFrom);
end;

procedure THttpWorkspace.AdvanceFrom(AIndex: Integer);
var
  Next: Integer;
begin
  if not FLastRequestSucceeded then
  begin
    AddDebugMessage('Staying on this request: it did not succeed', hsWarning);
    Exit;
  end;
  // the user moved elsewhere while waiting: do not pull the cursor away
  if (FParserWrapper.HttpFile = nil) or (GetEndpointIndexAtCursor <> AIndex) then
    Exit;
  Next := TRequestNavigator.Adjacent(FParserWrapper.HttpFile, AIndex, ndNext,
    FFilterBar.Query);
  if Next >= 0 then
    NavigateToLine(FParserWrapper.HttpFile.Endpoints[Next].Row);
end;

{ an older response must not pass for the answer of a run that got none }
procedure THttpWorkspace.ShowRunWithoutResponse(const AReason: string);
begin
  if FCompletedInRun > 0 then
    Exit;
  ClearResponse;
  FRequestEditor.Lines.Clear;
  FResponseViewer.ShowMessageText(AReason);
end;

procedure THttpWorkspace.RebuildTree;
var
  HttpFile: THttpFile;
begin
  FTreeView.BeginUpdate;
  try
    FTreeView.Clear;

    HttpFile := FParserWrapper.HttpFile;
    if Assigned(HttpFile) then
    begin
      // Calculate child count: variables + endpoints + errors
      FTreeView.RootNodeCount := 1; // One root node
    end;
    FTreeView.FullExpand();
    ApplyRequestFilter(FFilterBar.Query);
  finally
    FTreeView.EndUpdate;
  end;
end;

procedure THttpWorkspace.ApplyRequestFilter(const AQuery: string);
var
  Node: PVirtualNode;
  HttpFile: THttpFile;
begin
  HttpFile := FParserWrapper.HttpFile;
  if (HttpFile = nil) or (FTreeView.GetFirst = nil) then Exit;
  Node := FTreeView.GetFirstChild(FTreeView.GetFirst);
  while Node <> nil do
  begin
    // children past the requests are parse errors: always shown
    if Node^.Index < Cardinal(Length(HttpFile.Endpoints)) then
      FTreeView.IsVisible[Node] :=
        TRequestFilter.Matches(HttpFile.Endpoints[Node^.Index], AQuery);
    Node := FTreeView.GetNextSibling(Node);
  end;
  // the filter changes which requests Next / Previous can reach
  if Assigned(FOnStatusChanged) then
    FOnStatusChanged(Self);
end;

procedure THttpWorkspace.SelectFirstMatch(const AQuery: string; ABackwards: Boolean);
var
  Node: PVirtualNode;
begin
  if FTreeView.GetFirst = nil then Exit;
  Node := FTreeView.GetFirstChild(FTreeView.GetFirst);
  while (Node <> nil) and not FTreeView.IsVisible[Node] do
    Node := FTreeView.GetNextSibling(Node);
  if Node = nil then
  begin
    FFilterBar.ShowFound(False);
    Exit;
  end;
  FTreeView.SetFocus;
  SelectRequestNode(Node);
end;

function THttpWorkspace.AdjacentRequestIndex(ADirection: TNavigationDirection): Integer;
var
  HttpFile: THttpFile;
begin
  Result := -1;
  HttpFile := FParserWrapper.HttpFile;
  if HttpFile = nil then Exit;
  Result := TRequestNavigator.Adjacent(HttpFile, GetEndpointIndexAtCursor,
    ADirection, FFilterBar.Query);
end;

function THttpWorkspace.CanSelectAdjacentRequest(ADirection: TNavigationDirection): Boolean;
begin
  Result := AdjacentRequestIndex(ADirection) >= 0;
end;

procedure THttpWorkspace.SelectAdjacentRequest(ADirection: TNavigationDirection);
var
  Index: Integer;
  Node: PVirtualNode;
begin
  Index := AdjacentRequestIndex(ADirection);
  if Index < 0 then Exit;
  Node := FindRequestNode(Index);
  if Node <> nil then
    SelectRequestNode(Node); // TreeViewChange moves the cursor
end;

function THttpWorkspace.FindRequestNode(AIndex: Integer): PVirtualNode;
begin
  Result := nil;
  if FTreeView.GetFirst = nil then Exit;
  Result := FTreeView.GetFirstChild(FTreeView.GetFirst);
  while (Result <> nil) and (Result^.Index <> Cardinal(AIndex)) do
    Result := FTreeView.GetNextSibling(Result);
end;

procedure THttpWorkspace.SelectRequestNode(ANode: PVirtualNode);
begin
  FTreeView.ValidateNode(ANode, False); // its data is filled lazily
  FTreeView.ClearSelection;             // so that reselecting raises OnChange
  FTreeView.FocusedNode := ANode;
  FTreeView.Selected[ANode] := True;
  FTreeView.ScrollIntoView(ANode, False);
end;

procedure THttpWorkspace.ShowSearch(AWithReplace: Boolean);
begin
  FSearchPanel.Open(AWithReplace);
end;

function THttpWorkspace.CloseSearch: Boolean;
var
  Active: TWinControl;
begin
  Active := Screen.ActiveControl;
  Result := FSearchPanel.Visible and (Active <> nil) and
    ((Active = FEditorPanel) or FEditorPanel.IsParentOf(Active));
  if not Result then Exit;
  FSearchPanel.Close;
  FEditor.SetFocus;
end;

procedure THttpWorkspace.FindAgain(ABackwards: Boolean);
begin
  if not FSearchPanel.HasQuery then
    FSearchPanel.Open(False)
  else
  begin
    if FEditor.CanFocus then FEditor.SetFocus;
    FSearchPanel.Find(ABackwards);
  end;
end;

procedure THttpWorkspace.TreeViewInitNode(Sender: TBaseVirtualTree;
  ParentNode, Node: PVirtualNode; var InitialStates: TVirtualNodeInitStates);
var
  Data: PTreeNodeData;
  ParentData: PTreeNodeData;
  NodeIndex: Integer;
  HttpFile: THttpFile;
  Errors: THttpParseErrorList;
begin
  Data := Sender.GetNodeData(Node);
  
  if not Assigned(Data) then
    Exit;
  
  // Initialize to safe defaults
  Data^.NodeType := 0;
  Data^.Index := 0;
  Data^.Endpoint := nil;
  Data^.Variable := nil;
  
  if ParentNode = nil then
  begin
    // Root node
    Include(InitialStates, ivsHasChildren);
  end
  else
  begin
    // Child of root - determine if endpoint or error
    ParentData := Sender.GetNodeData(ParentNode);
    
    HttpFile := FParserWrapper.HttpFile;
    Errors := FParserWrapper.Errors;
    if not Assigned(ParentData) or not Assigned(HttpFile) then
      Exit;
    
    if ParentData^.NodeType = 0 then // Parent is root
    begin
      NodeIndex := Node^.Index;
      
      if NodeIndex < Length(HttpFile.Endpoints) then
      begin
        // This is an endpoint node
        Data^.NodeType := 2;
        Data^.Index := NodeIndex;
        Data^.Endpoint := HttpFile.Endpoints[NodeIndex];
      end
      else
      begin
        // This is an error node
        Data^.NodeType := 3;
        Data^.Index := NodeIndex - Length(HttpFile.Endpoints);
        if Assigned(Errors) and (Data^.Index < Errors.Count) then
          Data^.Error := Errors[Data^.Index];
      end;
    end;
  end;
end;

procedure THttpWorkspace.TreeViewInitChildren(Sender: TBaseVirtualTree;
  Node: PVirtualNode; var ChildCount: Cardinal);
var
  Data: PTreeNodeData;
  HttpFile: THttpFile;
  Errors: THttpParseErrorList;
begin
  ChildCount := 0;
  
  if not Assigned(Node) then
    Exit;
    
  Data := Sender.GetNodeData(Node);
  
  HttpFile := FParserWrapper.HttpFile;
  Errors := FParserWrapper.Errors;
  if not Assigned(Data) or not Assigned(HttpFile) then
    Exit;
  
  if Data^.NodeType = 0 then // Root node
  begin
    // Just set count - child nodes will be initialized by InitNode
    ChildCount := Length(HttpFile.Endpoints);
    if Assigned(Errors) and (Errors.ErrorCount > 0) then
      ChildCount := ChildCount + Cardinal(Errors.ErrorCount);
  end;
end;

procedure THttpWorkspace.TreeViewGetText(Sender: TBaseVirtualTree;
  Node: PVirtualNode; Column: TColumnIndex; TextType: TVSTTextType;
  var CellText: String);
var
  Data: PTreeNodeData;
  Endpoint: TEndpoint;
  Err: THttpParseError;
  UrlShort: string;
  HttpFile: THttpFile;
  Errors: THttpParseErrorList;
begin
  CellText := '';
  
  if Node = nil then
    Exit;
    
  Data := Sender.GetNodeData(Node);
  if Data = nil then
    Exit;
  
  case Data^.NodeType of
    0: // Root
      CellText := 'HTTP File';
    1: // Variable
      if Assigned(Data^.Variable) then
        CellText := '@' + Data^.Variable.Name + ' = ' + Data^.Variable.Value;
    2: // Endpoint
      begin
        // Safety check: verify parser and endpoint array are valid
        HttpFile := FParserWrapper.HttpFile;
        if not Assigned(HttpFile) then
        begin
          CellText := '<Parser not initialized>';
          Exit;
        end;
        
        if (Data^.Index < 0) or (Data^.Index >= Length(HttpFile.Endpoints)) then
        begin
          CellText := '<Invalid endpoint index>';
          Exit;
        end;
        
        // Get fresh endpoint reference from parser using INDEX (not from cached pointer)
        Endpoint := HttpFile.Endpoints[Data^.Index];
        if not Assigned(Endpoint) then
        begin
          CellText := '<Endpoint not found>';
          Exit;
        end;
        
        try
          UrlShort := Endpoint.Url;
          if Length(UrlShort) > 50 then
            UrlShort := Copy(UrlShort, 1, 47) + '...';
          
          if Endpoint.Name <> '' then
            CellText := Format('%s  %s %s', [Endpoint.Name, Endpoint.Verb, UrlShort])
          else
            CellText := Format('%s %s', [Endpoint.Verb, UrlShort]);
        except
          on E: Exception do
          CellText := '<' + e.ClassName + ':' + e.Message + '>' ;
        end;
      end;
    3: // Error
      begin
        Errors := FParserWrapper.Errors;
        if not Assigned(Errors) then
        begin
          CellText := '<Parser errors not available>';
          Exit;
        end;
        
        if (Data^.Index < 0) or (Data^.Index >= Errors.Count) then
        begin
          CellText := '<Invalid error index>';
          Exit;
        end;
        
        Err := Errors[Data^.Index];
        CellText := Format('[Line %d] %s', [Err.Row, Err.Message]);
      end;
  end;
end;

procedure THttpWorkspace.TreeViewChange(Sender: TBaseVirtualTree; Node: PVirtualNode);
var
  Data: PTreeNodeData;
  Endpoint: TEndpoint;
  I: Integer;
  HttpFile: THttpFile;
  Errors: THttpParseErrorList;
begin
  if Node = nil then
    Exit;
    
  Data := Sender.GetNodeData(Node);
  if not Assigned(Data) then
    Exit;
  
  HttpFile := FParserWrapper.HttpFile;
  
  if Data^.NodeType = 2 then // Endpoint
  begin
    FCurrentEndpointIndex := Data^.Index;
    
    // Get endpoint from parser using index, not from cached pointer
    if Assigned(HttpFile) and
       (Data^.Index >= 0) and (Data^.Index < Length(HttpFile.Endpoints)) then
    begin
      Endpoint := HttpFile.Endpoints[Data^.Index];
      if Assigned(Endpoint) then
      begin
        NavigateToLine(Endpoint.Row);
        
        // Update inspector panels with endpoint data
        // REQUEST TAB - Show the request details
        FRequestEditor.Lines.Clear;
        FRequestEditor.Lines.Add(Format('%s %s %s', [Endpoint.Verb, Endpoint.RawUrl, Endpoint.HttpRevision]));
        
        // Add request headers
        if Length(Endpoint.RequestHeaders) > 0 then
        begin
          for I := 0 to High(Endpoint.RequestHeaders) do
            FRequestEditor.Lines.Add(Format('%s: %s', [Endpoint.RequestHeaders[I].Name, Endpoint.RequestHeaders[I].Value]));
        end;
        
        // Add request body
        if Endpoint.RawRequestBody <> '' then
        begin
          FRequestEditor.Lines.Add('');
          FRequestEditor.Lines.Add(Endpoint.RawRequestBody);
        end
        else if Endpoint.BodyFilePath <> '' then
        begin
          FRequestEditor.Lines.Add('');
          FRequestEditor.Lines.Add('< ' + Endpoint.BodyFilePath);
        end;
        
        // RESPONSE and HEADERS TABS - Show stored response if available
        if Endpoint.ResponseStatusCode > 0 then
          ShowResponse(StoredResponse(Endpoint))
        else
        begin
          ClearResponse;
          FResponseViewer.ShowMessageText('(No response stored for this request)');
          FHeadersEditor.Lines.Text := '(No response headers stored for this request)';
        end;
      end;
    end;
    
    if Assigned(FOnStatusChanged) then
      FOnStatusChanged(Self);
  end
  else if Data^.NodeType = 3 then // Error
  begin
    Errors := FParserWrapper.Errors;
    if Assigned(Errors) and
       (Data^.Index >= 0) and (Data^.Index < Errors.Count) then
    begin
      NavigateToLine(Errors[Data^.Index].Row);
    end;
  end;
end;

procedure THttpWorkspace.TreeViewDblClick(Sender: TObject);
var
  Node: PVirtualNode;
  Data: PTreeNodeData;
begin
  Node := FTreeView.FocusedNode;
  if Node = nil then
    Exit;
    
  Data := FTreeView.GetNodeData(Node);
  if Data^.NodeType = 2 then // Endpoint
    ExecuteCurrentRequest;
end;

procedure THttpWorkspace.EditorChange(Sender: TObject);
begin
  FDiagnostics.ScheduleRefresh;
  if not FModified then
  begin
    FModified := True;
    if Assigned(FOnModifiedChanged) then
      FOnModifiedChanged(Self);
  end;
end;

procedure THttpWorkspace.EditorStatusChange(Sender: TObject; Changes: TSynStatusChanges);
begin
  if Assigned(FOnStatusChanged) then
    FOnStatusChanged(Self);
end;

procedure THttpWorkspace.NavigateToLine(ALine: Integer);
begin
  if (ALine > 0) and (ALine <= FEditor.Lines.Count) then
  begin
    FEditor.CaretY := ALine;
    FEditor.CaretX := 1;
    FEditor.TopLine := Max(1, ALine - 5);
    // the editor of a background tab cannot take the focus
    if not FTreeView.Focused and FEditor.CanFocus then
      FEditor.SetFocus;
  end;
end;

function THttpWorkspace.StoredResponse(AEndpoint: TEndpoint): TResponseSnapshot;
var
  I: Integer;
begin
  Result := Default(TResponseSnapshot);
  Result.HttpVersion := AEndpoint.HttpRevision;
  Result.StatusCode := AEndpoint.ResponseStatusCode;
  Result.StatusText := AEndpoint.ResponseStatusText;
  for I := 0 to High(AEndpoint.ResponseHeaders) do
    Result.AddHeader(AEndpoint.ResponseHeaders[I].Name, AEndpoint.ResponseHeaders[I].Value);
  Result.SetBody(AEndpoint.ResponseBody);
end;

function THttpWorkspace.ReceivedResponse(AResponse: THttpResponse): TResponseSnapshot;
var
  I: Integer;
begin
  Result := Default(TResponseSnapshot);
  Result.HttpVersion := AResponse.HttpVersion;
  Result.StatusCode := AResponse.StatusCode;
  Result.StatusText := AResponse.StatusText;
  for I := 0 to AResponse.HeaderCount - 1 do
    Result.AddHeader(AResponse.Headers[I].Name, AResponse.Headers[I].Value);
  Result.SetBody(AResponse.Body);
end;

procedure THttpWorkspace.ShowResponse(const AResponse: TResponseSnapshot);
begin
  FShownResponse := AResponse;
  ShowStatus(AResponse.StatusCode, AResponse.StatusText);
  FResponseViewer.Show(AResponse.ContentType, AResponse.Body);
  FHeadersEditor.Lines.Text := AResponse.Head + LineEnding;
  NotifyStatusChanged;
end;

procedure THttpWorkspace.ClearResponse;
begin
  FShownResponse := Default(TResponseSnapshot);
  FResponseStatus.Visible := False;
  FResponseViewer.Clear;
  FHeadersEditor.Lines.Clear;
  NotifyStatusChanged;
end;

procedure THttpWorkspace.NotifyStatusChanged;
begin
  if Assigned(FOnStatusChanged) then
    FOnStatusChanged(Self);
end;

procedure THttpWorkspace.AddDebugMessage(const AMessage: string; ASeverity: THttpSeverity);
var
  Level: string;
  Item: TListItem;
begin
  case ASeverity of
    hsError: Level := 'Error';
    hsWarning: Level := 'Warning';
  else
    Level := 'Info';
  end;

  Item := FDebugEditor.Items.Add;
  Item.Caption := FormatDateTime('hh:nn:ss', Now);
  Item.Data := Pointer(PtrUInt(Ord(ASeverity)));
  Item.SubItems.Add(Level);
  Item.SubItems.Add(StringReplace(StringReplace(AMessage, #13, '', [rfReplaceAll]),
    #10, ' ', [rfReplaceAll]));

  // Auto-scroll to bottom
  Item.MakeVisible(False);
end;

procedure THttpWorkspace.ShowExplorer(AVisible: Boolean);
begin
  FLeftPanel.Visible := AVisible;
  FHorizontalSplitter.Visible := AVisible;
end;

procedure THttpWorkspace.ShowInspector(AVisible: Boolean);
begin
  FRightPanel.Visible := AVisible;
  FVerticalSplitter.Visible := AVisible;
end;

procedure THttpWorkspace.ShowDebugPanel(AVisible: Boolean);
begin
  FBottomPanel.Visible := AVisible; // the splitter follows
end;

procedure THttpWorkspace.SetFilePath(const AValue: string);
begin
  if FFilePath <> AValue then
  begin
    FFilePath := AValue;
    if FFilePath <> '' then
      SetEditorTitle('Source: ' + ExtractFileName(FFilePath))
    else
      SetEditorTitle('Source');
  end;
end;

procedure THttpWorkspace.SetModified(AValue: Boolean);
begin
  if FModified <> AValue then
  begin
    FModified := AValue;
    if Assigned(FOnModifiedChanged) then
      FOnModifiedChanged(Self);
  end;
end;

function THttpWorkspace.GetNodeType(Node: PVirtualNode): Integer;
var
  Data: PTreeNodeData;
begin
  Data := FTreeView.GetNodeData(Node);
  Result := Data^.NodeType;
end;

function THttpWorkspace.GetNodeData(Node: PVirtualNode): Pointer;
begin
  Result := FTreeView.GetNodeData(Node);
end;

end.
