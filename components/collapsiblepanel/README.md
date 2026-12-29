# TCollapsiblePanel

A panel with a header that minimizes to it and restores to its previous height.

## Use

The application compiles the units directly (`OtherUnitFiles` in `RestClient.lpi`).
For the component palette ("Additional"), install `collapsiblepanelpkg.lpk`.

```pascal
Panel := TCollapsiblePanel.Create(Self);
Panel.Parent := Form;
Panel.Align := alBottom;
Panel.Caption := 'Output';
Panel.Splitter := BottomSplitter;   // optional
FBottomView.Parent := Panel;        // no changes to FBottomView
```

| Member | Purpose |
|---|---|
| `Minimized`, `Minimize`, `Restore`, `Toggle` | State |
| `ExpandedHeight` | Height used by `Restore`; persist it to remember the size |
| `HeaderHeight`, `HeaderColor`, `HoverColor`, `Font` | Appearance |
| `OnStateChanging`, `OnStateChanged` | Veto and react |

Mouse: click the button, or double-click the header.
Keyboard, with the panel focused (Tab): Space or Enter toggles, Ctrl+Down minimizes, Ctrl+Up restores.

## Icon priority

1. `OnDrawIcon`, when it sets `AHandled`
2. `IconProvider` (`ICollapseIconProvider`), when it returns True
3. `Icons.MinimizeBitmap` / `Icons.RestoreBitmap`
4. `Icons.Images` with `MinimizeImageIndex` / `RestoreImageIndex`
5. Built-in chevron

The choice is made per state. "Minimize" is shown while expanded, "Restore" while minimized.

## Assumptions

- One button that changes with the state provides both minimize and restore.
- Only height collapses. Supported alignments are `alBottom`, `alTop`, `alNone` and `alCustom`.
  Other alignments refuse to minimize, and switching to one restores the panel.
- The change is immediate, without animation.

## Edge cases

- At run time the direct children are hidden while minimized, so they cannot take the focus.
  Only those the panel hid are shown again. A child added or made visible while minimized
  is not hidden.
- At design time `Visible` is left alone, so the `.lfm` is not altered.
- A `Constraints.MinHeight` above the header height prevents a full collapse.
- Restoring never exceeds the parent's client height.
- The panel does not restore itself when its content changes (for example, new test results).
- `Splitter` is disabled while minimized and follows the panel's `Visible`.
  Detaching it enables it again.
- Bitmaps are scaled for DPI, shrunk to fit, and drawn the same when disabled or hovered.
  Use an image list for sharp high-DPI icons.
- `HeaderHeight` is in device pixels. Forms scale it from the `.lfm`; code that creates
  the panel must scale it.
- `IconProvider` is not streamed. Its lifetime follows the interface implementation:
  clear it before freeing a non reference counted provider.

## Compatibility

Compiled with Lazarus 3.0 / FPC on Linux (GTK2), LCL only. Windows, macOS, Qt, high-DPI
screens and use inside the IDE form designer have not been tried.
