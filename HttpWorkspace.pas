unit HttpWorkspace;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, ComCtrls, laz.VirtualTrees, SynEdit,
  SynEditHighlighter, SynHighlighterHttp, SynHighlighterJSON, SynHighlighterXML, SynHighlighterHTML, Graphics, Forms, StdCtrls, Buttons,
  Menus, Dialogs, HttpFileParser, HttpFileAST, HttpFileExecutor, CurlRequestExecutor,
  HttpFileResponses, HttpParserWrapper, StrUtils;

type
  TWorkspaceEvent = procedure(ASender: TObject) of object;
  TWorkspaceErrorEvent = procedure(ASender: TObject; const AMessage: string) of object;

  { THttpWorkspace - encapsulates one .http file with its editor, parser, executor, and UI }
  THttpWorkspace = class(TComponent)
  private
    FFilePath: string;
    FModified: Boolean;
    FParserWrapper: THttpParserWrapper;
    FCurrentEndpointIndex: Integer;
    FIsExecuting: Boolean;
    
    // UI components
    FMainPanel: TPanel;
    FLeftPanel: TPanel;
    FRightPanel: TPanel;
    FHorizontalSplitter: TSplitter;
    FVerticalSplitter: TSplitter;
    
    // Left: Request Explorer
    FExplorerPanel: TPanel;
    FExplorerHeader: TPanel;
    FExplorerLabel: TLabel;
    FTreeView: TLazVirtualStringTree;
    
    // Center: Source Editor
    FEditorPanel: TPanel;
    FEditorHeader: TPanel;
    FEditorLabel: TLabel;
    FEditor: TSynEdit;
    FHighlighter: TSynHttpSyn;

    // Right: Inspector
    FInspectorPanel: TPanel;
    FInspectorHeader: TPanel;
    FInspectorLabel: TLabel;
    FInspectorTabs: TPageControl;
    FTabResponse: TTabSheet;
    FTabHeaders: TTabSheet;
    FTabRequest: TTabSheet;
    FTabDebug: TTabSheet;
    
    FResponseEditor: TSynEdit;
    FHeadersEditor: TSynEdit;
    FRequestEditor: TSynEdit;
    FDebugEditor: TSynEdit;

    FJsonHighlighter: TSynJSONSyn;
    FXmlHighlighter: TSynXMLSyn;
    FHtmlHighlighter: TSynHTMLSyn;

    FResponseStatus: TPanel;
    FStatusLabel: TLabel;
    
    // Events
    FOnModifiedChanged: TWorkspaceEvent;
    FOnStatusChanged: TWorkspaceEvent;
    FOnError: TWorkspaceErrorEvent;
    
    procedure InitializeUI;
    procedure SetupColors;
    procedure SetupTreeView;
    procedure SetupEditor;
    procedure SetupInspector;
    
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
    procedure OnRequestExecuted(ASender: TObject; const ARequestName: string;
      AResponse: THttpResponse);
    
    procedure SetFilePath(const AValue: string);
    procedure SetModified(AValue: Boolean);
    
    procedure RebuildTree;
    procedure NavigateToLine(ALine: Integer);
    procedure UpdateInspector;
    procedure AddDebugMessage(const AMessage: string; ASeverity: THttpSeverity = hsInfo);
    
    function GetNodeType(Node: PVirtualNode): Integer; // 0=root, 1=var, 2=endpoint, 3=error
    function GetNodeData(Node: PVirtualNode): Pointer;
    
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    
    procedure CreateNew;
    procedure LoadFromFile(const AFileName: string);
    function SaveToFile(const AFileName: string): Boolean;
    function Save: Boolean;
    
    procedure Parse;
    procedure ExecuteCurrentRequest;
    procedure ExecuteAllRequests;
    procedure StopExecution;
    function GetEndpointIndexAtCursor: Integer; // -1 if cursor is not inside any endpoint
    
    procedure ShowExplorer(AVisible: Boolean);
    procedure ShowInspector(AVisible: Boolean);
    procedure ShowDebugPanel(AVisible: Boolean);
    
    property FilePath: string read FFilePath write SetFilePath;
    property Modified: boolean read FModified write SetModified;
    property ParserWrapper: THttpParserWrapper read FParserWrapper;
    property CurrentEndpointIndex: Integer read FCurrentEndpointIndex;
    property IsExecuting: Boolean read FIsExecuting;
    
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

