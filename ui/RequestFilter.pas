unit RequestFilter;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, StrUtils, HttpFileAST;

type
  { decides whether a request matches the text typed in the explorer }
  TRequestFilter = class
  public
    class function Matches(AEndpoint: TEndpoint; const AQuery: string): Boolean;
  end;

implementation

class function TRequestFilter.Matches(AEndpoint: TEndpoint; const AQuery: string): Boolean;
begin
  Result := (Trim(AQuery) = '') or ContainsText(
    AEndpoint.Name + ' ' + AEndpoint.Verb + ' ' + AEndpoint.Url, Trim(AQuery));
end;

end.
