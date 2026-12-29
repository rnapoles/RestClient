unit MainFormUnit;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, Menus, ComCtrls,
  ActnList, StdCtrls, ExtCtrls, Buttons, LCLType, SynEditKeyCmds,
  HttpWorkspace, HttpFileAST, UITheme, UIControls, TabStrip, BitmapCloseIcon,
  ExportContextIntf, CodeExporter, CodeGenerator, RequestNavigator,
  ResponseSnapshot, ResponseExporter,
  SessionState, SessionStoreIntf, SessionAutosave, RecentFiles, RecentFilesMenu,
  EnvironmentSelector, WorkingDirectoryStore;

type

  { TMainForm }

  TMainForm = class(TForm)
    // Actions
    ActionList: TActionList;
    ActFileNew: TAction;
    ActFileOpen: TAction;
    ActFileOpenRecent: TAction;
    ActFileClearRecent: TAction;
    ActFileSave: TAction;
    ActFileSaveAs: TAction;
    ActFileClose: TAction;
    ActFileExit: TAction;
    ActEditUndo: TAction;
    ActEditRedo: TAction;
    ActEditCut: TAction;
    ActEditCopy: TAction;
    ActEditPaste: TAction;
    ActEditFind: TAction;
    ActEditReplace: TAction;
    ActEditFormat: TAction;
    ActRequestRun: TAction;
    ActRequestRunAll: TAction;
    ActRequestRunAndNext: TAction;
    ActRequestStop: TAction;
    ActRequestNext: TAction;
    ActRequestPrev: TAction;
    ActResponseMenu: TAction;
    ActResponseSave: TAction;
    ActResponseSaveBody: TAction;
    ActResponseCopy: TAction;
    ActResponseCopyBody: TAction;
    ActResponseCopyHeaders: TAction;
    ActViewExplorer: TAction;
    ActViewInspector: TAction;
    ActViewDebug: TAction;
    ActViewReset: TAction;
    ActToolsEnv: TAction;
    ActToolsWorkDir: TAction;
    ActToolsWorkDirReset: TAction;
    ActToolsDiag: TAction;
    ActToolsPrefs: TAction;
    ActHelpDocs: TAction;
    ActHelpAbout: TAction;
    ActFileMenu: TAction;
    ActEditMenu: TAction;
    ActRequestMenu: TAction;
    ActViewMenu: TAction;
    ActToolsMenu: TAction;
    ActHelpMenu: TAction;
    ActFileGenerate: TAction;
    ActFileGenerateCurl: TAction;
    ActFileGenerateCurlBatch: TAction;
    ActFileExportPostman: TAction;
    ActRequestCopyCurl: TAction;
    ActRequestCopyCurlWindows: TAction;
    ActExplorerCopyCurl: TAction;
    ActExplorerCopyCurlWindows: TAction;
    ActViewTheme: TAction;
    ActThemeSystem: TAction;
    ActThemeLight: TAction;
    ActThemeDark: TAction;
    ActLogCopy: TAction;
    ActEditDuplicateLine: TAction;
    ActEditMoveLineUp: TAction;
    ActEditMoveLineDown: TAction;
    ActEditComplete: TAction;
    ActEditExpand: TAction;
    ActLogClear: TAction;
    ImageList: TImageList;
    ExplorerPopup: TPopupMenu;
    LogPopup: TPopupMenu;
    
    // Dialogs
    OpenDialog: TOpenDialog;
    SaveDialog: TSaveDialog;
    
    // Main menu
    MainMenu: TMainMenu;
    MenuFile: TMenuItem;
    MenuFileNew: TMenuItem;
    MenuFileOpen: TMenuItem;
    MenuFileRecent: TMenuItem;
    MenuFileRecentSep: TMenuItem;
    MenuFileRecentClear: TMenuItem;
    MenuFileSave: TMenuItem;
    MenuFileSaveAs: TMenuItem;
    MenuFileSep1: TMenuItem;
    MenuFileClose: TMenuItem;
    MenuFileSep2: TMenuItem;
    MenuFileExit: TMenuItem;
    
    MenuEdit: TMenuItem;
    MenuEditUndo: TMenuItem;
    MenuEditRedo: TMenuItem;
    MenuEditSep1: TMenuItem;
    MenuEditCut: TMenuItem;
    MenuEditCopy: TMenuItem;
    MenuEditPaste: TMenuItem;
    MenuEditSep2: TMenuItem;
    MenuEditFind: TMenuItem;
    MenuEditReplace: TMenuItem;
    MenuEditSep3: TMenuItem;
    MenuEditFormat: TMenuItem;
    
    MenuRequest: TMenuItem;
    MenuRequestRun: TMenuItem;
    MenuRequestRunAndNext: TMenuItem;
    MenuRequestRunAll: TMenuItem;
    MenuRequestStop: TMenuItem;
    MenuRequestSep1: TMenuItem;
    MenuRequestNext: TMenuItem;
    MenuRequestPrev: TMenuItem;
    
    MenuResponse: TMenuItem;
    MenuResponseSave: TMenuItem;
    MenuResponseSaveBody: TMenuItem;
    MenuResponseSep1: TMenuItem;
    MenuResponseCopy: TMenuItem;
    MenuResponseCopyBody: TMenuItem;
    MenuResponseCopyHeaders: TMenuItem;
    
    MenuView: TMenuItem;
    MenuViewExplorer: TMenuItem;
    MenuViewInspector: TMenuItem;
    MenuViewDebug: TMenuItem;
    MenuViewSep1: TMenuItem;
    MenuViewReset: TMenuItem;
    
    MenuTools: TMenuItem;
    MenuToolsEnv: TMenuItem;
    MenuToolsWorkDir: TMenuItem;
    MenuToolsWorkDirReset: TMenuItem;
    MenuToolsDiag: TMenuItem;
    MenuToolsSep1: TMenuItem;
    MenuToolsPrefs: TMenuItem;
    
    MenuHelp: TMenuItem;
    MenuHelpDocs: TMenuItem;
    MenuHelpSep1: TMenuItem;
    MenuHelpAbout: TMenuItem;
    
    MenuFileGenerate: TMenuItem;
    MenuFileGenerateCurl: TMenuItem;
    MenuFileGenerateCurlBatch: TMenuItem;
    MenuFileExportPostman: TMenuItem;
    MenuRequestSep2: TMenuItem;
    MenuRequestCopyCurl: TMenuItem;
    MenuRequestCopyCurlWindows: TMenuItem;
    MenuViewTheme: TMenuItem;
    MenuViewThemeSystem: TMenuItem;
    MenuViewThemeLight: TMenuItem;
    MenuViewThemeDark: TMenuItem;
    MenuExplorerCopyCurl: TMenuItem;
    MenuExplorerCopyCurlWindows: TMenuItem;
    MenuLogCopy: TMenuItem;
    MenuEditSep4: TMenuItem;
    MenuEditDuplicateLine: TMenuItem;
    MenuEditMoveLineUp: TMenuItem;
    MenuEditMoveLineDown: TMenuItem;
    MenuEditComplete: TMenuItem;
    MenuEditExpand: TMenuItem;
    MenuViewClearLog: TMenuItem;
    MenuLogClear: TMenuItem;
    
    // Tab control
    TabControl: TPageControl;
    
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    
    procedure ActFileNewExecute(Sender: TObject);
    procedure ActFileOpenExecute(Sender: TObject);
    procedure ActFileClearRecentExecute(Sender: TObject);
    procedure ActFileSaveExecute(Sender: TObject);
    procedure ActFileSaveAsExecute(Sender: TObject);
    procedure ActFileCloseExecute(Sender: TObject);
    procedure ActFileExitExecute(Sender: TObject);
    
    procedure ActEditUndoExecute(Sender: TObject);
    procedure ActEditRedoExecute(Sender: TObject);
    procedure ActEditCutExecute(Sender: TObject);
    procedure ActEditCopyExecute(Sender: TObject);
    procedure ActEditPasteExecute(Sender: TObject);
    procedure ActEditFindExecute(Sender: TObject);
    procedure ActEditReplaceExecute(Sender: TObject);
    procedure ActEditFormatExecute(Sender: TObject);
    
    procedure ActRequestRunExecute(Sender: TObject);
    procedure ActRequestRunAllExecute(Sender: TObject);
    procedure ActRequestRunAndNextExecute(Sender: TObject);
    procedure ActRequestStopExecute(Sender: TObject);
    procedure ActRequestNextExecute(Sender: TObject);
    procedure ActRequestPrevExecute(Sender: TObject);
    
    procedure ActResponseSaveExecute(Sender: TObject);
    procedure ActResponseSaveBodyExecute(Sender: TObject);
    procedure ActResponseCopyExecute(Sender: TObject);
    procedure ActResponseCopyBodyExecute(Sender: TObject);
    procedure ActResponseCopyHeadersExecute(Sender: TObject);
    
    procedure ActViewExplorerExecute(Sender: TObject);
    procedure ActViewInspectorExecute(Sender: TObject);
    procedure ActViewDebugExecute(Sender: TObject);
    procedure ActViewResetExecute(Sender: TObject);
    
    procedure ActToolsEnvExecute(Sender: TObject);
    procedure ActToolsWorkDirExecute(Sender: TObject);
    procedure ActToolsWorkDirResetExecute(Sender: TObject);
    procedure ActToolsDiagExecute(Sender: TObject);
    procedure ActToolsPrefsExecute(Sender: TObject);
    
    procedure ActHelpDocsExecute(Sender: TObject);
    procedure ActHelpAboutExecute(Sender: TObject);
    
    procedure ActFileGenerateCurlExecute(Sender: TObject);
    procedure ActFileGenerateCurlBatchExecute(Sender: TObject);
    procedure ActFileExportPostmanExecute(Sender: TObject);
    procedure ActRequestCopyCurlExecute(Sender: TObject);
    procedure ActExplorerCopyCurlExecute(Sender: TObject);
    procedure ActViewThemeExecute(Sender: TObject);
    procedure ActLogCopyExecute(Sender: TObject);
    procedure ActEditDuplicateLineExecute(Sender: TObject);
    procedure ActEditMoveLineUpExecute(Sender: TObject);
    procedure ActEditMoveLineDownExecute(Sender: TObject);
    procedure ActEditCompleteExecute(Sender: TObject);
    procedure ActEditExpandExecute(Sender: TObject);
    procedure ActLogClearExecute(Sender: TObject);
    procedure ExplorerPopupPopup(Sender: TObject);
    
    procedure TabControlChange(Sender: TObject);
    
  private type
    TResponseExport = procedure(const AResponse: TResponseSnapshot) of object;
  private
    FResponseExporter: TResponseExporter;
    procedure ExportResponse(AExport: TResponseExport);
    procedure UpdateResponseActions;
  private
    FExplorerVisible: Boolean;
    FInspectorVisible: Boolean;
    FDebugVisible: Boolean;
    
    FRecentFiles: TRecentFiles;
    FSessionStore: ISessionStore;
    FAutosave: TSessionAutosave;
    FDiscarded: TFPList; // workspaces whose changes were refused while closing

    procedure CreateNewWorkspace;
    procedure OpenFile(const AFileName: string);
    procedure OpenRecentFile(const AFileName: string);
    function SaveWorkspace(AWorkspace: THttpWorkspace; const AFileName: string): Boolean;
    function CaptureSession: TSessionState;
    procedure RestoreSession;
    procedure RestoreTab(const ATab: TSessionTab);
    function GetCurrentWorkspace: THttpWorkspace;
    function GetWorkspace(AIndex: Integer): THttpWorkspace;
    procedure UpdateActions;
    procedure UpdateStatusBar;
    procedure RunEditorCommand(ACommand: TSynEditorCommand);
    procedure UpdateTabCaption(AWorkspace: THttpWorkspace);
    procedure OnWorkspaceModified(ASender: TObject);
    procedure OnWorkspaceStatus(ASender: TObject);
    procedure OnWorkspaceError(ASender: TObject; const AMessage: string);
    procedure SetupColors;
  private
    FHeaderBar, FStatusBar: TPanel;
    FTabStrip: TTabStrip;
    FThemeButton: TFlatButton;
    FButtons: TFPList;
    FStatusFile, FStatusInfo, FStatusPos: TLabel;
    FThemeActions: array[TThemeMode] of TAction;
    FFadeTimer: TTimer;
    FFadeFrom, FFadeTo: TPalette;
    FFadeStep: Integer;
    FAppliedDark: Boolean;
    FCodeExporter: TCodeExporter;
    FEnvironmentSelector: TEnvironmentSelector;
    FWorkingDirectories: TWorkingDirectoryStore;
    procedure EnvironmentChanged(Sender: TObject);
    procedure SyncEnvironment;
    function CurrentExportContext: IExportContext;
    procedure BuildChrome;
    procedure BindThemeActions;
    procedure ApplyTheme;
    procedure SetThemeMode(AMode: TThemeMode);
    procedure ThemeButtonClick(Sender: TObject);
    procedure FadeTick(Sender: TObject);
    procedure ActiveControlChanged(Sender: TObject; LastControl: TControl);
    procedure HandleKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure HandleActivate(Sender: TObject);
    procedure HandleShow(Sender: TObject);
    function PromptSaveChanges(AWorkspace: THttpWorkspace): Boolean;
    procedure CloseWorkspace(AIndex: Integer);
    procedure CloseTab(AIndex: Integer);
    procedure LoadCloseIcon;
    
  public
    property CurrentWorkspace: THttpWorkspace read GetCurrentWorkspace;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.lfm}