const
  // Dark theme colors
  COLOR_BACKGROUND = $252525;        // Dark graphite
  COLOR_PANEL = $2D2D2D;            // Charcoal
  COLOR_PANEL_HEADER = $353535;     // Lighter charcoal
  COLOR_TEXT = $E0E0E0;             // Light gray
  COLOR_TEXT_DIM = $909090;         // Dim gray
  COLOR_ACCENT = $FFA000;           // Cyan/teal
  COLOR_SUCCESS = $00AA00;          // Green
  COLOR_WARNING = $00AAFF;          // Amber
  COLOR_ERROR = $4444FF;            // Red
  COLOR_SELECTION = $4A4A4A;        // Selection gray
  COLOR_GUTTER = $202020;           // Gutter background

{ THttpWorkspace }

constructor THttpWorkspace.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFilePath := '';
  FModified := False;
  FCurrentEndpointIndex := -1;
  FIsExecuting := False;
  
  FParserWrapper := THttpParserWrapper.Create;
  
  InitializeUI;
end;

destructor THttpWorkspace.Destroy;
begin
  FParserWrapper.Free;
  inherited Destroy;
end;

procedure THttpWorkspace.InitializeUI;
begin
  // Main container
  FMainPanel := TPanel.Create(Self);
  FMainPanel.Parent := nil;
  FMainPanel.Align := alClient;
  FMainPanel.BevelOuter := bvNone;
  FMainPanel.Color := COLOR_BACKGROUND;

  // Splitter
  FHorizontalSplitter := TSplitter.Create(Self);
  FHorizontalSplitter.Parent := FMainPanel;
  FHorizontalSplitter.Align := alLeft;
  FHorizontalSplitter.Width := 3;
  //FHorizontalSplitter.Color := COLOR_BACKGROUND;

  // Left panel for explorer
  FLeftPanel := TPanel.Create(Self);
  FLeftPanel.Parent := FMainPanel;
  FLeftPanel.Align := alLeft;
  FLeftPanel.Width := 250;
  FLeftPanel.BevelOuter := bvNone;
  //FLeftPanel.Color := COLOR_BACKGROUND;
  
  // Center panel for editor
  FEditorPanel := TPanel.Create(Self);
  FEditorPanel.Parent := FMainPanel;
  FEditorPanel.Align := alClient;
  FEditorPanel.BevelOuter := bvNone;
  //FEditorPanel.Color := COLOR_BACKGROUND;

  // Vertical splitter
  FVerticalSplitter := TSplitter.Create(Self);
  FVerticalSplitter.Parent := FMainPanel;
  FVerticalSplitter.Align := alRight;
  FVerticalSplitter.Width := 3;
  //FVerticalSplitter.Color := COLOR_BACKGROUND;

  // Right panel for inspector
  FRightPanel := TPanel.Create(Self);
  FRightPanel.Parent := FMainPanel;
  FRightPanel.Align := alRight;
  FRightPanel.Width := 400;
  FRightPanel.BevelOuter := bvNone;
  //FRightPanel.Color := COLOR_PANEL;

  SetupTreeView;
  SetupEditor;
  SetupInspector;
  SetupColors;
end;

