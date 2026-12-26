unit DiagnosticsColors;

{$mode objfpc}{$H+}

interface

uses
  Graphics, HttpFileAST, UITheme;

{ the theme color of a severity }
function SeverityColor(ASeverity: THttpSeverity): TColor;
{ a faint tint of it over the editor background }
function SeverityLineColor(ASeverity: THttpSeverity): TColor;

implementation

function SeverityColor(ASeverity: THttpSeverity): TColor;
const
  ThemeColors: array[THttpSeverity] of TThemeColor = (tcError, tcWarning, tcAccent);
begin
  Result := Palette[ThemeColors[ASeverity]];
end;

function SeverityLineColor(ASeverity: THttpSeverity): TColor;
const
  TintPercent = 22;

  function Mix(ABase, ATint: Byte): Byte;
  begin
    Result := ABase + (Integer(ATint) - ABase) * TintPercent div 100;
  end;

var
  Base, Tint: TColor;
begin
  Base := ColorToRGB(Palette[tcSurface]);
  Tint := ColorToRGB(SeverityColor(ASeverity));
  Result := RGBToColor(Mix(Red(Base), Red(Tint)), Mix(Green(Base), Green(Tint)),
    Mix(Blue(Base), Blue(Tint)));
end;

end.
