unit ResponseSnapshot;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

type
  { the response shown in the inspector, detached from parser and executor;
    Default(TResponseSnapshot) means there is none }
  TResponseSnapshot = record
  private
    FHeaders: string;
    FContentType: string;
    FBody: string;
    FHasTextBody: Boolean;
  public
    HttpVersion: string;
    StatusCode: Integer;
    StatusText: string;
    procedure AddHeader(const AName, AValue: string);
    { call after the headers: the content type decides what counts as text }
    procedure SetBody(const ABody: string);
    function IsEmpty: Boolean;
    function StatusLine: string;
    { status line, headers and body; a binary body is only described }
    function FullText: string;
    { status line and headers followed by an empty line }
    function Head: string;
    property Headers: string read FHeaders;
    property ContentType: string read FContentType;
    property Body: string read FBody;
    property HasTextBody: Boolean read FHasTextBody;
  end;

implementation

uses
  SysUtils, ContentClassifier;

procedure TResponseSnapshot.AddHeader(const AName, AValue: string);
begin
  if FHeaders <> '' then
    FHeaders := FHeaders + LineEnding;
  FHeaders := FHeaders + AName + ': ' + AValue;
  if SameText(AName, 'content-type') then
    FContentType := AValue;
end;

procedure TResponseSnapshot.SetBody(const ABody: string);
begin
  FBody := ABody;
  FHasTextBody := (ABody <> '') and
    not TContentClassifier.IsImage(FContentType, ABody) and
    not TContentClassifier.IsBinary(ABody);
end;

function TResponseSnapshot.IsEmpty: Boolean;
begin
  Result := StatusCode = 0;
end;

function TResponseSnapshot.StatusLine: string;
begin
  Result := Format('%s %d %s', [HttpVersion, StatusCode, StatusText]);
end;

function TResponseSnapshot.Head: string;
begin
  Result := StatusLine + LineEnding;
  if FHeaders <> '' then
    Result := Result + FHeaders + LineEnding;
  Result := Result + LineEnding;
end;

function TResponseSnapshot.FullText: string;
begin
  if FHasTextBody or (FBody = '') then
    Result := Head + FBody
  else
    Result := Head + Format('(binary body, %d bytes)', [Length(FBody)]);
end;

end.