procedure THttpWorkspace.SetupTreeView;
begin
  // Explorer header
  FExplorerPanel := TPanel.Create(Self);
  FExplorerPanel.Parent := FLeftPanel;
  FExplorerPanel.Align := alClient;
  FExplorerPanel.BevelOuter := bvNone;
  FExplorerPanel.Color := COLOR_PANEL;
  
  FExplorerHeader := TPanel.Create(Self);
  FExplorerHeader.Parent := FExplorerPanel;
  FExplorerHeader.Align := alTop;
  FExplorerHeader.Height := 32;
  FExplorerHeader.BevelOuter := bvNone;
  FExplorerHeader.Color := COLOR_PANEL_HEADER;
  
  FExplorerLabel := TLabel.Create(Self);
  FExplorerLabel.Parent := FExplorerHeader;
  FExplorerLabel.Align := alClient;
  FExplorerLabel.Layout := tlCenter;
  FExplorerLabel.BorderSpacing.Left := 10;
  FExplorerLabel.Caption := 'REQUEST EXPLORER';
  FExplorerLabel.Font.Color := COLOR_TEXT;
  FExplorerLabel.Font.Style := [fsBold];
  
  // Tree view
  FTreeView := TLazVirtualStringTree.Create(Self);
  FTreeView.Parent := FExplorerPanel;
  FTreeView.Align := alClient;
  FTreeView.Color := COLOR_PANEL;
  FTreeView.Colors.BorderColor := COLOR_BACKGROUND;
  FTreeView.Colors.FocusedSelectionColor := COLOR_SELECTION;
  FTreeView.Colors.UnfocusedSelectionColor := COLOR_SELECTION;
  FTreeView.Colors.SelectionRectangleBlendColor := COLOR_ACCENT;
  FTreeView.Font.Color := COLOR_TEXT;
  FTreeView.Header.Options := FTreeView.Header.Options - [hoVisible];
  FTreeView.TreeOptions.PaintOptions := FTreeView.TreeOptions.PaintOptions + [toShowRoot];
  FTreeView.TreeOptions.SelectionOptions := FTreeView.TreeOptions.SelectionOptions + [toFullRowSelect];
  FTreeView.NodeDataSize := SizeOf(TTreeNodeData);

  FTreeView.OnGetText := @TreeViewGetText;
  FTreeView.OnChange := @TreeViewChange;
  FTreeView.OnDblClick := @TreeViewDblClick;
  FTreeView.OnInitNode := @TreeViewInitNode;
  FTreeView.OnInitChildren := @TreeViewInitChildren;
end;

procedure THttpWorkspace.SetupEditor;
begin
  // Editor header
  FEditorHeader := TPanel.Create(Self);
  FEditorHeader.Parent := FEditorPanel;
  FEditorHeader.Align := alTop;
  FEditorHeader.Height := 32;
  FEditorHeader.BevelOuter := bvNone;
  FEditorHeader.Color := COLOR_PANEL_HEADER;
  
  FEditorLabel := TLabel.Create(Self);
  FEditorLabel.Parent := FEditorHeader;
  FEditorLabel.Align := alClient;
  FEditorLabel.Layout := tlCenter;
  FEditorLabel.BorderSpacing.Left := 10;
  FEditorLabel.Caption := 'SOURCE';
  FEditorLabel.Font.Color := COLOR_TEXT;
  FEditorLabel.Font.Style := [fsBold];
  
  // Editor
  FEditor := TSynEdit.Create(Self);
  FEditor.Parent := FEditorPanel;
  FEditor.Align := alClient;
  FEditor.Font.Name := 'Consolas';
  FEditor.Font.Size := 10;
  FEditor.Color := COLOR_BACKGROUND;
  FEditor.Font.Color := COLOR_TEXT;
  FEditor.Gutter.Color := COLOR_GUTTER;
  FEditor.Gutter.Visible := True;
  FEditor.TabWidth := 2;
  FEditor.OnChange := @EditorChange;
  FEditor.OnStatusChange := @EditorStatusChange;

  // HTTP file syntax highlighter
  FHighlighter := TSynHttpSyn.Create(Self);
  FEditor.Highlighter := FHighlighter;