uses
  Math, WorkspaceExportContext, ExplorerExportContext, ClipboardTextSink,
  DialogExportPrompt, CurlCommandBuilder, WindowsCurlCommandBuilder,
  CurlGenerator, PostmanCollectionGenerator,
  FormatDocumentCommand, DialogFileNamePrompt, JsonSessionStore,
  MoveLineDownCommand, SynCompletion, EnvironmentDialog;

{ TMainForm }

procedure TMainForm.FormCreate(Sender: TObject);
begin
  Caption := 'HTTP File Client';
  // never larger than the screen: an oversized window loops on resize under GTK2
  Width := Min(1400, Screen.WorkAreaWidth - 40);
  Height := Min(900, Screen.WorkAreaHeight - 80);
  Position := poScreenCenter;
  
  FExplorerVisible := True;
  FInspectorVisible := True;
  FDebugVisible := True;
  
  LoadThemeMode;
  Palette := TargetPalette;
  FAppliedDark := IsDarkTheme;
  
  // Configure dialogs
  OpenDialog.Filter := 'HTTP Files (*.http)|*.http|All Files (*.*)|*.*';
  OpenDialog.DefaultExt := 'http';
  SaveDialog.Filter := 'HTTP Files (*.http)|*.http|All Files (*.*)|*.*';
  SaveDialog.DefaultExt := 'http';
  
  // Setup keyboard shortcuts
  ActFileNew.ShortCut := KeyToShortCut(VK_N, [ssCtrl]);
  ActFileOpen.ShortCut := KeyToShortCut(VK_O, [ssCtrl]);
  ActFileSave.ShortCut := KeyToShortCut(VK_S, [ssCtrl]);
  ActFileSaveAs.ShortCut := KeyToShortCut(VK_S, [ssCtrl, ssShift]);
  ActFileClose.ShortCut := KeyToShortCut(VK_W, [ssCtrl]);
  ActEditFind.ShortCut := KeyToShortCut(VK_F, [ssCtrl]);
  ActEditReplace.ShortCut := KeyToShortCut(VK_H, [ssCtrl]);
  ActEditFormat.ShortCut := KeyToShortCut(VK_F, [ssCtrl, ssShift]);
  ActRequestRun.ShortCut := VK_F5;
  ActRequestRunAll.ShortCut := KeyToShortCut(VK_F5, [ssCtrl]);
  ActRequestStop.ShortCut := KeyToShortCut(VK_F5, [ssShift]);
  ActViewDebug.ShortCut := KeyToShortCut(VK_L, [ssCtrl]);
  ActEditDuplicateLine.ShortCut := KeyToShortCut(VK_D, [ssCtrl]);
  ActEditMoveLineUp.ShortCut := KeyToShortCut(VK_UP, [ssCtrl, ssShift]);
  ActEditMoveLineDown.ShortCut := KeyToShortCut(VK_DOWN, [ssCtrl, ssShift]);
  ActRequestRunAndNext.ShortCut := KeyToShortCut(VK_F6, []);
  ActEditComplete.ShortCut := KeyToShortCut(VK_SPACE, [ssCtrl]);
  ActEditExpand.ShortCut := KeyToShortCut(VK_J, [ssCtrl]);
  
  BuildChrome;
  BindThemeActions;
  FCodeExporter := TCodeExporter.Create(TClipboardTextSink.Create,
    TDialogExportPrompt.Create);
  FResponseExporter := TResponseExporter.Create(Self, TClipboardTextSink.Create,
    TDialogFileNamePrompt.Create);
  SetupColors;
  KeyPreview := True;
  OnKeyDown := @HandleKeyDown;
  OnActivate := @HandleActivate;
  OnShow := @HandleShow;
  Screen.AddHandlerActiveControlChanged(@ActiveControlChanged);
  
  FDiscarded := TFPList.Create;
  FWorkingDirectories := TWorkingDirectoryStore.Create(GetAppConfigDir(False) + 'workdirs.txt');
  FRecentFiles := TRecentFiles.Create(GetAppConfigDir(False) + 'recent.txt');
  TRecentFilesMenu.Create(Self, FRecentFiles, ActionList, MenuFileRecent,
    ActFileOpenRecent, ActFileClearRecent, @OpenRecentFile);
  FSessionStore := TJsonSessionStore.Create(GetAppConfigDir(False) + 'session.json');
  FAutosave := TSessionAutosave.Create(Self, @CaptureSession, FSessionStore);

  RestoreSession;
  if TabControl.PageCount = 0 then
    CreateNewWorkspace;
  FAutosave.Start; // only now: a tick must not overwrite a half restored session
  UpdateActions;
  WindowState:= wsMaximized;
