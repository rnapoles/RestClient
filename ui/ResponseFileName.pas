unit ResponseFileName;

{$mode objfpc}{$H+}

interface

uses
  StrUtils, ResponseSnapshot;

type
  { suggested names for saved responses }
  TResponseFileName = class
  public
    class function ForResponse: string;
    class function ForBody(const AResponse: TResponseSnapshot): string;
  end;

implementation

class function TResponseFileName.ForResponse: string;
begin
  Result := 'response.txt';
end;

class function TResponseFileName.ForBody(const AResponse: TResponseSnapshot): string;
const
  // the first match wins: svg before xml
  Extensions: array[0..8, 0..1] of string = (
    ('json', '.json'), ('svg', '.svg'), ('html', '.html'), ('xml', '.xml'),
    ('png', '.png'), ('jpeg', '.jpg'), ('gif', '.gif'), ('pdf', '.pdf'),
    ('text/', '.txt'));
var
  I: Integer;
begin
  for I := 0 to High(Extensions) do
    if ContainsText(AResponse.ContentType, Extensions[I, 0]) then
      Exit('body' + Extensions[I, 1]);
  if AResponse.HasTextBody then
    Result := 'body.txt'
  else
    Result := 'body.bin';
end;

end.
