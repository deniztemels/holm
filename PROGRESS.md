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
| 5 Next event | done |
| 6 Shelf | done |
| 7 Claude Code status | done |
| 8 Sound, battery, system | done |
| 9 Music | done |
| 10 Panel, settings, first launch | done |
| 11 Final check | done |

## Decisions

- `OVERNIGHT.md` stays untracked: it is a private instruction file, not part of the product.
- `IslandCore` sits at the repo root, because `Holm/` is a synchronized group and would compile it into the app.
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
- An event is an activity from 10 minutes before its start until 5 minutes after, so a late join still works. Later events of the next 24 hours only show inside the open panel.
- The shelf lives in memory. Restoring it after a relaunch would mean touching files in Downloads or Desktop without the user asking, which can open a permission window.
- Files leave the shelf as copies only, so Finder never moves the original.
- Three hooks were added to the planned ones, after reading the current Claude Code docs: `PostToolUseFailure` (still working), `StopFailure` (done) and `Interrupt` (record removed). `Stop` does not run after Escape or an API error, so without them the island would keep saying that Claude is working.
- A stop with background tasks still counts as working.
- The hook test ran against a temporary home folder. The script was also run live while the app was watching a test folder, and the island followed it.
- The System screen opens from a battery or system warning and from the menu bar icon (System Status). The panel itself has no button for it, because the plan lists four buttons.
- Real volume, output, battery, processor, memory and disk were compared with `osascript`, `pmset` and `df`. They match.
- Players only speak when something changes. Music that already plays when Holm starts shows up with the next track, pause or play.
- Commands go to the running process of the player, so a player that was closed is not started again.
- The album cover is only loaded once the Automation permission is there. For Spotify that is one download from Spotify's image server. Checking the permission never shows a dialog.
- Typed throws crashed the Swift 6.3 compiler in `PlayerRemote`, so it uses plain `throws`.
- Playing, paused and stopped were tried live with test notifications in Spotify's format.
- Shortcut: macOS only reports a conflict when both apps ask for exclusive use, which was tested with two processes. Holm tests exclusively, then registers normally, so it never silences another app. Shortcuts of macOS itself are checked separately. A conflict with an app that registers normally cannot be detected, and Settings says so.
- "Open fully on hover" is one choice of the hover setting, next to a quick look and nothing. A panel opened by hovering closes with the pointer and leaves the keyboard with the other app.
- Hiding an activity in Settings hides it everywhere in the island. The Timer button stays.
- The settings window is a plain window. The first launch card counts as seen when it closes in any way.
- Menu shortcuts are not localized, because a Turkish keyboard turned Command-comma into another letter.
- Increase Contrast, Reduce Transparency and Reduce Motion were forced through debug options and looked at.
- Final check on the release build: no warnings, 62 tests and the hook test pass, no sample data in the binary. Idle for 120 s: 0.14 s of processor time (0.12%), 78.5 MB resident, 19 MB footprint. With the music waveform moving: 0.08 s in 60 s.

## Redesign after the first look

- The island is black at the top and turns into glass at the bottom, in light and dark mode alike. The panel is always dark, so white text works everywhere. This replaces the glass-only look and the light variant.
- Closed it touches the bezel. Open it floats 8 pt below, with four round corners. Beside a camera housing it stays attached.
- Sizes follow Apple's guideline for Live Activities: 408 pt wide, 44 pt corners, medium text weight or heavier, and one cover that moves between the sizes instead of being replaced.
- One thing per page. Dots along the lower edge lead to Now, Timer, Calendar, Shelf and Controls; the current one opens into its name. A dot takes the color of what goes on there.
- Every subject has one light color: timer orange, break green, calendar red, Claude violet, shelf blue, sound pink. Buttons filled with them have black labels.
- The second activity splits off into a bubble. Both are one shape, so glass, fade and clipping follow by themselves. Resting on the bubble shows what is in it.
- `TimelineView` never draws the last date of a schedule. An open timer therefore stood at 0:01 forever, so `CountdownSchedule` ends one second after the deadline.
- The album cover flies between the bubble and the player. The bubble keeps its place while the island grows over it; tied to the moving edge it stuck out like an ear.
- A pomodoro phase never starts the next one by itself. A Mac that slept through a break would otherwise wake up rounds later. The session is stored beside the timer, so timers saved by older versions still load.
- Digits roll every second only while the island is open or looked at. In the closed island that cost 9% of a processor core; with only the minutes rolling a debug build needs 0.3%. For the same reason the closed symbol does not shake, only the announcement does. The open timer page needs about 17% while it is on screen.
- `IslandModel` never uses `withAnimation`. Two animated changes in one turn made SwiftUI draw the first in the middle of writing the second, which then never reached the screen: the island was open but still showed its closed content. The views animate the values instead. Before the change 11 redraws hit that moment, afterwards none.
- The cover runs on the springs of the outline. With an animation of its own it fell behind while closing and was cut off at the edge.
- Replaced by clear glass, see below: `.regular` glass with a light black tint. `.clear` let the text of the windows below show through again.
- The position in a track comes from Spotify's message (length in milliseconds, position in seconds, seen live). Music leaves the position out, so it is asked for once Automation is allowed. Until it is known there is no bar.

## Not verified

- Jumping inside a track, and album covers from the real players. Both need the Automation permission.
- The calendar page with real events. It was tried with made-up ones, because reading real ones needs the permission.
- The swipe was tried with made-up trackpad events, not with fingers.

- Dragging and scrolling on the slider: written, not tried by hand. Arrow keys were tried. The width calculation is unit tested.
- The notch is simulated with `-simulateNotch 200x32`; there is no Mac with a notch here.
- The real calendar permission, real events and the Join button. The logic is unit tested with made-up events.
- A real drag from Finder to the island, a drag from the shelf to another app, and AirDrop. The drop itself was tried through the same view with a stand-in drag session.
- The hook inside a real Claude Code session. `~/.claude/settings.json` was not touched.
- Changing the real volume and the real output device. Only reading was tried, to leave the Mac as it was.
- Play, pause, skip and album covers. They need the Automation permission, so no Apple event was sent. The format of Apple Music's notification was not seen live either.
- Opening at login. The switch was not pressed, because it changes a system setting.
- The shortcut on a real keyboard. The handler was tried with a synthetic hot key event, recording a new shortcut was not tried by hand.
- Whether the settings window becomes active when it is opened from the island. In the test, started from a terminal, it was visible but not active.
- VoiceOver. Names, values and states are set, but nobody listened to them.

## Clear glass and a page of your own

