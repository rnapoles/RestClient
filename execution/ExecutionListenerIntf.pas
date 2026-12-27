unit ExecutionListenerIntf;

{$mode objfpc}{$H+}

interface

uses
  RequestResult;

type
  TRunOutcome = (roCompleted, roStopped, roCancelled, roFailed);

  { follows a background run; every method is called on the main thread }
  IExecutionListener = interface
    ['{B3A7E2D4-91C6-4F58-8B0E-6D2F4A7C1E95}']
    procedure RequestStarted(APosition, ATotal: Integer; const ATitle: string);
    { AResult belongs to the caller and is only valid during the call }
    procedure RequestCompleted(AResult: TRequestResult);
    procedure RunFinished(AOutcome: TRunOutcome; const AMessage: string);
  end;

implementation

end.
