(* EnvironmentDirectoryLocator - the folder whose environment files apply.

  Searched in order: the start folder, each of its parents up to the root, and
  the application's working directory. The start folder is the chosen working
  directory, else the document's folder. *)
unit EnvironmentDirectoryLocator;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, EnvironmentCatalog;

type
  TEnvironmentDirectoryLocator = class
  private
    FCatalog: TEnvironmentCatalog;
    function HasEnvironmentFiles(const ADirectory: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    { the first folder with environment files, else the start folder }
    function Locate(const AWorkingDirectory, ADocumentDirectory: string): string;
  end;

implementation

constructor TEnvironmentDirectoryLocator.Create;
begin
  inherited Create;
  FCatalog := TEnvironmentCatalog.Create;
end;

destructor TEnvironmentDirectoryLocator.Destroy;
begin
  FCatalog.Free;
  inherited Destroy;
end;

function TEnvironmentDirectoryLocator.HasEnvironmentFiles(const ADirectory: string): Boolean;
var
  Files: TStringList;
begin
  Files := TStringList.Create;
  try
    FCatalog.ListFiles(ADirectory, Files);
    Result := Files.Count > 0;
  finally
    Files.Free;
  end;
end;

function TEnvironmentDirectoryLocator.Locate(const AWorkingDirectory,
  ADocumentDirectory: string): string;
var
  Start, Parent: string;
begin
  Start := AWorkingDirectory;
  if Start = '' then
    Start := ADocumentDirectory;
  if Start = '' then
    Start := GetCurrentDir;
  Start := IncludeTrailingPathDelimiter(ExpandFileName(Start));

  Result := Start;
  repeat
    if HasEnvironmentFiles(Result) then
      Exit;
    Parent := ExtractFilePath(ExcludeTrailingPathDelimiter(Result));
    // the root has no parent; a bare drive ("C:") is not a folder to search
    if (Parent = '') or (Parent = Result) or
       (Parent <> IncludeTrailingPathDelimiter(Parent)) then
      Break;
    Result := Parent;
  until False;

  Result := IncludeTrailingPathDelimiter(GetCurrentDir);
  if not HasEnvironmentFiles(Result) then
    Result := Start;
end;

end.
