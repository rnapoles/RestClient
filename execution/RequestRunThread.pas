(* RequestRunThread - executes requests on a worker thread.

  The thread works on its own parser, built from a snapshot of the source and the
  stored responses, so the UI and the worker never share mutable objects.
  Terminate stops the run. *)
unit RequestRunThread;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, HttpFileParser, HttpFileAST, HttpFileResponses,
  EnvironmentHttpFileParser, EnvironmentSettings,
  HttpFileExecutor, HttpFilePrompts, AbortableCurlExecutor,
  SynchronizedPromptProvider, ExecutionListenerIntf, RequestResult;

type
  TRequestRunThread = class(TThread)
  private
    FParser: THttpFileParser;
    FPrompts: IPromptProvider;
    FListener: IExecutionListener; // only touched on the main thread once started
    FIndexes: array of Integer;
    FPosition: Integer;
    FTitle: string;
    FResult: TRequestResult;
    FOutcome: TRunOutcome;
    FMessage: string;
    function IsStopRequested: Boolean;
    procedure RunRequests;
    procedure HandleExecuted(ASender: TObject; const ARequestName: string;
      AResponse: THttpResponse);
    procedure DeliverStarted;
    procedure DeliverCompleted;
    procedure DeliverFinished;
  protected
    procedure Execute; override;
  public
    { created suspended: call Start }
    constructor Create(const ASource, ABaseDirectory: string;
      const AEnvironment: TEnvironmentSettings;
      AResponses: THttpResponseStore; const AIndexes: array of Integer;
      const APrompts: IPromptProvider; const AListener: IExecutionListener); reintroduce;
    destructor Destroy; override;
    { main thread only: stops the run and silences all further notifications }
    procedure Detach;
  end;

implementation

constructor TRequestRunThread.Create(const ASource, ABaseDirectory: string;
  const AEnvironment: TEnvironmentSettings;
  AResponses: THttpResponseStore; const AIndexes: array of Integer;
  const APrompts: IPromptProvider; const AListener: IExecutionListener);
var
  I: Integer;
begin
  inherited Create(True);
  FreeOnTerminate := False;
  FParser := TEnvironmentHttpFileParser.Create(ASource);
  TEnvironmentHttpFileParser(FParser).Configure(AEnvironment);
  FParser.Responses.CopyFrom(AResponses);
  if ABaseDirectory <> '' then
    FParser.BaseDirectory := ABaseDirectory;
  SetLength(FIndexes, Length(AIndexes));
  for I := 0 to High(AIndexes) do
    FIndexes[I] := AIndexes[I];
  FPrompts := APrompts;
  FListener := AListener;
end;

destructor TRequestRunThread.Destroy;
begin
  inherited Destroy; // waits for Execute, which uses the parser
  FParser.Free;
end;

procedure TRequestRunThread.Detach;
begin
  FListener := nil;
  Terminate;
end;

function TRequestRunThread.IsStopRequested: Boolean;
begin
  Result := Terminated;
end;

procedure TRequestRunThread.Execute;
begin
  FOutcome := roCompleted;
  try
    RunRequests;
  except
    on E: Exception do
    begin
      FMessage := E.Message;
      if Terminated then
        FOutcome := roStopped
      else if E is EPromptCancelled then
        FOutcome := roCancelled
      else
        FOutcome := roFailed;
    end;
  end;
  // queued, not synchronized: the listener may open a dialog
  Queue(@DeliverFinished);
end;

procedure TRequestRunThread.RunRequests;
var
  Executor: TAbortableCurlExecutor;
  Endpoint: TEndpoint;
begin
  FParser.Parse;
  Executor := TAbortableCurlExecutor.Create(FParser, @IsStopRequested);
  try
    Executor.PromptProvider := TSynchronizedPromptProvider.Create(FPrompts, @IsStopRequested);
    Executor.OnExecuted := @HandleExecuted;
    FPosition := 0;
    while FPosition <= High(FIndexes) do
    begin
      if Terminated then
      begin
        FOutcome := roStopped;
        Break;
      end;
      Endpoint := FParser.HttpFile.Endpoints[FIndexes[FPosition]];
      FTitle := Endpoint.Verb + ' ' + Endpoint.Url;
      Synchronize(@DeliverStarted);
      Executor.ExecuteAt(FIndexes[FPosition]);
      Inc(FPosition);
    end;
  finally
    Executor.Free;
  end;
end;

procedure TRequestRunThread.HandleExecuted(ASender: TObject;
  const ARequestName: string; AResponse: THttpResponse);
begin
  FResult := TRequestResult.Create(ARequestName, AResponse,
    FParser.HttpFile.Endpoints[FIndexes[FPosition]],
    TRequestExecutor(ASender).LastAssertions);
  try
    Synchronize(@DeliverCompleted);
  finally
    FreeAndNil(FResult);
  end;
end;

procedure TRequestRunThread.DeliverStarted;
begin
  if FListener <> nil then
    FListener.RequestStarted(FPosition + 1, Length(FIndexes), FTitle);
end;

procedure TRequestRunThread.DeliverCompleted;
begin
  if FListener <> nil then
    FListener.RequestCompleted(FResult);
end;

procedure TRequestRunThread.DeliverFinished;
begin
  if FListener <> nil then
    FListener.RunFinished(FOutcome, FMessage);
end;

end.
