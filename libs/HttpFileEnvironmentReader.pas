{ HttpFileEnvironmentReader - abstraction over the process environment variables. }
unit HttpFileEnvironmentReader;

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}
{$H+}

interface

type
  IEnvironmentReader = interface
    ['{6B0C2F1E-8D7A-4C53-9E41-2A5F3B7D9C10}']
    { '' when the variable is not set }
    function GetValue(const AName: string): string;
  end;

implementation

end.
