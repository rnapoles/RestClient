(* TemplateExpander - code templates of one editor: type a word such as "post"
   and press Ctrl+J. An unknown or missing word opens the list of templates.

  TSynEditAutoComplete finds the template, ExecuteCodeTemplate (macrotemplate)
  expands its macros, and TSynPluginTemplateEdit walks the $Param fields.
  A file "http.dci" in the configuration folder replaces the built in set. *)
unit TemplateExpander;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, LCLType, SynEdit, SynEditKeyCmds, SynEditAutoComplete,
  SynPluginTemplateEdit, MacroTemplate, UITheme, HttpTemplates, CompletionItem,
  CompletionPopup, SynTemplates;

type
  TTemplateExpander = class(TComponent)
  private
    FEditor: TSynEdit;
    FPopup: TCompletionPopup;
    FTemplates: TSynEditAutoComplete;
    FFields: TSynPluginTemplateEdit;
    FChosen: string;
    procedure LoadTemplates;
    procedure BindShortCut;
    procedure ApplyColors;
    procedure Expand(ASender: TCustomSynAutoComplete; AIndex: Integer);
    procedure TokenNotFound(ASender: TObject; AToken: string;
      AEditor: TCustomSynEdit; var AIndex: Integer);
    procedure Chosen(const AName: string);
    procedure ExpandChosen(AData: PtrInt);
  public
    constructor Create(AOwner: TComponent; AEditor: TSynEdit;
      APopup: TCompletionPopup); reintroduce;
    destructor Destroy; override;
  end;

implementation

const
  UserFileName = 'http.dci';

constructor TTemplateExpander.Create(AOwner: TComponent; AEditor: TSynEdit;
  APopup: TCompletionPopup);
begin
  inherited Create(AOwner);
  FEditor := AEditor;
  FPopup := APopup;
  FFields := TSynPluginTemplateEdit.Create(FEditor); // freed with the editor
  FTemplates := TSynEditAutoComplete.Create(Self);
  FTemplates.EndOfTokenChr := '()[]{},.;:"';
  FTemplates.IndentToTokenStart := False;
  FTemplates.OnExecuteCompletion := @Expand;
  FTemplates.OnTokenNotFound := @TokenNotFound;
  FTemplates.AddEditor(FEditor);
  LoadTemplates;
  BindShortCut;
end;

destructor TTemplateExpander.Destroy;
begin
  Application.RemoveAsyncCalls(Self);
  FTemplates.RemoveEditor(FEditor);
  inherited Destroy;
end;

procedure TTemplateExpander.LoadTemplates;
var
  List: TStringList;
  FileName: string;
begin
  List := TStringList.Create;
  try
    FileName := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) + UserFileName;
    try
      if FileExists(FileName) then
      begin
        List.LoadFromFile(FileName);
        SetTemplateSource(FTemplates, List);
        TemplateCount(FTemplates); // parses now, so a broken file is noticed here
      end;
    except
      on Exception do
        List.Clear;
    end;
    if List.Count = 0 then
    begin
      GetHttpTemplates(List);
      SetTemplateSource(FTemplates, List);
    end;
  finally
    List.Free;
  end;
end;

procedure TTemplateExpander.BindShortCut;
var
  Index: Integer;
begin
  Index := FEditor.Keystrokes.FindKeycode(VK_J, [ssCtrl]);
  if Index >= 0 then
    FEditor.Keystrokes[Index].Command := ecAutoCompletion
  else
    FEditor.AddKey(ecAutoCompletion, VK_J, [ssCtrl], 0, []);
end;

procedure TTemplateExpander.ApplyColors;
begin
  FFields.MarkupInfo.FrameColor := Palette[tcBorder];
  FFields.MarkupInfoSync.FrameColor := Palette[tcMuted];
  FFields.MarkupInfoCurrent.FrameColor := Palette[tcMuted];
  FFields.MarkupInfoCurrent.Background := Palette[tcSelected];
end;

procedure TTemplateExpander.Expand(ASender: TCustomSynAutoComplete; AIndex: Integer);
begin
  ApplyColors;
  ExecuteCodeTemplate(FEditor, TemplateKey(ASender, AIndex),
    TemplateValue(ASender, AIndex), TemplateComment(ASender, AIndex),
    ASender.EndOfTokenChr, TemplateAttributes(ASender, AIndex),
    ASender.IndentToTokenStart);
end;

procedure TTemplateExpander.TokenNotFound(ASender: TObject; AToken: string;
  AEditor: TCustomSynEdit; var AIndex: Integer);
var
  Items: TCompletionItems;
  I: Integer;
begin
  AIndex := -1;
  Items.Clear;
  for I := 0 to TemplateCount(FTemplates) - 1 do
    Items.Add(TemplateKey(FTemplates, I), TemplateComment(FTemplates, I));
  // a word that starts no template leaves nothing to choose from
  FPopup.Choose(Items, AToken, @Chosen);
end;

procedure TTemplateExpander.Chosen(const AName: string);
begin
  FChosen := AName;
  Application.QueueAsyncCall(@ExpandChosen, 0); // after the list has closed
end;

procedure TTemplateExpander.ExpandChosen(AData: PtrInt);
begin
  FTemplates.ExecuteCompletion(FChosen, FEditor);
end;

end.
