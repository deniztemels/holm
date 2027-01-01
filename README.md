# Holm

**A live island at the top of your Mac.** Black like the bezel above it, clear glass in its lower half. It shows the one thing that matters now and lets you act on it.

![The open island with music and a timer](docs/hero.png)

Closed, it is only as wide as what it has to say. When two things happen at once, the second one splits off into a small bubble.

![A timer beside music, a stopwatch, a camera in use, a download, Claude Code at work, and music](docs/closed.png)

## What it does

| | |
|---|---|
| **Music** | Spotify, Music and everything else macOS shows as Now Playing, such as YouTube in a browser. The cover turns over with the song. In Music a star marks a favorite, and the last seconds say what comes next. For falling asleep it stops after a while, or after this song, and gets quieter before. |
| **Lyrics** | The line that is sung, and all of them after a click. For Spotify and Music. *Off until you turn it on.* |
| **Timer and Pomodoro** | A ruler that slides below a mark, or a pomodoro with lengths and rounds of your choice. Nothing starts by itself, and both survive sleep and a relaunch. |
| **Stopwatch** | Next to the timer, with laps. It counts on in the closed island and runs beside a timer. |
| **Calendar** | Today's date, large, with the month beside it and a dot for everything that is planned. Two fingers up and down turn the month, and a click on the date leaves only the next days. A click on an event shows its place, notes and calendar, and can count the days until it. The next event speaks up ten minutes ahead and again when it begins, with a Join button for Zoom, Meet and Teams. |
| **Quick entry** | Type while the island is open. "tomorrow 14:00 dentist" becomes a reminder and "25 min" a timer. Understands English and Turkish, and shows what it understood before you press Return. |
| **Reminders** | Below the events of a day, ready to be ticked off. One with a time shows up when it is due. |
| **Shelf** | Drop files, folders, links or text on the island, drag them out later or send them with AirDrop. <kbd>Space</kbd> previews a file, and Copy All or <kbd>⌘C</kbd> copies everything at once. The little stack at the bottom drags all of it out in one go. What you put there is still there after a restart, even if a file was renamed or moved. Of files it keeps references, never copies. A right click on a file makes it smaller, turns a picture into a JPEG, copies its text, or combines PDFs. The original stays as it is. |
| **Screenshots** | New ones land on the shelf and show up for a moment, ready to be dragged. A button copies the text in it, which is read on your Mac. *Off until you turn it on.* |
| **Clipboard** | The last 20 copies, a click away. Type to search, and pin what you need again. Only pins are kept on disk, and what a password manager marks as secret is never read. *Off until you turn it on.* |
| **Stay in Apps** | Choose the apps you need under Stay on the timer page, and a timer or a pomodoro for them. Whoever changes to another app is brought back, until the time is up or the break begins. Hold a button on the island for three seconds to leave earlier. Music goes on, and quitting Holm ends it too. |
| **Microphone and camera** | An orange symbol while an app listens, with its name and a button to mute, and a green one while a camera is on. The edge lights up green for a moment when that begins. Holm itself never looks, and listens only when you say a reminder. |
| **Downloads** | How far they are, and the finished file ready to be dragged. *Off until you turn it on.* |
| **Controls** | Volume, output device, battery with the time it lasts, processor, memory and disk on one page. |
| **Claude Code** | Working, needs you, done. It needs a small hook, see [Integrations](Integrations/README.md). |

![Lyrics, calendar with reminders, clipboard, stopwatch, shelf, timer, controls and pomodoro](docs/pages.png)

The waves beside a song dance on their own. In Settings they can follow the real sound instead: macOS asks once whether Holm may listen to what the Mac plays, and the sound becomes five numbers and is never kept.

A reminder or a timer can also be said: "tomorrow at two dentist" or "twenty five minutes". The words are recognized on your Mac, in its first two languages at once, and Holm listens only from your click until you stop talking.

