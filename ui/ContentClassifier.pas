unit ContentClassifier;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, StrUtils, LazUTF8;

type
  { recognises images and binary data from the content type and the bytes }
  TContentClassifier = class
  public
    class function IsImage(const AContentType: string; const ABody: RawByteString): Boolean;
    class function IsBinary(const ABody: RawByteString): Boolean;
  end;

implementation

class function TContentClassifier.IsImage(const AContentType: string;
  const ABody: RawByteString): Boolean;

  function Starts(const ASignature: RawByteString): Boolean;
  begin
    Result := Copy(ABody, 1, Length(ASignature)) = ASignature;
  end;

begin
  // SVG is text and is shown as such
  Result := (StartsText('image/', AContentType) and not ContainsText(AContentType, 'svg'))
    or Starts(#$89'PNG') or Starts(#$FF#$D8#$FF) or Starts('GIF8');
end;

class function TContentClassifier.IsBinary(const ABody: RawByteString): Boolean;
var
  I: Integer;
  Text: string;
begin
  for I := 1 to Length(ABody) do
    if ABody[I] in [#0..#8, #14..#26, #28..#31] then
      Exit(True);
  // invalid UTF-8: binary, unless the server declared another text charset
  Text := ABody;
  Result := FindInvalidUTF8Codepoint(PChar(Text), Length(Text)) >= 0;
end;

end.