end;

procedure THttpWorkspace.SetupInspector;
begin
  // Inspector header
  FInspectorHeader := TPanel.Create(Self);
  FInspectorHeader.Parent := FRightPanel;
  FInspectorHeader.Align := alTop;
  FInspectorHeader.Height := 32;
  FInspectorHeader.BevelOuter := bvNone;
  FInspectorHeader.Color := COLOR_PANEL_HEADER;
  
  FInspectorLabel := TLabel.Create(Self);
  FInspectorLabel.Parent := FInspectorHeader;
  FInspectorLabel.Align := alClient;
  FInspectorLabel.Layout := tlCenter;
  FInspectorLabel.BorderSpacing.Left := 10;
  FInspectorLabel.Caption := 'INSPECTOR';
  FInspectorLabel.Font.Color := COLOR_TEXT;
  FInspectorLabel.Font.Style := [fsBold];
  
  // Response status panel
  FResponseStatus := TPanel.Create(Self);
  FResponseStatus.Parent := FRightPanel;
  FResponseStatus.Align := alTop;
  FResponseStatus.Height := 40;
  FResponseStatus.BevelOuter := bvNone;
  FResponseStatus.Color := COLOR_PANEL_HEADER;
  FResponseStatus.Visible := False;
  
  FStatusLabel := TLabel.Create(Self);
  FStatusLabel.Parent := FResponseStatus;
  FStatusLabel.Align := alClient;
  FStatusLabel.Layout := tlCenter;
  FStatusLabel.BorderSpacing.Left := 10;
  FStatusLabel.Font.Color := COLOR_TEXT;
  FStatusLabel.Font.Style := [fsBold];
  FStatusLabel.Font.Size := 10;
  
  // Inspector tabs
  FInspectorTabs := TPageControl.Create(Self);
  FInspectorTabs.Parent := FRightPanel;
  FInspectorTabs.Align := alClient;
  FInspectorTabs.Color := COLOR_PANEL;
  
  // Response tab
  FTabResponse := TTabSheet.Create(FInspectorTabs);
  FTabResponse.PageControl := FInspectorTabs;
  FTabResponse.Caption := 'Response';
  FTabResponse.Color := COLOR_PANEL;
  
  FResponseEditor := TSynEdit.Create(Self);
  FResponseEditor.Parent := FTabResponse;
  FResponseEditor.Align := alClient;
  FResponseEditor.Font.Name := 'Consolas';
  FResponseEditor.Font.Size := 9;
  FResponseEditor.Color := COLOR_BACKGROUND;
  FResponseEditor.Font.Color := COLOR_TEXT;
  FResponseEditor.Gutter.Visible := False;
  FResponseEditor.ReadOnly := True;

  FJsonHighlighter := TSynJSONSyn.Create(Self);
  FXmlHighlighter:= TSynXMLSyn.Create(Self);
  FHtmlHighlighter:= TSynHTMLSyn.Create(Self);

  // Headers tab
  FTabHeaders := TTabSheet.Create(FInspectorTabs);
  FTabHeaders.PageControl := FInspectorTabs;
  FTabHeaders.Caption := 'Headers';
  FTabHeaders.Color := COLOR_PANEL;
  
  FHeadersEditor := TSynEdit.Create(Self);
  FHeadersEditor.Parent := FTabHeaders;
  FHeadersEditor.Align := alClient;
  FHeadersEditor.Font.Name := 'Consolas';
  FHeadersEditor.Font.Size := 9;
  FHeadersEditor.Color := COLOR_BACKGROUND;
  FHeadersEditor.Font.Color := COLOR_TEXT;
  FHeadersEditor.Gutter.Visible := False;
  FHeadersEditor.ReadOnly := True;
  
  // Request tab
  FTabRequest := TTabSheet.Create(FInspectorTabs);
  FTabRequest.PageControl := FInspectorTabs;
  FTabRequest.Caption := 'Request';
  FTabRequest.Color := COLOR_PANEL;
  
  FRequestEditor := TSynEdit.Create(Self);
  FRequestEditor.Parent := FTabRequest;
  FRequestEditor.Align := alClient;
  FRequestEditor.Font.Name := 'Consolas';
  FRequestEditor.Font.Size := 9;
  FRequestEditor.Color := COLOR_BACKGROUND;
  FRequestEditor.Font.Color := COLOR_TEXT;
  FRequestEditor.Gutter.Visible := False;
  FRequestEditor.ReadOnly := True;
  
  // Debug tab
  FTabDebug := TTabSheet.Create(FInspectorTabs);
  FTabDebug.PageControl := FInspectorTabs;
  FTabDebug.Caption := 'Debug';
  FTabDebug.Color := COLOR_PANEL;
  
  FDebugEditor := TSynEdit.Create(Self);
  FDebugEditor.Parent := FTabDebug;
  FDebugEditor.Align := alClient;
  FDebugEditor.Font.Name := 'Consolas';
  FDebugEditor.Font.Size := 9;
  FDebugEditor.Color := COLOR_BACKGROUND;
  FDebugEditor.Font.Color := COLOR_TEXT;
  FDebugEditor.Gutter.Visible := False;
  FDebugEditor.ReadOnly := True;
  FDebugEditor.ScrollBars := ssAutoBoth;
