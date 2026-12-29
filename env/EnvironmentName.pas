(* EnvironmentName - the naming rule of environments ("dev", "staging", ...). *)
unit EnvironmentName;

{$mode objfpc}{$H+}

interface

type
  TEnvironmentName = class
  public
    { letters, digits, "_" and "-" only, so a name can never leave the directory }
    class function IsValid(const AName: string): Boolean;
  end;

implementation

class function TEnvironmentName.IsValid(const AName: string): Boolean;
var
  C: Char;
begin
  Result := AName <> '';
  for C in AName do
    if not (C in ['a'..'z', 'A'..'Z', '0'..'9', '_', '-']) then
      Exit(False);
end;

end.
