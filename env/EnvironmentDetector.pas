(* EnvironmentDetector - the environment announced by the process variables. *)
unit EnvironmentDetector;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, StrUtils, EnvironmentName;

type
  TEnvironmentDetector = class
  private
    function Usable(const AVariable, AValue: string): string;
  protected
    { override to supply the variables from somewhere else }
    function ReadVariable(const AName: string): string; virtual;
  public
    { the first usable value, or '' }
    function Detect: string;
  end;

implementation

const
  { in priority order }
  Variables: array[0..9] of string = ('APP_ENV', 'NODE_ENV', 'RAILS_ENV',
    'RACK_ENV', 'SPRING_PROFILES_ACTIVE', 'ASPNETCORE_ENVIRONMENT',
    'DOTNET_ENVIRONMENT', 'MIX_ENV', 'DJANGO_SETTINGS_MODULE', 'MODE');

function TEnvironmentDetector.ReadVariable(const AName: string): string;
begin
  Result := GetEnvironmentVariable(AName);
end;

function TEnvironmentDetector.Usable(const AVariable, AValue: string): string;
var
  Candidate: string;
  I: Integer;
begin
  Result := '';
  if AVariable = 'SPRING_PROFILES_ACTIVE' then
  begin
    // comma list, the later profile wins
    for I := WordCount(AValue, [',']) downto 1 do
    begin
      Candidate := Trim(ExtractWord(I, AValue, [',']));
      if TEnvironmentName.IsValid(Candidate) then
        Exit(Candidate);
    end;
    Exit;
  end;

  Candidate := Trim(AValue);
  if AVariable = 'DJANGO_SETTINGS_MODULE' then
  begin
    Candidate := Copy(Candidate, LastDelimiter('.', Candidate) + 1, MaxInt);
    if Candidate = 'settings' then
      Exit;
  end;
  if TEnvironmentName.IsValid(Candidate) then
    Result := Candidate;
end;

function TEnvironmentDetector.Detect: string;
var
  Name: string;
begin
  for Name in Variables do
  begin
    Result := Usable(Name, ReadVariable(Name));
    if Result <> '' then
      Exit;
  end;
  Result := '';
end;

end.
