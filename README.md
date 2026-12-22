# Lately

A Dynamic Island for the Mac. It keeps music, controls and system status in one place at the top of the screen.

> Design prototype. Everything in the island is mock data; no control changes the Mac yet.

![Idle state and announcements](docs/events.png)
![Expanded panel and detail views](docs/panels.png)
![Opening animation, frame by frame](docs/opening.png)

The images show the real panel over a test backdrop. To capture them again, run a debug build with `-snapshots <folder>`.

## Try it

- Click the island to open it. Click outside or press Escape to close it.
- Click a tile, the gauges or the files to see details.
- Use the menu bar icon to play the demo or trigger a single announcement.

## Requirements

- macOS 26 or later
- Xcode 26 or later

## Build

Open `Lately.xcodeproj` in Xcode, choose your team under Signing & Capabilities, and run.