end;

procedure TMainForm.FormClose(Sender: TObject; var CloseAction: TCloseAction);
var
  I: Integer;
begin
  for I := 0 to TabControl.PageCount - 1 do
    if GetWorkspace(I) <> nil then
      GetWorkspace(I).AbortExecution;
  Screen.RemoveHandlerActiveControlChanged(@ActiveControlChanged);
  FFadeTimer.Enabled := False;
  FreeAndNil(FCodeExporter);
  FreeAndNil(FButtons);
  FreeAndNil(FDiscarded);
  FreeAndNil(FRecentFiles);
  FreeAndNil(FWorkingDirectories);
  CloseAction := caFree;
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
var
  I: Integer;
  Workspace: THttpWorkspace;
begin
  CanClose := True;
  FDiscarded.Clear;
  
  // Check all tabs for unsaved changes
  for I := TabControl.PageCount - 1 downto 0 do
  begin
    Workspace := GetWorkspace(I);
    if Assigned(Workspace) and Workspace.Modified then
    begin
      TabControl.ActivePageIndex := I;
      if not PromptSaveChanges(Workspace) then
      begin
        CanClose := False;
        FDiscarded.Clear; // still open: keep protecting every draft
        Exit;
      end;
      if Workspace.Modified then
        FDiscarded.Add(Workspace); // answered "No"
    end;
  end;
  FAutosave.Stop;
  FAutosave.SaveNow;
end;

procedure TMainForm.BuildChrome;
var
  X: Integer;

  function NewBar(AAlign: TAlign; AHeight: Integer): TPanel;
  begin
    Result := TPanel.Create(Self);
    Result.Parent := Self;
    Result.Height := Scale96ToForm(AHeight);
    if AAlign = alBottom then
      Result.Top := Self.Height;
    Result.Align := AAlign;
    Result.BevelOuter := bvNone;
  end;

  function AddButton(AAction: TAction; const AText: string; AImage: Integer;
    APrimary: Boolean = False): TFlatButton;
  begin
    Result := TFlatButton.Create(Self);
    Result.Parent := FHeaderBar;
    Result.Setup(AAction, AText, ImageList, AImage, APrimary);
    Result.SetBounds(X, Scale96ToForm(8), Result.Width, Scale96ToForm(32));
    Result.TabOrder := FButtons.Count;
    Inc(X, Result.Width + Scale96ToForm(4));
    FButtons.Add(Result);
  end;

  function NewStatusLabel(AAlign: TAlign; AWidth: Integer): TLabel;
  begin
    Result := TLabel.Create(Self);
    Result.Parent := FStatusBar;
    Result.AutoSize := False;
    Result.Width := Scale96ToForm(AWidth);
    Result.Align := AAlign;
    Result.Layout := tlCenter;
    Result.BorderSpacing.Left := Scale96ToForm(12);
  end;

