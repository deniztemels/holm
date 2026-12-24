// Runs in macOS's own osascript, because since macOS 15.4 only system programs may read what is playing.
// Writes one line of JSON for every change. Reads commands as "<bundle identifier> <command> [seconds]".
// Ends when its input closes, so it never outlives Holm.
ObjC.import('Foundation')
ObjC.bindFunction('poll', ['int', ['void *', 'unsigned int', 'int']])

const commands = { pause: 1, toggle: 2, next: 4, previous: 5 }
const seekCommand = 24
// Milliseconds between two looks. Each one costs power, so it only looks often for a moment after a line came in.
const calm = 1000
const alert = 200
const alertFor = 3000
// Both report to Holm by themselves. For the cover of a new track Holm sends a line that is no command.
const reporters = ['com.spotify.client', 'com.apple.Music']
const reporterPause = 2000
// What a player allows changes with its track, and seldom without it. Asking is the dearest part of a look.
const looksPerCommands = 5
const text = value => (value && !value.isNil() ? String(ObjC.unwrap(value)) : '')
const number = value => (value && !value.isNil() ? Number(ObjC.unwrap(value)) : null)

function run() {
  $.NSBundle.bundleWithPath('/System/Library/PrivateFrameworks/MediaRemote.framework').load
  ObjC.bindFunction('MRMediaRemoteSendCommand', ['bool', ['int', 'id']])
  ObjC.bindFunction('MRMediaRemoteSetElapsedTime', ['void', ['double']])
  const controller = makeController()
  const output = $.NSFileHandle.fileHandleWithStandardOutput
  const input = $.NSFileHandle.fileHandleWithStandardInput
  // A pollfd for standard input.
  const waiting = $.NSMutableData.alloc.initWithBase64EncodedStringOptions('AAAAAAEAAAA=', 0)
  const write = message => output.writeData($(JSON.stringify(message) + '\n').dataUsingEncoding($.NSUTF8StringEncoding))

  let lastState = ''
  // Length of the picture that was sent for this track, or -1.
  let sentSize = -1
  let track = ''
  let trackSince = 0
  let pending = ''
  let pause = alert
  let alertUntil = Date.now() + alertFor
  let looks = 0
  let last = null
  let rests = false
  while (true) {
    // Nobody looks while the screen is dark, so it waits for the next line.
    if ($.poll(waiting.mutableBytes, 1, rests ? -1 : pause) > 0) {
      const data = input.availableData
      if (Number(data.length) === 0) return
      pending += text($.NSString.alloc.initWithDataEncoding(data, $.NSUTF8StringEncoding))
      const lines = pending.split('\n')
      pending = lines.pop()
      lines.forEach(line => perform(line, appOf(controller)))
      if (lines.length > 0) rests = lines[lines.length - 1] === '- rest'
      if (rests) continue
      alertUntil = Date.now() + alertFor
    }
    $.NSRunLoop.currentRunLoop.runUntilDate($.NSDate.dateWithTimeIntervalSinceNow(0.005))

    const isAlert = Date.now() < alertUntil
    const found = read(controller, isAlert || looks++ % looksPerCommands === 0 ? null : last)
    last = found
    pause = isAlert ? alert : found && reporters.includes(found.message.app) ? reporterPause : calm
    const key = found ? found.key : ''
    if (key !== lastState) {
      lastState = key
      write({ playing: found ? found.message : null })
    }
    if (!found) {
      track = ''
      continue
    }
    if (found.track !== track) {
      track = found.track
      trackSince = Date.now()
      sentSize = -1
      // Its picture is on the way.
      alertUntil = Math.max(alertUntil, trackSince + 2200)
    }
    // The picture arrives after the title. A track that never gets one says so after a while.
    const picture = found.item.artwork
    const image = picture.isNil() ? null : picture.imageData
    const size = image && !image.isNil() ? Number(image.length) : 0
    if (size === 0 && Date.now() - trackSince < 2000) continue
    // Some apps switch between a small and a large version. Only the larger one is worth a second message.
    if (size > sentSize) {
      sentSize = size
      write({ artwork: { title: found.message.title, data: size > 0 ? text(image.base64EncodedStringWithOptions(0)) : null } })
    }
  }
}

function makeController() {
  const Controller = $.NSClassFromString('MRNowPlayingController')
  const destination = Controller.localRouteController.configuration.destination
  const configuration = $.NSClassFromString('MRNowPlayingControllerConfiguration').alloc.initWithDestination(destination)
  configuration.setRequestPlaybackState(true)
  configuration.setRequestClientProperties(true)
  configuration.setRequestSupportedCommands(true)
  configuration.setRequestPlaybackQueue(true)
  const queue = $.NSClassFromString('MRPlaybackQueueRequest').defaultPlaybackQueueRequest
  queue.setIncludeMetadata(true)
  queue.setArtworkWidth(300)
  queue.setArtworkHeight(300)
  configuration.setPlaybackQueueRequest(queue)
  const controller = Controller.alloc.initWithConfiguration(configuration)
  controller.beginLoadingUpdates
  return controller
}

/// A web page plays in a helper process, so its browser counts.
function appOf(controller) {
  const path = controller.playerPath
  if (path.isNil() || path.client.isNil()) return ''
  return text(path.client.parentApplicationBundleIdentifier) || text(path.client.bundleIdentifier)
}

/// Takes the commands from `last` as long as nothing else has changed since.
function read(controller, last) {
  const response = controller.response
  if (response.isNil() || response.playbackQueue.isNil()) return null
  const items = response.playbackQueue.contentItems
  const app = appOf(controller)
  if (!app || items.isNil() || Number(items.count) === 0) return null
  const item = items.objectAtIndex(0)
  const info = item.nowPlayingInfo
  if (info.isNil()) return null
  const value = name => info.objectForKey('kMRMediaRemoteNowPlayingInfo' + name)
  const title = text(value('Title'))
  if (!title) return null

  const isPlaying = Number(response.playbackState) === 1
  const elapsed = number(value('ElapsedTime'))
  const stamp = value('Timestamp')
  const since = stamp.isNil() ? null : Number(stamp.timeIntervalSince1970)
  const rate = number(value('PlaybackRate')) || 1
  const message = { app, title, artist: text(value('Artist')), isPlaying, rate, duration: number(value('Duration')) }
  const basics = JSON.stringify([message, elapsed, since])
  const enabled = last && last.basics === basics ? last.enabled : enabledCommands(response.supportedCommands)
  message.canSkip = enabled.includes(commands.next)
  message.canSeek = enabled.includes(seekCommand)
  const key = basics + enabled
  message.position = elapsed === null ? null : elapsed + (isPlaying && since ? Math.max(Date.now() / 1000 - since, 0) * rate : 0)
  return { message, key, basics, enabled, item, track: [app, title, message.artist].join('\n') }
}

function enabledCommands(list) {
  const enabled = []
  if (list.isNil()) return enabled
  for (let index = 0; index < Number(list.count); index++) {
    const command = list.objectAtIndex(index)
    if (command.isEnabled) enabled.push(Number(command.command))
  }
  return enabled
}

/// Another app may have started to play since the button was drawn, and it must not get the command.
function perform(line, currentApp) {
  const [app, name, seconds] = line.split(' ')
  if (app !== currentApp) return
  if (name === 'seek') $.MRMediaRemoteSetElapsedTime(Number(seconds))
  else if (name in commands) $.MRMediaRemoteSendCommand(commands[name], $())
}
