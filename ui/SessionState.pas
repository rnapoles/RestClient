(* SessionState - snapshot of the open tabs. *)
unit SessionState;

{$mode objfpc}{$H+}

interface

type
  TSessionTab = record
    FilePath: string;  // empty for an untitled document
    Modified: Boolean; // True when Draft holds unsaved text
    Draft: string;
  end;

  TSessionState = record
    Tabs: array of TSessionTab;
    ActiveIndex: Integer;
  end;

implementation

end.
