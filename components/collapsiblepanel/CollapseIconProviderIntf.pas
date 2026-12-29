(* CollapseIconProviderIntf - a replaceable source of button icons. *)
unit CollapseIconProviderIntf;

{$mode objfpc}{$H+}

interface

uses
  Types, Graphics, CollapseIconContext;

type
  ICollapseIconProvider = interface
    ['{5E0B8C2A-9F41-4D7B-8A53-1C6E2B94D0F7}']
    { False = nothing drawn, the next icon source is used }
    function DrawIcon(ACanvas: TCanvas; const ARect: TRect;
      const AContext: TCollapseIconContext): Boolean;
  end;

implementation

end.
