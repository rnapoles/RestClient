unit FileTextSink;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, TextSinkIntf;

type
  { writes the text to a file byte for byte, so binary content stays intact }
  TFileTextSink = class(TInterfacedObject, ITextSink)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
    procedure Put(const AText: string);
  end;

implementation

constructor TFileTextSink.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

procedure TFileTextSink.Put(const AText: string);
var
  Stream: TFileStream;
begin
  Stream := TFileStream.Create(FFileName, fmCreate);
  try
    if AText <> '' then
      Stream.WriteBuffer(Pointer(AText)^, Length(AText));
  finally
    Stream.Free;
  end;
end;

end.
