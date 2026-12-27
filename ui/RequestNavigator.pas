unit RequestNavigator;

{$mode objfpc}{$H+}

interface

uses
  HttpFileAST, RequestFilter;

type
  TNavigationDirection = (ndPrevious, ndNext);

  { finds the neighbour of a request among those shown by the explorer filter }
  TRequestNavigator = class
  public
    { AFrom = -1 means "before the first request"; returns -1 when there is none }
    class function Adjacent(AHttpFile: THttpFile; AFrom: Integer;
      ADirection: TNavigationDirection; const AQuery: string): Integer;
  end;

implementation

class function TRequestNavigator.Adjacent(AHttpFile: THttpFile; AFrom: Integer;
  ADirection: TNavigationDirection; const AQuery: string): Integer;
const
  Steps: array[TNavigationDirection] of Integer = (-1, 1);
begin
  Result := AFrom + Steps[ADirection];
  while (Result >= 0) and (Result < Length(AHttpFile.Endpoints)) do
  begin
    if TRequestFilter.Matches(AHttpFile.Endpoints[Result], AQuery) then
      Exit;
    Inc(Result, Steps[ADirection]);
  end;
  Result := -1;
end;

end.
