(* UITheme - light and dark palettes, system theme detection, persistence and
   the colouring of editors and highlighters. *)
unit UITheme;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Graphics, SynEdit, SynEditHighlighter;

type
  TThemeMode = (tmSystem, tmLight, tmDark);

  TThemeColor = (tcWindow, tcSurface, tcSurfaceAlt, tcBorder, tcText, tcMuted,
    tcAccent, tcAccentText, tcHover, tcSelected, tcSuccess, tcWarning, tcError,
    tcComment, tcKeyword, tcProperty, tcString, tcNumber, tcVariable);

  TPalette = array[TThemeColor] of TColor;

var
  Palette: TPalette;            // the colours currently on screen
  ThemeMode: TThemeMode = tmSystem;
  MonoFont: string = {$IFDEF WINDOWS}'Consolas'{$ELSE}{$IFDEF DARWIN}'Menlo'{$ELSE}'DejaVu Sans Mono'{$ENDIF}{$ENDIF};

procedure LoadThemeMode;
procedure SaveThemeMode;
function IsDarkTheme: Boolean;
function TargetPalette: TPalette;
function MixPalette(const AFrom, ATo: TPalette; AStep, ASteps: Integer): TPalette;

procedure StyleEditor(AEditor: TSynEdit);
procedure StyleHighlighter(AHighlighter: TSynCustomHighlighter);
{ dark title bar and scrollbars where the platform offers them (Windows 10+) }
procedure StyleNativeWindow(AControl: TWinControl; AIsForm: Boolean = False);

implementation

uses
  IniFiles
  {$IFDEF WINDOWS}, Windows, Registry{$ELSE}, Process{$ENDIF};

const
  // $RRGGBB; text colours keep at least 4.5:1 against the surfaces
  Colors: array[Boolean, TThemeColor] of LongWord = (
    ($EEF1F5, $FFFFFF, $F7F8FA, $D3D9E2, $1C2430, $526071, $1F5BC9, $FFFFFF,
     $E8EDF5, $D9E6FC, $17673A, $805000, $B3261E,
     $5C6878, $1F5BC9, $833485, $17673A, $8F4700, $A1330B),
    ($12161C, $1A2029, $222A35, $333E4D, $E6EAF0, $A3AFBF, $7FAAFF, $0C1322,
     $2A3441, $263C62, $6FD59A, $F0BC5E, $FF938A,
     $8F9CAF, $7FAAFF, $D5A6E8, $93D8A8, $F2AD77, $F2C770));

function HexColor(AValue: LongWord): TColor;
begin
  Result := RGBToColor((AValue shr 16) and $FF, (AValue shr 8) and $FF, AValue and $FF);
end;

function SystemPrefersDark: Boolean;
{$IFDEF WINDOWS}
var
  Reg: TRegistry;
begin
  Result := False;
  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly('Software\Microsoft\Windows\CurrentVersion\Themes\Personalize') and
       Reg.ValueExists('AppsUseLightTheme') then
      Result := Reg.ReadInteger('AppsUseLightTheme') = 0;
  finally
    Reg.Free;
  end;
end;
{$ELSE}
var
  Output: string;
begin
  Output := '';
  try
    {$IFDEF DARWIN}
    RunCommand('defaults', ['read', '-g', 'AppleInterfaceStyle'], Output);
    {$ELSE}
    Output := GetEnvironmentVariable('GTK_THEME');
    if Output = '' then
      RunCommand('gsettings', ['get', 'org.gnome.desktop.interface', 'color-scheme'], Output);
    {$ENDIF}
  except
    Output := ''; // the tool is missing: assume light
  end;
  Result := Pos('dark', LowerCase(Output)) > 0;
end;
{$ENDIF}

function ConfigFile: string;
begin
  Result := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) + 'ui.ini';
end;

procedure LoadThemeMode;
var
  Ini: TIniFile;
  Value: string;
begin
  ThemeMode := tmSystem;
  try
    Ini := TIniFile.Create(ConfigFile);
    try
      Value := Ini.ReadString('ui', 'theme', 'system');
      if Value = 'light' then ThemeMode := tmLight
      else if Value = 'dark' then ThemeMode := tmDark;
    finally
      Ini.Free;
    end;
  except
    // an unreadable preference must not stop the application
  end;
end;

procedure SaveThemeMode;
const
  Names: array[TThemeMode] of string = ('system', 'light', 'dark');
var
  Ini: TIniFile;
begin
  try
    ForceDirectories(GetAppConfigDir(False));
    Ini := TIniFile.Create(ConfigFile);
    try
      Ini.WriteString('ui', 'theme', Names[ThemeMode]);
      Ini.UpdateFile;
    finally
      Ini.Free;
    end;
  except
    // not being able to save only loses the preference
  end;
