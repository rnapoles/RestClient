(* EnvironmentCatalog - the environment files of a directory. *)
unit EnvironmentCatalog;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, EnvironmentName;

type
  TEnvironmentCatalog = class
  private
    function IsEnvironmentFile(const AName: string): Boolean;
  public
    { ".env" and ".env.*" file names, sorted; templates are left out }
    procedure ListFiles(const ADirectory: string; AFiles: TStrings);
    { the selectable environments, taken from ".env.<name>" }
    procedure ListEnvironments(const ADirectory: string; ANames: TStrings);
  end;

implementation

const
  BaseName = '.env';

function TEnvironmentCatalog.IsEnvironmentFile(const AName: string): Boolean;
begin
  Result := (AName = BaseName) or
    ((Copy(AName, 1, Length(BaseName) + 1) = BaseName + '.') and
     not SameText(AName, '.env.example') and not SameText(AName, '.env.sample'));
end;

procedure TEnvironmentCatalog.ListFiles(const ADirectory: string; AFiles: TStrings);
var
  Found: TSearchRec;
  Sorted: TStringList;
begin
  Sorted := TStringList.Create;
  try
    if FindFirst(IncludeTrailingPathDelimiter(ADirectory) + BaseName + '*',
      faAnyFile, Found) = 0 then
    try
      repeat
        if (Found.Attr and faDirectory = 0) and IsEnvironmentFile(Found.Name) then
          Sorted.Add(Found.Name);
      until FindNext(Found) <> 0;
    finally
      FindClose(Found);
    end;
    Sorted.Sort;
    AFiles.Assign(Sorted);
  finally
    Sorted.Free;
  end;
end;

procedure TEnvironmentCatalog.ListEnvironments(const ADirectory: string;
  ANames: TStrings);
var
  Files: TStringList;
  FileName, Name: string;
begin
  ANames.Clear;
  Files := TStringList.Create;
  try
    ListFiles(ADirectory, Files);
    for FileName in Files do
    begin
      Name := Copy(FileName, Length(BaseName) + 2, MaxInt);
      if TEnvironmentName.IsValid(Name) then
        ANames.Add(Name);
    end;
  finally
    Files.Free;
  end;
end;

end.