- The lower half is `.clear` glass without a tint, so the text of the window behind it shows. Labels get a dark halo and lists a smoked pane, because white text over a white window is unreadable otherwise.
- Glass turns milky in a panel that is not key, which is most of the time here. `NSGlassEffectView`, a taller shape, `appearsActive` and claiming `isKeyWindow` do not change that. Only answering `_hasActiveAppearance` does. That is an undocumented AppKit method and would not pass App Store review. If it ever goes away, the glass is only less clear.
- The cover has its own path (`CoverMotion`) measured from the center of the island. It travels only between two sizes of the same place. Between the closed island and the bubble it fades, because it used to fly across the digits.
- Content is scaled with the outline, so the moving edge no longer cuts through it. The height of every page is remembered, so the outline does not correct itself halfway.
- Rings start at their value. Filling up next to a number that was already right looked broken.
- Sound and System left the Tools page. Controls shows both at once, and the output button of the player leads there.
- The focus ring is white and only shows while the keyboard is in use. A click removes it.
- Dropping a folder was reported as broken. A folder dropped by the test harness is accepted, so the type was not the cause. The code had two things that kept drops away from an open shelf: the press in Finder closed it, and an open panel ignored the mouse until the pointer had moved over it without a button. Both are fixed, but a real drag from Finder was not seen here. The log category `drag` says how far a drag came, never what was dragged.

## Everything macOS plays

- Since macOS 15.4 only system programs may read Now Playing. `NowPlaying.js` therefore runs in `/usr/bin/osascript` and talks to Holm over its input and output. It sends no Apple events, so macOS asks for nothing. Tried on macOS 26.4.1.
- MediaRemote is undocumented, so this would not pass App Store review and may stop with a macOS update. After three quick failures the helper is left alone, and Spotify and Music go on as before.
- Spotify and Music are ignored on this path, because they already report for themselves.
- The player that is not on screen is remembered (`PlayerSources`). A song that goes on behind a video sends no message, so it would be missing once the video ends.
- A command names the app that was on screen. The helper drops it if another app plays by then.
- The helper ends when its input closes, so it does not outlive Holm. It used about 0.6 seconds of processor time in 18 seconds.
- Reading was tried with a real video in Safari. Play, pause, next, previous and jumping were tried through the helper with a small player made for the test, not with a real video, and not by pressing the buttons in the island.

## Polish

- Charger, headphones and volume are short notices. They are not on the activity board, because there they would take the place of a timer and be silenced for ten minutes after the first one.
- The first charger state and the first output after launch are no news. An output chosen in the island is none either.
- Spotify and Music that already play at launch are taken from macOS, but only until they report for themselves. A late word from macOS cannot revive a player that stopped.
- A swipe on the closed island decides its direction in the first points and keeps it. It never opens the Automation dialog: without the permission the command goes through macOS.
- The press is a channel of `FluidMotion`, not of the layout, because the layout decides which clicks reach the island.
- Digits of the closed countdown still do not roll every second. That costs 9% of a processor core.
- The light around the island leaves the view tree when it is out. It is off with Reduce Transparency and Increase Contrast.
- The icon is drawn by code, once, and stored as pictures.

### Not verified

Holm was in use while this was written, so the app itself was never started. Views were drawn into files by a separate tool without a window. Not seen in the real island:

- every movement: the light at the end of a phase, the press, the sliding title, the faint light of a new cover
- swipes and haptics on a real trackpad, the sound
- a real charger and real headphones
- the right-click menu, hiding, and coming back
- full-screen apps and a second screen
- skipping in Spotify through macOS without the Automation permission
- the introduction inside the island. Its drawing had a thin line at both ends of the small capsule, perhaps only from drawing without a window

### Found on the first real start

- A relaunch lost the rounds of a pomodoro and kept only its timer. Setting the stored timer saved both before the rounds were read. The rounds are read first now, and this was tried with a store of its own.

## Cards in Controls

- Controls stands on cards: sound, battery and the Mac. Color there means charging or a problem.
- A larger redesign was tried and taken back after a look at the real island. It had cards on every page, a light in the color of the cover, a timer ring that travels between the states and a dial for the timer. The pages felt boxed in and the ring dropped into place from above when a timer started. It is in the history of this branch.
- One more thing stayed from it: the closed island is nearly all black with a thin light at its lower edge (`GlassFade`). Pages look as before.

## Smoother movements

- The bubble is as tall as the island at every moment. It used to keep its own height, so it hung on the side of a growing island and cut the cover.
- Text makes room for the cover (`ClearOfCover`): the title of the player and the time of the closed island. It follows the position of the cover, not a clock, so it also fits when a movement turns around.
- What rides on a moving edge gets its position inside of its transition. A view that leaves no longer hears from the views around it, so the page dots were cut off and the badge of the player stayed behind.
- A page that turns out a little taller or shorter than remembered no longer switches to the closing spring halfway.
- Lights swell once and softly. They are less than half as strong, and a new song is barely visible.
- The bars of the waveform ease into a pause and into a new color.
- The helper for Now Playing looks once a second, every two seconds for Spotify and Music, and five times a second only for a moment after a button. Measured over 22 seconds with Spotify playing, it went from 3.5% to 0.6% of a core. A new track of Spotify or Music wakes it, because its cover may come from there. A change made inside of a browser can show up to a second later, and up to two when Spotify or Music was on before.
- Opening and closing were filmed into files frame by frame, old and new. Not seen: how it feels on the real screen, the cover turning over, the bars, the buttons and the sliders.

## Closed island, volume, clipboard and screenshots

- The closed island was half empty for everything without a clock, such as a finished timer. Every activity now has a word or a number, and the island is only as wide as that needs. The width depends on the kind of text and not on the digits, so a countdown does not move the edge. A paused timer looks like the running one standing still.
- The volume shows up whenever it changes on the same output. Another output is a notice of its own.
- macOS has no switch for its volume display. It stays away only if it never gets the key, so Holm can take the volume keys with an event tap. It takes a key only if the change can be seen in the island. Hidden, over a full-screen app or with an output that has no volume, the key goes on to macOS.
- The clipboard has no message for a new copy. A counter is read about once a second, and not while the screen sleeps. The names of the formats decide before any content is read.
- At launch the clipboard only starts to look at the counter. If macOS is set to ask about every copy, it stays off and says so.
- Screenshots are recognized by the mark macOS puts on them, because their name depends on the language. The kernel reports changes of the folder, so waiting costs nothing. At most eight stay, and they make room for files the user put on the shelf.

### Not verified

- the volume keys: the event tap, and whether the display of macOS stays away on 26.4
- the Accessibility question, the question about the folder, and whether macOS asks about the clipboard
- a real screenshot, and dragging one out of the island. The folder and the clipboard were tried with a folder and a pasteboard of their own.
- the link to the clipboard setting in System Settings

## Pages that follow the fingers

- The page moves with two fingers and its neighbor comes along. A quarter of a page or a quick flick turns it, and everything less goes back. Beyond the last page it gives way less and less.
- The height of the island follows as well: at every point it lies between the two pages.
- Letting go never moves anything. The new page takes over the offset, one page further, and the spring starts with the speed of the fingers.
- Only the pages on their way are in the view tree. At rest it is one, as before.
- Sideways movements over the open island belong to the pages, so they no longer change a slider below the pointer. Up and down still does.
- With Reduce Motion a swipe turns the page at the end, as before.
- The closed island stretches a little toward the side to which a track is skipped.
- Drags were played offscreen and measured: a turn, a return, the last page, two flicks in a row, a click on a dot and closing in the middle. Letting go moved nothing. Not seen: real fingers on a real trackpad, and scrolling inside of a page.

