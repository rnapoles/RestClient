unit WorkspaceExportContext;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, HttpFileAST, HttpWorkspace, ExportContextIntf;

type
  { adapts a workspace to IExportContext }
  TWorkspaceExportContext = class(TInterfacedObject, IExportContext)
  private
    FWorkspace: THttpWorkspace;
  public
    constructor Create(AWorkspace: THttpWorkspace);
    function LoadFile: THttpFile; virtual;
    function SelectedIndex: Integer; virtual;
    function BaseName: string;
    function Directory: string;
    procedure Log(const AMessage: string; ASeverity: THttpSeverity);
  end;

implementation

constructor TWorkspaceExportContext.Create(AWorkspace: THttpWorkspace);
begin
  inherited Create;
  FWorkspace := AWorkspace;
end;

function TWorkspaceExportContext.LoadFile: THttpFile;
begin
  FWorkspace.Parse;
  Result := FWorkspace.ParserWrapper.HttpFile;
end;

function TWorkspaceExportContext.SelectedIndex: Integer;
begin
  Result := FWorkspace.GetEndpointIndexAtCursor;
end;

function TWorkspaceExportContext.BaseName: string;
begin
  Result := ChangeFileExt(ExtractFileName(FWorkspace.FilePath), '');
  if Result = '' then
    Result := 'requests';
end;

function TWorkspaceExportContext.Directory: string;
begin
  Result := ExtractFilePath(FWorkspace.FilePath);
end;

procedure TWorkspaceExportContext.Log(const AMessage: string; ASeverity: THttpSeverity);
begin
  FWorkspace.Log(AMessage, ASeverity);
end;

end.
