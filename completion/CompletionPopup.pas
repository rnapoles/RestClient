(* CompletionPopup - the proposal list of an editor, on TSynCompletion.
   Opens with Ctrl+Space, and by itself after "{{". What it offers comes from
   the ICompletionSource list; this unit only deals with the popup. *)
unit CompletionPopup;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Graphics, Forms, LCLType, SynEdit, SynEditTypes,
  SynEditKeyCmds, SynCompletion, UITheme, CompletionContext, CompletionItem,
  CompletionSourceIntf;

type
  TChoiceEvent = procedure(const AText: string) of object;

  TCompletionPopup = class(TComponent)
  private
    FEditor: TSynEdit;
    FCompletion: TSynCompletion;
    FSources: array of ICompletionSource;
    FContext: TCompletionContext;
    FCandidates, FShown: TCompletionItems;
    FOnChosen: TChoiceEvent; // set while the list only asks for a choice
    FRequested: TChoiceEvent; // handed to FOnChosen by the opening list
    procedure Prepare(ASender: TSynBaseCompletion; var ACurrentString: String;
      var APosition: Integer; var AnX, AnY: Integer; var AnResult: TOnBeforeExeucteFlags);
    procedure Filter(var APosition: Integer);
    function PaintItem(const AKey: string; ACanvas: TCanvas; X, Y: Integer;
      ASelected: Boolean; AIndex: Integer): Boolean;
    procedure Insert(var AValue: string; ASourceValue: string;
      var ASourceStart, ASourceEnd: TPoint; AKeyChar: TUTF8Char; AShift: TShiftState);
    procedure TypeChar(Sender: TObject; var UTF8Key: TUTF8Char);
    procedure KeyPressed(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure Accept(Sender: TObject);
    procedure EditorCommandDone(Sender: TObject; AfterProcessing: Boolean;
      var Handled: Boolean; var Command: TSynEditorCommand; var AChar: TUTF8Char;
      Data: Pointer; HandlerData: Pointer);
    procedure OpenDeferred(AData: PtrInt);
    procedure ApplyColors;
  public
    constructor Create(AOwner: TComponent; AEditor: TSynEdit;
      const ASources: array of ICompletionSource); reintroduce;
    destructor Destroy; override;
    { lists AItems at the caret and reports the one picked, inserting nothing }
    procedure Choose(const AItems: TCompletionItems; const APrefix: string;
      AOnChosen: TChoiceEvent);
  end;

implementation

constructor TCompletionPopup.Create(AOwner: TComponent; AEditor: TSynEdit;
  const ASources: array of ICompletionSource);
var
  I: Integer;
begin
  inherited Create(AOwner);
  FEditor := AEditor;
  SetLength(FSources, Length(ASources));
  for I := 0 to High(ASources) do
    FSources[I] := ASources[I];

  FCompletion := TSynCompletion.Create(Self);
  FCompletion.Width := 480;
  FCompletion.LinesInWindow := 10;
  FCompletion.OnBeforeExecute := @Prepare;
  FCompletion.OnSearchPosition := @Filter;
  FCompletion.OnPaintItem := @PaintItem;
  FCompletion.OnCodeCompletion := @Insert;
  FCompletion.OnUTF8KeyPress := @TypeChar;
  FCompletion.OnKeyDown := @KeyPressed;
  FCompletion.OnKeyCompletePrefix := @Accept; // Tab
  FCompletion.Editor := FEditor;
  FEditor.RegisterCommandHandler(@EditorCommandDone, nil);
end;

destructor TCompletionPopup.Destroy;
begin
  Application.RemoveAsyncCalls(Self);
  FEditor.UnregisterCommandHandler(@EditorCommandDone);
  inherited Destroy;
end;

procedure TCompletionPopup.Choose(const AItems: TCompletionItems;
  const APrefix: string; AOnChosen: TChoiceEvent);
begin
  FCandidates := AItems;
  FRequested := AOnChosen;
  FContext := Default(TCompletionContext);
  FContext.WordChars := ['A'..'Z', 'a'..'z', '0'..'9'];
  FEditor.CommandProcessor(ecSynCompletionExecute, #0, nil);
end;

procedure TCompletionPopup.ApplyColors;
begin
  FCompletion.TheForm.BackgroundColor := Palette[tcSurface];
  FCompletion.TheForm.TextColor := Palette[tcText];
  FCompletion.TheForm.TextSelectedColor := Palette[tcText];
  FCompletion.TheForm.DrawBorderColor := Palette[tcBorder];
  FCompletion.SelectedColor := Palette[tcSelected];
end;

procedure TCompletionPopup.Prepare(ASender: TSynBaseCompletion;
  var ACurrentString: String; var APosition: Integer; var AnX, AnY: Integer;
  var AnResult: TOnBeforeExeucteFlags);
var
  I: Integer;
begin
  // every opening starts afresh: a list dismissed earlier leaves nothing behind
  FOnChosen := FRequested;
  FRequested := nil;
  if FOnChosen <> nil then
  begin
    // Choose has set the candidates; the typed word is what precedes the caret
    FContext.StartColumn := FEditor.LogicalCaretXY.X;
    while (FContext.StartColumn > 1) and (FContext.StartColumn - 1 <= Length(FEditor.LineText))
      and (FEditor.LineText[FContext.StartColumn - 1] in FContext.WordChars) do
      Dec(FContext.StartColumn);
    FContext.Prefix := Copy(FEditor.LineText, FContext.StartColumn,
      FEditor.LogicalCaretXY.X - FContext.StartColumn);
  end
  else
  begin
    FContext := AnalyzeCompletionContext(FEditor.Lines, FEditor.CaretY,
      FEditor.LogicalCaretXY.X);
    FCandidates.Clear;
    if FContext.Kind <> ckNone then
      for I := 0 to High(FSources) do
        FSources[I].Collect(FContext, FEditor.Lines, FCandidates);
  end;
  if FCandidates.Matching(FContext.Prefix).Count = 0 then
  begin
    Include(AnResult, befAbort);
    Exit;
  end;
  ACurrentString := FContext.Prefix;
  ApplyColors;
end;

{ called whenever the typed word changes }
procedure TCompletionPopup.Filter(var APosition: Integer);
var
  I: Integer;
begin
  FShown := FCandidates.Matching(FCompletion.CurrentString);
  FCompletion.ItemList.BeginUpdate;
  try
    FCompletion.ItemList.Clear;
    for I := 0 to FShown.Count - 1 do
      FCompletion.ItemList.Add(FShown[I].Text);
  finally
    FCompletion.ItemList.EndUpdate;
  end;
  APosition := 0;
  FCompletion.TheForm.Invalidate;
end;

function TCompletionPopup.PaintItem(const AKey: string; ACanvas: TCanvas;
  X, Y: Integer; ASelected: Boolean; AIndex: Integer): Boolean;
var
  DetailLeft: Integer;
begin
  ACanvas.Font.Color := Palette[tcText];
  ACanvas.TextOut(X + 4, Y, AKey);
  if (AIndex >= 0) and (AIndex < FShown.Count) then
  begin
    ACanvas.Font.Color := Palette[tcMuted];
    DetailLeft := X + FCompletion.TheForm.ClientWidth div 2;
    if X + 20 + ACanvas.TextWidth(AKey) > DetailLeft then
      DetailLeft := X + 20 + ACanvas.TextWidth(AKey);
    ACanvas.TextOut(DetailLeft, Y, FShown[AIndex].Detail);
  end;
  Result := True;
end;

procedure TCompletionPopup.Insert(var AValue: string; ASourceValue: string;
  var ASourceStart, ASourceEnd: TPoint; AKeyChar: TUTF8Char; AShift: TShiftState);
var
  Item: TCompletionItem;
  Line: string;
  Stop: Integer;
begin
  if (FCompletion.Position < 0) or (FCompletion.Position >= FShown.Count) then
  begin
    AValue := '';
    ASourceStart := ASourceEnd;
    Exit;
  end;
  Item := FShown[FCompletion.Position];
  if FOnChosen <> nil then
  begin
    AValue := '';
    ASourceStart := ASourceEnd;
    FOnChosen(Item.Text);
    FOnChosen := nil;
    Exit;
  end;
  Line := FEditor.LineText;
  Stop := FEditor.LogicalCaretXY.X;
  while (Stop <= Length(Line)) and (Line[Stop] in FContext.ForwardChars) do
    Inc(Stop);
  // the component only knows identifier characters: "Content-Type" needs more
  ASourceStart := Point(FContext.StartColumn, FEditor.CaretY);
  ASourceEnd := Point(Stop, FEditor.CaretY);
  AValue := Item.Text;
  if (Item.Suffix <> '') and (Copy(Line, Stop, 1) <> Item.Suffix[1]) then
    AValue := AValue + Item.Suffix;
  // past the end of the line: write the spaces the caret stands on
  if ASourceStart.X > Length(Line) + 1 then
  begin
    AValue := StringOfChar(' ', ASourceStart.X - Length(Line) - 1) + AValue;
    ASourceStart.X := Length(Line) + 1;
    ASourceEnd.X := ASourceStart.X;
  end;
end;

{ TSynCompletion would accept the proposal on "-", "$" or "." }
procedure TCompletionPopup.TypeChar(Sender: TObject; var UTF8Key: TUTF8Char);
begin
  if (UTF8Key = '') or (UTF8Key[1] < #32) then
    Exit;
  if (Length(UTF8Key) = 1) and (UTF8Key[1] in FContext.WordChars) then
  begin
    FCompletion.AddCharAtCursor(UTF8Key);
    if FShown.Count = 0 then
      FCompletion.Deactivate;
  end
  else
  begin
    FCompletion.Deactivate;
    FEditor.CommandProcessor(ecChar, UTF8Key, nil);
  end;
  UTF8Key := '';
end;

procedure TCompletionPopup.KeyPressed(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  // with nothing typed the component would swallow Backspace
  if (Key = VK_BACK) and (FCompletion.CurrentString = '') then
  begin
    FCompletion.Deactivate;
    FEditor.CommandProcessor(ecDeleteLastChar, #0, nil);
    Key := 0;
  end;
end;

procedure TCompletionPopup.Accept(Sender: TObject);
begin
  FCompletion.TheForm.OnValidate(FCompletion.TheForm, '', []);
end;

procedure TCompletionPopup.EditorCommandDone(Sender: TObject; AfterProcessing: Boolean;
  var Handled: Boolean; var Command: TSynEditorCommand; var AChar: TUTF8Char;
  Data: Pointer; HandlerData: pointer);
begin
  if AfterProcessing and (Command = ecChar) and (AChar = '{') and
     not FCompletion.IsActive and
     (Copy(FEditor.LineText, FEditor.LogicalCaretXY.X - 2, 2) = '{{') then
    Application.QueueAsyncCall(@OpenDeferred, 0); // after the editor is done
end;

procedure TCompletionPopup.OpenDeferred(AData: PtrInt);
begin
  if FEditor.Focused then
    FEditor.CommandProcessor(ecSynCompletionExecute, #0, nil);
end;

end.