## Tabs below the island

- The dots along the lower edge are gone. Every page is a small round tab below the island with a symbol, and the current one also shows its name. One click reaches any page.
- The tabs come out from behind the lower edge one after another, the middle ones first, and slip back together when the island closes. They ride on the edge while the height of the page changes.
- The pointer may cross the space between the island and its tabs. A click that leads to a lower page moves the tabs away from the pointer, and that does not count as leaving.
- The clear glass carries 26% black everywhere. Holm cannot know what lies behind it without the permission to record the screen, and the appearance of macOS says little about the window below. Over white it is clearly darker, over something dark it is hardly seen. The black part is as large as before.
- Controls has no cards anymore. The state of the Mac is four round gauges with a dark ground of their own.

- The tab of the shelf counts its files.
- Nothing on the Now page stands on a pane of its own, whatever the user adds to it.
- Tried and taken back after a look at the real island: a ring around the symbol of the timer tab, the date on the calendar tab, one pane for all rows, and the focus of the last seven days below the timer.

### Not verified

- Only compiled. Nothing of this was looked at or tried: the way the tabs come down, how dark the glass is, the gauges, and clicks and hovering on the tabs.

## Lighter while open, and a drop between the tabs

- The pink of the sound is gone. The volume and everything about sound and music is white, and the waves of the speaker light up with the level. The waveform keeps the color of the cover.
- The mark of the current tab is one drop that glides to the next tab and stretches on its way.
- The open island used about half of a processor core for as long as it was open, measured in daily use. Closed it needed 0.5%. The ring and the pomodoro track eased into every single second, the two clocks of the player rolled every second, and the dark halo made one picture of a whole page, so each of these drew all of it again. Now a second moves the ring and the track without an animation, only the large clock rolls, and every part has its own halo.
- The outline could freeze halfway when its screen went away or fell asleep during a movement, because the display link never fired again. It is replaced then.
- The shelf looks for its files away from the main thread, because a disk on the network can take long to answer.
- A player that hangs blocks its buttons for 5 seconds and no longer for 60. Only the question of macOS may take that long.
- The helper for Now Playing is tried again every half hour after three quick failures, and no longer given up until the next launch.

### Not verified

- Only compiled. The load of the open island was not measured again, and none of the freezes was provoked.

## Lately is now Holm

- A holm is a small island. The app, the project, the target, the source folder and the hook for Claude Code carry the new name.
- The bundle identifier is still `com.deniztemel.Lately`. Settings, permissions and the login item hang on it, and nobody sees it. The log and the settings of the snapshots use the same one.
- The hook writes to `~/Library/Application Support/Holm/agents`. Nobody had it installed, so nothing is moved there.

## The cover grows out of an island without music

- Opened from an island that shows no cover, the player had its cover at full size and in its final place from the first frame, and the growing edge only uncovered it. It now starts as small as the page does and grows on the spring of the outline. It leaves the same way when the island closes. Only compiled, not seen.

## The first swipe after a click on a tab

- The page stood still and its neighbor slid across it, so their texts lay on top of each other. The view that places a page left early while a click was turning it, before it had read how far the fingers are, so it was not drawn again when they moved. It now reads that first. The cover had the same mistake. Only compiled, not seen.

## Controls like a Live Activity

- After Apple's own examples: large digits with a small unit, a quiet name above them, and nothing around anything. The round gauges, the gray circles and the words below the output are gone. Color means charging or a problem.
- The output has its own symbol, such as the real AirPods, and its name beside it. A click opens a list below it, and only a click on another output moves the sound. A symbol on the right used to do that at once, which nobody expects.
- The volume is a plain bar with a speaker in front. Without the speaker it looked like the battery of the AirPods.
- Tried on the real island and taken back: the volume as capsules that rise like a mountain, and a color with a small bar for each of battery, processor, memory and disk.
- AirPods and Beats are known by their name. With another name they are headphones.
- Drawn into a file over light and dark text, without a window. Not seen in the real island: the names over the numbers.

## Around a camera housing

- Two activities stand on the two sides of the camera, one symbol each, and there is no bubble. It covered the menu bar, and the time of the first one gives way to that.
- A side is 32 pt for a symbol, with as much room around it as above and below. Alone, a timer or an event also shows its time, and both sides grow for it, so the camera stays in the middle. The time used to touch the edge.
- Resting on the right side, or clicking it, opens what is there.
- An island that comes down starts 6 pt below the camera instead of 22.
- Still no Mac with a camera housing here. Drawn into a file with a housing of 185x32 pt.

## Brightness

- The brightness has the same display as the volume, with a sun in front. It stands on its own switch in the settings, and one switch hides the displays of macOS for both.
- macOS says that the brightness changed, but not who did it. A jump of most of a step within a third of a second is a key or a slider, and anything slower is the light sensor.
- macOS also dims the display when the charger is taken away and brightens it when it comes back, as fast as a hand. What changes within three seconds after that stays out of the island. The first change waits 0.3 s, in case the news of the charger comes later. Keys that go to Holm show at once.
- There is no public way to the brightness. DisplayServices is looked up while running, and if a function is missing there is no brightness display.
- Only the built-in display. While the island is open the keys stay with macOS, because no page shows the brightness.
- A real step of the brightness was seen in the island. Not seen: the keys themselves, which need the Accessibility permission, the light sensor, and a real camera housing.

## Battery of headphones

- Headphones that connect show how full they are, green like on an iPhone and red from 20%. The words "Sound plays here" are gone. Nobody needed them.
- Of two earbuds the emptier one counts. The case is left out, because it says nothing about how long the music plays.
- Controls shows the same number beside the name, with a small battery, so it is not taken for the volume.
- The number comes from the report of macOS about Bluetooth devices, a tenth of a second away from the main thread. Asking the Bluetooth framework would need a permission. It is read when headphones connect and every minute while Controls is open, and never otherwise.
- Headphones say it a moment after they connect, so the notice may get its number later. A notice that is gone does not come back for it.
- Real AirPods were seen in Controls. Not seen: the notice when they really connect.

## Lyrics

- The line that is sung takes the place of the artist on the first page, so nothing grows. A click on it, or the button left of the controls, opens all the words like in Apple's Music: large, the current line bright, the others dim and softer the further away they are. A click on a line plays from there. Scrolling stops the following for three seconds.
- The words come from LRCLIB, which is free and has no accounts. It knows the time of each line but not of each word, so nothing pretends to fill up word by word. Three dots pass the time where only instruments play for five seconds or more.
- Off until somebody turns it on, because the title and the artist leave the Mac. It asks only while the island shows the song, and only for Spotify and Music. A browser would send the names of videos.
- Title, artist and length have to fit, the length within three seconds. The lyrics of another recording would run beside the song. Without a sure answer there are no lyrics and no message about it.
- Only the page of words gets darker glass. On the clear one the next lines drowned in the text of a white window. The black part did not grow.
- Every line has its place before anything is drawn, so only the lines in sight are views, and the screen is only drawn again when another line begins. The open page costs 5% of a core in a debug build, the player alone 4%.
- The words in the pictures and tests are made up. Real lyrics belong to somebody.
- The search was tried with well-known songs, English and Turkish, with a wrong artist and a wrong length. The movements were filmed. Not seen: lyrics beside a real playing song, and the switch in the settings window.

