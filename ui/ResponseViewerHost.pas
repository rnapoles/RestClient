unit ResponseViewerHost;

{$mode objfpc}{$H+}

interface

uses
  ResponseContent, ResponseViewerIntf;

type
  { shows a response in the first registered viewer that accepts it }
  TResponseViewerHost = class
  private
    FViewers: array of IResponseViewer;
  public
    { register the most specific viewers first and the fallback last }
    procedure Register(const AViewer: IResponseViewer);
    procedure Show(const AContentType: string; const ABody: RawByteString);
    procedure ShowMessageText(const AText: string);
    procedure Clear;
    procedure ApplyTheme;
  end;

implementation

procedure TResponseViewerHost.Register(const AViewer: IResponseViewer);
begin
  SetLength(FViewers, Length(FViewers) + 1);
  FViewers[High(FViewers)] := AViewer;
end;

procedure TResponseViewerHost.Show(const AContentType: string; const ABody: RawByteString);
var
  Content: TResponseContent;
  Viewer: IResponseViewer;
  Shown: Boolean;
begin
  Content.ContentType := AContentType;
  Content.Body := ABody;
  Clear;
  Shown := False;
  for Viewer in FViewers do
  begin
    if not Shown then
    begin
      Shown := Viewer.TryShow(Content);
      Viewer.SetActive(Shown);
    end
    else
      Viewer.SetActive(False);
  end;
end;

procedure TResponseViewerHost.ShowMessageText(const AText: string);
begin
  Show('text/plain', AText);
end;

procedure TResponseViewerHost.Clear;
var
  Viewer: IResponseViewer;
begin
  for Viewer in FViewers do
    Viewer.Clear;
end;

procedure TResponseViewerHost.ApplyTheme;
var
  Viewer: IResponseViewer;
begin
  for Viewer in FViewers do
    Viewer.ApplyTheme;
end;

end.
