(* DotEnvValues - the merged variables of one or more dotenv files.
   Same syntax as the $dotenv loader of HttpFileFunctions. *)
unit DotEnvValues;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes;

type
  TDotEnvValues = class
  private
    FNames: TStringList;
    FValues: TStringList;
    procedure AddLine(const ALine: string);
    procedure Put(const AName, AValue: string);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    { adds the variables of a file, overriding earlier ones; a missing file is ignored }
    procedure Load(const AFileName: string);
    { '' when unknown }
    function ValueOf(const AName: string): string;
  end;

implementation

constructor TDotEnvValues.Create;
begin
  inherited Create;
  FNames := TStringList.Create;
  FNames.CaseSensitive := True;
  FValues := TStringList.Create;
end;

destructor TDotEnvValues.Destroy;
begin
  FValues.Free;
  FNames.Free;
  inherited Destroy;
end;

procedure TDotEnvValues.Clear;
begin
  FNames.Clear;
  FValues.Clear;
end;

procedure TDotEnvValues.Load(const AFileName: string);
var
  Lines: TStringList;
  I: Integer;
begin
  if not FileExists(AFileName) then
    Exit;
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(AFileName);
    for I := 0 to Lines.Count - 1 do
      AddLine(Trim(Lines[I]));
  finally
    Lines.Free;
  end;
end;

procedure TDotEnvValues.AddLine(const ALine: string);
var
  Line, Value: string;
  P: Integer;
begin
  Line := ALine;
  if (Line = '') or (Line[1] = '#') then
    Exit;
  if SameText(Copy(Line, 1, 7), 'export ') then
    Line := Trim(Copy(Line, 8, MaxInt));
  P := Pos('=', Line);
  if P < 2 then
    Exit;
  Value := Trim(Copy(Line, P + 1, MaxInt));
  if (Length(Value) >= 2) and (Value[1] in ['"', '''']) and
     (Value[Length(Value)] = Value[1]) then
    Value := Copy(Value, 2, Length(Value) - 2)
  else if Pos(' #', Value) > 0 then
    Value := TrimRight(Copy(Value, 1, Pos(' #', Value) - 1));
  Put(Trim(Copy(Line, 1, P - 1)), Value);
end;

procedure TDotEnvValues.Put(const AName, AValue: string);
var
  Index: Integer;
begin
  Index := FNames.IndexOf(AName);
  if Index >= 0 then
    FValues[Index] := AValue
  else
  begin
    FNames.Add(AName);
    FValues.Add(AValue);
  end;
end;

function TDotEnvValues.ValueOf(const AName: string): string;
var
  Index: Integer;
begin
  Index := FNames.IndexOf(AName);
  if Index >= 0 then
    Result := FValues[Index]
  else
    Result := '';
end;

end.
