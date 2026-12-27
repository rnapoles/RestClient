(* AbortableCurlExecutor - the libcurl transport, plus cancellation.

  TCurlRequestExecutor (libs) hides its easy handle, so a progress callback cannot
  be added from outside. This subclass reuses its settings and overrides DoSend,
  the extension point of TRequestExecutor. The request mapping mirrors the one
  documented in CurlRequestExecutor and must stay in step with it. *)
unit AbortableCurlExecutor;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, libcurl, HttpFileParser, HttpFileResponses, HttpFileResponseParser,
  HttpFileResponseBuilder, HttpFileExecutor, CurlRequestExecutor;

type
  { polled while a transfer runs, on the thread that runs it }
  TCancellationQuery = function: Boolean of object;

  TAbortableCurlExecutor = class(TCurlRequestExecutor)
  private
    FIsCancelled: TCancellationQuery;
    procedure Configure(AHandle: PCURL; const ARequest: THttpRequestMessage;
      const ABody: RawByteString; var AHeaders: Pcurl_slist);
    procedure ConfigureHeaders(const ARequest: THttpRequestMessage;
      AHasBody: Boolean; var AHeaders: Pcurl_slist);
  protected
    function DoSend(const ARequest: THttpRequestMessage): THttpResponse; override;
  public
    constructor Create(AParser: THttpFileParser; AIsCancelled: TCancellationQuery); reintroduce;
    function IsCancelled: Boolean;
  end;

implementation

const
  EmptyCString: AnsiChar = #0;

function WriteCallback(Buffer: Pointer; Size, Count: PtrUInt; UserData: Pointer): PtrUInt; cdecl;
begin
  Result := Size * Count;
  THttpResponseBuilder(UserData).AddBodyData(Buffer, Integer(Result));
end;

function HeaderCallback(Buffer: Pointer; Size, Count: PtrUInt; UserData: Pointer): PtrUInt; cdecl;
begin
  Result := Size * Count;
  THttpResponseBuilder(UserData).AddHeaderData(Buffer, Integer(Result));
end;

{ libcurl calls this during the whole transfer, also while it waits;
  a non zero result aborts }
function ProgressCallback(UserData: Pointer;
  DlTotal, DlNow, UlTotal, UlNow: curl_off_t): Integer; cdecl;
begin
  Result := Ord(TAbortableCurlExecutor(UserData).IsCancelled);
end;

procedure Check(ACode: CURLcode);
begin
  if ACode <> CURLE_OK then
    raise ERequestExecutor.CreateFmt('libcurl: %s', [StrPas(PAnsiChar(curl_easy_strerror(ACode)))]);
end;

procedure SetLong(AHandle: PCURL; AOption: CURLoption; AValue: PtrInt);
begin
  Check(curl_easy_setopt(AHandle, AOption, AValue));
end;

procedure SetPointer(AHandle: PCURL; AOption: CURLoption; AValue: Pointer);
begin
  Check(curl_easy_setopt(AHandle, AOption, AValue));
end;

procedure SetText(AHandle: PCURL; AOption: CURLoption; const AValue: RawByteString);
begin
  if AValue = '' then
    SetPointer(AHandle, AOption, @EmptyCString) // NULL would reset the option
  else
    SetPointer(AHandle, AOption, Pointer(AValue));
end;

procedure AddHeader(var AHeaders: Pcurl_slist; const ALine: RawByteString);
var
  Appended: Pcurl_slist;
begin
  Appended := curl_slist_append(AHeaders, PUTF8Char(Pointer(ALine)));
  if Appended = nil then
    raise ERequestExecutor.Create('libcurl: out of memory while adding a header');
  AHeaders := Appended;
end;

constructor TAbortableCurlExecutor.Create(AParser: THttpFileParser;
  AIsCancelled: TCancellationQuery);
begin
  inherited Create(AParser);
  FIsCancelled := AIsCancelled;
end;

function TAbortableCurlExecutor.IsCancelled: Boolean;
begin
  Result := FIsCancelled();
end;

procedure TAbortableCurlExecutor.ConfigureHeaders(const ARequest: THttpRequestMessage;
  AHasBody: Boolean; var AHeaders: Pcurl_slist);
var
  I: Integer;
  HasContentType, HasExpect: Boolean;
begin
  HasContentType := False;
  HasExpect := False;
  for I := 0 to High(ARequest.Headers) do
  begin
    HasContentType := HasContentType or SameText(ARequest.Headers[I].Name, 'Content-Type');
    HasExpect := HasExpect or SameText(ARequest.Headers[I].Name, 'Expect');
    if ARequest.Headers[I].Value = '' then
      AddHeader(AHeaders, TextToBytes(ARequest.Headers[I].Name + ';'))
    else
      AddHeader(AHeaders, TextToBytes(ARequest.Headers[I].Name + ': ' + ARequest.Headers[I].Value));
  end;
  if AHasBody and not HasContentType then
    AddHeader(AHeaders, 'Content-Type:'); // do not let curl invent one
  if not HasExpect then
    AddHeader(AHeaders, 'Expect:');
end;

{ ABody is not copied by libcurl: it must outlive the transfer }
procedure TAbortableCurlExecutor.Configure(AHandle: PCURL;
  const ARequest: THttpRequestMessage; const ABody: RawByteString;
  var AHeaders: Pcurl_slist);
var
  Version: string;
