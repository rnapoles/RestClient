(* EnvironmentSettings - what a document chose for its environment files. *)
unit EnvironmentSettings;

{$mode objfpc}{$H+}

interface

type
  TEnvironmentSettings = record
    Name: string;             // '' = detected
    WorkingDirectory: string; // '' = the document's folder
  end;

implementation

end.
