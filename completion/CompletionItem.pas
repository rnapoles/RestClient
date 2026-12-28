unit CompletionItem;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

type
  { one proposal of the completion list }
  TCompletionItem = record
    Text: string;    // what is inserted
    Detail: string;  // shown beside it
    Suffix: string;  // appended unless the line already continues with it
  end;

  TCompletionItems = record
  private
    FItems: array of TCompletionItem;
    function GetItem(AIndex: Integer): TCompletionItem;
  public
    procedure Clear;
    procedure Add(const AText, ADetail: string; const ASuffix: string = '');
    { the items starting with APrefix, ignoring case }
    function Matching(const APrefix: string): TCompletionItems;
    function Count: Integer;
    property Items[AIndex: Integer]: TCompletionItem read GetItem; default;
  end;

implementation

uses
  SysUtils, StrUtils;

procedure TCompletionItems.Clear;
begin
  FItems := nil;
end;

procedure TCompletionItems.Add(const AText, ADetail: string; const ASuffix: string);
begin
  SetLength(FItems, Length(FItems) + 1);
  with FItems[High(FItems)] do
  begin
    Text := AText;
    Detail := ADetail;
    Suffix := ASuffix;
  end;
end;

function TCompletionItems.Matching(const APrefix: string): TCompletionItems;
var
  I: Integer;
begin
  Result.Clear;
  for I := 0 to High(FItems) do
    if (APrefix = '') or AnsiStartsText(APrefix, FItems[I].Text) then
      Result.Add(FItems[I].Text, FItems[I].Detail, FItems[I].Suffix);
end;

function TCompletionItems.Count: Integer;
begin
  Result := Length(FItems);
end;

function TCompletionItems.GetItem(AIndex: Integer): TCompletionItem;
begin
  Result := FItems[AIndex];
end;

end.