begin
  FButtons := TFPList.Create;
  FHeaderBar := NewBar(alTop, 48);
  X := Scale96ToForm(8);
  AddButton(ActFileNew, 'New', 0);
  AddButton(ActFileOpen, 'Open', 1);
  AddButton(ActFileSave, 'Save', 2);
  Inc(X, Scale96ToForm(16));
  AddButton(ActRequestRun, 'Run', -1, True);
  AddButton(ActRequestRunAll, 'Run all', 4);
  AddButton(ActRequestStop, 'Stop', 5);
  Inc(X, Scale96ToForm(16));
  AddButton(ActViewExplorer, 'Explorer', 6);
  AddButton(ActViewInspector, 'Inspector', -1);
  AddButton(ActViewDebug, 'Log', 7);
  Inc(X, Scale96ToForm(16));
  AddButton(ActToolsPrefs, 'Settings', 8);
  Inc(X, Scale96ToForm(16));
  FEnvironmentSelector := TEnvironmentSelector.Create(Self, FHeaderBar);
  FEnvironmentSelector.Combo.AutoSize := False;
  FEnvironmentSelector.Combo.SetBounds(X, Scale96ToForm(9), Scale96ToForm(170),
    Scale96ToForm(30));
  FEnvironmentSelector.OnChange := @EnvironmentChanged;

  FThemeButton := TFlatButton.Create(Self);
  FThemeButton.Parent := FHeaderBar;
  FThemeButton.TabOrder := FButtons.Count;
  FThemeButton.OnClick := @ThemeButtonClick;
  FThemeButton.Hint := 'Switch between light and dark theme (Ctrl+Shift+T)';
  FThemeButton.SetText('Light theme');
  FThemeButton.SetBounds(FHeaderBar.Width - FThemeButton.Width - Scale96ToForm(8),
    Scale96ToForm(8), FThemeButton.Width, Scale96ToForm(32));
  FThemeButton.Anchors := [akTop, akRight];

  FTabStrip := TTabStrip.Create(Self);
  FTabStrip.Parent := Self;
  FTabStrip.Height := Scale96ToForm(36);
  FTabStrip.Top := FHeaderBar.Height;
  FTabStrip.Align := alTop;
  FTabStrip.Pages := TabControl;
  FTabStrip.OnCloseTab := @CloseTab;
  LoadCloseIcon;
  TabControl.ShowTabs := False;
  TabControl.TabStop := False;

  FStatusBar := NewBar(alBottom, 28);
  FStatusFile := NewStatusLabel(alLeft, 300);
  FStatusInfo := NewStatusLabel(alClient, 200);
  FStatusPos := NewStatusLabel(alRight, 140);

  FFadeTimer := TTimer.Create(Self);
  FFadeTimer.Enabled := False;
  FFadeTimer.Interval := 20;
  FFadeTimer.OnTimer := @FadeTick;
end;

function TMainForm.CurrentExportContext: IExportContext;
begin
  if Assigned(CurrentWorkspace) then
    Result := TWorkspaceExportContext.Create(CurrentWorkspace)
  else
    Result := nil;
end;

procedure TMainForm.BindThemeActions;
begin
  FThemeActions[tmSystem] := ActThemeSystem;
  FThemeActions[tmLight] := ActThemeLight;
  FThemeActions[tmDark] := ActThemeDark;
  FThemeActions[ThemeMode].Checked := True;
end;

procedure TMainForm.SetupColors;
var
  I: Integer;
begin
  Color := Palette[tcWindow];
  FHeaderBar.Color := Palette[tcSurface];
  FStatusBar.Color := Palette[tcSurfaceAlt];
  FStatusBar.Font.Color := Palette[tcMuted];
  FStatusFile.Font.Color := Palette[tcText];
  FStatusInfo.Font.Color := Palette[tcMuted];
  FStatusPos.Font.Color := Palette[tcMuted];
  for I := 0 to TabControl.PageCount - 1 do
    TabControl.Pages[I].Color := Palette[tcSurface];
  FEnvironmentSelector.Combo.Color := Palette[tcSurface];
  FEnvironmentSelector.Combo.Font.Color := Palette[tcText];
  FHeaderBar.Invalidate;
  for I := 0 to FButtons.Count - 1 do
    TFlatButton(FButtons[I]).Invalidate;
  if IsDarkTheme then
    FThemeButton.SetText('Light theme')
  else
    FThemeButton.SetText('Dark theme');
  FThemeButton.Left := FHeaderBar.ClientWidth - FThemeButton.Width - Scale96ToForm(8);
  FTabStrip.Invalidate;
  StyleNativeWindow(Self, True);
end;

procedure TMainForm.ApplyTheme;
var
  I: Integer;
  Workspace: THttpWorkspace;
begin
  SetupColors;
  for I := 0 to TabControl.PageCount - 1 do
  begin
    Workspace := GetWorkspace(I);
    if Assigned(Workspace) then
      Workspace.ApplyTheme;
  end;
end;

procedure TMainForm.SetThemeMode(AMode: TThemeMode);
begin
  ThemeMode := AMode;
  FThemeActions[AMode].Checked := True;
  SaveThemeMode;
  FAppliedDark := IsDarkTheme;
  // short cross-fade from the colours on screen to the new ones
  FFadeFrom := Palette;
  FFadeTo := TargetPalette;
  FFadeStep := 0;
  FFadeTimer.Enabled := True;
end;

procedure TMainForm.FadeTick(Sender: TObject);
const
  Steps = 6;
begin
  Inc(FFadeStep);
  if FFadeStep >= Steps then
    FFadeTimer.Enabled := False;
  Palette := MixPalette(FFadeFrom, FFadeTo, FFadeStep, Steps);
  ApplyTheme;
end;

procedure TMainForm.ThemeButtonClick(Sender: TObject);
begin
  if IsDarkTheme then
    SetThemeMode(tmLight)
  else
    SetThemeMode(tmDark);
end;

procedure TMainForm.ActViewThemeExecute(Sender: TObject);
begin
  SetThemeMode(TThemeMode(TAction(Sender).Tag));
end;

procedure TMainForm.HandleShow(Sender: TObject);
begin
  ApplyTheme; // native handles exist now
end;

procedure TMainForm.HandleActivate(Sender: TObject);
begin
  // follow a system theme change made while the application was in the background
  if (ThemeMode = tmSystem) and (IsDarkTheme <> FAppliedDark) then
    SetThemeMode(tmSystem);
end;

procedure TMainForm.ActiveControlChanged(Sender: TObject; LastControl: TControl);
var
  Workspace: THttpWorkspace;
begin
  if csDestroying in ComponentState then Exit;
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.RefreshFocusCues;
end;

procedure TMainForm.HandleKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  Count: Integer;
begin
  // plain F6 belongs to "Run and Next"
  if (Key = VK_F6) and (ssCtrl in Shift) and (CurrentWorkspace <> nil) then
    CurrentWorkspace.FocusNextPane(ssShift in Shift)
  else if (Key = VK_TAB) and (ssCtrl in Shift) and (TabControl.PageCount > 1) then
  begin
    Count := TabControl.PageCount;
    if ssShift in Shift then
      TabControl.ActivePageIndex := (TabControl.ActivePageIndex + Count - 1) mod Count
    else
      TabControl.ActivePageIndex := (TabControl.ActivePageIndex + 1) mod Count;
    TabControlChange(TabControl);
  end
  else if (Key = VK_F) and (Shift = [ssCtrl]) and (CurrentWorkspace <> nil) then
    CurrentWorkspace.ShowSearch(False)
  else if (Key = VK_H) and (Shift = [ssCtrl]) and (CurrentWorkspace <> nil) then
    CurrentWorkspace.ShowSearch(True)
  else if (Key = VK_ESCAPE) and (Shift = []) and (CurrentWorkspace <> nil) then
  begin
    if not CurrentWorkspace.CloseSearch then Exit;
  end
  else if (Key = VK_F3) and (CurrentWorkspace <> nil) then
    CurrentWorkspace.FindAgain(ssShift in Shift)
  else if (Key = VK_T) and (Shift = [ssCtrl, ssShift]) then
    ThemeButtonClick(nil)
  else
    Exit;
  Key := 0;
end;

procedure TMainForm.CreateNewWorkspace;
var
  TabSheet: TTabSheet;
  Workspace: THttpWorkspace;
