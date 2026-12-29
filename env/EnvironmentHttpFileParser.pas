(* EnvironmentHttpFileParser - a THttpFileParser whose $dotenv knows environments.

     Parser.Environment := 'staging';          // explicit, highest priority
     Parser.SkipEnvironmentDetection := True;  // do not read the process variables *)
unit EnvironmentHttpFileParser;

{$mode objfpc}{$H+}

interface

uses
  HttpFileParser, LayeredDotEnv, EnvironmentSettings;

type
  TEnvironmentHttpFileParser = class(THttpFileParser)
  private
    FDotEnv: TLayeredDotEnv;
    function GetEnvironment: string;
    procedure SetEnvironment(const AValue: string);
    function GetSkipDetection: Boolean;
    procedure SetSkipDetection(AValue: Boolean);
  public
    procedure AfterConstruction; override;
    destructor Destroy; override;
    { applies a document's choices }
    procedure Configure(const ASettings: TEnvironmentSettings);
    property Environment: string read GetEnvironment write SetEnvironment;
    property SkipEnvironmentDetection: Boolean read GetSkipDetection write SetSkipDetection;
  end;

implementation

procedure TEnvironmentHttpFileParser.AfterConstruction;
begin
  inherited AfterConstruction;
  FDotEnv := TLayeredDotEnv.Create;
  // replaces the built-in $dotenv
  Functions.RegisterFunction('dotenv', @FDotEnv.Resolve, 1, 1);
end;

destructor TEnvironmentHttpFileParser.Destroy;
begin
  FDotEnv.Free;
  inherited Destroy;
end;

procedure TEnvironmentHttpFileParser.Configure(const ASettings: TEnvironmentSettings);
begin
  FDotEnv.WorkingDirectory := ASettings.WorkingDirectory;
  Environment := ASettings.Name;
end;

function TEnvironmentHttpFileParser.GetEnvironment: string;
begin
  Result := FDotEnv.Environment;
end;

procedure TEnvironmentHttpFileParser.SetEnvironment(const AValue: string);
begin
  FDotEnv.Environment := AValue;
  Invalidate;
end;

function TEnvironmentHttpFileParser.GetSkipDetection: Boolean;
begin
  Result := FDotEnv.SkipDetection;
end;

procedure TEnvironmentHttpFileParser.SetSkipDetection(AValue: Boolean);
begin
  FDotEnv.SkipDetection := AValue;
  Invalidate;
end;

end.
