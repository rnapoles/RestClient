unit CurlCommandBuilder;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, HttpFileAST, CodeGenerator, CurlGenerator;

type
  { builds the curl command of one request, ready to paste into a POSIX shell }
  TCurlCommandBuilder = class
  protected
    function Target: TCurlTarget; virtual;
    { turns the generated script into text for an interactive terminal }
    function AdaptForTerminal(const AScript: string): string; virtual;
  public
    function Build(AEndpoint: TEndpoint; AWarnings: TStrings): string;
  end;

  TCurlCommandBuilderClass = class of TCurlCommandBuilder;

implementation

function TCurlCommandBuilder.Target: TCurlTarget;
begin
  Result := ctPosixShell;
end;

function TCurlCommandBuilder.AdaptForTerminal(const AScript: string): string;
begin
  Result := TrimRight(AScript);
end;

function TCurlCommandBuilder.Build(AEndpoint: TEndpoint; AWarnings: TStrings): string;
var
  Single: THttpFile;
  Generator: TCurlGenerator;
  Files: TGeneratedFileArray;
begin
  Generator := nil;
  Single := THttpFile.Create;
  try
    Single.OwnsNodes := False; // the endpoint stays with its parser
    Single.AddEndpoint(AEndpoint);
    Generator := TCurlGenerator.Create;
    Generator.Target := Target;
    Generator.IncludeComments := False;
    Files := Generator.Generate(Single);
    // extra files hold bodies that cannot be written on the command line
    if Length(Files) > 1 then
      raise ECodeGenerator.Create('This multi-line body cannot be pasted into cmd. ' +
        'Copy as cURL (bash) or use File > Generate Code.');
    AWarnings.AddStrings(Generator.Warnings);
    Result := AdaptForTerminal(Files[0].Content);
  finally
    Generator.Free;
    Single.Free;
  end;
end;

end.
