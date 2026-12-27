unit RunProgress;

{$mode objfpc}{$H+}
{$modeswitch advancedrecords}

interface

uses
  SysUtils;

type
  { how far a run has got, as shown in the status bar }
  TRunProgress = record
    Position, Total: Integer;
    StartedAt: QWord;
    Stopping: Boolean;
    procedure Start(ATotal: Integer);
    function Describe: string;
  end;

implementation

procedure TRunProgress.Start(ATotal: Integer);
begin
  Position := 1;
  Total := ATotal;
  StartedAt := GetTickCount64;
  Stopping := False;
end;

function TRunProgress.Describe: string;
begin
  if Stopping then
    Exit('Stopping...');
  if Total > 1 then
    Result := Format('Sending request %d of %d', [Position, Total])
  else
    Result := 'Sending request';
  Result := Result + Format(' - %d s  (Shift+F5 to stop)',
    [(GetTickCount64 - StartedAt) div 1000]);
end;

end.
