(* WorkingDirectoryStore - remembers the working directory chosen for each .http file. *)
unit WorkingDirectoryStore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TWorkingDirectoryStore = class
  private
    FItems: TStringList; // "file<TAB>directory"
    FStorageFile: string;
    procedure Save;
  public
    constructor Create(const AStorageFile: string);
    destructor Destroy; override;
    { '' when none was chosen }
    function DirectoryOf(const AFileName: string): string;
    { '' forgets the choice; an unnamed document is not remembered }
    procedure Put(const AFileName, ADirectory: string);
  end;

implementation

constructor TWorkingDirectoryStore.Create(const AStorageFile: string);
begin
  inherited Create;
  FStorageFile := AStorageFile;
  FItems := TStringList.Create;
  FItems.NameValueSeparator := #9;
  try
    if FileExists(FStorageFile) then
      FItems.LoadFromFile(FStorageFile);
  except
    on E: EStreamError do FItems.Clear; // unreadable choices are not fatal
  end;
end;

destructor TWorkingDirectoryStore.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TWorkingDirectoryStore.DirectoryOf(const AFileName: string): string;
begin
  if AFileName = '' then
    Result := ''
  else
    Result := FItems.Values[ExpandFileName(AFileName)];
end;

procedure TWorkingDirectoryStore.Put(const AFileName, ADirectory: string);
begin
  if (AFileName = '') or (DirectoryOf(AFileName) = ADirectory) then
    Exit;
  FItems.Values[ExpandFileName(AFileName)] := ADirectory; // '' removes the entry
  Save;
end;

procedure TWorkingDirectoryStore.Save;
begin
  try
    ForceDirectories(ExtractFilePath(FStorageFile));
    FItems.SaveToFile(FStorageFile);
  except
    on E: EStreamError do ; // the choice still works for this run
  end;
end;

end.
