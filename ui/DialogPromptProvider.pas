unit DialogPromptProvider;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Dialogs, HttpFilePrompts;

type
  { asks "# @prompt" questions in an input dialog }
  TDialogPromptProvider = class(TPromptProvider)
  public
    function Ask(const AInfo: TPromptInfo; out AValue: string): Boolean; override;
  end;

implementation

function TDialogPromptProvider.Ask(const AInfo: TPromptInfo; out AValue: string): Boolean;
var
  Title: string;
begin
  if AInfo.RequestName <> '' then
    Title := AInfo.RequestName
  else
    Title := 'Line ' + IntToStr(AInfo.RequestRow);
  AValue := '';
  Result := InputQuery(Title, PromptLabel(AInfo), AValue);
end;

end.
