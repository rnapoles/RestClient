unit CopyAsCurlCommand;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, HttpFileAST, ExportContextIntf, TextSinkIntf, CurlCommandBuilder;

type
  { use case: copy the selected request as a curl command }
  TCopyAsCurlCommand = class
  private
    FSink: ITextSink;
  public
    constructor Create(const ASink: ITextSink);
    procedure Execute(const AContext: IExportContext; ABuilderClass: TCurlCommandBuilderClass);
  end;

implementation

constructor TCopyAsCurlCommand.Create(const ASink: ITextSink);
begin
  inherited Create;
  FSink := ASink;
end;

procedure TCopyAsCurlCommand.Execute(const AContext: IExportContext;
  ABuilderClass: TCurlCommandBuilderClass);
var
  HttpFile: THttpFile;
  Index, I: Integer;
  Builder: TCurlCommandBuilder;
  Warnings: TStringList;
begin
  HttpFile := AContext.LoadFile;
  Index := AContext.SelectedIndex;
  if (Index < 0) or (Index > High(HttpFile.Endpoints)) then
  begin
    AContext.Log('Place the cursor inside a request to copy it as cURL', hsWarning);
    Exit;
  end;

  Builder := nil;
  Warnings := TStringList.Create;
  try
    Builder := ABuilderClass.Create;
    FSink.Put(Builder.Build(HttpFile.Endpoints[Index], Warnings));
    for I := 0 to Warnings.Count - 1 do
      AContext.Log(Warnings[I], hsWarning);
    AContext.Log('cURL command copied to the clipboard', hsInfo);
  finally
    Builder.Free;
    Warnings.Free;
  end;
end;

end.
