(* CollapseIconContext - what an icon drawer needs to know about the button. *)
unit CollapseIconContext;

{$mode objfpc}{$H+}

interface

uses
  Graphics;

type
  TCollapseIconContext = record
    Minimized: Boolean; // True: the icon stands for "restore"
    Hot: Boolean;
    Pressed: Boolean;
    Enabled: Boolean;
    Color: TColor;      // foreground that matches the header
    PPI: Integer;
  end;

implementation

end.