begin
  TabSheet := TTabSheet.Create(TabControl);
  TabSheet.PageControl := TabControl;
  TabSheet.Caption := 'New File';
  
  Workspace := THttpWorkspace.Create(TabSheet);
  Workspace.MainPanel.Parent := TabSheet;
  Workspace.WorkingDirectories := FWorkingDirectories;
  Workspace.OnModifiedChanged := @OnWorkspaceModified;
  Workspace.OnStatusChanged := @OnWorkspaceStatus;
  Workspace.OnError := @OnWorkspaceError;
  Workspace.SetExplorerPopup(ExplorerPopup);
  Workspace.SetLogPopup(LogPopup);
  
  Workspace.ShowExplorer(FExplorerVisible);
  Workspace.ShowInspector(FInspectorVisible);
  Workspace.ShowDebugPanel(FDebugVisible);
  
  Workspace.CreateNew;
  TabSheet.Color := Palette[tcSurface];
  
  TabControl.ActivePage := TabSheet;
  UpdateActions;
  UpdateStatusBar;
end;

function TMainForm.GetCurrentWorkspace: THttpWorkspace;
var
  TabSheet: TTabSheet;
  I: Integer;
begin
  Result := nil;
  TabSheet := TabControl.ActivePage;
  if Assigned(TabSheet) then
  begin
    for I := 0 to TabSheet.ComponentCount - 1 do
    begin
      if TabSheet.Components[I] is THttpWorkspace then
      begin
        Result := THttpWorkspace(TabSheet.Components[I]);
        Break;
      end;
    end;
  end;
end;

function TMainForm.GetWorkspace(AIndex: Integer): THttpWorkspace;
var
  TabSheet: TTabSheet;
  I: Integer;
begin
  Result := nil;
  if (AIndex >= 0) and (AIndex < TabControl.PageCount) then
  begin
    TabSheet := TabControl.Pages[AIndex];
    for I := 0 to TabSheet.ComponentCount - 1 do
    begin
      if TabSheet.Components[I] is THttpWorkspace then
      begin
        Result := THttpWorkspace(TabSheet.Components[I]);
        Break;
      end;
    end;
  end;
end;

procedure TMainForm.UpdateActions;
var
  Workspace: THttpWorkspace;
  HasFile: Boolean;
  HasRequests, CanExecute: Boolean;
  HttpFile: THttpFile;
begin
  Workspace := CurrentWorkspace;
  HasFile := Assigned(Workspace);
  HttpFile := nil;
  if HasFile then
    HttpFile := Workspace.ParserWrapper.GetHttpFile;
  HasRequests := HasFile and Assigned(HttpFile) and
    (Length(HttpFile.Endpoints) > 0);
  CanExecute := HasRequests and not Workspace.IsExecuting;
  
  ActToolsWorkDir.Enabled := HasFile;
  ActToolsWorkDirReset.Enabled := HasFile and (Workspace.WorkingDirectory <> '');
  
  // File actions
  ActFileSave.Enabled := HasFile and Workspace.Modified;
  ActFileSaveAs.Enabled := HasFile;
  ActFileClose.Enabled := HasFile;
  
  // Edit actions
  ActEditUndo.Enabled := HasFile and Workspace.Editor.CanUndo;
  ActEditRedo.Enabled := HasFile and Workspace.Editor.CanRedo;
  ActEditCut.Enabled := HasFile and Workspace.Editor.SelAvail;
  ActEditCopy.Enabled := HasFile and Workspace.Editor.SelAvail;
  ActEditPaste.Enabled := HasFile and Workspace.Editor.CanPaste;
  ActEditFind.Enabled := HasFile;
  ActEditReplace.Enabled := HasFile;
  ActEditFormat.Enabled := HasFile and not Workspace.IsExecuting;
  ActEditDuplicateLine.Enabled := HasFile;
  ActEditMoveLineUp.Enabled := HasFile;
  ActEditMoveLineDown.Enabled := HasFile;
  ActEditComplete.Enabled := HasFile;
  ActEditExpand.Enabled := HasFile;
  ActLogClear.Enabled := HasFile;
  
  // Request actions
  // Run is enabled only when the editor cursor is inside an endpoint block.
  // This ensures the button reflects exactly what WILL be executed and
  // correctly goes dark when the cursor is in the variable section or
  // between endpoints.
  ActRequestRun.Enabled := CanExecute and (Workspace.GetEndpointIndexAtCursor >= 0);
  ActRequestRunAndNext.Enabled := CanExecute and
    (Workspace.GetEndpointIndexAtCursor >= 0);
  ActRequestRunAll.Enabled := CanExecute;
  ActRequestStop.Enabled := HasFile and Workspace.CanStop;
  ActRequestNext.Enabled := HasRequests and Workspace.CanSelectAdjacentRequest(ndNext);
  ActRequestPrev.Enabled := HasRequests and Workspace.CanSelectAdjacentRequest(ndPrevious);
  
  UpdateResponseActions;
  
  // Export actions
  ActFileGenerate.Enabled := HasRequests;
  ActFileGenerateCurl.Enabled := HasRequests;
  ActFileGenerateCurlBatch.Enabled := HasRequests;
  ActFileExportPostman.Enabled := HasRequests;
  ActRequestCopyCurl.Enabled := HasRequests and (Workspace.GetEndpointIndexAtCursor >= 0);
  ActRequestCopyCurlWindows.Enabled := ActRequestCopyCurl.Enabled;
  
  // tab captions and checked states are painted by our own controls
  if Assigned(FTabStrip) then
    FTabStrip.Invalidate;
end;

procedure TMainForm.UpdateResponseActions;
var
  Response: TResponseSnapshot;
begin
  Response := Default(TResponseSnapshot);
  if Assigned(CurrentWorkspace) then
    Response := CurrentWorkspace.ShownResponse;
  
  ActResponseSave.Enabled := not Response.IsEmpty;
  ActResponseSaveBody.Enabled := Response.Body <> '';
  ActResponseCopy.Enabled := not Response.IsEmpty;
  ActResponseCopyBody.Enabled := Response.HasTextBody;
  ActResponseCopyHeaders.Enabled := Response.Headers <> '';
end;

procedure TMainForm.UpdateStatusBar;
var
  Workspace: THttpWorkspace;
  StatusText: string;
  HttpFile: THttpFile;
  Errors: THttpParseErrorList;
begin
  SyncEnvironment;
  Workspace := CurrentWorkspace;
  
  if Assigned(Workspace) then
  begin
    // File name
    if Workspace.FilePath <> '' then
      FStatusFile.Caption := ExtractFileName(Workspace.FilePath)
    else
      FStatusFile.Caption := 'Untitled';
      
    if Workspace.Modified then
      FStatusFile.Caption := FStatusFile.Caption + ' *';
    
    // Status
    if Workspace.IsExecuting then
      StatusText := Workspace.ExecutionStatus
    else
    begin
      HttpFile := Workspace.ParserWrapper.GetHttpFile;
      Errors := Workspace.ParserWrapper.GetErrors;
      if Assigned(HttpFile) then
      begin
        StatusText := Format('%d request(s)', [Length(HttpFile.Endpoints)]);
        if Assigned(Errors) and (Errors.ErrorCount > 0) then
          StatusText := StatusText + Format(', %d error(s)', [Errors.ErrorCount]);
      end
      else
        StatusText := 'Ready';
    end;
      
    FStatusInfo.Caption := StatusText;
    
    // Line and column
    FStatusPos.Caption := Format('Ln %d, Col %d', 
      [Workspace.Editor.CaretY, Workspace.Editor.CaretX]);
  end
  else
  begin
    FStatusFile.Caption := '';
    FStatusInfo.Caption := '';
    FStatusPos.Caption := '';
  end;
