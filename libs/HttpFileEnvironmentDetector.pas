{ HttpFileEnvironmentDetector - finds the active environment names (dev, testing,
  staging, prod, ...) in the well known variables of common frameworks.

  The first variable of EnvironmentVariableNames that holds a usable name wins.
  SPRING_PROFILES_ACTIVE may hold a comma separated list.
  DJANGO_SETTINGS_MODULE contributes its last segment ("app.settings.prod" -> "prod"). }
unit HttpFileEnvironmentDetector;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
{$H+}

interface

uses
  SysUtils, HttpFileEnvironmentReader;

const
  EnvironmentVariableNames: array[0..9] of string = (
    'APP_ENV', 'NODE_ENV', 'RAILS_ENV', 'RACK_ENV', 'SPRING_PROFILES_ACTIVE',
    'ASPNETCORE_ENVIRONMENT', 'DOTNET_ENVIRONMENT', 'MIX_ENV',
    'DJANGO_SETTINGS_MODULE', 'MODE');

type
  TEnvironmentNames = array of string;

  TEnvironmentDetector = class
  private
    FReader: IEnvironmentReader;
    function NamesFromVariable(const AVariable: string): TEnvironmentNames;
  public
    constructor Create(const AReader: IEnvironmentReader);
    { empty when no variable names an environment }
    function Detect: TEnvironmentNames;
    { splits "a,b" and drops names that are not safe inside a file name }
    class function ParseNames(const AValue: string): TEnvironmentNames;
  end;

implementation

{ only letters, digits, "_" and "-", so a value can never leave the directory }
function IsValidName(const AName: string): Boolean;
var
  I: Integer;
begin
  Result := AName <> '';
  for I := 1 to Length(AName) do
    case AName[I] of
      'a'..'z', 'A'..'Z', '0'..'9', '_', '-': ;
    else
      Result := False;
    end;
end;

function DjangoEnvironment(const AModule: string): string;
begin
  Result := Copy(AModule, LastDelimiter('.', AModule) + 1, MaxInt);
  if SameText(Result, 'settings') then
    Result := ''; // the default module does not name an environment
end;

constructor TEnvironmentDetector.Create(const AReader: IEnvironmentReader);
begin
  inherited Create;
  FReader := AReader;
end;

class function TEnvironmentDetector.ParseNames(const AValue: string): TEnvironmentNames;
var
  Rest, Name: string;
  P: Integer;
begin
  Result := nil;
  Rest := AValue;
  while Rest <> '' do
  begin
    P := Pos(',', Rest);
    if P = 0 then
      P := Length(Rest) + 1;
    Name := Trim(Copy(Rest, 1, P - 1));
    Delete(Rest, 1, P);
    if IsValidName(Name) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Name;
    end;
  end;
end;

function TEnvironmentDetector.NamesFromVariable(const AVariable: string): TEnvironmentNames;
var
  Value: string;
begin
  Value := Trim(FReader.GetValue(AVariable));
  if AVariable = 'DJANGO_SETTINGS_MODULE' then
    Value := DjangoEnvironment(Value);
  Result := ParseNames(Value);
end;

function TEnvironmentDetector.Detect: TEnvironmentNames;
var
  I: Integer;
begin
  Result := nil;
  for I := Low(EnvironmentVariableNames) to High(EnvironmentVariableNames) do
  begin
    Result := NamesFromVariable(EnvironmentVariableNames[I]);
    if Length(Result) > 0 then
      Exit;
  end;
end;

end.
