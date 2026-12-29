(* SynTemplates - reads the templates of a TSynEditAutoComplete.

  Lazarus 4.0 replaced its parallel string lists (AutoCompleteList, Completions,
  CompletionValues...) with CodeTemplSource and CodeTemplates. This unit is the
  only one that knows which of the two it is built against. *)
unit SynTemplates;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, LCLVersion, SynEditAutoComplete;

procedure SetTemplateSource(ASource: TCustomSynAutoComplete; ALines: TStrings);
{ also parses the source, raising on a malformed one }
function TemplateCount(ASource: TCustomSynAutoComplete): Integer;
function TemplateKey(ASource: TCustomSynAutoComplete; AIndex: Integer): string;
function TemplateComment(ASource: TCustomSynAutoComplete; AIndex: Integer): string;
function TemplateValue(ASource: TCustomSynAutoComplete; AIndex: Integer): string;
function TemplateAttributes(ASource: TCustomSynAutoComplete; AIndex: Integer): TStrings;

implementation

{$IF lcl_fullversion >= 4000000}

procedure SetTemplateSource(ASource: TCustomSynAutoComplete; ALines: TStrings);
begin
  ASource.CodeTemplSource := ALines;
end;

function TemplateCount(ASource: TCustomSynAutoComplete): Integer;
begin
  Result := ASource.CodeTemplates.Count;
end;

function TemplateKey(ASource: TCustomSynAutoComplete; AIndex: Integer): string;
begin
  Result := ASource.CodeTemplates[AIndex].Key;
end;

function TemplateComment(ASource: TCustomSynAutoComplete; AIndex: Integer): string;
begin
  Result := ASource.CodeTemplates[AIndex].Comment;
end;

function TemplateValue(ASource: TCustomSynAutoComplete; AIndex: Integer): string;
begin
  Result := ASource.CodeTemplates[AIndex].Value;
end;

function TemplateAttributes(ASource: TCustomSynAutoComplete; AIndex: Integer): TStrings;
begin
  Result := ASource.CodeTemplates[AIndex].Attributes;
end;

{$ELSE}

procedure SetTemplateSource(ASource: TCustomSynAutoComplete; ALines: TStrings);
begin
  ASource.AutoCompleteList := ALines;
end;

function TemplateCount(ASource: TCustomSynAutoComplete): Integer;
begin
  Result := ASource.Completions.Count;
end;

function TemplateKey(ASource: TCustomSynAutoComplete; AIndex: Integer): string;
begin
  Result := ASource.Completions[AIndex];
end;

function TemplateComment(ASource: TCustomSynAutoComplete; AIndex: Integer): string;
begin
  Result := ASource.CompletionComments[AIndex];
end;

function TemplateValue(ASource: TCustomSynAutoComplete; AIndex: Integer): string;
begin
  Result := ASource.CompletionValues[AIndex];
end;

function TemplateAttributes(ASource: TCustomSynAutoComplete; AIndex: Integer): TStrings;
begin
  Result := ASource.CompletionAttributes[AIndex];
end;

{$ENDIF}

end.
