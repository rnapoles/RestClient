(* SearchReplacePanel - compact, Sublime Text like search and replace panel.
   Enter: next, Shift+Enter: previous, Alt+Enter: find all.
   In the replace field Enter replaces, Ctrl+Alt+Enter replaces all.
   Alt+R / Alt+C / Alt+W toggle the options. *)
unit SearchReplacePanel;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, ActnList, LCLType,
  UITheme, UIControls, TextSearchIntf;

type
  TSearchReplacePanel = class(TCustomPanel)
  private
    FSearch: ITextSearch;
    FFindRow, FReplaceRow, FSpacer: TPanel;
    FFindEdit, FReplaceEdit: TEdit;
    FStatus: TLabel;
    FFindButton, FPreviousButton, FNextButton, FFindAllButton: TFlatButton;
    FReplaceButton, FReplaceAllButton: TFlatButton;
    FToggles: array[TSearchOption] of TAction;
    FToggleButtons: array[TSearchOption] of TFlatButton;
    procedure FitButtons;
    procedure ShowStepButtons(AShow: Boolean);
    function NewRow(ATop: Integer): TPanel;
    function NewEdit(ARow: TPanel; const AHint: string): TEdit;
    function NewButton(ARow: TPanel; const AText, AHint: string; AAlign: TAlign;
      ALeft: Integer; AOnClick: TNotifyEvent): TFlatButton;
    procedure NewToggle(AOption: TSearchOption; const AText, AHint: string);
    function Options: TSearchOptions;
    procedure ShowResult(AFound: Boolean; const AMessage: string = '');
    procedure ShowError;
    procedure QueryChanged(Sender: TObject);
    procedure ToggleExecute(Sender: TObject);
    procedure FindClick(Sender: TObject);
    procedure FindNextClick(Sender: TObject);
    procedure FindPreviousClick(Sender: TObject);
    procedure FindAllClick(Sender: TObject);
    procedure ReplaceClick(Sender: TObject);
    procedure ReplaceAllClick(Sender: TObject);
    procedure EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    constructor CreateFor(AOwner: TComponent; const ASearch: ITextSearch);
    { shows the panel and puts the cursor in the search field }
    procedure Open(AWithReplace: Boolean);
    procedure Close;
    procedure Find(ABackwards: Boolean);
    function HasQuery: Boolean;
    procedure ApplyTheme;
  end;

implementation

constructor TSearchReplacePanel.CreateFor(AOwner: TComponent; const ASearch: ITextSearch);
begin
  inherited Create(AOwner);
  FSearch := ASearch;
  Visible := False;
  BevelOuter := bvNone;
  AutoSize := True;
  AccessibleName := 'Search and replace';

  FFindRow := NewRow(0);
  NewToggle(soRegEx, 'RE', 'Regular expression (Alt+R)');
  NewToggle(soCaseSensitive, 'CS', 'Case sensitive (Alt+C)');
  NewToggle(soWholeWord, '""', 'Whole word (Alt+W)');
  FFindButton := NewButton(FFindRow, 'Find', 'Find from the cursor', alRight, 1000, @FindClick);
  FPreviousButton := NewButton(FFindRow, 'Prev', 'Find previous (Shift+F3)', alRight, 2000, @FindPreviousClick);
  FNextButton := NewButton(FFindRow, 'Next', 'Find next (F3)', alRight, 3000, @FindNextClick);
  FFindAllButton := NewButton(FFindRow, 'Find All', 'Highlight all matches (Alt+Enter)', alRight, 4000, @FindAllClick);
  FStatus := TLabel.Create(Self);
  FStatus.Parent := Self;
  FStatus.Top := 2000;
  FStatus.Align := alTop; // its own line, so that it never squeezes the fields
  FStatus.BorderSpacing.Left := 6;
  FStatus.Visible := False;
  FFindEdit := NewEdit(FFindRow, 'Find');
  FFindEdit.OnChange := @QueryChanged;

  FReplaceRow := NewRow(1000);
  // keeps both fields aligned
  FSpacer := TPanel.Create(Self);
  FSpacer.Parent := FReplaceRow;
  FSpacer.BevelOuter := bvNone;
  FSpacer.Align := alLeft;
  FReplaceButton := NewButton(FReplaceRow, 'Replace', 'Replace (Enter)', alRight, 1000, @ReplaceClick);
  FReplaceAllButton := NewButton(FReplaceRow, 'Replace All', 'Replace all (Ctrl+Alt+Enter)', alRight, 2000,
    @ReplaceAllClick);
  FReplaceEdit := NewEdit(FReplaceRow, 'Replace');
end;