A right click on a copied text, a text on the shelf or a picture with words translates it, on your Mac and without the internet. The languages have to be loaded once under Translation Languages in System Settings.

It greets you with a small lock that opens when you unlock the Mac. It also speaks up for a moment when the volume or the brightness changes, a screenshot is taken, or a charger, headphones or a disk connect. Headphones bring their battery, and a disk a button to eject it, which also stays in the menu of a right click. When the internet is gone, it says so, and again when it is back. Warnings appear only when there is a problem: battery at 20% and again at 10%, processor above 90% for two minutes, disk above 95%. The ones about the processor and the disk are said once and leave again.

![A charger, a low battery, a finished timer and the volume](docs/moments.png)

<sub>Photographed on a Mac without a notch, with sample data. With a notch, the island wraps around the camera.</sub>

## Install

Download `Holm-1.1.5.zip` from [Releases](https://github.com/deniztemels/holm/releases), open it and move Holm to your Applications folder. It needs macOS 26 and is checked by Apple, so it opens without a warning.

## Use it

| To | Do this |
|---|---|
| Take a quick look | Rest the pointer on the island |
| Open it | Click it, or press <kbd>⌥</kbd> <kbd>Space</kbd> |
| Change the page | Two fingers sideways, and the page follows them. Or click a tab below the island. |
| Change the track or the volume | Two fingers on the closed island: sideways or up and down |
| Start a timer, shuffle or repeat, stop the music later, keep the Mac awake, or hide the island for an hour | Right-click it |
| Choose what the first page shows | The slider button in its corner |
| Use the keyboard | <kbd>←</kbd> <kbd>→</kbd> turn the pages, <kbd>Tab</kbd>, <kbd>↑</kbd> and <kbd>↓</kbd> move on a page, <kbd>Return</kbd> presses, <kbd>Esc</kbd> closes |

Settings has the shortcut, the hover behavior, opening at login, the screen, full-screen apps, sound, lyrics, clipboard, screenshots, downloads and what the island may show.

## Permissions and privacy

Holm has no account and no analytics. A new installation asks for nothing at launch. Every question belongs to something you turn on:

| Permission | Used for | Asked when |
|---|---|---|
| Calendar | Your events | You press Allow |
| Reminders | Your reminders, marking them as done, and adding the ones you type | You press Allow, or type the first one |
| Automation | The buttons of Spotify and Music | You press a music button |
| Accessibility | Taking the keys for volume and brightness, so macOS does not show its own display | You turn on "Hide the displays of macOS" |
| System audio recording | Moving the waves with the sound, nothing is kept | You turn on "Move the waves with the sound" |
| Microphone | Hearing a reminder or a timer you say | You click the microphone button |
| The folder of your screenshots | Noticing new ones | You turn on screenshots |
| The Downloads folder | Noticing finished downloads | You turn on downloads |
| Paste from other apps | Keeping what you copy, if your macOS asks about it | You turn on the clipboard |

Without them, the rest keeps working. Three things use the network: the album covers of Spotify, once music control is allowed, lyrics, once you turn them on, and the speech recognition of macOS, which Apple may have to deliver for your languages when you first say a reminder. What you say never leaves your Mac. Lyrics send the title and the artist of the song to [LRCLIB](https://lrclib.net) while the island shows it.

Now Playing from other apps relies on MediaRemote, an undocumented part of macOS that an update may break. Spotify and Music take another path and would keep working.

The brightness comes from DisplayServices, which is undocumented as well. Without it, only the brightness display is missing.

## Build

Needs macOS 26 and Xcode 26. Open `Holm.xcodeproj`, choose your team under Signing & Capabilities, and run. With a team, macOS remembers your permissions from one build to the next.

The logic lives in the `IslandCore` package and has its own tests:

```sh
cd IslandCore && swift test
```

How it came to be, what was tried and what is not verified yet is in [PROGRESS.md](PROGRESS.md).
