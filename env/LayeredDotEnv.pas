(* LayeredDotEnv - $dotenv over ".env" overridden by ".env.<environment>". *)
unit LayeredDotEnv;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, HttpFileFunctions, DotEnvValues, EnvironmentName, EnvironmentDetector;

type
  TLayeredDotEnv = class
  private
    FValues: TDotEnvValues;
    FDetector: TEnvironmentDetector;
    FEnvironment: string;
    FSkipDetection: Boolean;
    FLoadedKey: string;
    function ActiveEnvironment: string;
    procedure EnsureLoaded(const ADirectory: string);
  public
    constructor Create;
    destructor Destroy; override;
    { handler of the $dotenv function }
    function Resolve(const Args: THttpArgs; Context: THttpFunctionContext): string;
    property Environment: string read FEnvironment write FEnvironment;
    property SkipDetection: Boolean read FSkipDetection write FSkipDetection;
  end;

implementation

constructor TLayeredDotEnv.Create;
begin
  inherited Create;
  FValues := TDotEnvValues.Create;
  FDetector := TEnvironmentDetector.Create;
end;

destructor TLayeredDotEnv.Destroy;
begin
  FDetector.Free;
  FValues.Free;
  inherited Destroy;
end;

function TLayeredDotEnv.ActiveEnvironment: string;
begin
  Result := FEnvironment;
  if (Result = '') and not FSkipDetection then
    Result := FDetector.Detect;
  if not TEnvironmentName.IsValid(Result) then
    Result := '';
end;

procedure TLayeredDotEnv.EnsureLoaded(const ADirectory: string);
var
  Base, Name, Key: string;
begin
  Name := ActiveEnvironment;
  if ADirectory = '' then
    Base := '.env'
  else
    Base := IncludeTrailingPathDelimiter(ADirectory) + '.env';
  Key := Base + '|' + Name;
  if Key = FLoadedKey then
    Exit;
  FValues.Clear;
  FValues.Load(Base);
  if Name <> '' then
    FValues.Load(Base + '.' + Name);
  FLoadedKey := Key;
end;

function TLayeredDotEnv.Resolve(const Args: THttpArgs;
  Context: THttpFunctionContext): string;
begin
  EnsureLoaded(Context.BaseDirectory);
  Result := FValues.ValueOf(Args[0]);
end;

end.