{ widths depend on the form font, which is only known once the panel is on a form }
procedure TSearchReplacePanel.FitButtons;

  procedure SameWidth(AFirst, ASecond: TFlatButton);
  begin
    if AFirst.Width > ASecond.Width then
      ASecond.Width := AFirst.Width
    else
      AFirst.Width := ASecond.Width;
  end;

  procedure Fit(ARow: TPanel);
  var
    I: Integer;
  begin
    for I := 0 to ARow.ControlCount - 1 do
      if ARow.Controls[I] is TFlatButton then
      begin
        TFlatButton(ARow.Controls[I]).FitWidth;
        ARow.Controls[I].Invalidate; // the caption is centred, so repaint it
      end;
  end;

var
  Option: TSearchOption;
  Total: Integer;
begin
  Fit(FFindRow);
  Fit(FReplaceRow);
  Total := 0;
  for Option := Low(TSearchOption) to High(TSearchOption) do
  begin
    FToggleButtons[Option].Width := Scale96ToForm(28); // icon sized
    Inc(Total, FToggleButtons[Option].Width);
  end;
  FSpacer.Width := Total;
  // equal button columns give both fields the same width
  if FReplaceRow.Visible then
  begin
    SameWidth(FFindButton, FReplaceButton);
    SameWidth(FFindAllButton, FReplaceAllButton);
  end;
end;

procedure TSearchReplacePanel.ShowStepButtons(AShow: Boolean);
begin
  FFindRow.DisableAlign;
  try
    FPreviousButton.Visible := AShow;
    FNextButton.Visible := AShow;
    // a re-shown control keeps its old Left, so restate the right-to-left order
    FFindButton.Left := 1000;
    FPreviousButton.Left := 2000;
    FNextButton.Left := 3000;
    FFindAllButton.Left := 4000;
  finally
    FFindRow.EnableAlign;
  end;
end;

function TSearchReplacePanel.NewRow(ATop: Integer): TPanel;
begin
  Result := TPanel.Create(Self);
  Result.Parent := Self;
  Result.BevelOuter := bvNone;
  Result.Height := Scale96ToFont(30);
  Result.Top := ATop;
  Result.Align := alTop;
end;

function TSearchReplacePanel.NewEdit(ARow: TPanel; const AHint: string): TEdit;
begin
  Result := TEdit.Create(Self);
  Result.Parent := ARow;
  Result.Align := alClient;
  Result.BorderSpacing.Around := 3;
  Result.TextHint := AHint;
  Result.AccessibleName := AHint;
  Result.TabOrder := 0;
  Result.Constraints.MinWidth := 90;
  Result.OnKeyDown := @EditKeyDown;
end;

function TSearchReplacePanel.NewButton(ARow: TPanel; const AText, AHint: string;
  AAlign: TAlign; ALeft: Integer; AOnClick: TNotifyEvent): TFlatButton;
begin
  Result := TFlatButton.Create(Self);
  Result.Parent := ARow;
  Result.SetText(AText);
  Result.Hint := AHint;
  Result.AccessibleName := AHint;
  Result.Left := ALeft;
  Result.Align := AAlign;
  Result.OnClick := AOnClick;
end;

procedure TSearchReplacePanel.NewToggle(AOption: TSearchOption; const AText, AHint: string);
var
  Act: TAction;
begin
  Act := TAction.Create(Self);
  Act.AutoCheck := True;
  Act.Hint := AHint;
  Act.OnExecute := @ToggleExecute;
  FToggles[AOption] := Act;
  FToggleButtons[AOption] := NewButton(FFindRow, AText, AHint, alLeft,
    (Ord(AOption) + 1) * 100, nil);
  FToggleButtons[AOption].Setup(Act, AText, nil, -1);
  FToggleButtons[AOption].AccessibleName := AHint;
end;

function TSearchReplacePanel.Options: TSearchOptions;
var
  Option: TSearchOption;
begin
  Result := [];
  for Option := Low(TSearchOption) to High(TSearchOption) do
    if FToggles[Option].Checked then Include(Result, Option);
end;

function TSearchReplacePanel.HasQuery: Boolean;
begin
  Result := FFindEdit.Text <> '';
end;

procedure TSearchReplacePanel.Open(AWithReplace: Boolean);
var
  Selected: string;
begin
  Selected := FSearch.SelectedLine;
  FReplaceRow.Visible := AWithReplace;
  // replace mode keeps the find row short; F3 and Shift+F3 still step
  ShowStepButtons(not AWithReplace);
  Visible := True;
  FitButtons;
  if Selected <> '' then
    FFindEdit.Text := Selected;
  if FFindEdit.CanFocus then
  begin
    FFindEdit.SetFocus;
    FFindEdit.SelectAll;
  end;
end;