end;

procedure TMainForm.SyncEnvironment;
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if not Assigned(Workspace) then
    Exit;
  FEnvironmentSelector.ShowDirectory(Workspace.EnvironmentDirectory);
  Workspace.UseEnvironment(FEnvironmentSelector.Environment);
end;

procedure TMainForm.EnvironmentChanged(Sender: TObject);
begin
  SyncEnvironment;
  UpdateActions;
  UpdateStatusBar;
end;

procedure TMainForm.UpdateTabCaption(AWorkspace: THttpWorkspace);
var
  I: Integer;
  Title: string;
begin
  if AWorkspace.FilePath <> '' then
    Title := ExtractFileName(AWorkspace.FilePath)
  else
    Title := 'New File';
  if AWorkspace.Modified then
    Title := Title + ' *';
  if AWorkspace.IsExecuting then
    Title := Title + ' (running)';
  for I := 0 to TabControl.PageCount - 1 do
    if GetWorkspace(I) = AWorkspace then
    begin
      // assigned only on change: the timer of a run calls this repeatedly
      if TabControl.Pages[I].Caption <> Title then
        TabControl.Pages[I].Caption := Title;
      Break;
    end;
end;

procedure TMainForm.OnWorkspaceModified(ASender: TObject);
begin
  if ASender is THttpWorkspace then
    UpdateTabCaption(THttpWorkspace(ASender));
  UpdateActions;
  UpdateStatusBar;
end;

procedure TMainForm.OnWorkspaceStatus(ASender: TObject);
begin
  if ASender is THttpWorkspace then
    UpdateTabCaption(THttpWorkspace(ASender));
  UpdateActions;
  UpdateStatusBar;
end;

procedure TMainForm.OnWorkspaceError(ASender: TObject; const AMessage: string);
var
  Msg: string;
begin
  Msg := AMessage;
  // a run can fail while another document is in front
  if (ASender <> CurrentWorkspace) and (ASender is THttpWorkspace) and
     (THttpWorkspace(ASender).FilePath <> '') then
    Msg := ExtractFileName(THttpWorkspace(ASender).FilePath) + ': ' + Msg;
  MessageDlg('Error', Msg, mtError, [mbOK], 0);
end;

function TMainForm.PromptSaveChanges(AWorkspace: THttpWorkspace): Boolean;
var
  Res: TModalResult;
  FileName: string;
begin
  Result := True;
  
  if AWorkspace.FilePath <> '' then
    FileName := ExtractFileName(AWorkspace.FilePath)
  else
    FileName := 'Untitled';
  
  Res := MessageDlg('Save Changes',
    Format('Do you want to save changes to "%s"?', [FileName]),
    mtConfirmation, [mbYes, mbNo, mbCancel], 0);
  
  case Res of
    mrYes:
      begin
        if AWorkspace.FilePath <> '' then
          Result := AWorkspace.Save
        else
        begin
          SaveDialog.FileName := '';
          if SaveDialog.Execute then
            Result := SaveWorkspace(AWorkspace, SaveDialog.FileName)
          else
            Result := False;
        end;
      end;
    mrNo:
      Result := True;
    mrCancel:
      Result := False;
  end;
end;

procedure TMainForm.CloseWorkspace(AIndex: Integer);
var
  TabSheet: TTabSheet;
begin
  if (AIndex >= 0) and (AIndex < TabControl.PageCount) then
  begin
    TabSheet := TabControl.Pages[AIndex];
    if GetWorkspace(AIndex) <> nil then
      GetWorkspace(AIndex).AbortExecution; // while its controls still exist
    TabSheet.Free;
    
    if TabControl.PageCount = 0 then
      CreateNewWorkspace;
      
    UpdateActions;
    UpdateStatusBar;
  end;
end;

// File Actions

procedure TMainForm.ActFileNewExecute(Sender: TObject);
begin
  CreateNewWorkspace;
end;

procedure TMainForm.ActFileOpenExecute(Sender: TObject);
begin
  if OpenDialog.Execute then
    OpenFile(OpenDialog.FileName);
end;

procedure TMainForm.ActFileClearRecentExecute(Sender: TObject);
begin
  FRecentFiles.Clear;
end;

procedure TMainForm.OpenRecentFile(const AFileName: string);
begin
  if FileExists(AFileName) then
    OpenFile(AFileName)
  else
  begin
    MessageDlg('Open Recent', Format('"%s" no longer exists.', [AFileName]),
      mtWarning, [mbOK], 0);
    FRecentFiles.Remove(AFileName);
  end;
end;

procedure TMainForm.OpenFile(const AFileName: string);
var
  Workspace: THttpWorkspace;
  I: Integer;
begin
  for I := 0 to TabControl.PageCount - 1 do
  begin
    Workspace := GetWorkspace(I);
    if Assigned(Workspace) and (Workspace.FilePath <> '') and
       SameFileName(ExpandFileName(Workspace.FilePath), ExpandFileName(AFileName)) then
    begin
      TabControl.ActivePageIndex := I;
      TabControlChange(TabControl);
      FRecentFiles.Add(AFileName);
      Exit;
    end;
  end;

  // an untouched new tab is reused
  Workspace := CurrentWorkspace;
  if not (Assigned(Workspace) and (Workspace.FilePath = '') and
     not Workspace.Modified and not Workspace.IsExecuting and
     (Workspace.Editor.Lines.Count <= 3)) then
  begin
    CreateNewWorkspace;
    Workspace := CurrentWorkspace;
  end;
  Workspace.LoadFromFile(AFileName);
  FRecentFiles.Add(AFileName);
  UpdateActions;
  UpdateStatusBar;
end;

function TMainForm.SaveWorkspace(AWorkspace: THttpWorkspace;
  const AFileName: string): Boolean;
begin
  Result := AWorkspace.SaveToFile(AFileName);
  if Result then
    FRecentFiles.Add(AFileName);
end;

function TMainForm.CaptureSession: TSessionState;
var
  I, Count: Integer;
  Workspace: THttpWorkspace;
  Tab: TSessionTab;
begin
  Result := Default(TSessionState);
  Count := 0;
  SetLength(Result.Tabs, TabControl.PageCount);
  for I := 0 to TabControl.PageCount - 1 do
  begin
    Workspace := GetWorkspace(I);
    if not Assigned(Workspace) then
      Continue;
    Tab := Default(TSessionTab);
    Tab.FilePath := Workspace.FilePath;
    Tab.Modified := Workspace.Modified and (FDiscarded.IndexOf(Workspace) < 0);
    if Tab.Modified then
      Tab.Draft := Workspace.Editor.Lines.Text
    else if Tab.FilePath = '' then
      Continue; // an untouched or discarded new document: nothing to keep
    if I = TabControl.ActivePageIndex then
      Result.ActiveIndex := Count;
    Result.Tabs[Count] := Tab;
    Inc(Count);
  end;
  SetLength(Result.Tabs, Count);
end;

procedure TMainForm.RestoreSession;
var
  State: TSessionState;
  I: Integer;
  ActivePage: TTabSheet;