## Reminders

- The calendar page shows the reminders of a day below its events, in the same rows. Today also has what was missed, with its day in red. A reminder without a day has no place in a calendar and stays out.
- The circle ticks one off. It stays for a moment, so a second click takes it back, and only then it is done in Reminders. Nothing else is ever changed there.
- A reminder with a time shows up in the island when it is due, with Done, and leaves after five minutes. The switch is the one of the next event.
- macOS asks only after a click on Allow, which stands as one line on the page of today. Whoever said no is not asked again and finds it in the settings. The entitlement of the calendar also covers reminders.
- Seen with sample data, on dark and light, with and without a simulated camera housing. Not seen: the question of macOS, real reminders, and ticking one off for real, because nobody was there to allow it.

## Keeping the Mac awake

- The right-click menu keeps the Mac and its display awake for one hour, two hours, or until it is turned off. The choice has a check mark, and choosing it again ends it.
- The island shows a small light bulb for it, but only while there is nothing else, never as a second activity. A cup would look like a break. Resting on it says until when, with End, and the first page has the same row.
- macOS holds the request, counts the time itself and drops it when Holm quits, so the Mac is never left awake by accident. This was checked with `pmset`.
- A symbol without a word now stands in the middle of the closed island. It used to leave a gap on its right.
- Not seen: the menu itself, and a display that really stays on for an hour.

## Microphone

- While another program has the microphone on, the island shows the orange microphone of the iPhone, after a timer and before music. Resting on it gives the name of the app and a button to mute.
- Holm asks CoreAudio which programs have an input running. It never opens the microphone, so macOS asks nothing and shows no indicator for Holm. The parts of macOS that wait for Siri or dictation stay out, and a helper app counts as the app around it.
- Mute works on the input device, so it holds for every program. It is undone when nobody listens anymore, when another microphone takes over and when Holm quits. After a crash the next start undoes it. The undoing was tried on the real microphone.
- Half a second of patience, because some programs only try the microphone.
- CoreAudio code that two stores need lives in `AudioProperty`.
- Not seen: an app that really listens. Starting one would have needed somebody to allow the microphone.

## Search and pins in the clipboard

- Typing on the clipboard page searches at once. The line for it turns up with the first letter, without a box. Return copies the first result, and Escape first ends the search and only then closes the island. Accents, case and the dotless i do not matter, and the name of the app counts as well.
- A pinned copy stands on top, outside of the 20, and there can be 20 of them. Only pins are written to disk, in a file that only this user can read. "Remove All" and turning the clipboard off leave them alone. What password managers mark as secret never gets this far.
- The letters come through the panel after no view wanted them, so Tab, the arrows and Space on a row work as before. There is no real text field, so dead keys and input methods such as Japanese do not work in the search.
- Seen with sample data and real key events. The real clipboard was not touched.

## Links and text on the shelf

- The shelf also takes links and selected text, and gives them back in the kind they came in. A link shows the name of its page or its site, a text its first line. The site itself is never asked.
- A link can be opened and a text copied, where a file has "Show in Finder". AirDrop sends files and links.
- Of files the shelf still only knows where they are. Links and texts live in memory until Holm quits, like the rest of the shelf.
- Files open the drop area from a wide area below the island. Links and text only do so on the island itself, because the tabs of a browser are links too and are dragged right below it.
- Seen with sample data and drops that go straight to the panel. Not seen: a drag by hand from a browser, and one out of the shelf.

## Preview on the shelf

- Space on the file under the pointer opens the Quick Look of macOS, and so does a click on the file. Space again closes it, the arrow keys walk through the files of the shelf, and Escape first closes the preview and then the island.
- Holm is never the active app, so the preview does not get the keyboard. The island keeps it and passes these keys on.
- While a preview is open, neither a click elsewhere nor the pointer leaving closes the island. An island that only the pointer opened closes together with its preview.
- The preview grows out of the picture of the file. Links and texts have none.
- Tried with real key events in the panel. The preview reported the right files, but it was not photographed, and the click was not tried.

## Shuffle, repeat and favorite

- Shuffle and repeat are in the right-click menu while Spotify or Music plays. They were tried as small symbols beside the buttons of the player: seven in a row were too many, and the quiet ones vanished over a white window.
- The star beside the title marks a song as a favorite. Only for Music, because Spotify allows that only with an account, and then there is no star at all.
- Spotify can only repeat everything, Music also a single song.
- Players do not announce these, so they are asked with every new song, when the player comes into sight and after every change. Only with the permission for the music buttons, and never by asking for it.
- Seen with sample data, the menu as a list of its items. Not seen: a real player that changes, because no music was to be played at night.

## Next song

- In the last ten seconds "Next: …" stands in the place of the artist, or of the sung line.
- Only in Music, and only while the order is certain: a playlist it knows, no shuffle, no repeat of a single song. Spotify does not tell its queue.
- Music does not tell about songs that were put into the queue by hand. When another song comes than the one that was announced, there are no more announcements until Holm starts again.
- SwiftUI never draws the last date of a schedule. Because of that the notice did not come at first, and the last line of the lyrics had the same problem. Both use `MomentSchedule` now, which adds one more date.
- Seen with sample data, where the notice came by itself. Not seen: a real playlist in Music.

## Time left on the battery

- Under the battery in Controls and on the Now page: until it is empty, or until it is full while it charges. The green number already says which one.
- It is the estimate of macOS. While macOS still counts, or while the Mac is plugged in without charging, the line is not there and the page is as low as before.
- Seen with the real battery while charging, where it matched `pmset`. Not seen: a real battery that empties.

## Downloads

- Off until Downloads is turned on in the settings, because macOS then asks for the folder.
- The names in the folder say when a file is complete: every browser writes into a file with another name first. Chrome, Firefox and Safari each do it in their own way, and Safari may unpack the file. When it is not clear which file it became, nothing is said.
- The percentage comes from the progress that browsers publish for the Finder. In a progress from another process only the `userInfo` dictionary is filled, the properties for the same things stay empty. Without a published progress or a known size, only the end is announced.
- Downloads of less than three seconds say nothing. Several at once are one line.
- The notice at the end can be dragged like a screenshot, a click shows the file in the Finder, and its button puts it on the shelf.
- Chrome names a file it does not trust only at the end. Until then it is just "Download".
- Tried with a real Chrome with a profile of its own, a slow server on this Mac and a folder for tests: percentage, end, unknown size. Firefox and Safari are only covered by tests with their names. Not seen: the question of macOS for the real folder.

