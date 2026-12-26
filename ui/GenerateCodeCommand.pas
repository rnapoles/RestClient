unit GenerateCodeCommand;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, HttpFileAST, CodeGenerator, ExportContextIntf, ExportPromptIntf;

type
  { use case: convert the whole document with a generator and save the files }
  TGenerateCodeCommand = class
  private
    FPrompt: IExportPrompt;
    function MayWrite(const AFiles: TGeneratedFileArray; const AFolder: string): Boolean;
  public
    constructor Create(const APrompt: IExportPrompt);
    procedure Execute(const AContext: IExportContext; AGeneratorClass: TCodeGeneratorClass);
  end;

implementation

constructor TGenerateCodeCommand.Create(const APrompt: IExportPrompt);
begin
  inherited Create;
  FPrompt := APrompt;
end;

function TGenerateCodeCommand.MayWrite(const AFiles: TGeneratedFileArray;
  const AFolder: string): Boolean;
var
  I: Integer;
  Existing: string;
begin
  Existing := '';
  for I := 0 to High(AFiles) do
    if FileExists(IncludeTrailingPathDelimiter(AFolder) + AFiles[I].FileName) then
      Existing := Existing + LineEnding + AFiles[I].FileName;
  Result := (Existing = '') or FPrompt.ConfirmOverwrite(Existing);
end;

procedure TGenerateCodeCommand.Execute(const AContext: IExportContext;
  AGeneratorClass: TCodeGeneratorClass);
var
  HttpFile: THttpFile;
  Generator: TCodeGenerator;
  Files: TGeneratedFileArray;
  Folder: string;
  I: Integer;
begin
  HttpFile := AContext.LoadFile;
  if Length(HttpFile.Endpoints) = 0 then
  begin
    AContext.Log('There are no requests to generate code from', hsWarning);
    Exit;
  end;

  Generator := AGeneratorClass.Create;
  try
    Files := Generator.Generate(HttpFile, AContext.BaseName);
    if not FPrompt.SelectFolder(AContext.Directory, Folder) then
      Exit;
    if not MayWrite(Files, Folder) then
      Exit;
    SaveGeneratedFiles(Files, Folder);
    for I := 0 to Generator.Warnings.Count - 1 do
      AContext.Log(Generator.Warnings[I], hsWarning);
    for I := 0 to High(Files) do
      AContext.Log('Generated ' + IncludeTrailingPathDelimiter(Folder) + Files[I].FileName, hsInfo);
  finally
    Generator.Free;
  end;
end;

end.
