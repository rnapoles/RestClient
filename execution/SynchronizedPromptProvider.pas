unit SynchronizedPromptProvider;

{$mode objfpc}{$H+}

interface

uses
  Classes, HttpFilePrompts, AbortableCurlExecutor;

type
  { lets a worker thread use a provider that must run on the main thread,
    such as a dialog; one instance serves one thread }
  TSynchronizedPromptProvider = class(TPromptProvider)
  private
    FInner: IPromptProvider;
    FIsCancelled: TCancellationQuery;
    FInfo: TPromptInfo;
    FValue: string;
    FAnswered: Boolean;
    procedure AskOnMainThread;
  public
    constructor Create(const AInner: IPromptProvider; AIsCancelled: TCancellationQuery);
    function Ask(const AInfo: TPromptInfo; out AValue: string): Boolean; override;
  end;

implementation

constructor TSynchronizedPromptProvider.Create(const AInner: IPromptProvider;
  AIsCancelled: TCancellationQuery);
begin
  inherited Create;
  FInner := AInner;
  FIsCancelled := AIsCancelled;
end;

function TSynchronizedPromptProvider.Ask(const AInfo: TPromptInfo; out AValue: string): Boolean;
begin
  FInfo := AInfo;
  FValue := '';
  FAnswered := False;
  TThread.Synchronize(TThread.CurrentThread, @AskOnMainThread);
  AValue := FValue;
  Result := FAnswered;
end;

procedure TSynchronizedPromptProvider.AskOnMainThread;
begin
  // checked here: Stop may have been pressed while this call was queued
  if not FIsCancelled() then
    FAnswered := FInner.Ask(FInfo, FValue);
end;

end.
