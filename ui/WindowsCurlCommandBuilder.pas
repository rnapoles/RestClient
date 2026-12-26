unit WindowsCurlCommandBuilder;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, CurlGenerator, CurlCommandBuilder;

type
  { the same command for an interactive Windows command prompt }
  TWindowsCurlCommandBuilder = class(TCurlCommandBuilder)
  protected
    function Target: TCurlTarget; override;
    function AdaptForTerminal(const AScript: string): string; override;
  end;

implementation

function TWindowsCurlCommandBuilder.Target: TCurlTarget;
begin
  Result := ctWindowsBatch;
end;

function TWindowsCurlCommandBuilder.AdaptForTerminal(const AScript: string): string;
var
  Dialect: TWindowsCurlDialect;
  Preamble: string;
begin
  Dialect := TWindowsCurlDialect.Create;
  try
    Preamble := Dialect.Preamble;
  finally
    Dialect.Free;
  end;
  Result := AScript;
  if Pos(Preamble, Result) = 1 then
    Delete(Result, 1, Length(Preamble));
  // "%%" is only needed inside a batch file
  Result := inherited AdaptForTerminal(StringReplace(Result, '%%', '%', [rfReplaceAll]));
end;

end.
