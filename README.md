# Lately

A live island at the top of your Mac, black like the bezel above it and melting into clear glass as it opens. It shows the one thing that matters now and lets you act on it: join the next call, pause the timer, see that Claude Code needs you, drop a file for later.

![The closed island, a quick look and an announcement](docs/island.png)
![The player and a pomodoro](docs/panel.png)
![Calendar, controls, shelf and the editor of the first page](docs/screens.png)

The images show the real panel with sample data over a test backdrop. They were taken before the pages were rebuilt out of cards.

## What it does

- **A first page of your own**: music, timer, next event, system, sound and shelf, in the order you like.
- **Timer** that you set by turning a dial, up to three hours, or start from a preset, and **Pomodoro** with four rounds of focus and break. Nothing starts by itself: the island lights up when a phase is over, with a soft sound if you turn it on. Both survive sleep and a relaunch.
- **Calendar**: the next seven days, and the next event ten minutes ahead with a Join button for Zoom, Meet and Teams links.
- **Shelf** for files and folders. Drop them on the island and drag them out later or send them with AirDrop. It shows a small preview of each file, keeps references, never copies, and is empty after a relaunch.
- **Claude Code** status: working, needs you, done. It needs a small hook, see [Integrations](Integrations/README.md).
- **Music** from Spotify and Music, with controls and a bar to jump inside the track. The cover turns over when the song changes, and a small icon on it says which app plays.
- **Everything else that plays**, such as YouTube in a browser: whatever macOS itself shows as Now Playing, with the same picture, bar and buttons. This needs no permission.
- **Controls**: volume, output device, processor, memory, disk and battery on one page.
- **Charger and headphones** say hello for a moment when they connect.
- **Microphone**: an orange dot while an app listens, and its name on the Controls page. Lately only learns that an app listens, never what it hears.
- **Warnings** only when there is a problem: battery at 10% or less, processor above 90% for two minutes, disk above 95%.

When several things happen at once, the most urgent one gets the island and the second one splits off into a small bubble beside it.

## Use it

- Rest the pointer on the island for a quick look. Click it, or press ⌥Space, to open the page of what it shows.
- Swipe on the closed island with two fingers: sideways changes the track, up and down the volume.
- Right-click the island to start or stop a timer, or to hide it for an hour. A finished timer or another urgent thing brings it back.
- The open island has five pages: Now, Timer, Calendar, Shelf and Controls. Swipe sideways with two fingers or click a dot. The dot of the current page shows its name.
- The slider button in the corner of Now edits that page: plus and minus add and remove, the handle on the right moves a row.
- Tab and the arrow keys move between controls, Return presses them, Escape closes the island.
- Settings has the shortcut, the hover behavior, opening at login, the screen, full-screen apps, the sound and what the island may show.

<img src="docs/settings.png" width="460" alt="The settings window">

## Permissions

Lately asks for nothing at launch.

| Permission | Used for | Asked when |
|---|---|---|
| Calendar | your events | you press Allow |
| Automation | the buttons of Spotify and Music | you press a music button |

Without them, the rest keeps working. Lately has no account and no analytics. Its only network request loads a Spotify album cover, once music control is allowed. Before that, the cover comes from macOS.

Reading Now Playing from other apps relies on MediaRemote, an undocumented part of macOS. A macOS update may break it. Spotify and Music take another path and would keep working.

## Build

Needs macOS 26 and Xcode 26. Open `Lately.xcodeproj`, choose your team under Signing & Capabilities, and run.

The logic lives in the `IslandCore` package:

```sh
cd IslandCore && swift test
```

A debug build with `-snapshots <folder>` takes the pictures again. `-only home,timer` limits the scenes, `-backdrops light` the backdrops, `-film YES` adds the movements, `-settings YES` adds the settings window, `-touch YES` tries scrolling, reordering and dropping with made-up events.