end;

procedure THttpWorkspace.SetupColors;
begin
  // Additional color setup if needed
end;

procedure THttpWorkspace.CreateNew;
begin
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
  FFilePath := AFileName;
  FEditor.Lines.LoadFromFile(AFileName);
  FModified := False;
  
  FEditorLabel.Caption := 'SOURCE - ' + ExtractFileName(AFileName);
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
    FModified := False;
    FEditorLabel.Caption := 'SOURCE - ' + ExtractFileName(AFileName);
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
    if FFilePath <> '' then
    begin
      BaseDir := ExtractFilePath(ExpandFileName(FFilePath));
      FParserWrapper.SetBaseDirectory(BaseDir);
      AddDebugMessage('Base directory: ' + BaseDir, hsInfo);
    end;

    // Parse (this automatically preserves stored responses)
    FParserWrapper.Parse;

    // Set executor callback
    FParserWrapper.SetExecutorCallback(@OnRequestExecuted);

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

procedure THttpWorkspace.ExecuteCurrentRequest;
var
  Endpoint: TEndpoint;
  IdxAtCursor: Integer;
  HttpFile: THttpFile;
begin
  HttpFile := FParserWrapper.HttpFile;
  if not Assigned(HttpFile) then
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

  FIsExecuting := True;
  try
    Endpoint := HttpFile.Endpoints[FCurrentEndpointIndex];
    AddDebugMessage(Format('Executing request: %s %s', [Endpoint.Verb, Endpoint.Url]), hsInfo);

    FParserWrapper.ExecuteAt(FCurrentEndpointIndex);

  except
    on E: Exception do
    begin
      AddDebugMessage('Execution failed: ' + E.Message, hsError);
      FIsExecuting := False;
      UpdateInspector;
      if Assigned(FOnError) then
        FOnError(Self, 'Execution failed: ' + E.Message);
    end;
  end;
end;

procedure THttpWorkspace.OnRequestExecuted(ASender: TObject;
  const ARequestName: string; AResponse: THttpResponse);
var
  hasHeader: Boolean;
  header: string;
