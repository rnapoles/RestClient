unit DiagnosticsAnalyzer;

{$mode objfpc}{$H+}

interface

uses
  HttpFileAST;

type
  { turns the text of an .http file into positioned diagnostics }
  IDiagnosticsAnalyzer = interface
    ['{A7C1F0B2-93D4-4E5A-8B16-2F4C9D0E7A31}']
    procedure Analyze(const ASource, ABaseDirectory, AEnvironment: string;
      ADiagnostics: THttpParseErrorList);
  end;

implementation

end.