## A last look at all of it

- The scenes from before these features were compared with their pictures from the start. What changed is what was meant to: lyrics and their button in the player, the battery of the headphones, the time under the battery.
- The load is not higher than before, 21 to 43 MB. The highest is the page with the lyrics, with 5.4 % of a core in Debug while a song plays. The whole app with all real sources, closed, took 0.5 % and 33 MB.
- The crowded pages were also looked at around a simulated camera housing. Nothing is cut off.
- The pictures in the README are photographs of the running app now, over a backdrop that only exists for them (`-backdrops poster`).
- Still not seen anywhere: a Mac with a real camera housing. Its layout was only checked with a simulated one.

## Quick entry

- The first letter typed on any page opens a line for it. The clipboard keeps its search. The menu of a right click opens it too.
- A length alone is a timer, everything else a reminder. Without a day it is for today. The words that say when light up, and the line below says what they were understood as, so a wrong guess is seen before Return.
- The reading is in `IslandCore` and has its own rules instead of `NSDataDetector`. That one asks the real clock, makes noon out of a missing time, and does not know "3 gün sonra".
- A bare hour from 1 to 6 is in the afternoon. A weekday is the next one that comes, and today only for a time that is still ahead.
- Whoever was never asked about reminders is asked at the first Return. The window of macOS closes the island, so the line comes back with the answer.
- Reminders with a time also get an alarm, because the time alone may not ring on the phone.
- Tried with real key events and sample reminders. Not seen: the question of macOS, a real reminder, and its alarm.

## Text in screenshots

- A button in the notice of a new screenshot copies the words in it. For pictures on the shelf the same is in the menu of a right click, which is about the file under the pointer now.
- Vision reads them on this Mac. Turkish came out letter by letter in the samples. In code the spaces around brackets may differ.
- Only after a click, never in advance, because reading every screenshot would cost time and battery for nothing.
- Tried with a real click on sample pictures and a pasteboard of its own, with text, without text, and around a simulated camera housing.

## Tools for files on the shelf

- In the menu of a right click: Make Smaller for pictures and PDFs, Convert to JPEG, and Combine PDFs once there are two. The new file lies beside the original and comes to the shelf.
- An original is only read. A new file is written elsewhere first and then moved, because a move never replaces a file. A taken name gets a number.
- Smaller means 1600 pixels on the long side. Pictures with transparent places stay PNG. If less than a tenth would be saved, nothing is made and the row says "Already small".
- A smaller picture loses its place and its camera, which suits a picture that is sent away. A converted one keeps them.
- Moving pictures are left out, because only their first moment would be left. A locked PDF is not combined.
- Tried with sample files and one real photo: names that are taken, a closed folder, a broken file, a turned photo, a locked PDF, the order of pages. The originals had the same checksum afterwards.
- Long lists on the shelf and in the clipboard end in a fade like the calendar. The scroll bar lay on their buttons.

## Stop the music later

- In the menu of a right click while there is music: in 15, 30 or 60 minutes, or after this song. The menu says when it will happen.
- In the last twelve seconds the volume goes down, then the player pauses, and only then the volume is back. If the player does not listen, it stays quiet, because somebody sleeps.
- Whoever moves the volume in these seconds is awake, so the timer is dropped and the music goes on. When another output takes over or Holm quits, the old volume comes back at once.
- "After this song" stops just before the end. Another song means that this one is over, also when somebody skipped it. Until then Spotify and Music are asked for their position now and then, because Spotify does not tell when it is moved.
- It never opens the question of macOS about controlling a player. Without the permission macOS passes the pause on.
- Tried with the real output: from 13 % down to 0 and back to 13, turned off half way, and moved by hand. Tried with real Spotify, muted: a song that was moved close to its end without a word stopped within the first moment of the next one. Not tried: Music, and the pause a moment before a real end.

## A song that is moved in Spotify

- Spotify tells about songs and pauses, but not when somebody moves the position in its own window. The bar and the lyrics went on from the old place until the next look.
- macOS notices it, so its word counts now for a jump of more than one and a half seconds while the song plays.
- Seen with real Spotify, muted: moved from 6 to 245 seconds, and a second later the lyrics were there too. The sleep timer then stopped the same song just before its real end.

## Counting the days until an exam

- A right click on an event of another day: Count Down. One quiet line below the plan says "MATH 201 final 12 days", then "tomorrow" and "today". It is gone when its day is over.
- At most three. A right click on the line or on the event stops it. VoiceOver offers the same as an action.
- It counts nights, not hours, so a late evening and the change of the clocks do not matter.
- Title and date are kept, because the page only knows the next days. If the event is moved in the calendar, the line follows. If it is deleted there, the line stays until somebody removes it, because a calendar that is just loading looks the same.
- Tried with a moving pointer, the real menu and sample events. Not tried: a real event that is moved in the calendar.

## Steady for a night

- The Release copy ran for 70 minutes with its live sources, including lyrics and the clipboard. The memory stayed at 23 MB from the ninth minute to the end, it used about one second of processor time per hour while nothing happened, and `leaks` found none.
- `-stress <rounds>` (with `-part`) uses pages, notices, songs, text reading and countdowns hundreds of times. The memory reaches a level and stays there: about 70 MB for pages and 100 MB for the calendar in a Debug build, and 32 to 38 MB a few seconds after the island closed.
- If the helper that listens to macOS ends, it is back after ten seconds. If Holm is killed, the helper goes too.
- Fixed: macOS may let an app that nobody sees come late, and the sleep timer runs while the screen is dark. Now it asks to stay punctual while it counts, and it wakes the helper, which rests with the screen.
- Not tried: the sleep timer with a screen that is really dark, and a whole day of real use.

## Lighter while music plays

- `-cost <seconds>` says what a resting screen and a move of the pointer cost, and `-bare YES` leaves out the backdrop, which costs something itself.
- Almost everything rests at 0.02 % of a core. The dearest thing was not in Holm but in the window server: while a song plays, the five small bars of the closed island made it put the screen together sixty times a second, for a fifth of a core. The animation asked for 24 frames, but a display with sixty frames does not listen to that.
- Now the bars move in thirty real steps a second along the same curve. Measured twice on an M1 with 60 Hz: the window server needs 13 % of a core more than without Holm and no longer 21 %, and the graphics 5 % more and no longer 12 %.
- Twenty steps would save another 5 %, but nobody has looked yet whether that still seems smooth.

## Less to draw while something moves

