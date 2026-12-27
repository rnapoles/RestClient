(* RecentFiles - persisted most-recently-used list of file names. *)
unit RecentFiles;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

const
  MaxRecentFiles = 10;

type
  TRecentFiles = class
  private
    FItems: TStringList;
    FStorageFile: string;
    FOnChange: TNotifyEvent;
    function IndexOf(const AFileName: string): Integer;
    function GetCount: Integer;
    function GetItem(AIndex: Integer): string;
    procedure Changed;
  public
    constructor Create(const AStorageFile: string);
    destructor Destroy; override;
    procedure Add(const AFileName: string);
    procedure Remove(const AFileName: string);
    procedure Clear;
    property Count: Integer read GetCount;
    property Items[AIndex: Integer]: string read GetItem; default;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

constructor TRecentFiles.Create(const AStorageFile: string);
begin
  inherited Create;
  FStorageFile := AStorageFile;
  FItems := TStringList.Create;
  try
    if FileExists(FStorageFile) then
      FItems.LoadFromFile(FStorageFile);
  except
    on E: EStreamError do FItems.Clear; // an unreadable history is not fatal
  end;
  while FItems.Count > MaxRecentFiles do
    FItems.Delete(FItems.Count - 1);
end;

destructor TRecentFiles.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TRecentFiles.IndexOf(const AFileName: string): Integer;
begin
  for Result := 0 to FItems.Count - 1 do
    if SameFileName(FItems[Result], AFileName) then
      Exit;
  Result := -1;
end;

function TRecentFiles.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TRecentFiles.GetItem(AIndex: Integer): string;
begin
  Result := FItems[AIndex];
end;

procedure TRecentFiles.Add(const AFileName: string);
var
  FullName: string;
  Index: Integer;
begin
  FullName := ExpandFileName(AFileName);
  Index := IndexOf(FullName);
  if Index >= 0 then
    FItems.Delete(Index);
  FItems.Insert(0, FullName);
  if FItems.Count > MaxRecentFiles then
    FItems.Delete(FItems.Count - 1);
  Changed;
end;

procedure TRecentFiles.Remove(const AFileName: string);
var
  Index: Integer;
begin
  Index := IndexOf(ExpandFileName(AFileName));
  if Index < 0 then
    Exit;
  FItems.Delete(Index);
  Changed;
end;

procedure TRecentFiles.Clear;
begin
  FItems.Clear;
  Changed;
end;

procedure TRecentFiles.Changed;
begin
  try
    ForceDirectories(ExtractFilePath(FStorageFile));
    FItems.SaveToFile(FStorageFile);
  except
    on E: EStreamError do ; // the list still works for this run
  end;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

end.
