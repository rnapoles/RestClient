(* MoveLineDownCommand - moves the current line, or the selected lines, one down.

  Replaces SynEdit's ecMoveLineDown, which (Lazarus 3.0) does nothing when the
  line below is the last one of the document. *)
unit MoveLineDownCommand;

{$mode objfpc}{$H+}

interface

uses
  SynEdit;

procedure MoveLineDown(AEditor: TSynEdit);

implementation

uses
  Classes;

procedure MoveLineDown(AEditor: TSynEdit);
var
  First, Last, Caret: TPoint;
  LastLine: Integer;
  Below: string;
  HasSelection: Boolean;
begin
  if AEditor.ReadOnly then
    Exit;
  HasSelection := AEditor.SelAvail;
  Caret := AEditor.LogicalCaretXY;
  if HasSelection then
  begin
    First := AEditor.BlockBegin;
    Last := AEditor.BlockEnd;
  end
  else
  begin
    First := Caret;
    Last := Caret;
  end;
  LastLine := Last.Y;
  if HasSelection and (Last.X = 1) then
    Dec(LastLine); // a selection ending at a line start does not include that line
  if LastLine >= AEditor.Lines.Count then
    Exit;

  // the same as moving the line below above the block
  Below := AEditor.Lines[LastLine];
  AEditor.BeginUndoBlock;
  try
    AEditor.TextBetweenPoints[
      Point(Length(AEditor.Lines[LastLine - 1]) + 1, LastLine),
      Point(Length(Below) + 1, LastLine + 1)] := '';
    AEditor.TextBetweenPoints[Point(1, First.Y), Point(1, First.Y)] := Below + LineEnding;
    AEditor.LogicalCaretXY := Point(Caret.X, Caret.Y + 1);
    if HasSelection then
    begin
      AEditor.BlockBegin := Point(First.X, First.Y + 1);
      AEditor.BlockEnd := Point(Last.X, Last.Y + 1);
    end;
  finally
    AEditor.EndUndoBlock;
  end;
end;

end.