begin
  if not FSessionStore.Load(State) then
    Exit;
  ActivePage := nil;
  for I := 0 to High(State.Tabs) do
  begin
    // a saved file that was since deleted or moved has nothing to restore
    if not State.Tabs[I].Modified and not FileExists(State.Tabs[I].FilePath) then
      Continue;
    RestoreTab(State.Tabs[I]);
    if I = State.ActiveIndex then
      ActivePage := TabControl.ActivePage;
  end;
  if Assigned(ActivePage) then
    TabControl.ActivePage := ActivePage;
end;

procedure TMainForm.RestoreTab(const ATab: TSessionTab);
begin
  CreateNewWorkspace;
  try
    if ATab.Modified then
      CurrentWorkspace.RestoreDraft(ATab.FilePath, ATab.Draft)
    else
      CurrentWorkspace.LoadFromFile(ATab.FilePath);
  except
    on E: Exception do
    begin
      TabControl.ActivePage.Free;
      MessageDlg('Restore', Format('Could not reopen "%s": %s',
        [ATab.FilePath, E.Message]), mtWarning, [mbOK], 0);
    end;
  end;
end;

procedure TMainForm.ActFileSaveExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if not Assigned(Workspace) then
    Exit;
  
  if Workspace.FilePath <> '' then
    Workspace.Save
  else
    ActFileSaveAs.Execute;
end;

procedure TMainForm.ActFileSaveAsExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if not Assigned(Workspace) then
    Exit;
  
  if Workspace.FilePath <> '' then
    SaveDialog.FileName := Workspace.FilePath
  else
    SaveDialog.FileName := '';
  
  if SaveDialog.Execute then
  begin
    if SaveWorkspace(Workspace, SaveDialog.FileName) then
    begin
      TabControl.ActivePage.Caption := ExtractFileName(SaveDialog.FileName);
      UpdateActions;
      UpdateStatusBar;
    end;
  end;
end;

procedure TMainForm.ActFileCloseExecute(Sender: TObject);
begin
  if Assigned(CurrentWorkspace) then
    CloseTab(TabControl.ActivePageIndex);
end;

procedure TMainForm.CloseTab(AIndex: Integer);
var
  Workspace: THttpWorkspace;
begin
  Workspace := GetWorkspace(AIndex);
  if not Assigned(Workspace) then
    Exit;
  if Workspace.Modified and not PromptSaveChanges(Workspace) then
    Exit;
  CloseWorkspace(AIndex);
  FTabStrip.Invalidate;
end;

{ images/close.png beside the program replaces the drawn close icon }
procedure TMainForm.LoadCloseIcon;
var
  FileName: string;
  Picture: TPicture;
begin
  FileName := ExtractFilePath(Application.ExeName) + 'images' + PathDelim + 'close.png';
  if not FileExists(FileName) then
    Exit;
  Picture := TPicture.Create;
  try
    Picture.LoadFromFile(FileName);
    FTabStrip.CloseIcon := TBitmapCloseIcon.Create(Picture.Graphic);
  finally
    Picture.Free;
  end;
end;

procedure TMainForm.ActFileExitExecute(Sender: TObject);
begin
  Close;
end;

// Edit Actions

procedure TMainForm.ActEditUndoExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.Editor.Undo;
end;

procedure TMainForm.ActEditRedoExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.Editor.Redo;
end;

procedure TMainForm.RunEditorCommand(ACommand: TSynEditorCommand);
begin
  if CurrentWorkspace <> nil then
    CurrentWorkspace.Editor.CommandProcessor(ACommand, '', nil);
end;

procedure TMainForm.ActEditDuplicateLineExecute(Sender: TObject);
begin
  RunEditorCommand(ecDuplicateLine);
end;

procedure TMainForm.ActEditCompleteExecute(Sender: TObject);
begin
  RunEditorCommand(ecSynCompletionExecute);
end;

procedure TMainForm.ActEditExpandExecute(Sender: TObject);
begin
  RunEditorCommand(ecAutoCompletion);
end;

procedure TMainForm.ActEditMoveLineUpExecute(Sender: TObject);
begin
  RunEditorCommand(ecMoveLineUp);
end;

procedure TMainForm.ActEditMoveLineDownExecute(Sender: TObject);
begin
  if CurrentWorkspace <> nil then
    MoveLineDown(CurrentWorkspace.Editor);
end;

procedure TMainForm.ActEditCutExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.Editor.CutToClipboard;
end;

procedure TMainForm.ActEditCopyExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.Editor.CopyToClipboard;
end;

procedure TMainForm.ActEditPasteExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.Editor.PasteFromClipboard;
end;

procedure TMainForm.ActEditFindExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
  begin
    Workspace.ShowSearch(False);
  end;
end;

procedure TMainForm.ActEditReplaceExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.ShowSearch(True);
end;

procedure TMainForm.ActEditFormatExecute(Sender: TObject);
var
  Command: TFormatDocumentCommand;
begin
  if not Assigned(CurrentWorkspace) then
    Exit;
  Command := TFormatDocumentCommand.Create;
  try
    Command.Execute(CurrentWorkspace);
  finally
    Command.Free;
  end;
end;

// Export Actions

procedure TMainForm.ActFileGenerateCurlExecute(Sender: TObject);
begin
  FCodeExporter.Generate(CurrentExportContext, TCurlGenerator);
end;

procedure TMainForm.ActFileGenerateCurlBatchExecute(Sender: TObject);
begin
  FCodeExporter.Generate(CurrentExportContext, TCurlBatchGenerator);
end;

procedure TMainForm.ActFileExportPostmanExecute(Sender: TObject);
begin
  FCodeExporter.Generate(CurrentExportContext, TPostmanCollectionGenerator);
end;

procedure TMainForm.ActRequestCopyCurlExecute(Sender: TObject);
begin
  if Sender = ActRequestCopyCurlWindows then
    FCodeExporter.CopyAsCurl(CurrentExportContext, TWindowsCurlCommandBuilder)
  else
    FCodeExporter.CopyAsCurl(CurrentExportContext, TCurlCommandBuilder);
end;

procedure TMainForm.ActExplorerCopyCurlExecute(Sender: TObject);
var
  Context: IExportContext;
begin
  if CurrentWorkspace = nil then
    Exit;
  Context := TExplorerExportContext.Create(CurrentWorkspace);
  if Sender = ActExplorerCopyCurlWindows then
    FCodeExporter.CopyAsCurl(Context, TWindowsCurlCommandBuilder)
  else
    FCodeExporter.CopyAsCurl(Context, TCurlCommandBuilder);
end;

procedure TMainForm.ExplorerPopupPopup(Sender: TObject);
begin
  ActExplorerCopyCurl.Enabled := (CurrentWorkspace <> nil) and
    (CurrentWorkspace.ExplorerEndpointIndex >= 0);
  ActExplorerCopyCurlWindows.Enabled := ActExplorerCopyCurl.Enabled;
end;

procedure TMainForm.ActLogCopyExecute(Sender: TObject);
begin
  if CurrentWorkspace <> nil then
    CurrentWorkspace.CopyLog;
end;

procedure TMainForm.ActLogClearExecute(Sender: TObject);
begin
  if CurrentWorkspace <> nil then
    CurrentWorkspace.ClearLog;
end;

// Request Actions

