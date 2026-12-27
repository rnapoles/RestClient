unit CodeExporter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Dialogs, HttpFileAST, CodeGenerator, CurlCommandBuilder,
  ExportContextIntf, TextSinkIntf, ExportPromptIntf, CopyAsCurlCommand,
  GenerateCodeCommand;

type
  { runs the export use cases and reports their failures }
  TCodeExporter = class
  private
    FCopyCommand: TCopyAsCurlCommand;
    FGenerateCommand: TGenerateCodeCommand;
    procedure ReportError(const AContext: IExportContext; const AMessage: string);
  public
    constructor Create(const ASink: ITextSink; const APrompt: IExportPrompt);
    destructor Destroy; override;
    { both do nothing when AContext is nil (no document) }
    procedure CopyAsCurl(const AContext: IExportContext;
      ABuilderClass: TCurlCommandBuilderClass);
    procedure Generate(const AContext: IExportContext;
      AGeneratorClass: TCodeGeneratorClass);
  end;

implementation

constructor TCodeExporter.Create(const ASink: ITextSink; const APrompt: IExportPrompt);
begin
  inherited Create;
  FCopyCommand := TCopyAsCurlCommand.Create(ASink);
  FGenerateCommand := TGenerateCodeCommand.Create(APrompt);
end;

destructor TCodeExporter.Destroy;
begin
  FGenerateCommand.Free;
  FCopyCommand.Free;
  inherited Destroy;
end;

procedure TCodeExporter.CopyAsCurl(const AContext: IExportContext;
  ABuilderClass: TCurlCommandBuilderClass);
begin
  if AContext = nil then
    Exit;
  try
    FCopyCommand.Execute(AContext, ABuilderClass);
  except
    on E: Exception do
      ReportError(AContext, 'Copy as cURL failed: ' + E.Message);
  end;
end;

procedure TCodeExporter.Generate(const AContext: IExportContext;
  AGeneratorClass: TCodeGeneratorClass);
begin
  if AContext = nil then
    Exit;
  try
    FGenerateCommand.Execute(AContext, AGeneratorClass);
  except
    on E: Exception do
      ReportError(AContext, 'Code generation failed: ' + E.Message);
  end;
end;

procedure TCodeExporter.ReportError(const AContext: IExportContext; const AMessage: string);
begin
  AContext.Log(AMessage, hsError);
  MessageDlg('Error', AMessage, mtError, [mbOK], 0);
end;

end.
