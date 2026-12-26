unit ClipboardTextSink;

{$mode objfpc}{$H+}

interface

uses
  Clipbrd, TextSinkIntf;

type
  TClipboardTextSink = class(TInterfacedObject, ITextSink)
  public
    procedure Put(const AText: string);
  end;

implementation

procedure TClipboardTextSink.Put(const AText: string);
begin
  Clipboard.AsText := AText;
end;

end.
