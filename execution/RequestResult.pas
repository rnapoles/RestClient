unit RequestResult;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, HttpFileAST, HttpFileResponses, HttpFileAssertions;

type
  { what one executed request hands from the worker thread to the UI }
  TRequestResult = class
  private
    FName: string;
    FRequestText: string;
    FResponse: THttpResponse;
    FAssertions: TAssertionResultArray;
    function Describe(AEndpoint: TEndpoint): string;
  public
    { copies everything: the arguments may change once this returns }
    constructor Create(const AName: string; AResponse: THttpResponse;
      AEndpoint: TEndpoint; const AAssertions: TAssertionResultArray);
    { a 2xx or 3xx answer whose assertions all hold }
    function Succeeded: Boolean;
    destructor Destroy; override;
    property Assertions: TAssertionResultArray read FAssertions;
    property Name: string read FName;
    property RequestText: string read FRequestText;
    property Response: THttpResponse read FResponse;
  end;

implementation

constructor TRequestResult.Create(const AName: string; AResponse: THttpResponse;
  AEndpoint: TEndpoint; const AAssertions: TAssertionResultArray);
begin
  inherited Create;
  FName := AName;
  FAssertions := Copy(AAssertions); // the executor's own array stays on its thread
  FResponse := THttpResponse.Create;
  FResponse.Assign(AResponse);
  FRequestText := Describe(AEndpoint);
end;

function TRequestResult.Succeeded: Boolean;
begin
  Result := (AssertionFailureCount(FAssertions) = 0) and (FResponse.StatusCode >= 200)
    and (FResponse.StatusCode < 400);
end;

destructor TRequestResult.Destroy;
begin
  FResponse.Free;
  inherited Destroy;
end;

function TRequestResult.Describe(AEndpoint: TEndpoint): string;
var
  I: Integer;
begin
  Result := Format('%s %s %s', [AEndpoint.Verb, AEndpoint.Url, AEndpoint.HttpRevision])
    + LineEnding;
  for I := 0 to High(AEndpoint.RequestHeaders) do
    Result := Result + Format('%s: %s', [AEndpoint.RequestHeaders[I].Name,
      AEndpoint.RequestHeaders[I].Value]) + LineEnding;
  if AEndpoint.RequestBody <> '' then
    Result := Result + LineEnding + AEndpoint.RequestBody;
end;

end.
