// AudioLevels — espectro del audio que está sonando, compartido.

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root

  // ─── Quién lo necesita ─────────────────────────────────────────
  property var wanters: ({})
  readonly property bool wanted: Object.keys(root.wanters).length > 0
  property bool hold: false
  readonly property bool run: root.wanted || root.hold

  function setWanted(who, on) {
    if ((root.wanters[who] === true) === on) return
    const n = Object.assign({}, root.wanters)
    if (on) n[who] = true
    else delete n[who]
    root.wanters = n
  }

  onWantedChanged: {
    if (root.wanted) { root.hold = false; lingerTimer.stop() }
    else { root.hold = true; lingerTimer.restart() }
  }
  Timer { id: lingerTimer; interval: 1600; onTriggered: root.hold = false }

  // ─── Datos ─────────────────────────────────────────────────────
  readonly property int bars: 24
  readonly property int fps: 30
  property var bands: []
  property var smooth: []
  property var zones: [0, 0, 0]
  readonly property real bass: root.zones[0]
  readonly property real mid: root.zones[1]
  readonly property real treble: root.zones[2]
  property real level: 0
  property int silentFrames: 0
  property bool engineIdle: false
  readonly property bool silent: root.engine === "python" ? root.engineIdle : root.silentFrames > root.fps * 1.5
  property bool available: false

  // ─── Motor ─────────────────────────────────────────────────────
  property string engine: "python"
  readonly property string script: Quickshell.shellDir + "/Backends/python/ooze-levels.py"
  readonly property string configPath: "/tmp/oozeshell-cava-levels.conf"

  function clamp01(v) { return Math.max(0, Math.min(1, v)) }

  function reset() {
    root.bands = []
    root.smooth = []
    root.zones = [0, 0, 0]
    root.level = 0
    root.silentFrames = 0
    root.engineIdle = false
    root.available = false
  }

  // ─── Motor Python ──────────────────────────────────────────────
  function ingest(line) {
    if (line.length < 2) return
    const c = line.charCodeAt(0)
    if (c === 76) {
      const p = line.substring(2).split("|")
      if (p.length < 3) return
      const raw = p[0].split(" ")
      const sm = p[1].split(" ")
      const z = p[2].split(" ")
      const n = raw.length
      const b = new Array(n)
      const s = new Array(n)
      for (let i = 0; i < n; i++) {
        b[i] = raw[i] / 1000
        s[i] = (sm[i] || 0) / 1000
      }
      root.bands = b
      root.smooth = s
      root.zones = [z[0] / 1000, z[1] / 1000, z[2] / 1000]
      root.level = (z[3] || 0) / 1000
      root.available = true
    } else if (c === 83) {
      const msg = line.substring(2)
      if (msg === "idle") root.engineIdle = true
      else if (msg === "active") root.engineIdle = false
      else if (msg.startsWith("error")) console.log("[audiolevels]", msg)
    }
  }

  Process {
    id: levels
    running: root.run && root.engine === "python"
    command: ["bash", "-c",
      "command -v python3 >/dev/null 2>&1 || exit 127; exec python3 \"$0\" --bars " + root.bars + " --fps " + root.fps,
      root.script]
    stdout: SplitParser { onRead: line => root.ingest(line) }
    stderr: SplitParser { onRead: line => console.log("[audiolevels]", line) }
    onRunningChanged: { if (!running) root.reset() }
    onExited: (code) => {
      if (code === 127 || code === 126) {
        console.log("[audiolevels] python3 no disponible: se usa cava directo")
        root.engine = "qml"
      }
    }
  }

  // ─── Respaldo QML: cava directo ────────────────────────────────
  readonly property real envUp: 1 - Math.pow(1 - 0.65, 60 / root.fps)
  readonly property real envDown: 1 - Math.pow(1 - 0.14, 60 / root.fps)
  function env(prev, v) {
    return prev + (v - prev) * (v > prev ? root.envUp : root.envDown)
  }
  function avg(a, from, to) {
    if (to <= from) return 0
    let s = 0
    for (let i = from; i < to; i++) s += a[i]
    return s / (to - from)
  }

  function frame(line) {
    const parts = line.split(";")
    const out = []
    for (let i = 0; i < parts.length; i++) {
      if (parts[i] === "") continue
      out.push(root.clamp01((parseInt(parts[i]) || 0) / 100))
    }
    const n = out.length
    if (n === 0) return

    const iB = Math.max(1, Math.ceil(n / 6))
    const iM = Math.max(iB + 1, Math.round(n * 0.55))

    const b = root.clamp01(root.avg(out, 0, iB))
    const m = root.clamp01(root.avg(out, iB, iM) * 1.25)
    const t = root.clamp01(root.avg(out, iM, n) * 1.9)
    const z = root.zones

    const prev = root.smooth
    const sm = new Array(n)
    for (let k = 0; k < n; k++) {
      const p = k < prev.length ? prev[k] : 0
      sm[k] = p + (out[k] - p) * (out[k] > p ? 0.6 : 0.22)
    }

    root.bands = out
    root.smooth = sm
    root.zones = [root.env(z[0], b), root.env(z[1], m), root.env(z[2], t)]
    root.level = root.avg(out, 0, n)
    root.silentFrames = root.level < 0.015 ? Math.min(root.silentFrames + 1, 1000) : 0
    root.available = true
  }

  Process {
    id: cava

    running: root.run && root.engine === "qml"

    command: ["bash", "-c",
      "cat > '" + root.configPath + "' <<'CAVA_EOF'\n" +
      "[general]\n" +
      "framerate = " + root.fps + "\n" +
      "autosens = 1\n" +
      "bars = " + root.bars + "\n" +
      "lower_cutoff_freq = 40\n" +
      "higher_cutoff_freq = 12000\n" +
      "[input]\n" +
      "method = pulse\n" +
      "source = auto\n" +
      "[output]\n" +
      "method = raw\n" +
      "raw_target = /dev/stdout\n" +
      "data_format = ascii\n" +
      "ascii_max_range = 100\n" +
      "bar_delimiter = 59\n" +
      "frame_delimiter = 10\n" +
      "channels = mono\n" +
      "[smoothing]\n" +
      "noise_reduction = 70\n" +
      "CAVA_EOF\n" +
      "exec cava -p '" + root.configPath + "'"
    ]

    stdout: SplitParser { onRead: line => root.frame(line) }
    stderr: SplitParser { onRead: line => console.log("[audiolevels]", line) }

    onRunningChanged: { if (!running) root.reset() }
  }
}