- A long title was cut off hard at its beginning while it slid by. The soft edge was meant to be there at once, but it took as long as the whole way, and every frame worked it out again. Now it is there at once, and the sliding costs about a fifth less.
- The three dots of an interlude move by less than 0.4 points per step, below one pixel of a Retina display, so 15 steps a second are enough. Also about a fifth less. Worked out, not judged by eye.
- Tried and not kept, because nothing changed: a halo for every part of the timer page and of the player instead of one for all.
- Known: the very first opening of the shelf can hold back for 60 to 90 ms, once, until macOS has drawn the icons of the files. Drawing them ahead of time was tried, and the few measurements did not settle whether it helps.
- Left as it is: the rolling digits of the clock cost about 17 % of a core on the timer page and on Home with a running timer, and 9 % while the pointer rests on the closed island. The bell of a finished timer costs 9 % too. It is the effect of macOS itself, and a plain change of digits would need 3 %.
- Measured and fine: apart from that shelf, opening and closing hold back one frame of 57 at most, a move of the pointer costs 1 to 3 µs, the look at the disk 20 ms every five minutes.

## Tidier files

- The camera and the trials of the test pictures have files of their own, and so has everything the model does with typed letters. The code itself was only moved.
- Search and the line for something new share one check for what counts as a letter.

## Test runs side by side

- Test runs that were started together took the dropped files away from each other, so the shelf seemed to lose some. Each run has a pasteboard of its own now. The app itself was never affected.
- All 143 scenes were compared with the version before "Lighter while music plays", on light and dark, with and without a camera housing. Nothing differs but the places of lists that were still scrolling.

## The end of a sliding title

- When a long title had gone round, its first letter turned from dim to bright at once. Now it does so within a quarter of a second. Filmed before and after.

## A full clipboard no longer holds up the island

- Each letter of a search worked through every copied text from beginning to end, twice. With 20 texts of 300 kB that stopped the island for 0.9 seconds a letter, now for about 25 ms. What a search looks through is made once for every copy, in the background, and reaches 200,000 characters into a text.
- The page builds its first eight rows at once and the others one by one after it opened. With 40 copies the island stops for about 45 ms instead of 90. Scrolling is as smooth as before.
- Small pictures of copied images are made in the background.
- Tried and not kept: a lazy stack. It opened just as fast, but built each row while the list was moving, which dropped a frame each time.
- `-clipboard YES` measures all of this in an invisible window with a clipboard of its own. Nothing was tried on the screen itself.

## A smaller volume and brightness

- The volume and the brightness no longer open the quick look. They stay as low as the closed island: a symbol on the left, a short white bar on the right, no number. Beside a camera housing the symbol and the bar stand on its two sides, and nothing grows downward.
- It is smaller than the quick look it may replace, so a pointer that rests where the quick look was still counts as being there. Otherwise the island would close under two fingers. `-touch YES` tries that.
- VoiceOver still reads the percentage.

## The closed island makes room

- An event or a reminder is announced as before, but does not stay in the closed island for the quarter of an hour around it. On the Now page it has a line with its button, and its tab keeps the dot. If nothing else goes on, the pointer still finds it in the quick look.
- A timer that runs is on the Now page even if nobody chose it, below the player, so the buttons of the player stay where they are. Whoever hides timers in the settings does not get it there either.
- The pointer on a timer opens the Now page and not the quick look. "Nothing" in the settings stays nothing.
- The waves of a song stay beside a timer: in the bubble next to the cover, and beside a camera housing on the right side in place of the cover, where they always are. The bubble is as wide as what lies in it.
- With a timer or an event on it the Now page has the darker glass of the calendar, because orange on a light window was hard to read.

## Settings and arrows

- The button for the settings stands to the right of the tabs on every page. The one that edits the Now page moved to their left.
- Left and right turn the pages. A slider that has the focus still takes them first, and below the pages, such as in the lyrics, they walk through the controls as before. Behind the last page the page gives way a little and comes back.
- An island that only opened because the pointer rests on it still leaves the keyboard with the other app, so there the arrows work after a click. Taking them would move the cursor of whoever is writing.

## Buttons that stay where they are

- The line that is sung stands below the buttons of the player and no longer above them. A song without words, a stream without an end and a missing permission leave the buttons in the same place.
- Between two songs nobody knows yet whether the next one has words. The line keeps its place until that is known, or the island would shrink and grow again with every song.
- Words on the glass get the darker glass of the lyrics page.

## Copy the whole shelf

- "Copy All" and Command-C put the files on the clipboard for the Finder or a message, and the links and texts below each other as one text. Files that are gone are left out.
- The button took the place of the hint about the space bar, which is now a help tag on every file.
- Tried with a real key event and a pasteboard of its own, never with the real clipboard.

## The ruler of the timer

- A new timer is chosen like on an iPhone: a line for every minute slides below a mark, the time stands large beside "Start Timer". It can be dragged, thrown, clicked, scrolled with two fingers and moved with the arrow keys, by five with Shift. The minutes are remembered.
- Two fingers on the ruler move the ruler, everywhere else on the page they still turn the page.
- The ruler is one drawing. Its ends fade by the opacity of the lines, not by a blur, which would cost something in every frame.
- The island stays open while a control is held, even if the pointer leaves it. This also helps the volume. Something dragged from the shelf is left out, because the island would be in its way.
- `-ruler YES` tries all of it with events. Not tried: a real trackpad.

## A pomodoro of one's own

- Focus, break, long break and the number of rounds stand side by side, and the ruler changes the one that is chosen. The line below shows the whole cycle, and the time on the right says when the last focus would be over.
- The lengths belong to the plan now, and so do the rounds. They are remembered, and the menu and the button on Now start the same plan. A pomodoro that an older version saved goes on with four rounds.
- The page remembers whether it was a timer or a pomodoro.

## Stopwatch

- Third part of the timer page: start, pause, lap and reset, with hundredths. From three laps on the best one is green and the worst one red. Like the timer it stores when it began, so sleep and a relaunch do not disturb it.
- It runs beside a timer. In the closed island it counts in seconds, around a camera housing in minutes, and as the second activity it is only its symbol. It also stands on Now while it is used, and in the right-click menu.
- Cost: 0.3 % of a core closed, nothing while paused, about 16 % while its page is open. The ring and the digits are drawn on their own, which was 20 % before.

## A calendar with the whole month

- The page opens with the month. A click on the large date leaves only the next six days, and that choice is remembered.
- Two fingers up and down turn the month, one at a time. The new one slides in from the side it lies on.
- A click on an event shows all of it in the place of the plan: time and length, place (a click opens Maps), calendar, guests and notes, with "Open in Calendar", "Count Days" and "Join". Escape or the arrow goes back.
- A day that is not today has its name and distance above the plan. The bar of an event that runs fills up.
- An event speaks again when it begins, not only ten minutes ahead.
- The month is read away from the main thread and kept until the calendar changes. All events are sorted into their days once and not once for every day.
- `-month YES` tries it with events. Not tried: the real calendar with many entries, and the links to Calendar and Maps, because they would open apps.

## The battery, like on an iPhone

- The charger: the charge flows into a green battery, the number runs along and the bolt strikes at the end.
- 20 % on the way down is said once, with a red battery that calls with three rings. A click opens the Battery page of System Settings, because macOS lets no other app switch Low Power Mode. The activity at 10 % stays and looks the same.
- "Fully charged" is said once as well.
- The closed island shows the battery itself and not only a symbol.
- Every movement ends after about three seconds. `-power YES` films them. Not tried: a real charger, because nobody was there to plug it in.

