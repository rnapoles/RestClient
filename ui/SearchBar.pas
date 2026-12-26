unit SearchBar;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, ExtCtrls, StdCtrls, LCLType, UITheme;

type
  TSearchEvent = procedure(const AQuery: string; ABackwards: Boolean) of object;
  TQueryEvent = procedure(const AQuery: string) of object;

  { one-line search box. Typing raises OnQuery, Enter / Shift+Enter raise
    OnSearch, Escape clears. It knows nothing about what is searched. }
  TSearchBar = class(TCustomPanel)
  private
    FEdit: TEdit;
    FOnQuery: TQueryEvent;
    FOnSearch: TSearchEvent;
    procedure EditChange(Sender: TObject);
    procedure EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    function GetQuery: string;
  public
    constructor CreateWithHint(AOwner: TComponent; const AHint: string);
    procedure Activate;
    procedure Search(ABackwards: Boolean);
    procedure ApplyTheme;
    procedure ShowFound(AFound: Boolean);
    property Query: string read GetQuery;
    property OnQuery: TQueryEvent read FOnQuery write FOnQuery;
    property OnSearch: TSearchEvent read FOnSearch write FOnSearch;
  end;

implementation

constructor TSearchBar.CreateWithHint(AOwner: TComponent; const AHint: string);
begin
  inherited Create(AOwner);
  BevelOuter := bvNone;
  AutoSize := True;
  FEdit := TEdit.Create(Self);
  FEdit.Parent := Self;
  FEdit.Align := alTop;
  FEdit.BorderSpacing.Around := 4;
  FEdit.TextHint := AHint;
  FEdit.OnChange := @EditChange;
  FEdit.OnKeyDown := @EditKeyDown;
end;

function TSearchBar.GetQuery: string;
begin
  Result := FEdit.Text;
end;

procedure TSearchBar.Activate;
begin
  if not FEdit.CanFocus then Exit;
  FEdit.SetFocus;
  FEdit.SelectAll;
end;

procedure TSearchBar.Search(ABackwards: Boolean);
begin
  if (Query <> '') and Assigned(FOnSearch) then
    FOnSearch(Query, ABackwards);
end;

procedure TSearchBar.ApplyTheme;
begin
  Color := Palette[tcSurface];
  FEdit.Color := Palette[tcSurfaceAlt];
  FEdit.Font.Color := Palette[tcText];
end;

procedure TSearchBar.ShowFound(AFound: Boolean);
begin
  if AFound then
    FEdit.Font.Color := Palette[tcText]
  else
    FEdit.Font.Color := Palette[tcError];
end;

procedure TSearchBar.EditChange(Sender: TObject);
begin
  ShowFound(True);
  if Assigned(FOnQuery) then
    FOnQuery(Query);
end;

procedure TSearchBar.EditKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  case Key of
    VK_RETURN: Search(ssShift in Shift);
    VK_ESCAPE: FEdit.Clear;
  else
    Exit;
  end;
  Key := 0;
end;

end.