procedure TMainForm.ActRequestRunExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if not Assigned(Workspace) then
    Exit;

  // Re-parse before execution to ensure we have the latest source.
  Workspace.Parse;

  // ExecuteCurrentRequest will automatically use the current cursor position
  // in FEditor to determine which endpoint to run.
  Workspace.ExecuteCurrentRequest;
end;

procedure TMainForm.ActRequestRunAndNextExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if not Assigned(Workspace) then
    Exit;

  // Re-parse before execution to ensure we have the latest source.
  Workspace.Parse;

  // ExecuteCurrentRequest(True) will automatically use the current cursor position
  // in FEditor to determine which endpoint to run.
  Workspace.ExecuteCurrentRequest(True);
end;

procedure TMainForm.ActRequestRunAllExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
  begin
    Workspace.Parse;
    Workspace.ExecuteAllRequests;
  end;
end;

procedure TMainForm.ActRequestStopExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.StopExecution;
end;

procedure TMainForm.ActRequestNextExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.SelectAdjacentRequest(ndNext);
end;

procedure TMainForm.ActRequestPrevExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := CurrentWorkspace;
  if Assigned(Workspace) then
    Workspace.SelectAdjacentRequest(ndPrevious);
end;

// Response Actions

procedure TMainForm.ExportResponse(AExport: TResponseExport);
begin
  if not Assigned(CurrentWorkspace) then
    Exit;
  try
    AExport(CurrentWorkspace.ShownResponse);
  except
    on E: Exception do
    begin
      CurrentWorkspace.Log('Response export failed: ' + E.Message, hsError);
      OnWorkspaceError(CurrentWorkspace, 'Response export failed: ' + E.Message);
    end;
  end;
end;

procedure TMainForm.ActResponseSaveExecute(Sender: TObject);
begin
  ExportResponse(@FResponseExporter.SaveResponse);
end;

procedure TMainForm.ActResponseSaveBodyExecute(Sender: TObject);
begin
  ExportResponse(@FResponseExporter.SaveBody);
end;

procedure TMainForm.ActResponseCopyExecute(Sender: TObject);
begin
  ExportResponse(@FResponseExporter.CopyResponse);
end;

procedure TMainForm.ActResponseCopyBodyExecute(Sender: TObject);
begin
  ExportResponse(@FResponseExporter.CopyBody);
end;

procedure TMainForm.ActResponseCopyHeadersExecute(Sender: TObject);
begin
  ExportResponse(@FResponseExporter.CopyHeaders);
end;

// View Actions

procedure TMainForm.ActViewExplorerExecute(Sender: TObject);
var
  I: Integer;
  Workspace: THttpWorkspace;
begin
  FExplorerVisible := not FExplorerVisible;
  ActViewExplorer.Checked := FExplorerVisible;
  
  for I := 0 to TabControl.PageCount - 1 do
  begin
    Workspace := GetWorkspace(I);
    if Assigned(Workspace) then
      Workspace.ShowExplorer(FExplorerVisible);
  end;
  SetupColors;
end;

procedure TMainForm.ActViewInspectorExecute(Sender: TObject);
var
  I: Integer;
  Workspace: THttpWorkspace;
begin
  FInspectorVisible := not FInspectorVisible;
  ActViewInspector.Checked := FInspectorVisible;
  
  for I := 0 to TabControl.PageCount - 1 do
  begin
    Workspace := GetWorkspace(I);
    if Assigned(Workspace) then
      Workspace.ShowInspector(FInspectorVisible);
  end;
  SetupColors;
end;

procedure TMainForm.ActViewDebugExecute(Sender: TObject);
var
  I: Integer;
  Workspace: THttpWorkspace;
begin
  FDebugVisible := not FDebugVisible;
  ActViewDebug.Checked := FDebugVisible;
  
  for I := 0 to TabControl.PageCount - 1 do
  begin
    Workspace := GetWorkspace(I);
    if Assigned(Workspace) then
      Workspace.ShowDebugPanel(FDebugVisible);
  end;
  SetupColors;
end;

procedure TMainForm.ActViewResetExecute(Sender: TObject);
var
  I: Integer;
  Workspace: THttpWorkspace;
begin
  FExplorerVisible := True;
  FInspectorVisible := True;
  FDebugVisible := True;
  ActViewExplorer.Checked := True;
  ActViewInspector.Checked := True;
  ActViewDebug.Checked := True;
  
  for I := 0 to TabControl.PageCount - 1 do
  begin
    Workspace := GetWorkspace(I);
    if Assigned(Workspace) then
    begin
      Workspace.ShowExplorer(True);
      Workspace.ShowInspector(True);
      Workspace.ShowDebugPanel(True);
    end;
  end;
  SetupColors;
end;

// Tools Actions

procedure TMainForm.ActToolsEnvExecute(Sender: TObject);
begin
  if not Assigned(CurrentWorkspace) then
    Exit;
  with TEnvironmentDialog.Create(Self, CurrentWorkspace.EnvironmentDirectory) do
  try
    ShowModal;
  finally
    Free;
  end;
  FEnvironmentSelector.Reload;
  CurrentWorkspace.Parse; // the values may have changed
end;

procedure TMainForm.ActToolsWorkDirExecute(Sender: TObject);
var
  Chosen: string;
begin
  if not Assigned(CurrentWorkspace) or
     not SelectDirectory('Working Directory', CurrentWorkspace.EnvironmentDirectory, Chosen) then
    Exit;
  CurrentWorkspace.UseWorkingDirectory(Chosen);
  UpdateActions;
  UpdateStatusBar;
end;

procedure TMainForm.ActToolsWorkDirResetExecute(Sender: TObject);
begin
  if not Assigned(CurrentWorkspace) then
    Exit;
  CurrentWorkspace.UseWorkingDirectory('');
  UpdateActions;
  UpdateStatusBar;
end;

procedure TMainForm.ActToolsDiagExecute(Sender: TObject);
var
  Workspace: THttpWorkspace;
  Msg: string;
  HttpFile: THttpFile;
  Errors: THttpParseErrorList;
begin
  Workspace := CurrentWorkspace;
  HttpFile := nil;
  Errors := nil;
  if Assigned(Workspace) then
  begin
    HttpFile := Workspace.ParserWrapper.GetHttpFile;
    Errors := Workspace.ParserWrapper.GetErrors;
  end;
  
  if Assigned(HttpFile) and Assigned(Errors) then
  begin
    Msg := Format('Parser Diagnostics:' + LineEnding +
      'Endpoints: %d' + LineEnding +
      'Variables: %d' + LineEnding +
      'Errors: %d' + LineEnding +
      'Warnings: %d',
      [Length(HttpFile.Endpoints),
       Length(HttpFile.Variables),
       Errors.ErrorCount,
       Errors.WarningCount]);
    ShowMessage(Msg);
  end;
end;

procedure TMainForm.ActToolsPrefsExecute(Sender: TObject);
begin
  ShowMessage('Preferences dialog - To be implemented');
end;

// Help Actions

procedure TMainForm.ActHelpDocsExecute(Sender: TObject);
begin
  ShowMessage('Documentation - To be implemented');
end;

procedure TMainForm.ActHelpAboutExecute(Sender: TObject);
begin
  ShowMessage('HTTP File Client' + LineEnding + LineEnding +
    'A modern REST client for .http files' + LineEnding +
    'Built with FreePascal and Lazarus LCL');
end;

procedure TMainForm.TabControlChange(Sender: TObject);
begin
  UpdateActions;
  UpdateStatusBar;
end;

end.
