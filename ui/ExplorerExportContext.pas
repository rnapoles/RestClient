unit ExplorerExportContext;

{$mode objfpc}{$H+}

interface

uses
  HttpFileAST, HttpWorkspace, WorkspaceExportContext;

type
  { export context of the request selected in the Request Explorer, not the one
    under the editor cursor }
  TExplorerExportContext = class(TWorkspaceExportContext)
  private
    FIndex: Integer;
    FSignature: string;
    function Signature(AEndpoint: TEndpoint): string;
    function Locate(AFile: THttpFile): Integer;
    function IsSelected(AFile: THttpFile; AIndex: Integer): Boolean;
  public
    constructor Create(AWorkspace: THttpWorkspace);
    function LoadFile: THttpFile; override;
    function SelectedIndex: Integer; override;
  end;

implementation

constructor TExplorerExportContext.Create(AWorkspace: THttpWorkspace);
var
  HttpFile: THttpFile;
begin
  inherited Create(AWorkspace);
  // remembered now: parsing the latest source rebuilds the tree and its selection
  FIndex := AWorkspace.ExplorerEndpointIndex;
  HttpFile := AWorkspace.ParserWrapper.HttpFile;
  if (FIndex >= 0) and (FIndex <= High(HttpFile.Endpoints)) then
    FSignature := Signature(HttpFile.Endpoints[FIndex])
  else
    FIndex := -1;
end;

function TExplorerExportContext.Signature(AEndpoint: TEndpoint): string;
begin
  Result := AEndpoint.Name + #10 + AEndpoint.Verb + #10 + AEndpoint.RawUrl;
end;

function TExplorerExportContext.IsSelected(AFile: THttpFile; AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex <= High(AFile.Endpoints)) and
    (Signature(AFile.Endpoints[AIndex]) = FSignature);
end;

{ the source may have been edited since the tree was built }
function TExplorerExportContext.Locate(AFile: THttpFile): Integer;
var
  I: Integer;
begin
  if FIndex < 0 then
    Exit(-1);
  if IsSelected(AFile, FIndex) then
    Exit(FIndex);
  for I := 0 to High(AFile.Endpoints) do
    if IsSelected(AFile, I) then
      Exit(I);
  Result := -1;
end;

function TExplorerExportContext.LoadFile: THttpFile;
begin
  Result := inherited LoadFile;
  FIndex := Locate(Result);
end;

function TExplorerExportContext.SelectedIndex: Integer;
begin
  Result := FIndex;
end;

end.
