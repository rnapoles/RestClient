unit TestReport;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, HttpFileAssertions, ExecutionListenerIntf;

type
  TTestStatus = (tsPassed, tsFailed, tsUntested, tsError);

  TTestEntry = record
    Status: TTestStatus;
    Request, Assertion, Details: string;
    Line: Integer; // of the "# @assert" line, 0 when unknown
  end;

  { collects the assertion outcomes of one run }
  TTestReport = class
  private
    FEntries: array of TTestEntry;
    FIsRunAll, FFinished: Boolean;
    FOutcome: TRunOutcome;
    FTotal, FCompleted, FPassed, FFailed, FUntested: Integer;
    FPending: string; // the request that has started and not yet answered
    procedure Add(AStatus: TTestStatus; const ARequest, AAssertion, ADetails: string;
      ALine: Integer);
    function GetCount: Integer;
    function GetEntry(AIndex: Integer): TTestEntry;
  public
    procedure Start(ATotal: Integer; AIsRunAll: Boolean);
    procedure RequestStarted(const ATitle: string);
    { AName may be empty: the title of the started request is used then }
    procedure RequestCompleted(const AName: string; AStatusCode: Integer;
      const AAssertions: TAssertionResultArray);
    procedure Finish(AOutcome: TRunOutcome; const AMessage: string);
    function Summary: string;
    { the worst thing that happened, to color the summary }
    function Status: TTestStatus;
    function HasAssertions: Boolean;
    property IsRunAll: Boolean read FIsRunAll;
    property FailedCount: Integer read FFailed;
    property Count: Integer read GetCount;
    property Entries[AIndex: Integer]: TTestEntry read GetEntry; default;
  end;

implementation

procedure TTestReport.Start(ATotal: Integer; AIsRunAll: Boolean);
begin
  FEntries := nil;
  FTotal := ATotal;
  FIsRunAll := AIsRunAll;
  FFinished := False;
  FOutcome := roCompleted;
  FCompleted := 0;
  FPassed := 0;
  FFailed := 0;
  FUntested := 0;
  FPending := '';
end;

procedure TTestReport.Add(AStatus: TTestStatus;
  const ARequest, AAssertion, ADetails: string; ALine: Integer);
begin
  SetLength(FEntries, Length(FEntries) + 1);
  with FEntries[High(FEntries)] do
  begin
    Status := AStatus;
    Request := ARequest;
    Assertion := AAssertion;
    Details := ADetails;
    Line := ALine;
  end;
end;

procedure TTestReport.RequestStarted(const ATitle: string);
begin
  FPending := ATitle;
end;

procedure TTestReport.RequestCompleted(const AName: string; AStatusCode: Integer;
  const AAssertions: TAssertionResultArray);
var
  I: Integer;
  Request: string;
begin
  Request := AName;
  if Request = '' then
    Request := FPending;
  FPending := '';
  Inc(FCompleted);
  if Length(AAssertions) = 0 then
  begin
    Inc(FUntested);
    Add(tsUntested, Request, '', Format('HTTP %d', [AStatusCode]), 0);
  end;
  for I := 0 to High(AAssertions) do
    if AAssertions[I].Passed then
    begin
      Inc(FPassed);
      Add(tsPassed, Request, AAssertions[I].Expression, '', AAssertions[I].Row);
    end
    else
    begin
      Inc(FFailed);
      Add(tsFailed, Request, AAssertions[I].Expression, AAssertions[I].Message,
        AAssertions[I].Row);
    end;
end;

procedure TTestReport.Finish(AOutcome: TRunOutcome; const AMessage: string);
var
  Details: string;
begin
  FFinished := True;
  FOutcome := AOutcome;
  if AOutcome = roCompleted then
    Exit;
  Details := AMessage;
  if AOutcome = roStopped then
    Details := 'Stopped before a response arrived';
  if (FPending <> '') or (AOutcome = roFailed) then
    Add(tsError, FPending, '', Details, 0);
  FPending := '';
end;

function TTestReport.Status: TTestStatus;
begin
  if FOutcome = roFailed then
    Result := tsError
  else if FFailed > 0 then
    Result := tsFailed
  else if (FOutcome <> roCompleted) or (FPassed = 0) then
    Result := tsUntested
  else
    Result := tsPassed;
end;

function TTestReport.Summary: string;
const
  Endings: array[TRunOutcome] of string = ('', ' - stopped', ' - cancelled', ' - failed');
begin
  if FTotal = 0 then
    Exit('No tests run yet. Add "# @assert" lines above a request, then run it.');
  if FIsRunAll then
    Result := Format('Run all: %d of %d requests completed', [FCompleted, FTotal])
  else
    Result := 'Run';
  Result := Result + Format(' - %d passed, %d failed', [FPassed, FFailed]);
  if FUntested > 0 then
    Result := Result + Format(', %d request(s) without assertions', [FUntested]);
  if not FFinished then
    Result := Result + ' - running...'
  else
    Result := Result + Endings[FOutcome];
end;

function TTestReport.HasAssertions: Boolean;
begin
  Result := FPassed + FFailed > 0;
end;

function TTestReport.GetCount: Integer;
begin
  Result := Length(FEntries);
end;

function TTestReport.GetEntry(AIndex: Integer): TTestEntry;
begin
  Result := FEntries[AIndex];
end;

end.