## A bell that rings and a cup that steams

- The end of a timer swings a bell from its top, with an arc of sound on both sides. The end of a focus shows a cup with three wisps of steam, because what follows is a break. Both also move in the closed island, three or four times.
- Everything repeats for a while and then rests, so a timer that ended at night costs nothing until the morning.
- A start of a timer or a phase lets the edge glow once in its color, and the symbol of everything that announces itself hops once.
- `-bell YES` films it without a sound.

## Waves that follow the sound

- `SoundBands` turns sound into five heights with five narrow filters, thirty times a second. Quiet songs dance as high as loud ones.
- `SoundTap` listens with a tap of CoreAudio to everything but Holm itself. Off until somebody turns it on, and only while the waves are on the screen and the screen is awake.
- Without a sound for two seconds, or without the permission, the waves dance on their own as before. Settings say so when nothing can be heard.
- Measured with a made-up beat (`-pretendSound YES`): 1.3 % of a core with the closed island and 2 % on the Now page, against almost nothing and 0.7 % without it.
- A song that plays now keeps its waves beside a timer even when a stopwatch or a download goes on as well.
- Not tried: the real tap, because macOS asks the user first. What it costs on top is not measured.

## Sounds for the keyboard

- Removed again on request: four made-up keyboards, their settings and the permission for Input Monitoring. Everything that works with the keys stayed.

## A shelf that lasts

- The shelf survives a restart of Holm. `ShelfFile` writes references, links and texts to `Application Support/Holm/shelf.plist`, readable only for the user, on a queue of its own.
- Bookmarks find a file again after it was renamed or moved. `-saved YES` proves it with real files in the folder of the pictures.
- The small stack beside Copy All drags everything out at once. Every file, link and text goes in its own kind.
- Not tried: dropping the stack into Finder or Mail with a real mouse.

## A light for the camera

- A green symbol while any camera is on, with its name, and a short green light around the island when it begins. `CameraStore` asks CoreMediaIO, which needs no permission and never opens the camera.
- Camera and microphone at the same time are one thing with the name of the app and the button to mute. macOS does not tell which app uses the camera, so without a microphone only the camera is named.
- Not tried: a camera that really goes on. The state of all three cameras of this Mac was read and is right (all off).

## Say it instead of typing it

- A button beside the line for new reminders and timers, and "Speak a Reminder or Timer" in the menu. It ends by itself after a pause, a second click ends it at once, and any key or Escape gives it up.
- Everything is recognized on the Mac with `SpeechAnalyzer`. The first two languages of the Mac listen at the same time and the one that is surer of itself wins, so nobody has to choose one. Measured with twelve made-up sentences in Turkish and English: eleven were right, one was not understood and says so.
- Nothing is saved by itself. Return or the new button beside it adds what is written there.
- `-speech <folder>` lets it hear files instead of the microphone. Not tried: the real microphone and a real voice, because macOS asks the user first.

## Translations

- A right click on a text of the clipboard or the shelf, or on a picture with words, shows its translation in the island, with a button to copy it.
- Nobody chooses a language: a text becomes the first language of the Mac, and a text in that one the second. Short words that could be anything count as one of the own languages.
- Works with the languages that macOS has loaded. Otherwise the page says so and leads to System Settings. The right click on a copied text now belongs to that text.
- Not tried: a real translation, because English and Turkish are not loaded on this Mac and loading them is up to the user. The page for exactly this case was seen for real.

## Lighter clocks

- The open timer page took 16 % of a core, nearly all of it for the blur with which macOS rolls large digits. `RollingClock` now moves the digits that change without a blur: 4.4 %.
- The running stopwatch took 12 %, because SwiftUI looked through the whole island for every step. `RunningDigits` draws the time in a layer of its own: 1.6 %.
- A paused timer is easier to read on light windows, and a long translation fades out at its end.
- All 173 pictures were compared with the version before, with and without a camera housing. Only the timer, the stopwatch and the long translation changed. All trials of the mouse, two fingers and the keys were run again, and in the stress test the memory stays level from round to round.

## New pictures

- The pictures in the README show the island as it is now: the month, the stopwatch, the timer ruler, the battery, the slim volume. They are photographs of the running app with sample data, as before.
- The table of permissions names the three new ones.

## The first row of a day

- When events arrived after the reminders, the list of the calendar now and then opened half a row too far down and cut its first event. It was there before this night's work too. The list is no longer lazy. The same scene, 48 times: always at the top, where 11 of 48 were cut before.

## The battery in one line

- The colored pane, the ring that was cut off at its edge, the bolt and the number that counted up from zero are gone. They looked cheap. Now it is as on an iPhone: the closed island gets wider and says "Low Battery" on the left and the charge on the right.
- The number stands still. Charging fills the battery once, and a low one dims three times and rests.
- Headphones, the closed island and the output on Controls use the same battery and the same digits.
- A debug build whose bundle identifier ends in `.gallery` opens a window that plays every animation with sample data. `-film <folder>` puts them on sheets without showing anything.
- Not tried: a real charger and a real camera housing.

## Warnings that leave again

- "Disk is almost full" and "Processor is busy" stood in the closed island as long as they were true, which can be weeks. Now they are said once, for four seconds.
- The disk speaks up again only after there was clearly more space in between, and the processor after ten minutes at the earliest. The Controls page still shows both in red.
- The battery below 10 % still stays, because there is something to do about it now.

## Two things around the camera

- With a second activity the island moves to the left while the bubble leaves to the right. The gap between them is exactly below the camera, so both are equally far away from it. Before, the first one stayed in the middle and only the right side grew.
- The gap belongs to both for the pointer, one half each, because that is where it goes first.
- Beside a camera housing nothing changes, there both sides were equal already.

## Lyrics that glide

- A click on a line further down looked broken: the lines from below stood at their final place at once, and the others slid through them. Now the lines of both places are there first, and all of them move in the next frame. A line that leaves stays until it is out of sight.
- One line after another still pull each other along. A jump to another part moves all lines as one, without a delay.
- A place that was chosen while another command was still on its way never reached the player, although the words jumped there. Now the last one always arrives.
- A player goes on naming the old place for a moment. Such words are ignored for two seconds, and then the player is asked once.
- The lines are measured once for every song and not with every line that begins.
- Tried with real events: two fingers, then a click on a line. 2 of 225 frames were missed in a debug build during four jumps in a row.
- Pictures and trials now happen right on the desktop, behind the windows of all apps, where they disturb nobody. `-seen YES` shows them in front.

## Less listening