begin
  FIsExecuting := False;
  
  if Assigned(AResponse) then
  begin

    header:= '';
    AResponse.FindHeader('content-type', header);

    if ContainsText(header, 'json') then FResponseEditor.Highlighter := FJsonHighlighter
    else if ContainsText(header, 'xml') then FResponseEditor.Highlighter := FXmlHighlighter
    else if ContainsText(header, 'html') then FResponseEditor.Highlighter := FHtmlHighlighter
    else FResponseEditor.Highlighter := nil;


    AddDebugMessage(Format('Request "%s" completed: %d %s',
      [ARequestName, AResponse.StatusCode, AResponse.StatusText]), hsInfo);
    UpdateInspector;
  end
  else
    AddDebugMessage(Format('Request "%s" completed with no response', [ARequestName]), hsWarning);

  if Assigned(FOnStatusChanged) then
    FOnStatusChanged(Self);
end;

procedure THttpWorkspace.ExecuteAllRequests;
var
  HttpFile: THttpFile;
begin
  HttpFile := FParserWrapper.HttpFile;
  if not Assigned(HttpFile) then
    Exit;
    
  FIsExecuting := True;
  AddDebugMessage(Format('Executing all %d request(s)...', [Length(HttpFile.Endpoints)]), hsInfo);
  
  try
    FParserWrapper.ExecuteAll;
    FIsExecuting := False;
    AddDebugMessage('All requests completed', hsInfo);
  except
    on E: Exception do
    begin
      AddDebugMessage('Execution failed: ' + E.Message, hsError);
      FIsExecuting := False;
      if Assigned(FOnError) then
        FOnError(Self, 'Execution failed: ' + E.Message);
    end;
  end;
  
  if Assigned(FOnStatusChanged) then
    FOnStatusChanged(Self);
end;

procedure THttpWorkspace.StopExecution;
begin
  // libcurl doesn't support cancellation easily
  // This would need to be implemented with threading
  FIsExecuting := False;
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
  finally
    FTreeView.EndUpdate;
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
        // CRITICAL: Don't access parser during execution
        // The executor calls Parser.Parse() which invalidates all endpoints
        if FIsExecuting then
        begin
          CellText := '<Executing...>';
          Exit;
        end;
        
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
  StatusColor: TColor;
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
    if not FIsExecuting and Assigned(HttpFile) and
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
        
        // RESPONSE TAB - Show stored response if available
        if Endpoint.ResponseStatusCode > 0 then
        begin
          FResponseEditor.Lines.Text := Endpoint.ResponseBody;
          
          // Update status panel
          FStatusLabel.Caption := Format('  %d %s', [Endpoint.ResponseStatusCode, Endpoint.ResponseStatusText]);
          if (Endpoint.ResponseStatusCode >= 200) and (Endpoint.ResponseStatusCode < 300) then
            StatusColor := COLOR_SUCCESS
          else if Endpoint.ResponseStatusCode >= 400 then
            StatusColor := COLOR_ERROR
          else
            StatusColor := COLOR_WARNING;
          FStatusLabel.Font.Color := StatusColor;
          FResponseStatus.Visible := True;
        end
        else
        begin
          FResponseEditor.Lines.Clear;
          FResponseEditor.Lines.Add('(No response stored for this request)');
          FResponseStatus.Visible := False;
        end;
        
        // HEADERS TAB - Show response headers if available
        FHeadersEditor.Lines.Clear;
        if Endpoint.ResponseStatusCode > 0 then
        begin
          FHeadersEditor.Lines.Add(Format('%s %d %s', [Endpoint.HttpRevision, Endpoint.ResponseStatusCode, Endpoint.ResponseStatusText]));
          FHeadersEditor.Lines.Add('');
          
          if Length(Endpoint.ResponseHeaders) > 0 then
          begin
            for I := 0 to High(Endpoint.ResponseHeaders) do
              FHeadersEditor.Lines.Add(Format('%s: %s', [Endpoint.ResponseHeaders[I].Name, Endpoint.ResponseHeaders[I].Value]));
          end;
        end
        else
        begin
          FHeadersEditor.Lines.Add('(No response headers stored for this request)');
        end;
      end;
    end;
    
    if Assigned(FOnStatusChanged) then
      FOnStatusChanged(Self);
  end
  else if Data^.NodeType = 3 then // Error
  begin
    Errors := FParserWrapper.Errors;
    if not FIsExecuting and Assigned(Errors) and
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
    FEditor.SetFocus;
  end;
