unit ResponseContent;

{$mode objfpc}{$H+}

interface

type
  { what a viewer is asked to display; Body holds the raw bytes }
  TResponseContent = record
    ContentType: string;
    Body: RawByteString;
  end;

implementation

end.
