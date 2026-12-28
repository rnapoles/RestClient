unit HttpVocabularySource;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, CompletionContext, CompletionItem, CompletionSourceIntf;

type
  { the fixed words of HTTP and of the .http format }
  THttpVocabularySource = class(TInterfacedObject, ICompletionSource)
  private
    procedure AddWords(const AWords: array of string; const ADetail, ASuffix: string;
      var AItems: TCompletionItems);
    procedure AddHeaderValues(const AHeader: string; var AItems: TCompletionItems);
  public
    procedure Collect(const AContext: TCompletionContext; ADocument: TStrings;
      var AItems: TCompletionItems);
  end;

implementation

const
  Methods: array[0..8] of string = (
    'GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD', 'OPTIONS', 'TRACE', 'CONNECT');
  Versions: array[0..3] of string = ('HTTP/1.1', 'HTTP/2', 'HTTP/3', 'HTTP/1.0');
  Headers: array[0..23] of string = (
    'Accept', 'Accept-Charset', 'Accept-Encoding', 'Accept-Language', 'Authorization',
    'Cache-Control', 'Connection', 'Content-Disposition', 'Content-Encoding',
    'Content-Language', 'Content-Length', 'Content-Type', 'Cookie', 'Host',
    'If-Match', 'If-Modified-Since', 'If-None-Match', 'Origin', 'Pragma', 'Range',
    'Referer', 'User-Agent', 'X-Api-Key', 'X-Requested-With');
  ContentTypes: array[0..10] of string = (
    'application/json', 'application/xml', 'application/x-www-form-urlencoded',
    'application/octet-stream', 'application/pdf', 'multipart/form-data',
    'text/plain', 'text/html', 'text/xml', 'text/csv', '*/*');
  Encodings: array[0..3] of string = ('gzip', 'deflate', 'br', 'identity');
  CacheDirectives: array[0..3] of string = ('no-cache', 'no-store', 'max-age=0', 'only-if-cached');
  Connections: array[0..1] of string = ('keep-alive', 'close');
  Languages: array[0..3] of string = ('en-US', 'en', 'es', 'pt-BR');

procedure THttpVocabularySource.AddWords(const AWords: array of string;
  const ADetail, ASuffix: string; var AItems: TCompletionItems);
var
  I: Integer;
begin
  for I := 0 to High(AWords) do
    AItems.Add(AWords[I], ADetail, ASuffix);
end;

procedure THttpVocabularySource.AddHeaderValues(const AHeader: string;
  var AItems: TCompletionItems);
begin
  case LowerCase(AHeader) of
    'content-type', 'accept': AddWords(ContentTypes, 'content type', '', AItems);
    'accept-encoding', 'content-encoding': AddWords(Encodings, 'encoding', '', AItems);
    'accept-language', 'content-language': AddWords(Languages, 'language', '', AItems);
    'cache-control', 'pragma': AddWords(CacheDirectives, 'cache', '', AItems);
    'connection': AddWords(Connections, 'connection', '', AItems);
    'authorization': AddWords(['Bearer ', 'Basic '], 'scheme', '', AItems);
    'x-requested-with': AItems.Add('XMLHttpRequest', 'value');
  end;
end;

procedure THttpVocabularySource.Collect(const AContext: TCompletionContext;
  ADocument: TStrings; var AItems: TCompletionItems);
begin
  case AContext.Kind of
    ckMethod: AddWords(Methods, 'method', ' ', AItems);
    ckVersion: AddWords(Versions, 'version', '', AItems);
    ckHeaderName: AddWords(Headers, 'header', ': ', AItems);
    ckHeaderValue: AddHeaderValues(AContext.HeaderName, AItems);
    ckDirective: AddWords(['@name', '@prompt', '@assert'], 'directive', ' ', AItems);
  end;
end;

end.
