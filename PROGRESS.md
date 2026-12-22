# Progress

Read this file and `git log` first when resuming.

## Stages

| Stage | Status |
|---|---|
| 0 Foundation | done |
| 1 Glass and controls | done |
| 2 Hover peek and notch | in progress |
| 3 Priority | |
| 4 Timer | |
| 5 Next event | |
| 6 Shelf | |
| 7 Claude Code status | |
| 8 Sound, battery, system | |
| 9 Music | |
| 10 Panel, settings, first launch | |
| 11 Final check | |

## Decisions

- `OVERNIGHT.md` stays untracked: it is a private instruction file, not part of the product.
- `IslandCore` sits at the repo root, because `Lately/` is a synchronized group and would compile it into the app.
- Snapshots use four backdrops instead of three: dark, light, color with dark appearance, color with light appearance. The forced dark scheme is gone, so the colorful backdrop needs both.
- Glass: `.regular` everywhere. Compared `.regular`, `.clear` and `NSVisualEffectView`, key and not key. `.clear` lets the menu bar text show through. The dullness of a panel that is not key is real: the rim and the shadow disappear, and over #F2F2F2 the closed island is almost invisible. `NSVisualEffectView` is visible there but switches material when the island opens. Chosen: keep `.regular` and draw one 0.5 pt hairline only while the panel is not key.
- Slider and "on" buttons use the primary color with an inverted symbol, so they work in light and dark.

## Not verified

- Dragging, scrolling and arrow keys on the slider: written, not tried by hand. The width calculation is unit tested.