- The sound arrives in pieces as long as one step of the waves. Holm is woken 30 times a second for it and no longer 94 times, and the sound service of macOS needs about 0.7 % of a core less while a song plays.
- The five filters take a sample all at once. The same sound gives exactly the same heights in a quarter of the time.
- Measured and left alone: the glass under the closed island costs nothing that can be measured (the window server needs 45.1 % with it and 44.4 % without, give or take 1). Skipping steps in which no bar moves saves nothing, because one nearly always does.
- The keyboard order of the buttons costs macOS a tenth of a page turn and a fifth of the lyrics page. Without it the first press of Tab would be lost, so it stays.
- The calendar begins to move about 70 ms after the click and the Now page after 50 ms, the others after 10 to 40. No single part of a day in the month is to blame. Building the month at once instead of after the week saved too little to be sure of.
- `-motion YES` opens, turns pages and closes, and says for every step how long it took to begin and how many frames were missed.

## Tidier files again

- `IslandModel+Sources` holds where the activities come from, what can be done with them and what the user turns on. The model itself keeps what it alone may change: opening and closing, pages, notices and the outline.
- Screenshots and downloads begin to follow their folders in one place, `FolderMonitor.follow`.
- The four menus inside the menu of the island are made in one place, and `SoundTap` reads CoreAudio with `AudioProperty` like everything else.
- `-seek YES` also works with a paused song and is silent then. Tried with Spotify: of two jumps right after each other the last one counted, the bar never left its place, and the song went back to where it was.

## Pictures on a real wallpaper

- The pictures in the README show the island on a real desktop picture, with a real song, and everything in them is English. They are still photographs of the running app with sample data.
- `-backdrops wallpaper -wallpaper <file> -cover <file> -lyrics <file>` takes them. The wallpaper, the album cover and the words of the song are not part of the project.

## Staying in a few apps

- Any number of apps can be chosen under Stay on the timer page. The ones used lately stand first. While a focus runs, Holm brings back whoever changes to another one, to the app they were in last. Breaks and pauses are free, and the next focus holds again.
- It belongs to the timer and is no second clock. The closed island shows its ring and only the minutes, in a dim blue.
- The way out is a button that has to be held for three seconds. It stands below the running clock, and comes with every try to leave, also in full screen and while the island is hidden. Leaving frees the apps, and the clock goes on. End and Pause in the open island free them as well.
- Windows of macOS, like the question for a password, are left alone. If another app pushes itself forward again and again, Holm gives up. Nothing is saved, so quitting Holm always frees everything.
- The log of macOS from real use: another app came forward twice within half a second, so Holm answered twice and the screen jumped. Now it waits 0.4 seconds and answers once. macOS did what Holm asked for within 0.1 seconds every time.
- Tried with real clicks in the real window of the island, behind the desktop picture, with made-up apps.

## Light in the lower edge

- The open island catches light in the middle of its lower edge, as thick glass does: white where it is brightest, a little blue and orange at its ends, gone after some 30 points. It is the same on every page. The closed island and high contrast do without it.
- It is one finished picture, drawn by code. With and without it, 16 openings and 16 page changes each: no more missed frames and no more work.
- Tried and dropped: a stripe of all colors, a light that glides along with the tabs, and a line that rises through the glass. All of them asked for attention.

## A new icon

- The black island of glass lies across a line of light, which goes in white and comes out in its colors. It is a layered icon, so macOS draws the glass itself. The light in it was drawn by code.
- In the menu bar stands a small island with its reflection in the water, because that is what the word Holm means. It is drawn by code, and macOS colors it for a dark or a light menu bar.

## The ground between two songs

- The glass of the Now page is darker while words stand on it. The words of the next song come a second late, so the ground got clear and dark again with every song. Now it stays dark for ten seconds after the last words, and gets clear only if none have come by then.

## The battery moves aside

- The charger and the low battery have more room now. First only the battery stands in the small island. Then the island grows into the quick look, the battery grows with it and moves to the left, and the words come in beside it. On the charger the bolt strikes last.
- Its place follows the height of the outline and not a clock, so the battery swings with the island and never runs into its edge.
- Below the words stands "Charging", or how long a low battery still lasts. How long it takes until it is full is not there, because macOS needs a few minutes to know.
- It is green or red from its first frame. The green is that of a break, and all batteries have it.
- Beside a camera housing the battery starts on the left of it. With Reduce Motion the island opens at its full size, and the bolt is there at once.
- The low battery no longer dims three times, and the narrow island with one line is gone.
- Not seen: the running app, a real charger and a real camera housing.

## Nothing to say, nothing to see

- On a screen without a camera housing the closed island left a small black tongue at the edge while nothing went on. Now it draws back into the edge completely, and comes out again with the next activity.
- The pointer, a click and two fingers still find it at the same place, 104 by 30 points in the middle of the edge.
- Not seen: the running app.

## A clearer Now page

- Two layers of black lay over the lower half of the Now page as soon as words stood on it, together 60 %. Now they are 45 %, so the window behind shines through. Lyrics, calendar and timer stay as dark as they were.
- Not seen: the running app, and the words over a white window.

## A calm clipboard

- The user chose "Sade" out of three designs. A row has a pane only under the pointer. Before, every row had one, which stood out on the glass and could not be seen on the black above it.
- On the left stands the icon of the app a text or link came from. A color code like `#1DB954` shows its color instead. Files and pictures look like before.
- Each copy now remembers the bundle identifier of its app. What was pinned before has none, and keeps a symbol.
- "Remove All" is a small trash can. The glass is as calm as on the Now page, because the rows stand on it without panes.
- Not seen: the running app, and the rows over a white window.

## Rings in Controls

- The user chose "Halkalar" out of three designs. Battery, processor, memory and disk are rings like that of the timer, with the number inside and the name below. The Now page shows the same ones if the system is switched on there.
- The ring shows what its number says. For the disk that is the free part, so a short ring means little room.
- The time of the battery stands beside its name and no longer makes the first figure taller than the others. With hours and minutes only the time is left there.
- Color means the same as before: green while it charges, red when something needs a look.
- Not seen: the running app.

## Stay as a list, for a timer or a pomodoro

- The user chose "Liste" out of three designs. The open apps stand in two columns with their icons and a check mark, and the names in pills are gone.
- Until now Stay always began a pomodoro, and its length could only be changed on the page of the pomodoro. Below the list one chooses between Timer and Pomodoro, and minus and plus change the time in steps of five minutes.
- The times are the same as on the pages of the timer and the pomodoro. The rounds and the breaks are still chosen there, and Stay only names them.
- With a timer the apps are kept until the time is up. Five more minutes keep them again.
- The page was drawn from its real code without a window. Not seen: the running app.

## Numbers that do not fill the memory

- After a few minutes of use Holm held 128 MB, and 66 MB of that were 13,652 fonts. `numericText` makes new fonts for every step of a number that rolls, about 140 for each change, and macOS never lets go of them.
- Every such number now fades into the next (`fadesBetweenNumbers`). The large clock of a timer still rolls, because it moves its digits itself.
- Twenty changes on the real pages, drawn without a window: 1996 new fonts before and 4 now in Controls, 1663 before and none now in Stay.
- The choices on the timer page and in Stay are one view (`ChoiceButton`).
- App icons were suspected and measured as well. They cost one or two megabytes and stay as they are.
- Not seen: the running app.
