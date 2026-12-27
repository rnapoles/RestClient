unit ResponseExporter;

{$mode objfpc}{$H+}

interface

uses
  Classes, ResponseSnapshot, TextSinkIntf, FileNamePromptIntf;

type
  { copies a response, or parts of it, and saves it to a file }
  TResponseExporter = class(TComponent)
  private
    FClipboard: ITextSink;
    FPrompt: IFileNamePrompt;
    procedure Save(const ATitle, ASuggestedName, AText: string);
  public
    constructor Create(AOwner: TComponent; const AClipboard: ITextSink;
      const APrompt: IFileNamePrompt); reintroduce;
    procedure CopyResponse(const AResponse: TResponseSnapshot);
    procedure CopyBody(const AResponse: TResponseSnapshot);
    procedure CopyHeaders(const AResponse: TResponseSnapshot);
    procedure SaveResponse(const AResponse: TResponseSnapshot);
    procedure SaveBody(const AResponse: TResponseSnapshot);
  end;

implementation

uses
  FileTextSink, ResponseFileName;

constructor TResponseExporter.Create(AOwner: TComponent; const AClipboard: ITextSink;
  const APrompt: IFileNamePrompt);
begin
  inherited Create(AOwner);
  FClipboard := AClipboard;
  FPrompt := APrompt;
end;

procedure TResponseExporter.CopyResponse(const AResponse: TResponseSnapshot);
begin
  FClipboard.Put(AResponse.FullText);
end;

procedure TResponseExporter.CopyBody(const AResponse: TResponseSnapshot);
begin
  FClipboard.Put(AResponse.Body);
end;

procedure TResponseExporter.CopyHeaders(const AResponse: TResponseSnapshot);
begin
  FClipboard.Put(AResponse.Headers);
end;

procedure TResponseExporter.SaveResponse(const AResponse: TResponseSnapshot);
begin
  // unlike FullText this keeps a binary body as it is
  Save('Save Response', TResponseFileName.ForResponse, AResponse.Head + AResponse.Body);
end;

procedure TResponseExporter.SaveBody(const AResponse: TResponseSnapshot);
begin
  Save('Save Body', TResponseFileName.ForBody(AResponse), AResponse.Body);
end;

procedure TResponseExporter.Save(const ATitle, ASuggestedName, AText: string);
var
  FileName: string;
  Sink: ITextSink;
begin
  if not FPrompt.SelectSaveFile(ATitle, ASuggestedName, FileName) then
    Exit;
  Sink := TFileTextSink.Create(FileName);
  Sink.Put(AText);
end;

end.
