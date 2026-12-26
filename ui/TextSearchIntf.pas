unit TextSearchIntf;

{$mode objfpc}{$H+}

interface

type
  TSearchOption = (soRegEx, soCaseSensitive, soWholeWord);
  TSearchOptions = set of TSearchOption;

  { search and replace in some text; an invalid regular expression raises }
  ITextSearch = interface
    ['{7A0C5E52-3B8D-4C1F-9E64-2D81B7F0A913}']
    { the selection when it fits on one line, otherwise '' }
    function SelectedLine: string;
    { search while typing: the current match may grow }
    function FindFirst(const AQuery: string; AOptions: TSearchOptions): Boolean;
    function FindNext(const AQuery: string; AOptions: TSearchOptions;
      ABackwards: Boolean): Boolean;
    { highlights every match and returns how many there are }
    function FindAll(const AQuery: string; AOptions: TSearchOptions): Integer;
    { replaces the selected match, then selects the next one }
    function Replace(const AQuery, AReplacement: string; AOptions: TSearchOptions): Boolean;
    function ReplaceAll(const AQuery, AReplacement: string; AOptions: TSearchOptions): Integer;
    procedure ClearHighlight;
  end;

implementation

end.
