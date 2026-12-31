import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import "Model.js" as Model

// The one listener, however many monitors show the widget.
Item {
  id: root

  property var shell: null
  property var manifest: null

  property var settings: ({})
  property bool ambient: false
  property int interval: 90
  property int quietDb: -47
  property bool locked: false

  property var current: null
  property var history: []
  // "" before the first check, then "match", "nomatch", "quiet", "muted",
  // "nomic", "missing", "error" or "media".
  property string outcome: ""
  readonly property bool listening: recognizer.running
  property bool cancelled: false
  // Packages deps.sh could not find a command from.
  property var missing: []
  property int misses: 0

  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
    + "/omarchy/sirbrasscat.now-playing"

  function configure(values) {
    root.settings = values || ({})
    root.ambient = root.settings.ambient === true
    root.interval = Math.max(30, Math.min(3600, Number(root.settings.interval) || 90))
    var floor = Number(root.settings.quietDb)
    root.quietDb = floor < 0 && floor >= -90 ? Math.round(floor) : -47
  }

  function setAmbient(on) {
    var next = ({})
    for (var key in root.settings) next[key] = root.settings[key]
    next.ambient = !!on
    root.configure(next)
    if (root.shell && root.manifest) root.shell.updateEntryInline(root.manifest.id, next)
  }

  function localPath(name) { return decodeURIComponent(Qt.resolvedUrl(name).toString().replace(/^file:\/\//, "")) }

  function checkDeps() { if (!depsCheck.running) depsCheck.running = true }

  function installDeps() {
    var script = "'" + root.localPath("deps.sh").replace(/'/g, "'\\''") + "'"
    Quickshell.execDetached(["omarchy-launch-floating-terminal-with-presentation", script])
  }

  function identify() {
    if (root.locked || recognizer.running) return
    root.cancelled = false
    recognizer.command = [root.localPath("recognize.sh"), "10", String(root.quietDb)]
    recognizer.running = true
  }

  function cancel() {
    if (!recognizer.running) return
    root.cancelled = true
    recognizer.running = false
  }

  // Ambient listening stays out of the way while this computer is the one
  // making the music: the players already say what that is.
  function ambientCheck() {
    var players = Mpris.players.values
    for (var i = 0; i < players.length; i++) {
      if (players[i] && players[i].isPlaying) {
        root.outcome = "media"
        return
      }
    }
    root.identify()
  }

  function apply(output) {
    var result = Model.parseResult(output, Date.now())
    root.outcome = result.status
    if (result.status === "missing") root.checkDeps()
    if (result.status === "match") {
      root.misses = 0
      root.current = result.track
      root.history = Model.addToHistory(root.history, result.track)
      root.save()
      expiry.restart()
    } else if (result.status === "quiet" || result.status === "nomatch") {
      if (++root.misses >= 2) root.current = null
    }
  }

  function save() { historyFile.setText(JSON.stringify(root.history)) }

  function clearHistory() {
    root.history = []
    root.current = null
    root.save()
  }

  onLockedChanged: if (locked) cancel()

  Component.onCompleted: {
    Quickshell.execDetached(["mkdir", "-p", "-m", "700", root.stateDir])
    checkDeps()
  }

  Process {
    id: depsCheck
    command: [root.localPath("deps.sh"), "check"]
    stdout: StdioCollector {
      id: depsOutput
      waitForEnd: true
      onStreamFinished: {
        root.missing = depsOutput.text.split("\n").filter(line => /^[a-z0-9-]+$/.test(line))
        if (root.missing.length === 0 && root.outcome === "missing") root.outcome = ""
      }
    }
  }

  FileView {
    id: historyFile
    path: root.stateDir + "/history.json"
    blockLoading: true
    printErrors: false
    onLoaded: root.history = Model.loadHistory(text())
  }

  Process {
    id: recognizer
    stdout: StdioCollector {
      id: collected
      waitForEnd: true
      onStreamFinished: if (!root.cancelled) root.apply(collected.text)
    }
  }

  Timer {
    interval: root.interval * 1000
    running: root.ambient && !root.locked
    repeat: true
    triggeredOnStart: true
    onTriggered: root.ambientCheck()
  }

  Timer {
    id: expiry
    interval: Math.max(300, root.interval * 2 + 30) * 1000
    onTriggered: root.current = null
  }

  IpcHandler {
    target: "sirbrasscat.now-playing"

    function identify(): string {
      if (root.locked) return "locked"
      root.identify()
      return "listening"
    }

    function toggleAmbient(): string {
      root.setAmbient(!root.ambient)
      return root.ambient ? "on" : "off"
    }

    function status(): string {
      return JSON.stringify({ ambient: root.ambient, listening: root.listening,
        outcome: root.outcome, current: root.current })
    }
  }
}
