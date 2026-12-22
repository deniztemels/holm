# Progress

Read this file and `git log` first when resuming.

## Stages

| Stage | Status |
|---|---|
| 0 Foundation | done |
| 1 Glass and controls | done |
| 2 Hover peek and notch | done |
| 3 Priority | done |
| 4 Timer | done |
| 5 Next event | in progress |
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
- The old panel (Wi-Fi, Focus, weather, brightness, recent files, metrics) and all mock data left the code in stage 2 instead of stage 10. Otherwise every release build until then would have shown made-up data.
- Announcements and hover share one view, so an announcement that is hovered does not change shape.
- Two kinds were added to the priority list: a system problem right after the critical battery, and a finished Claude job right before music. Only things that need attention open the island by themselves. Music, running timers and running Claude jobs never do.
- Nothing to show: a 56 x 8 pt tab. Its hover and click area stays 78 x 23. A 28 pt high target is not possible inside a 24 pt menu bar.
- An announcement lasts 4 seconds instead of 2.6, because it now carries an action.
- After closing with the pointer on the island, it does not peek again until the pointer has left once.
- The panel used to keep the keyboard after closing. It now hands it back.

## Not verified

- Dragging, scrolling and arrow keys on the slider: written, not tried by hand. The width calculation is unit tested.
- The notch is simulated with `-simulateNotch 200x32`; there is no Mac with a notch here.