begin
  SetText(AHandle, CURLOPT_URL, TextToBytes(ARequest.Url));

  if ARequest.Method = 'HEAD' then
    SetLong(AHandle, CURLOPT_NOBODY, 1)
  else if (ARequest.Method <> 'GET') or (ABody <> '') then
    SetText(AHandle, CURLOPT_CUSTOMREQUEST, TextToBytes(ARequest.Method));

  Version := UpperCase(ARequest.HttpVersion);
  if Version = 'HTTP/1.0' then
    SetLong(AHandle, CURLOPT_HTTP_VERSION, CURL_HTTP_VERSION_1_0)
  else if Version = 'HTTP/1.1' then
    SetLong(AHandle, CURLOPT_HTTP_VERSION, CURL_HTTP_VERSION_1_1)
  else if (Version = 'HTTP/2') or (Version = 'HTTP/2.0') then
    SetLong(AHandle, CURLOPT_HTTP_VERSION, CURL_HTTP_VERSION_2_0)
  else if (Version = 'HTTP/3') or (Version = 'HTTP/3.0') then
    SetLong(AHandle, CURLOPT_HTTP_VERSION, CURL_HTTP_VERSION_3);

  ConfigureHeaders(ARequest, ABody <> '', AHeaders);
  SetPointer(AHandle, CURLOPT_HTTPHEADER, AHeaders);

  if ABody <> '' then
  begin
    SetLong(AHandle, CURLOPT_POSTFIELDSIZE, Length(ABody));
    SetPointer(AHandle, CURLOPT_POSTFIELDS, Pointer(ABody));
  end
  else if (ARequest.Method = 'POST') or (ARequest.Method = 'PUT') or
    (ARequest.Method = 'PATCH') then
  begin
    SetLong(AHandle, CURLOPT_POSTFIELDSIZE, 0);
    SetPointer(AHandle, CURLOPT_POSTFIELDS, @EmptyCString);
  end;

  SetLong(AHandle, CURLOPT_NOSIGNAL, 1);
  SetLong(AHandle, CURLOPT_FOLLOWLOCATION, Ord(FollowRedirects));
  if TimeoutSeconds > 0 then
    SetLong(AHandle, CURLOPT_TIMEOUT, TimeoutSeconds);
  if ConnectTimeoutSeconds > 0 then
    SetLong(AHandle, CURLOPT_CONNECTTIMEOUT, ConnectTimeoutSeconds);
  if not VerifyTls then
  begin
    SetLong(AHandle, CURLOPT_SSL_VERIFYPEER, 0);
    SetLong(AHandle, CURLOPT_SSL_VERIFYHOST, 0);
  end;
  if UserAgent <> '' then
    SetText(AHandle, CURLOPT_USERAGENT, TextToBytes(UserAgent));
  SetText(AHandle, CURLOPT_ACCEPT_ENCODING, '');
end;

function TAbortableCurlExecutor.DoSend(const ARequest: THttpRequestMessage): THttpResponse;
var
  Handle: PCURL;
  Headers: Pcurl_slist;
  Builder: THttpResponseBuilder;
  Body: RawByteString;
  ErrorBuffer: array[0..CURL_ERROR_SIZE] of AnsiChar;
  Code: CURLcode;
  Detail: string;
begin
  if IsCancelled then
    raise ERequestExecutor.Create('The request was stopped');
  Body := ReadBodyBytes(ARequest);
  Headers := nil;
  Builder := nil;
  Handle := curl_easy_init;
  if Handle = nil then
    raise ERequestExecutor.Create('curl_easy_init failed');
  try
    Builder := THttpResponseBuilder.Create;
    Configure(Handle, ARequest, Body, Headers);
    SetPointer(Handle, CURLOPT_WRITEFUNCTION, @WriteCallback);
    SetPointer(Handle, CURLOPT_WRITEDATA, Builder);
    SetPointer(Handle, CURLOPT_HEADERFUNCTION, @HeaderCallback);
    SetPointer(Handle, CURLOPT_HEADERDATA, Builder);
    SetPointer(Handle, CURLOPT_XFERINFOFUNCTION, @ProgressCallback);
    SetPointer(Handle, CURLOPT_XFERINFODATA, Self);
    SetLong(Handle, CURLOPT_NOPROGRESS, 0);
    ErrorBuffer[0] := #0;
    SetPointer(Handle, CURLOPT_ERRORBUFFER, @ErrorBuffer[0]);

    Code := curl_easy_perform(Handle);
    if Code <> CURLE_OK then
    begin
      Detail := StrPas(PAnsiChar(curl_easy_strerror(Code)));
      if ErrorBuffer[0] <> #0 then
        Detail := Detail + ' - ' + StrPas(PAnsiChar(@ErrorBuffer[0]));
      raise ERequestExecutor.CreateFmt('Request to %s failed: %s', [ARequest.Url, Detail]);
    end;
    try
      Result := Builder.Build;
    except
      on E: EHttpResponseError do
        raise ERequestExecutor.CreateFmt('Invalid response from %s: %s', [ARequest.Url, E.Message]);
    end;
  finally
    curl_easy_cleanup(Handle);
    curl_slist_free_all(Headers);
    Builder.Free;
  end;
end;

initialization
  // not thread safe: must happen before the first worker thread exists
  curl_global_init(CURL_GLOBAL_DEFAULT);

finalization
  curl_global_cleanup;

end.
