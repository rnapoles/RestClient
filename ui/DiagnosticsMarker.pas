unit DiagnosticsMarker;

{$mode objfpc}{$H+}

interface

uses
  Classes, Graphics, SynEdit, HttpFileAST, DiagnosticsColors;

type
  { colors the editor lines that have diagnostics; the worst severity wins }
  TDiagnosticsMarker = class(TComponent)
  private
    FEditor: TSynEdit;
    FLines: array of Integer;
    FSeverities: array of THttpSeverity;
    function TryGetSeverity(ALine: Integer; out ASeverity: THttpSeverity): Boolean;
    procedure SpecialLineColors(Sender: TObject; Line: Integer;
      var Special: Boolean; var FG, BG: TColor);
  public
    constructor Create(AOwner: TComponent; AEditor: TSynEdit); reintroduce;
    procedure Mark(ADiagnostics: THttpParseErrorList);
  end;

implementation

constructor TDiagnosticsMarker.Create(AOwner: TComponent; AEditor: TSynEdit);
begin
  inherited Create(AOwner);
  FEditor := AEditor;
  FEditor.OnSpecialLineColors := @SpecialLineColors;
end;

procedure TDiagnosticsMarker.Mark(ADiagnostics: THttpParseErrorList);
var
  I: Integer;
begin
  SetLength(FLines, ADiagnostics.Count);
  SetLength(FSeverities, ADiagnostics.Count);
  for I := 0 to ADiagnostics.Count - 1 do
  begin
    FLines[I] := ADiagnostics[I].Row;
    FSeverities[I] := ADiagnostics[I].Severity;
  end;
  FEditor.Invalidate;
end;

function TDiagnosticsMarker.TryGetSeverity(ALine: Integer;
  out ASeverity: THttpSeverity): Boolean;
var
  I: Integer;
begin
  Result := False;
  ASeverity := High(THttpSeverity);
  for I := 0 to High(FLines) do
    if FLines[I] = ALine then
    begin
      Result := True;
      if FSeverities[I] < ASeverity then
        ASeverity := FSeverities[I];
    end;
end;

procedure TDiagnosticsMarker.SpecialLineColors(Sender: TObject; Line: Integer;
  var Special: Boolean; var FG, BG: TColor);
var
  Severity: THttpSeverity;
begin
  if not TryGetSeverity(Line, Severity) then
    Exit;
  Special := True;
  BG := SeverityLineColor(Severity);
end;

end.
