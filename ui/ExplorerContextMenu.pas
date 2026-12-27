unit ExplorerContextMenu;

{$mode objfpc}{$H+}

interface

uses
  Classes, Menus, HttpWorkspace, ExportContextIntf, TextSinkIntf, ExportPromptIntf,
  CodeExportMenu;

type
  TWorkspaceSource = function: THttpWorkspace of object;

  { the popup menu of the Request Explorer, shared by all workspaces }
  TExplorerContextMenu = class(TComponent)
  private
    FWorkspace: TWorkspaceSource;
    FPopup: TPopupMenu;
    FExportMenu: TCodeExportMenu;
    function CurrentContext: IExportContext;
    procedure PopupOpening(Sender: TObject);
  public
    constructor Create(AOwner: TComponent; AWorkspace: TWorkspaceSource;
      const ASink: ITextSink; const APrompt: IExportPrompt); reintroduce;
    property Popup: TPopupMenu read FPopup;
  end;

implementation

uses
  ExplorerExportContext;

constructor TExplorerContextMenu.Create(AOwner: TComponent; AWorkspace: TWorkspaceSource;
  const ASink: ITextSink; const APrompt: IExportPrompt);
begin
  inherited Create(AOwner);
  FWorkspace := AWorkspace;
  FPopup := TPopupMenu.Create(Self);
  FPopup.OnPopup := @PopupOpening;
  FExportMenu := TCodeExportMenu.Create(Self, @CurrentContext, ASink, APrompt);
  FExportMenu.AttachCopyItems(FPopup.Items);
end;

function TExplorerContextMenu.CurrentContext: IExportContext;
var
  Workspace: THttpWorkspace;
begin
  Workspace := FWorkspace();
  if Workspace = nil then
    Result := nil
  else
    Result := TExplorerExportContext.Create(Workspace);
end;

procedure TExplorerContextMenu.PopupOpening(Sender: TObject);
var
  Workspace: THttpWorkspace;
begin
  Workspace := FWorkspace();
  FExportMenu.UpdateState(False, (Workspace <> nil) and not Workspace.IsExecuting and
    (Workspace.ExplorerEndpointIndex >= 0));
end;

end.
