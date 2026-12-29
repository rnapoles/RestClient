(* CollapseIcons - the image based icon settings of a collapsible panel. *)
unit CollapseIcons;

{$mode objfpc}{$H+}

interface

uses
  Classes, Graphics, Controls, ImgList;

type
  TCollapseIcons = class(TPersistent)
  private
    FMinimizeBitmap: TBitmap;
    FRestoreBitmap: TBitmap;
    FImages: TCustomImageList;
    FImagesLink: TChangeLink;
    FImagesWidth: Integer;
    FMinimizeImageIndex: TImageIndex;
    FRestoreImageIndex: TImageIndex;
    FOwner: TComponent;
    FOnChange: TNotifyEvent;
    procedure Changed(Sender: TObject);
    procedure SetMinimizeBitmap(AValue: TBitmap);
    procedure SetRestoreBitmap(AValue: TBitmap);
    procedure SetImages(AValue: TCustomImageList);
    procedure SetImagesWidth(AValue: Integer);
    procedure SetMinimizeImageIndex(AValue: TImageIndex);
    procedure SetRestoreImageIndex(AValue: TImageIndex);
  protected
    function GetOwner: TPersistent; override;
  public
    constructor Create(AOwner: TComponent; AOnChange: TNotifyEvent);
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
  published
    { shown while expanded }
    property MinimizeBitmap: TBitmap read FMinimizeBitmap write SetMinimizeBitmap;
    { shown while minimized }
    property RestoreBitmap: TBitmap read FRestoreBitmap write SetRestoreBitmap;
    property Images: TCustomImageList read FImages write SetImages;
    { width at 96 DPI of the image list resolution; 0 = the list's own }
    property ImagesWidth: Integer read FImagesWidth write SetImagesWidth default 0;
    property MinimizeImageIndex: TImageIndex read FMinimizeImageIndex
      write SetMinimizeImageIndex default -1;
    property RestoreImageIndex: TImageIndex read FRestoreImageIndex
      write SetRestoreImageIndex default -1;
  end;

implementation

constructor TCollapseIcons.Create(AOwner: TComponent; AOnChange: TNotifyEvent);
begin
  inherited Create;
  FOwner := AOwner;
  FMinimizeImageIndex := -1;
  FRestoreImageIndex := -1;
  FMinimizeBitmap := TBitmap.Create;
  FMinimizeBitmap.OnChange := @Changed;
  FRestoreBitmap := TBitmap.Create;
  FRestoreBitmap.OnChange := @Changed;
  FImagesLink := TChangeLink.Create;
  FImagesLink.OnChange := @Changed;
  FOnChange := AOnChange;
end;

destructor TCollapseIcons.Destroy;
begin
  FOnChange := nil;
  Images := nil;
  FImagesLink.Free;
  FRestoreBitmap.Free;
  FMinimizeBitmap.Free;
  inherited Destroy;
end;

function TCollapseIcons.GetOwner: TPersistent;
begin
  Result := FOwner;
end;

procedure TCollapseIcons.Assign(Source: TPersistent);
var
  Other: TCollapseIcons;
begin
  if not (Source is TCollapseIcons) then
  begin
    inherited Assign(Source);
    Exit;
  end;
  Other := TCollapseIcons(Source);
  MinimizeBitmap := Other.MinimizeBitmap;
  RestoreBitmap := Other.RestoreBitmap;
  Images := Other.Images;
  ImagesWidth := Other.ImagesWidth;
  MinimizeImageIndex := Other.MinimizeImageIndex;
  RestoreImageIndex := Other.RestoreImageIndex;
end;

procedure TCollapseIcons.Changed(Sender: TObject);
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCollapseIcons.SetMinimizeBitmap(AValue: TBitmap);
begin
  FMinimizeBitmap.Assign(AValue);
end;

procedure TCollapseIcons.SetRestoreBitmap(AValue: TBitmap);
begin
  FRestoreBitmap.Assign(AValue);
end;

procedure TCollapseIcons.SetImages(AValue: TCustomImageList);
begin
  if FImages = AValue then
    Exit;
  if FImages <> nil then
  begin
    FImages.UnRegisterChanges(FImagesLink);
    FImages.RemoveFreeNotification(FOwner);
  end;
  FImages := AValue;
  if FImages <> nil then
  begin
    FImages.RegisterChanges(FImagesLink);
    FImages.FreeNotification(FOwner); // the owner clears Images
  end;
  Changed(Self);
end;

procedure TCollapseIcons.SetImagesWidth(AValue: Integer);
begin
  if FImagesWidth = AValue then
    Exit;
  FImagesWidth := AValue;
  Changed(Self);
end;

procedure TCollapseIcons.SetMinimizeImageIndex(AValue: TImageIndex);
begin
  if FMinimizeImageIndex = AValue then
    Exit;
  FMinimizeImageIndex := AValue;
  Changed(Self);
end;

procedure TCollapseIcons.SetRestoreImageIndex(AValue: TImageIndex);
begin
  if FRestoreImageIndex = AValue then
    Exit;
  FRestoreImageIndex := AValue;
  Changed(Self);
end;

end.
