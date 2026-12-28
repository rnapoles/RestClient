(* SnippetExpander - TSynAutoComplete with the templates of the .http format:
   type a word such as "post" and press Ctrl+J. *)
unit SnippetExpander;

{$mode objfpc}{$H+}

interface

uses
  Classes, Menus, LCLType, SynEdit, SynCompletion;

type
  TSnippetExpander = class(TComponent)
  public
    constructor Create(AOwner: TComponent; AEditor: TSynEdit); reintroduce;
  end;

implementation

const
  { a word, followed by its lines starting with "="; "|" marks the caret }
  Templates: array[0..39] of string = (
    'get', '=GET |', '=Accept: application/json',
    'post', '=POST |', '=Content-Type: application/json', '=', '={', '=}',
    'put', '=PUT |', '=Content-Type: application/json', '=', '={', '=}',
    'patch', '=PATCH |', '=Content-Type: application/json', '=', '={', '=}',
    'delete', '=DELETE |',
    'req', '=### |', '=GET https://',
    'json', '=Content-Type: application/json|',
    'form', '=Content-Type: application/x-www-form-urlencoded', '=', '=|',
    'bearer', '=Authorization: Bearer |',
    'basic', '=Authorization: Basic |',
    'var', '=@| = ',
    'assert', '=# @assert status == 200|');

constructor TSnippetExpander.Create(AOwner: TComponent; AEditor: TSynEdit);
var
  Expander: TSynAutoComplete;
  List: TStringList;
  I: Integer;
begin
  inherited Create(AOwner);
  Expander := TSynAutoComplete.Create(Self);
  List := TStringList.Create;
  try
    for I := 0 to High(Templates) do
      List.Add(Templates[I]);
    Expander.AutoCompleteList := List;
  finally
    List.Free;
  end;
  // the default, Shift+Space, would swallow spaces typed while Shift is held
  Expander.ShortCut := ShortCut(VK_J, [ssCtrl]);
  Expander.Editor := AEditor;
end;

end.
