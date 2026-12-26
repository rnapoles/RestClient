unit TextResponseViewer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, StrUtils, Controls, SynEdit, SynEditHighlighter,
  SynHighlighterJSON, SynHighlighterXML, SynHighlighterHTML,
  UITheme, ResponseContent, ResponseViewerIntf;

type
  { fallback viewer: highlighted read-only text, accepts everything }
  TTextResponseViewer = class(TComponent, IResponseViewer)
  private
    FEditor: TSynEdit;
    FJson: TSynJSONSyn;
    FXml: TSynXMLSyn;
    FHtml: TSynHTMLSyn;
  public
    constructor CreateIn(AOwner: TComponent; AParent: TWinControl);
    function TryShow(const AContent: TResponseContent): Boolean;
    procedure Clear;
    procedure ApplyTheme;
    procedure SetActive(AActive: Boolean);
  end;

implementation

constructor TTextResponseViewer.CreateIn(AOwner: TComponent; AParent: TWinControl);
begin
  inherited Create(AOwner);
  FEditor := TSynEdit.Create(Self);
  FEditor.Parent := AParent;
  FEditor.Align := alClient;
  FEditor.Font.Size := 10;
  FEditor.Gutter.Visible := False;
  FEditor.ReadOnly := True;
  FJson := TSynJSONSyn.Create(Self);
  FXml := TSynXMLSyn.Create(Self);
  FHtml := TSynHTMLSyn.Create(Self);
end;

function TTextResponseViewer.TryShow(const AContent: TResponseContent): Boolean;
var
  Highlighter: TSynCustomHighlighter;
begin
  Highlighter := nil;
  if ContainsText(AContent.ContentType, 'json') then Highlighter := FJson
  else if ContainsText(AContent.ContentType, 'html') then Highlighter := FHtml
  else if ContainsText(AContent.ContentType, 'xml') then Highlighter := FXml;
  FEditor.Highlighter := Highlighter;
  FEditor.Lines.Text := AContent.Body;
  Result := True;
end;

procedure TTextResponseViewer.Clear;
begin
  FEditor.Lines.Clear;
end;

procedure TTextResponseViewer.ApplyTheme;
begin
  StyleHighlighter(FJson);
  StyleHighlighter(FXml);
  StyleHighlighter(FHtml);
  StyleEditor(FEditor);
  StyleNativeWindow(FEditor);
end;

procedure TTextResponseViewer.SetActive(AActive: Boolean);
begin
  FEditor.Visible := AActive;
end;

end.