end;

procedure THttpWorkspace.UpdateInspector;
var
  Response: THttpResponse;
  I: Integer;
  StatusColor: TColor;
  Endpoint: TEndpoint;
  HttpFile: THttpFile;
begin
  Response := FParserWrapper.LastResponse;
  
  if not Assigned(Response) then
  begin
    FResponseStatus.Visible := False;
    FResponseEditor.Lines.Clear;
    FHeadersEditor.Lines.Clear;
    FRequestEditor.Lines.Clear;
    Exit;
  end;
  
  // Update status panel
  FStatusLabel.Caption := Format('  %d %s', [Response.StatusCode, Response.StatusText]);
  if (Response.StatusCode >= 200) and (Response.StatusCode < 300) then
    StatusColor := COLOR_SUCCESS
  else if Response.StatusCode >= 400 then
    StatusColor := COLOR_ERROR
  else
    StatusColor := COLOR_WARNING;
  FStatusLabel.Font.Color := StatusColor;
  FResponseStatus.Visible := True;
  
  // Update response body
  FResponseEditor.Lines.Text := Response.Body;
  
  // Update headers
  FHeadersEditor.Lines.Clear;
  FHeadersEditor.Lines.Add(Format('%s %d %s', [Response.HttpVersion, Response.StatusCode, Response.StatusText]));
  FHeadersEditor.Lines.Add('');
  for I := 0 to Response.HeaderCount - 1 do
    FHeadersEditor.Lines.Add(Format('%s: %s', [Response.Headers[I].Name, Response.Headers[I].Value]));
  
  // Update request (if we have access to it)
  HttpFile := FParserWrapper.HttpFile;
  if Assigned(HttpFile) and (FCurrentEndpointIndex >= 0) and 
     (FCurrentEndpointIndex < Length(HttpFile.Endpoints)) then
  begin
    Endpoint := HttpFile.Endpoints[FCurrentEndpointIndex];
    FRequestEditor.Lines.Clear;
    FRequestEditor.Lines.Add(Format('%s %s %s', [Endpoint.Verb, Endpoint.Url, Endpoint.HttpRevision]));
    for I := 0 to High(Endpoint.RequestHeaders) do
      FRequestEditor.Lines.Add(Format('%s: %s', [Endpoint.RequestHeaders[I].Name, Endpoint.RequestHeaders[I].Value]));
    if Endpoint.RequestBody <> '' then
    begin
      FRequestEditor.Lines.Add('');
      FRequestEditor.Lines.Add(Endpoint.RequestBody);
    end;
  end;
end;

procedure THttpWorkspace.AddDebugMessage(const AMessage: string; ASeverity: THttpSeverity);
var
  Prefix: string;
  TimeStr: string;
begin
  TimeStr := FormatDateTime('hh:nn:ss', Now);
  
  case ASeverity of
    hsError: Prefix := '[ERROR]';
    hsWarning: Prefix := '[WARN]';
  else
    Prefix := '[INFO]';
  end;
  
  FDebugEditor.Lines.Add(Format('[%s] %s %s', [TimeStr, Prefix, AMessage]));
  
  // Auto-scroll to bottom
  if FDebugEditor.Lines.Count > 0 then
    FDebugEditor.CaretY := FDebugEditor.Lines.Count;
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
  FTabDebug.TabVisible := AVisible;
end;

procedure THttpWorkspace.SetFilePath(const AValue: string);
begin
  if FFilePath <> AValue then
  begin
    FFilePath := AValue;
    if FFilePath <> '' then
      FEditorLabel.Caption := 'SOURCE - ' + ExtractFileName(FFilePath)
    else
      FEditorLabel.Caption := 'SOURCE';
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
