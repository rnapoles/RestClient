(* RecentFilesMenu - shows TRecentFiles in a submenu, one TAction per item.
   The items are created once and reused, so none is freed while it runs. *)
unit RecentFilesMenu;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Menus, ActnList, RecentFiles;

type
  TOpenFileEvent = procedure(const AFileName: string) of object;

  TRecentFilesMenu = class(TComponent)
  private
    FFiles: TRecentFiles;
    FOnOpen: TOpenFileEvent;
    FRootAction, FClearAction: TAction;
    FActions: array[0..MaxRecentFiles - 1] of TAction;
    procedure ItemExecute(Sender: TObject);
    procedure Refresh(Sender: TObject);
  public
    { the items are inserted above the ones ARoot already has }
    constructor Create(AOwner: TComponent; AFiles: TRecentFiles; AActions: TActionList;
      ARoot: TMenuItem; ARootAction, AClearAction: TAction;
      AOnOpen: TOpenFileEvent); reintroduce;
  end;

implementation

constructor TRecentFilesMenu.Create(AOwner: TComponent; AFiles: TRecentFiles;
  AActions: TActionList; ARoot: TMenuItem; ARootAction, AClearAction: TAction;
  AOnOpen: TOpenFileEvent);
var
  I: Integer;
  Item: TMenuItem;
begin
  inherited Create(AOwner);
  FFiles := AFiles;
  FRootAction := ARootAction;
  FClearAction := AClearAction;
  FOnOpen := AOnOpen;
  for I := 0 to High(FActions) do
  begin
    FActions[I] := TAction.Create(Self);
    FActions[I].ActionList := AActions;
    FActions[I].Tag := I;
    FActions[I].OnExecute := @ItemExecute;
    Item := TMenuItem.Create(Self);
    Item.Action := FActions[I];
    ARoot.Insert(I, Item);
  end;
  FFiles.OnChange := @Refresh;
  Refresh(nil);
end;

procedure TRecentFilesMenu.Refresh(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to High(FActions) do
  begin
    FActions[I].Visible := I < FFiles.Count;
    if FActions[I].Visible then
    begin
      // "&" in a path must not become a mnemonic
      FActions[I].Caption := Format('&%d  %s',
        [(I + 1) mod 10, StringReplace(FFiles[I], '&', '&&', [rfReplaceAll])]);
      FActions[I].Hint := FFiles[I];
    end;
  end;
  FRootAction.Enabled := FFiles.Count > 0;
  FClearAction.Enabled := FFiles.Count > 0;
end;

procedure TRecentFilesMenu.ItemExecute(Sender: TObject);
var
  Index: Integer;
begin
  Index := TAction(Sender).Tag;
  if Index < FFiles.Count then
    FOnOpen(FFiles[Index]);
end;

end.
