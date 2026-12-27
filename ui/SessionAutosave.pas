(* SessionAutosave - saves a snapshot of the session at a fixed interval. *)
unit SessionAutosave;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, ExtCtrls, SessionState, SessionStoreIntf;

type
  TSessionSource = function: TSessionState of object;

  TSessionAutosave = class(TComponent)
  private
    FSource: TSessionSource;
    FStore: ISessionStore;
    FTimer: TTimer;
    procedure Tick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent; ASource: TSessionSource;
      const AStore: ISessionStore); reintroduce;
    procedure Start;
    procedure Stop;
    procedure SaveNow;
  end;

implementation

const
  IntervalMs = 3000;

constructor TSessionAutosave.Create(AOwner: TComponent; ASource: TSessionSource;
  const AStore: ISessionStore);
begin
  inherited Create(AOwner);
  FSource := ASource;
  FStore := AStore;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := IntervalMs;
  FTimer.OnTimer := @Tick;
end;

procedure TSessionAutosave.Start;
begin
  FTimer.Enabled := True;
end;

procedure TSessionAutosave.Stop;
begin
  FTimer.Enabled := False;
end;

procedure TSessionAutosave.SaveNow;
begin
  try
    FStore.Save(FSource());
  except
    // no dialog every few seconds: the next tick tries again
    on E: EStreamError do ;
    on E: EInOutError do ;
  end;
end;

procedure TSessionAutosave.Tick(Sender: TObject);
begin
  SaveNow;
end;

end.
