unit ImageResponseViewer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, Graphics,
  UITheme, ResponseContent, ResponseViewerIntf, ContentClassifier;

type
  { shows an image, shrunk to fit and never enlarged }
  TImageResponseViewer = class(TComponent, IResponseViewer)
  private
    FPanel: TPanel;
    FImage: TImage;
  public
    constructor CreateIn(AOwner: TComponent; AParent: TWinControl);
    function TryShow(const AContent: TResponseContent): Boolean;
    procedure Clear;
    procedure ApplyTheme;
    procedure SetActive(AActive: Boolean);
  end;

implementation

constructor TImageResponseViewer.CreateIn(AOwner: TComponent; AParent: TWinControl);
begin
  inherited Create(AOwner);
  FPanel := TPanel.Create(Self);
  FPanel.Parent := AParent;
  FPanel.Align := alClient;
  FPanel.BevelOuter := bvNone;
  FPanel.Visible := False;
  FImage := TImage.Create(Self);
  FImage.Parent := FPanel;
  FImage.Align := alClient;
  FImage.Center := True;
  FImage.Proportional := True;
  FImage.Stretch := True;
  FImage.StretchOutEnabled := False;
end;

function TImageResponseViewer.TryShow(const AContent: TResponseContent): Boolean;
var
  Stream: TStringStream;
begin
  Result := False;
  if (AContent.Body = '') or
     not TContentClassifier.IsImage(AContent.ContentType, AContent.Body) then Exit;
  Stream := TStringStream.Create(AContent.Body);
  try
    try
      FImage.Picture.LoadFromStream(Stream); // format detected from the bytes
      Result := True;
    except
      on EInvalidGraphic do Clear; // unsupported or damaged: try another viewer
    end;
  finally
    Stream.Free;
  end;
end;

procedure TImageResponseViewer.Clear;
begin
  FImage.Picture.Clear;
end;

procedure TImageResponseViewer.ApplyTheme;
begin
  FPanel.Color := Palette[tcSurface];
end;

procedure TImageResponseViewer.SetActive(AActive: Boolean);
begin
  FPanel.Visible := AActive;
end;

end.