procedure TSearchReplacePanel.Close;
begin
  FSearch.ClearHighlight;
  Visible := False;
end;

procedure TSearchReplacePanel.ShowResult(AFound: Boolean; const AMessage: string);
begin
  if AFound then
    FFindEdit.Font.Color := Palette[tcText]
  else
    FFindEdit.Font.Color := Palette[tcError];
  if (AMessage = '') and not AFound then
    FStatus.Caption := 'No results'
  else
    FStatus.Caption := AMessage;
  FStatus.Visible := FStatus.Caption <> '';
end;

procedure TSearchReplacePanel.ShowError;
begin
  ShowResult(False, 'Invalid expression');
end;

procedure TSearchReplacePanel.QueryChanged(Sender: TObject);
begin
  FSearch.ClearHighlight;
  if not Visible then Exit;
  try
    ShowResult(FSearch.FindFirst(FFindEdit.Text, Options));
  except
    on Exception do ShowError;
  end;
end;

procedure TSearchReplacePanel.ToggleExecute(Sender: TObject);
var
  Option: TSearchOption;
begin
  for Option := Low(TSearchOption) to High(TSearchOption) do
    FToggleButtons[Option].Invalidate;
  QueryChanged(Sender);
end;

procedure TSearchReplacePanel.Find(ABackwards: Boolean);
begin
  if not HasQuery then Exit;
  try
    ShowResult(FSearch.FindNext(FFindEdit.Text, Options, ABackwards));
  except
    on Exception do ShowError;
  end;
end;

procedure TSearchReplacePanel.FindClick(Sender: TObject);
begin
  if HasQuery then QueryChanged(Sender);
end;

procedure TSearchReplacePanel.FindNextClick(Sender: TObject);
begin
  Find(False);
end;

procedure TSearchReplacePanel.FindPreviousClick(Sender: TObject);
begin
  Find(True);
end;

procedure TSearchReplacePanel.FindAllClick(Sender: TObject);
var
  Count: Integer;
begin
  if not HasQuery then Exit;
  try
    Count := FSearch.FindAll(FFindEdit.Text, Options);
    ShowResult(Count > 0, Format('%d match(es)', [Count]));
  except
    on Exception do ShowError;
  end;
end;

procedure TSearchReplacePanel.ReplaceClick(Sender: TObject);
begin
  if not HasQuery then Exit;
  try
    ShowResult(FSearch.Replace(FFindEdit.Text, FReplaceEdit.Text, Options));
  except
    on Exception do ShowError;
  end;
end;

procedure TSearchReplacePanel.ReplaceAllClick(Sender: TObject);
var
  Count: Integer;
begin
  if not HasQuery then Exit;
  try
    Count := FSearch.ReplaceAll(FFindEdit.Text, FReplaceEdit.Text, Options);
    ShowResult(Count > 0, Format('%d replaced', [Count]));
  except
    on Exception do ShowError;
  end;
end;

procedure TSearchReplacePanel.EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  Option: TSearchOption;
begin
  if (Key = VK_RETURN) and (Shift = [ssCtrl, ssAlt]) and FReplaceRow.Visible then
    ReplaceAllClick(Sender)
  else if (Key = VK_RETURN) and (Shift = [ssAlt]) then
    FindAllClick(Sender)
  else if (Key = VK_RETURN) and (Sender = FReplaceEdit) and (Shift = []) then
    ReplaceClick(Sender)
  else if Key = VK_RETURN then
    Find(ssShift in Shift)
  else if (Shift = [ssAlt]) and ((Key = VK_R) or (Key = VK_C) or (Key = VK_W)) then
  begin
    case Key of
      VK_R: Option := soRegEx;
      VK_C: Option := soCaseSensitive;
    else
      Option := soWholeWord;
    end;
    FToggles[Option].Execute;
  end
  else if (Key = VK_TAB) and (Sender = FFindEdit) and (Shift = []) and FReplaceRow.Visible then
    FReplaceEdit.SetFocus
  else if (Key = VK_TAB) and (Sender = FReplaceEdit) and (Shift = [ssShift]) then
    FFindEdit.SetFocus
  else
    Exit;
  Key := 0;
end;

procedure TSearchReplacePanel.ApplyTheme;

  procedure Paint(AEdit: TEdit);
  begin
    AEdit.Color := Palette[tcSurfaceAlt];
    AEdit.Font.Color := Palette[tcText];
  end;

begin
  Color := Palette[tcSurface];
  FFindRow.Color := Color;
  FReplaceRow.Color := Color;
  FStatus.Font.Color := Palette[tcMuted];
  Paint(FFindEdit);
  Paint(FReplaceEdit);
  Invalidate;
end;

end.
