unit TextSinkIntf;

{$mode objfpc}{$H+}

interface

type
  { destination of a piece of exported text }
  ITextSink = interface
    ['{1F7A9D30-C4B2-4E86-A05D-3B9E6C81F2D7}']
    procedure Put(const AText: string);
  end;

implementation

end.
