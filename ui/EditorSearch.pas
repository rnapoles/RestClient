unit EditorSearch;

{$mode objfpc}{$H+}

interface

uses
  Classes, SynEdit, SynEditTypes, SynEditSearch, TextSearchIntf;

type
  { ITextSearch over a SynEdit; searching wraps around }
  TEditorSearch = class(TInterfacedObject, ITextSearch)
  private
    FEditor: TSynEdit;
    function SynOptions(AOptions: TSearchOptions): TSynSearchOptions;
    function Run(const AQuery: string; AOptions: TSynSearchOptions): Boolean;
  public
    constructor Create(AEditor: TSynEdit);
    function SelectedLine: string;
    function FindFirst(const AQuery: string; AOptions: TSearchOptions): Boolean;
    function FindNext(const AQuery: string; AOptions: TSearchOptions;
      ABackwards: Boolean): Boolean;
    function FindAll(const AQuery: string; AOptions: TSearchOptions): Integer;
    function Replace(const AQuery, AReplacement: string; AOptions: TSearchOptions): Boolean;
    function ReplaceAll(const AQuery, AReplacement: string; AOptions: TSearchOptions): Integer;
    procedure ClearHighlight;
  end;

implementation

constructor TEditorSearch.Create(AEditor: TSynEdit);
begin
  inherited Create;
  FEditor := AEditor;
end;

function TEditorSearch.SynOptions(AOptions: TSearchOptions): TSynSearchOptions;
begin
  Result := [];
  if soRegEx in AOptions then Include(Result, ssoRegExpr);
  if soCaseSensitive in AOptions then Include(Result, ssoMatchCase);
  if soWholeWord in AOptions then Include(Result, ssoWholeWord);
end;

function TEditorSearch.Run(const AQuery: string; AOptions: TSynSearchOptions): Boolean;
begin
  Result := (FEditor.SearchReplace(AQuery, '', AOptions) > 0) or
    (FEditor.SearchReplace(AQuery, '', AOptions + [ssoEntireScope]) > 0); // wrap
end;

function TEditorSearch.SelectedLine: string;
begin
  Result := '';
  if FEditor.SelAvail and (FEditor.BlockBegin.Y = FEditor.BlockEnd.Y) then
    Result := FEditor.SelText;
end;

function TEditorSearch.FindFirst(const AQuery: string; AOptions: TSearchOptions): Boolean;
begin
  if FEditor.SelAvail then
    FEditor.LogicalCaretXY := FEditor.BlockBegin;
  Result := (AQuery = '') or Run(AQuery, SynOptions(AOptions));
end;

function TEditorSearch.FindNext(const AQuery: string; AOptions: TSearchOptions;
  ABackwards: Boolean): Boolean;
var
  Options: TSynSearchOptions;
begin
  Options := SynOptions(AOptions) + [ssoFindContinue];
  if ABackwards then Include(Options, ssoBackwards);
  Result := (AQuery <> '') and Run(AQuery, Options);
end;

function TEditorSearch.FindAll(const AQuery: string; AOptions: TSearchOptions): Integer;
var
  Engine: TSynEditSearch;
  Start, Finish, FoundStart, FoundEnd: TPoint;
begin
  Result := 0;
  ClearHighlight;
  if (AQuery = '') or (FEditor.Lines.Count = 0) then Exit;
  Engine := TSynEditSearch.Create;
  try
    Engine.Sensitive := soCaseSensitive in AOptions;
    Engine.Whole := soWholeWord in AOptions;
    Engine.Pattern := AQuery;
    Engine.RegularExpressions := soRegEx in AOptions;
    Start := Point(1, 1);
    Finish := Point(Length(FEditor.Lines[FEditor.Lines.Count - 1]) + 1, FEditor.Lines.Count);
    while (Start.Y <= Finish.Y) and
      Engine.FindNextOne(FEditor.Lines, Start, Finish, FoundStart, FoundEnd, True) do
    begin
      Start := FoundEnd;
      if FoundStart <> FoundEnd then
        Inc(Result)
      else if Start.X <= Length(FEditor.Lines[Start.Y - 1]) then
        Inc(Start.X) // step over an empty match
      else
        Start := Point(1, Start.Y + 1);
    end;
  finally
    Engine.Free;
  end;
  if Result > 0 then
    FEditor.SetHighlightSearch(AQuery, SynOptions(AOptions));
end;

function TEditorSearch.Replace(const AQuery, AReplacement: string;
  AOptions: TSearchOptions): Boolean;
var
  SelStart, SelEnd: TPoint;
begin
  if (AQuery <> '') and FEditor.SelAvail then
  begin
    SelStart := FEditor.BlockBegin;
    SelEnd := FEditor.BlockEnd;
    FEditor.LogicalCaretXY := SelStart;
    // replace only when the selection really is a match
    if (FEditor.SearchReplace(AQuery, '', SynOptions(AOptions)) > 0) and
       (FEditor.BlockBegin = SelStart) and (FEditor.BlockEnd = SelEnd) then
    begin
      FEditor.LogicalCaretXY := SelStart;
      FEditor.SearchReplace(AQuery, AReplacement, SynOptions(AOptions) + [ssoReplace]);
    end
    else
      FEditor.LogicalCaretXY := SelStart;
  end;
  Result := FindNext(AQuery, AOptions, False);
end;

function TEditorSearch.ReplaceAll(const AQuery, AReplacement: string;
  AOptions: TSearchOptions): Integer;
begin
  ClearHighlight;
  if AQuery = '' then Exit(0);
  // one undo step
  Result := FEditor.SearchReplace(AQuery, AReplacement,
    SynOptions(AOptions) + [ssoReplaceAll, ssoEntireScope]);
end;

procedure TEditorSearch.ClearHighlight;
begin
  FEditor.SetHighlightSearch('', []);
end;

end.
