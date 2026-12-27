(* SessionStoreIntf - persistence of the session. *)
unit SessionStoreIntf;

{$mode objfpc}{$H+}

interface

uses
  SessionState;

type
  ISessionStore = interface
    ['{B7C1F3A2-5D84-4E19-9C36-2A8F0D6E41B5}']
    procedure Save(const AState: TSessionState);
    { False when there is no readable session }
    function Load(out AState: TSessionState): Boolean;
  end;

implementation

end.
