(* EnvironmentDialog - lists, edits and creates the environment files of a directory. *)
unit EnvironmentDialog;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, Graphics,
  EnvironmentCatalog, EnvironmentName, UITheme;

type
  TEnvironmentDialog = class(TForm)
  private
    FDirectory: string;
    FCatalog: TEnvironmentCatalog;
    FFiles: TListBox;
    FEditor: TMemo;
    FSaveButton: TButton;
    FCurrent: string;
    procedure BuildControls;
    procedure ReloadFiles(const ASelect: string);
    procedure LoadFile(const AName: string);
    function PathOf(const AName: string): string;
    function SaveCurrent: Boolean;
    function ConfirmDiscard: Boolean;
    procedure FileSelected(Sender: TObject; User: Boolean);
    procedure NewClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure CanCloseForm(Sender: TObject; var CanClose: Boolean);
  public
    constructor Create(AOwner: TComponent; const ADirectory: string); reintroduce;
    destructor Destroy; override;
  end;

implementation

constructor TEnvironmentDialog.Create(AOwner: TComponent; const ADirectory: string);
begin
  inherited CreateNew(AOwner);
  FDirectory := IncludeTrailingPathDelimiter(ADirectory);
  FCatalog := TEnvironmentCatalog.Create;
  Caption := 'Environment Variables - ' + FDirectory;
  Width := Scale96ToForm(720);
  Height := Scale96ToForm(460);
  Position := poOwnerFormCenter;
  OnCloseQuery := @CanCloseForm;
  BuildControls;
  ReloadFiles('.env');
end;

destructor TEnvironmentDialog.Destroy;
begin
  FCatalog.Free;
  inherited Destroy;
end;

procedure TEnvironmentDialog.BuildControls;
var
  Bar: TPanel;

  function NewButton(const ACaption: string; AAlign: TAlign): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := Bar;
    Result.Caption := ACaption;
    Result.Width := Scale96ToForm(90);
    Result.Align := AAlign;
    Result.BorderSpacing.Around := Scale96ToForm(6);
  end;

var
  CloseButton: TButton;
begin
  Color := Palette[tcSurface];
  Font.Color := Palette[tcText];

  Bar := TPanel.Create(Self);
  Bar.Parent := Self;
  Bar.Align := alBottom;
  Bar.Height := Scale96ToForm(44);
  Bar.BevelOuter := bvNone;

  NewButton('New...', alLeft).OnClick := @NewClick;
  CloseButton := NewButton('Close', alRight);
  CloseButton.ModalResult := mrClose;
  CloseButton.Cancel := True;
  FSaveButton := NewButton('Save', alRight);
  FSaveButton.OnClick := @SaveClick;

  FFiles := TListBox.Create(Self);
  FFiles.Parent := Self;
  FFiles.Align := alLeft;
  FFiles.Width := Scale96ToForm(180);
  FFiles.Color := Palette[tcSurfaceAlt];
  FFiles.OnSelectionChange := @FileSelected;

  FEditor := TMemo.Create(Self);
  FEditor.Parent := Self;
  FEditor.Align := alClient;
  FEditor.ScrollBars := ssAutoBoth;
  FEditor.WordWrap := False;
  FEditor.Font.Name := 'Courier New';
  FEditor.Color := Palette[tcSurface];
end;

function TEnvironmentDialog.PathOf(const AName: string): string;
begin
  Result := FDirectory + AName;
end;

procedure TEnvironmentDialog.ReloadFiles(const ASelect: string);
var
  Index: Integer;
begin
  FCatalog.ListFiles(FDirectory, FFiles.Items);
  Index := FFiles.Items.IndexOf(ASelect);
  if (Index < 0) and (FFiles.Items.Count > 0) then
    Index := 0;
  FFiles.ItemIndex := Index;
  if Index < 0 then
    LoadFile('')
  else
    LoadFile(FFiles.Items[Index]);
end;

procedure TEnvironmentDialog.LoadFile(const AName: string);
begin
  FCurrent := '';
  FEditor.Clear;
  if AName <> '' then
  try
    FEditor.Lines.LoadFromFile(PathOf(AName));
    FCurrent := AName;
  except
    on E: Exception do
      MessageDlg('Error', 'Could not read ' + AName + ': ' + E.Message, mtError, [mbOK], 0);
  end;
  FEditor.Modified := False;
  FEditor.Enabled := FCurrent <> '';
  FSaveButton.Enabled := FCurrent <> '';
end;

function TEnvironmentDialog.SaveCurrent: Boolean;
begin
  Result := True;
  if FCurrent = '' then
    Exit;
  try
    FEditor.Lines.SaveToFile(PathOf(FCurrent));
    FEditor.Modified := False;
  except
    on E: Exception do
    begin
      MessageDlg('Error', 'Could not save ' + FCurrent + ': ' + E.Message, mtError, [mbOK], 0);
      Result := False;
    end;
  end;
end;

{ True when the editor may be replaced or closed }
function TEnvironmentDialog.ConfirmDiscard: Boolean;
begin
  Result := True;
  if not FEditor.Modified then
    Exit;
  case MessageDlg('Save Changes', Format('Do you want to save changes to "%s"?', [FCurrent]),
    mtConfirmation, [mbYes, mbNo, mbCancel], 0) of
    mrYes: Result := SaveCurrent;
    mrNo: FEditor.Modified := False;
  else
    Result := False;
  end;
end;

procedure TEnvironmentDialog.FileSelected(Sender: TObject; User: Boolean);
var
  Chosen: string;
begin
  if FFiles.ItemIndex < 0 then
    Exit;
  Chosen := FFiles.Items[FFiles.ItemIndex];
  if Chosen = FCurrent then
    Exit;
  if ConfirmDiscard then
    LoadFile(Chosen)
  else
    FFiles.ItemIndex := FFiles.Items.IndexOf(FCurrent);
end;

procedure TEnvironmentDialog.NewClick(Sender: TObject);
var
  Chosen, FileName: string;
  Stream: TFileStream;
begin
  Chosen := '';
  if not ConfirmDiscard or
     not InputQuery('New Environment', 'Name (empty creates .env):', Chosen) then
    Exit;
  Chosen := Trim(Chosen);
  if Chosen = '' then
    FileName := '.env'
  else if TEnvironmentName.IsValid(Chosen) and not SameText(Chosen, 'example') and
          not SameText(Chosen, 'sample') then
    FileName := '.env.' + Chosen
  else
  begin
    MessageDlg('Error', 'Use letters, digits, "_" and "-" ("example" and "sample" are reserved).',
      mtError, [mbOK], 0);
    Exit;
  end;
  if not FileExists(PathOf(FileName)) then
  try
    Stream := TFileStream.Create(PathOf(FileName), fmCreate);
    Stream.Free;
  except
    on E: Exception do
      MessageDlg('Error', 'Could not create ' + FileName + ': ' + E.Message, mtError, [mbOK], 0);
  end;
  ReloadFiles(FileName);
end;

procedure TEnvironmentDialog.SaveClick(Sender: TObject);
begin
  SaveCurrent;
end;

procedure TEnvironmentDialog.CanCloseForm(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := ConfirmDiscard;
end;

end.
