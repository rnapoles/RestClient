{ HttpFileSystemEnvironmentReader - reads the real process environment. }
unit HttpFileSystemEnvironmentReader;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
{$H+}

interface

uses
  SysUtils, HttpFileEnvironmentReader;

type
  TSystemEnvironmentReader = class(TInterfacedObject, IEnvironmentReader)
  public
    function GetValue(const AName: string): string;
  end;

implementation

function TSystemEnvironmentReader.GetValue(const AName: string): string;
begin
  Result := GetEnvironmentVariable(AName);
end;

end.
