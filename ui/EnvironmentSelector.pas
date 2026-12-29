(* EnvironmentSelector - the toolbar drop down that picks the environment. *)
unit EnvironmentSelector;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, StdCtrls, EnvironmentCatalog, EnvironmentDetector;

type
  TEnvironmentSelector = class(TComponent)
  private
    FCombo: TComboBox;
    FCatalog: TEnvironmentCatalog;
    FDetector: TEnvironmentDetector;
    FDirectory: string;
    FEnvironment: string;
    FOnChange: TNotifyEvent;
    function AutomaticCaption: string;
    procedure ComboChange(Sender: TObject);
    procedure ComboDropDown(Sender: TObject);
  public
    constructor Create(AOwner: TComponent; AParent: TWinControl); reintroduce;
    destructor Destroy; override;
    { lists the environments of ADirectory; rescans only when it changed }
    procedure ShowDirectory(const ADirectory: string);
    procedure Reload;
    { '' = automatic }
    property Environment: string read FEnvironment;
    property Combo: TComboBox read FCombo;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

constructor TEnvironmentSelector.Create(AOwner: TComponent; AParent: TWinControl);
begin
  inherited Create(AOwner);
  FCatalog := TEnvironmentCatalog.Create;
  FDetector := TEnvironmentDetector.Create;
  FCombo := TComboBox.Create(Self);
  FCombo.Parent := AParent;
  FCombo.Style := csDropDownList;
  FCombo.Hint := 'Environment used by $dotenv';
  FCombo.ShowHint := True;
  FCombo.OnChange := @ComboChange;
  FCombo.OnDropDown := @ComboDropDown;
end;

destructor TEnvironmentSelector.Destroy;
begin
  FDetector.Free;
  FCatalog.Free;
  inherited Destroy;
end;

function TEnvironmentSelector.AutomaticCaption: string;
var
  Detected: string;
begin
  Detected := FDetector.Detect;
  if Detected = '' then
    Result := 'Env: auto'
  else
    Result := 'Env: auto (' + Detected + ')';
end;

procedure TEnvironmentSelector.ShowDirectory(const ADirectory: string);
begin
  if ADirectory = FDirectory then
    Exit;
  FDirectory := ADirectory;
  Reload;
end;

procedure TEnvironmentSelector.Reload;
var
  Names: TStringList;
begin
  Names := TStringList.Create;
  try
    FCatalog.ListEnvironments(FDirectory, Names);
    // the choice survives a folder without that file: $dotenv then reads ".env" only
    if (FEnvironment <> '') and (Names.IndexOf(FEnvironment) < 0) then
      Names.Add(FEnvironment);
    Names.Insert(0, AutomaticCaption);
    FCombo.Items.Assign(Names);
    if FEnvironment = '' then
      FCombo.ItemIndex := 0
    else
      FCombo.ItemIndex := Names.IndexOf(FEnvironment);
  finally
    Names.Free;
  end;
end;

procedure TEnvironmentSelector.ComboDropDown(Sender: TObject);
begin
  Reload; // files may have been added outside the application
end;

procedure TEnvironmentSelector.ComboChange(Sender: TObject);
begin
  if FCombo.ItemIndex > 0 then
    FEnvironment := FCombo.Items[FCombo.ItemIndex]
  else
    FEnvironment := '';
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

end.
