unit CodeExportMenu;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Menus, Dialogs, CodeGenerator, CurlCommandBuilder,
  WindowsCurlCommandBuilder, ExportContextIntf, TextSinkIntf, ExportPromptIntf,
  CopyAsCurlCommand, GenerateCodeCommand;

type
  { returns nil when no document is open }
  TExportContextSource = function: IExportContext of object;

  { adds the export menu items and routes their clicks to the use cases }
  TCodeExportMenu = class(TComponent)
  private
    FSource: TExportContextSource;
    FCopyCommand: TCopyAsCurlCommand;
    FGenerateCommand: TGenerateCodeCommand;
    FGenerators: TCodeGeneratorClassArray;
    FCopyPosix, FCopyWindows, FGenerateRoot: TMenuItem;
    function NewItem(AParent: TMenuItem; AIndex: Integer; const ACaption: string;
      AOnClick: TNotifyEvent = nil): TMenuItem;
    procedure CopyClick(Sender: TObject);
    procedure GenerateClick(Sender: TObject);
    procedure ReportError(const AContext: IExportContext; const AMessage: string);
  public
    constructor Create(AOwner: TComponent; ASource: TExportContextSource;
      const ASink: ITextSink; const APrompt: IExportPrompt); reintroduce;
    destructor Destroy; override;
    { copy items go to the end of ARequestMenu, "Generate Code" before ABefore }
    procedure Attach(ARequestMenu, AFileMenu, ABefore: TMenuItem);
    { only the copy items, e.g. for a context menu }
    procedure AttachCopyItems(AMenu: TMenuItem);
    procedure UpdateState(ACanGenerate, ACanCopy: Boolean);
  end;

implementation

uses
  HttpFileAST;

constructor TCodeExportMenu.Create(AOwner: TComponent; ASource: TExportContextSource;
  const ASink: ITextSink; const APrompt: IExportPrompt);
begin
  inherited Create(AOwner);
  FSource := ASource;
  FCopyCommand := TCopyAsCurlCommand.Create(ASink);
  FGenerateCommand := TGenerateCodeCommand.Create(APrompt);
end;

destructor TCodeExportMenu.Destroy;
begin
  FGenerateCommand.Free;
  FCopyCommand.Free;
  inherited Destroy;
end;

function TCodeExportMenu.NewItem(AParent: TMenuItem; AIndex: Integer;
  const ACaption: string; AOnClick: TNotifyEvent): TMenuItem;
begin
  Result := TMenuItem.Create(Self);
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
  AParent.Insert(AIndex, Result);
end;

procedure TCodeExportMenu.Attach(ARequestMenu, AFileMenu, ABefore: TMenuItem);
var
  I: Integer;
  Item: TMenuItem;
begin
  NewItem(ARequestMenu, ARequestMenu.Count, '-');
  AttachCopyItems(ARequestMenu);

  FGenerateRoot := NewItem(AFileMenu, AFileMenu.IndexOf(ABefore), '&Generate Code');
  // the registry decides what is offered: new generators need no change here
  FGenerators := RegisteredCodeGenerators;
  for I := 0 to High(FGenerators) do
  begin
    Item := NewItem(FGenerateRoot, I, FGenerators[I].Description + '...', @GenerateClick);
    Item.Tag := I;
  end;
end;

procedure TCodeExportMenu.AttachCopyItems(AMenu: TMenuItem);
begin
  FCopyPosix := NewItem(AMenu, AMenu.Count, 'Copy as c&URL (bash)', @CopyClick);
  FCopyWindows := NewItem(AMenu, AMenu.Count, 'Copy as cURL (Windows &cmd)', @CopyClick);
end;

procedure TCodeExportMenu.UpdateState(ACanGenerate, ACanCopy: Boolean);
begin
  if Assigned(FGenerateRoot) then
    FGenerateRoot.Enabled := ACanGenerate;
  FCopyPosix.Enabled := ACanCopy;
  FCopyWindows.Enabled := ACanCopy;
end;

procedure TCodeExportMenu.CopyClick(Sender: TObject);
var
  Context: IExportContext;
  BuilderClass: TCurlCommandBuilderClass;
begin
  Context := FSource();
  if Context = nil then
    Exit;
  if Sender = FCopyWindows then
    BuilderClass := TWindowsCurlCommandBuilder
  else
    BuilderClass := TCurlCommandBuilder;
  try
    FCopyCommand.Execute(Context, BuilderClass);
  except
    on E: Exception do
      ReportError(Context, 'Copy as cURL failed: ' + E.Message);
  end;
end;

procedure TCodeExportMenu.GenerateClick(Sender: TObject);
var
  Context: IExportContext;
begin
  Context := FSource();
  if Context = nil then
    Exit;
  try
    FGenerateCommand.Execute(Context, FGenerators[TMenuItem(Sender).Tag]);
  except
    on E: Exception do
      ReportError(Context, 'Code generation failed: ' + E.Message);
  end;
end;

procedure TCodeExportMenu.ReportError(const AContext: IExportContext; const AMessage: string);
begin
  AContext.Log(AMessage, hsError);
  MessageDlg('Error', AMessage, mtError, [mbOK], 0);
end;

end.