end;

function IsDarkTheme: Boolean;
begin
  Result := (ThemeMode = tmDark) or ((ThemeMode = tmSystem) and SystemPrefersDark);
end;

function TargetPalette: TPalette;
var
  C: TThemeColor;
  Dark: Boolean;
begin
  Dark := IsDarkTheme;
  for C := Low(TThemeColor) to High(TThemeColor) do
    Result[C] := HexColor(Colors[Dark, C]);
end;

function MixPalette(const AFrom, ATo: TPalette; AStep, ASteps: Integer): TPalette;
var
  C: TThemeColor;

  function Mix(A, B: Byte): Byte;
  begin
    Result := A + (Integer(B) - A) * AStep div ASteps;
  end;

begin
  for C := Low(TThemeColor) to High(TThemeColor) do
    Result[C] := RGBToColor(Mix(Red(AFrom[C]), Red(ATo[C])),
      Mix(Green(AFrom[C]), Green(ATo[C])), Mix(Blue(AFrom[C]), Blue(ATo[C])));
end;

procedure StyleEditor(AEditor: TSynEdit);
var
  I: Integer;
begin
  AEditor.BorderStyle := bsNone;
  AEditor.Font.Name := MonoFont;
  AEditor.Font.Quality := fqCleartypeNatural;
  AEditor.ExtraLineSpacing := 3;
  AEditor.RightEdgeColor := Palette[tcSurface];
  AEditor.Color := Palette[tcSurface];
  AEditor.Font.Color := Palette[tcText];
  AEditor.SelectedColor.Background := Palette[tcSelected];
  AEditor.SelectedColor.Foreground := Palette[tcText];
  AEditor.BracketMatchColor.Background := Palette[tcHover];
  AEditor.BracketMatchColor.Foreground := Palette[tcAccent];
  AEditor.Gutter.Color := Palette[tcSurfaceAlt];
  for I := 0 to AEditor.Gutter.Parts.Count - 1 do
  begin
    AEditor.Gutter.Parts[I].MarkupInfo.Background := Palette[tcSurfaceAlt];
    AEditor.Gutter.Parts[I].MarkupInfo.Foreground := Palette[tcMuted];
  end;
  AEditor.Invalidate;
end;

procedure StyleHighlighter(AHighlighter: TSynCustomHighlighter);
var
  I: Integer;
  Attr: TSynHighlighterAttributes;
  Name: string;
  Color: TThemeColor;

  function Has(const APart: string): Boolean;
  begin
    Result := Pos(APart, Name) > 0;
  end;

begin
  for I := 0 to AHighlighter.AttrCount - 1 do
  begin
    Attr := AHighlighter.Attribute[I];
    Name := LowerCase(Attr.StoredName);
    if Has('space') then Continue;
    if Has('comment') or Has('version') then Color := tcComment
    else if Has('invalid') then Color := tcError
    else if Has('variable') or Has('separator') then Color := tcVariable
    else if Has('header value') or Has('body') then Color := tcText
    else if Has('property') or Has('header name') or Has('attribute name') then Color := tcProperty
    else if Has('string') or Has('value') then Color := tcString
    else if Has('number') or Has('boolean') or Has('null') or Has('file') then Color := tcNumber
    else if Has('method') or Has('directive') or Has('url') or Has('query') or
            Has('element') or Has('reserved') or Has('key') then Color := tcKeyword
    else if Has('symbol') or Has('punct') or Has('brace') then Color := tcMuted
    else Color := tcText;
    Attr.Foreground := Palette[Color];
    Attr.Background := clNone;
  end;
end;

{$IFDEF WINDOWS}
function DwmSetWindowAttribute(Wnd: HWND; Attr: DWORD; Data: Pointer; Size: DWORD): HRESULT;
  stdcall; external 'dwmapi.dll';
function SetWindowTheme(Wnd: HWND; AppName, IdList: PWideChar): HRESULT;
  stdcall; external 'uxtheme.dll';
{$ENDIF}

procedure StyleNativeWindow(AControl: TWinControl; AIsForm: Boolean);
{$IFDEF WINDOWS}
var
  Dark: LongBool;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  if not AControl.HandleAllocated then Exit;
  Dark := IsDarkTheme;
  if AIsForm then
    DwmSetWindowAttribute(AControl.Handle, 20, @Dark, SizeOf(Dark))
  else if Dark then
    SetWindowTheme(AControl.Handle, 'DarkMode_Explorer', nil)
  else
    SetWindowTheme(AControl.Handle, 'Explorer', nil);
  {$ENDIF}
end;

end.
