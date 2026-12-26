unit EditorSearch;

{$mode objfpc}{$H+}

interface

uses
  SynEdit, SynEditTypes;

type
  { case-insensitive, wrapping text search in a SynEdit }
  TEditorSearch = class
  private
    FEditor: TSynEdit;
    function Run(const AText: string; AOptions: TSynSearchOptions): Boolean;
  public
    constructor Create(AEditor: TSynEdit);
    { search while typing: the current match may grow }
    function FindFirst(const AText: string): Boolean;
    function FindNext(const AText: string; ABackwards: Boolean): Boolean;
  end;

implementation

constructor TEditorSearch.Create(AEditor: TSynEdit);
begin
  inherited Create;
  FEditor := AEditor;
end;

function TEditorSearch.Run(const AText: string; AOptions: TSynSearchOptions): Boolean;
begin
  Result := (FEditor.SearchReplace(AText, '', AOptions) > 0) or
    (FEditor.SearchReplace(AText, '', AOptions + [ssoEntireScope]) > 0); // wrap
end;

function TEditorSearch.FindFirst(const AText: string): Boolean;
begin
  if FEditor.SelAvail then
    FEditor.LogicalCaretXY := FEditor.BlockBegin;
  Result := (AText = '') or Run(AText, []);
end;

function TEditorSearch.FindNext(const AText: string; ABackwards: Boolean): Boolean;
begin
  if ABackwards then
    Result := Run(AText, [ssoFindContinue, ssoBackwards])
  else
    Result := Run(AText, [ssoFindContinue]);
end;

end.
