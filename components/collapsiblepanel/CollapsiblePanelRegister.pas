(* CollapsiblePanelRegister - puts the component on the IDE palette. *)
unit CollapsiblePanelRegister;

{$mode objfpc}{$H+}

interface

procedure Register;

implementation

uses
  Classes, CollapsiblePanel;

procedure Register;
begin
  RegisterComponents('Additional', [TCollapsiblePanel]);
end;

end.
