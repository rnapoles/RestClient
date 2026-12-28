unit CompletionSourceIntf;

{$mode objfpc}{$H+}

interface

uses
  Classes, CompletionContext, CompletionItem;

type
  { one provider of proposals; new kinds of suggestions are new sources }
  ICompletionSource = interface
    ['{5E0B7C91-2D4A-4F3B-9A68-1C7E5D2B8F40}']
    procedure Collect(const AContext: TCompletionContext; ADocument: TStrings;
      var AItems: TCompletionItems);
  end;

implementation

end.
