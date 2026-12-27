(* JsonSessionStore - keeps the session, drafts included, in one JSON file.
   A new file is written beside the old one and then swapped in, so a crash
   while saving does not leave only a half written session. *)
unit JsonSessionStore;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, jsonparser, SessionState, SessionStoreIntf;

type
  TJsonSessionStore = class(TInterfacedObject, ISessionStore)
  private
    FFileName: string;
    FLastWritten: string;
    function Serialize(const AState: TSessionState): string;
    procedure Deserialize(const AJson: string; out AState: TSessionState);
    procedure WriteSafely(const AText: string);
  public
    constructor Create(const AFileName: string);
    procedure Save(const AState: TSessionState);
    function Load(out AState: TSessionState): Boolean;
  end;

implementation

constructor TJsonSessionStore.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TJsonSessionStore.Serialize(const AState: TSessionState): string;
var
  Root, Item: TJSONObject;
  Tabs: TJSONArray;
  I: Integer;
begin
  Root := TJSONObject.Create;
  try
    Root.Add('active', AState.ActiveIndex);
    Tabs := TJSONArray.Create;
    Root.Add('tabs', Tabs);
    for I := 0 to High(AState.Tabs) do
    begin
      Item := TJSONObject.Create;
      Tabs.Add(Item);
      Item.Add('path', AState.Tabs[I].FilePath);
      Item.Add('modified', AState.Tabs[I].Modified);
      Item.Add('draft', AState.Tabs[I].Draft);
    end;
    Result := Root.AsJSON;
  finally
    Root.Free;
  end;
end;

procedure TJsonSessionStore.Deserialize(const AJson: string; out AState: TSessionState);
var
  Data: TJSONData;
  Root, Item: TJSONObject;
  Tabs: TJSONArray;
  I: Integer;
begin
  AState := Default(TSessionState);
  Data := GetJSON(AJson);
  try
    Root := Data as TJSONObject;
    AState.ActiveIndex := Root.Get('active', 0);
    Tabs := Root.Arrays['tabs'];
    SetLength(AState.Tabs, Tabs.Count);
    for I := 0 to Tabs.Count - 1 do
    begin
      Item := Tabs.Objects[I];
      AState.Tabs[I].FilePath := Item.Get('path', '');
      AState.Tabs[I].Modified := Item.Get('modified', False);
      AState.Tabs[I].Draft := Item.Get('draft', '');
    end;
  finally
    Data.Free;
  end;
end;

procedure TJsonSessionStore.WriteSafely(const AText: string);
var
  Stream: TFileStream;
  TempName: string;
begin
  ForceDirectories(ExtractFilePath(FFileName));
  TempName := FFileName + '.tmp';
  Stream := TFileStream.Create(TempName, fmCreate);
  try
    Stream.WriteBuffer(Pointer(AText)^, Length(AText));
  finally
    Stream.Free;
  end;
  // Windows cannot rename over an existing file; Load falls back to the .tmp
  if FileExists(FFileName) and not DeleteFile(FFileName) then
    raise EInOutError.CreateFmt('Cannot replace %s', [FFileName]);
  if not RenameFile(TempName, FFileName) then
    raise EInOutError.CreateFmt('Cannot write %s', [FFileName]);
end;

procedure TJsonSessionStore.Save(const AState: TSessionState);
var
  Text: string;
begin
  Text := Serialize(AState);
  if Text = FLastWritten then
    Exit;
  WriteSafely(Text);
  FLastWritten := Text;
end;

function TJsonSessionStore.Load(out AState: TSessionState): Boolean;
var
  Source: string;
  Lines: TStringList;
begin
  Result := False;
  AState := Default(TSessionState);
  Source := FFileName;
  if not FileExists(Source) then
    Source := FFileName + '.tmp';
  if not FileExists(Source) then
    Exit;
  Lines := TStringList.Create;
  try
    try
      Lines.LoadFromFile(Source);
      Deserialize(Lines.Text, AState);
      Result := True;
    except
      on E: Exception do
      begin
        // set it aside: the next autosave must not destroy its drafts
        AState := Default(TSessionState);
        DeleteFile(FFileName + '.bad');
        RenameFile(Source, FFileName + '.bad');
      end;
    end;
  finally
    Lines.Free;
  end;
end;

end.
