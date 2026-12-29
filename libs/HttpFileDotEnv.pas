{ HttpFileDotEnv - key/value store filled from one or more .env files.
  A file loaded later overrides the keys of the files loaded before it. }
unit HttpFileDotEnv;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
{$H+}

interface

uses
  SysUtils, Classes;

type
  TDotEnvStore = class
  private
    FKeys: TStringList;
    FValues: TStringList;
    procedure ParseLine(const ALine: string);
    procedure Put(const AKey, AValue: string);
    procedure LoadFile(const APath: string);
  public
    constructor Create;
    destructor Destroy; override;
    { loads ".env", then ".env.<name>" for each name; missing files are skipped.
      A name such as "Development" falls back to ".env.development". }
    procedure Load(const ADirectory: string; const AEnvironments: array of string);
    function TryGetValue(const AName: string; out AValue: string): Boolean;
  end;

implementation

constructor TDotEnvStore.Create;
begin
  inherited Create;
  FKeys := TStringList.Create;
  FKeys.CaseSensitive := True;
  FValues := TStringList.Create;
end;

destructor TDotEnvStore.Destroy;
begin
  FValues.Free;
  FKeys.Free;
  inherited Destroy;
end;

procedure TDotEnvStore.Load(const ADirectory: string; const AEnvironments: array of string);
var
  Base, Path: string;
  I: Integer;
begin
  FKeys.Clear;
  FValues.Clear;
  Base := '.env';
  if ADirectory <> '' then
    Base := IncludeTrailingPathDelimiter(ADirectory) + Base;
  LoadFile(Base);
  for I := Low(AEnvironments) to High(AEnvironments) do
  begin
    Path := Base + '.' + AEnvironments[I];
    if not FileExists(Path) then
      Path := Base + '.' + LowerCase(AEnvironments[I]);
    LoadFile(Path);
  end;
end;

procedure TDotEnvStore.LoadFile(const APath: string);
var
  Lines: TStringList;
  I: Integer;
begin
  if not FileExists(APath) then
    Exit;
  Lines := TStringList.Create;
  try
    {$IFDEF FPC}
    Lines.LoadFromFile(APath);
    {$ELSE}
    Lines.LoadFromFile(APath, TEncoding.UTF8);
    {$ENDIF}
    for I := 0 to Lines.Count - 1 do
      ParseLine(Lines[I]);
  finally
    Lines.Free;
  end;
end;

procedure TDotEnvStore.ParseLine(const ALine: string);
var
  Line, Key, Val: string;
  P: Integer;
begin
  Line := Trim(ALine);
  if (Line = '') or (Line[1] = '#') then
    Exit;
  if LowerCase(Copy(Line, 1, 7)) = 'export ' then
    Line := Trim(Copy(Line, 8, MaxInt));
  P := Pos('=', Line);
  if P < 2 then
    Exit;
  Key := Trim(Copy(Line, 1, P - 1));
  Val := Trim(Copy(Line, P + 1, MaxInt));
  if (Length(Val) >= 2) and ((Val[1] = '"') or (Val[1] = '''')) and
     (Val[Length(Val)] = Val[1]) then
    Val := Copy(Val, 2, Length(Val) - 2)
  else
  begin
    P := Pos(' #', Val);
    if P > 0 then
      Val := TrimRight(Copy(Val, 1, P - 1));
  end;
  Put(Key, Val);
end;

procedure TDotEnvStore.Put(const AKey, AValue: string);
var
  Idx: Integer;
begin
  Idx := FKeys.IndexOf(AKey);
  if Idx >= 0 then
    FValues[Idx] := AValue
  else
  begin
    FKeys.Add(AKey);
    FValues.Add(AValue);
  end;
end;

function TDotEnvStore.TryGetValue(const AName: string; out AValue: string): Boolean;
var
  Idx: Integer;
begin
  Idx := FKeys.IndexOf(AName);
  Result := Idx >= 0;
  if Result then
    AValue := FValues[Idx]
  else
    AValue := '';
end;

end.
