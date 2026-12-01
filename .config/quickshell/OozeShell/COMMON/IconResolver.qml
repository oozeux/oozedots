// COMMON — IconResolver

pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  property var themeMemo: ({})
  property var monoMemo: ({})
  property var lookupQueue: []
  property string lookupCurrent: ""

  readonly property string providerPrefix: "image://icon/"
  readonly property var fileExtensions: [".png", ".svg", ".xpm"]
  readonly property string lookupScript: Quickshell.shellDir + "/Tools/icon-lookup.py"

  function themeFile(name) {
    const hit = root.themeMemo[name]
    if (hit !== undefined) return hit
    Qt.callLater(root.enqueueLookup, name)
    return ""
  }

  function enqueueLookup(name) {
    if (root.lookupCurrent === name || root.lookupQueue.indexOf(name) >= 0) return
    root.lookupQueue = root.lookupQueue.concat([name])
    root.nextLookup()
  }

  function nextLookup() {
    if (lookupProc.running || root.lookupQueue.length === 0) return
    root.lookupCurrent = root.lookupQueue[0]
    root.lookupQueue = root.lookupQueue.slice(1)
    lookupProc.command = ["python3", root.lookupScript, root.lookupCurrent]
    lookupProc.running = true
  }

  function finishLookup(output) {
    const path = String(output || "").trim()
    const next = Object.assign({}, root.themeMemo)
    next[root.lookupCurrent] = path.charAt(0) === "/" ? "file://" + path : ""
    root.themeMemo = next
    root.lookupCurrent = ""
    root.nextLookup()
  }

  Process {
    id: lookupProc

    stdout: StdioCollector {
      onStreamFinished: root.finishLookup(text)
    }
  }

  function rememberMono(url, mono) {
    root.monoMemo[url] = mono
  }

  function hasExtension(name) {
    return /\.(png|svg|xpm|jpg|jpeg|webp)$/i.test(name)
  }

  function safeDecode(s) {
    try { return decodeURIComponent(s) } catch (e) { return s }
  }

  function candidates(raw) {
    const s = String(raw || "")
    if (s === "") return []
    if (s.indexOf(root.providerPrefix) !== 0) return [s]

    let name = s.substring(root.providerPrefix.length)
    let dir = ""
    const q = name.indexOf("?")
    if (q >= 0) {
      const query = name.substring(q + 1)
      name = name.substring(0, q)
      const m = /(?:^|&)path=([^&]*)/.exec(query)
      if (m) dir = root.safeDecode(m[1])
    }
    name = root.safeDecode(name)
    if (name === "") return []

    if (name.charAt(0) === "/") return ["file://" + name]

    const out = []

    if (dir !== "") {
      const base = dir.replace(/\/+$/, "") + "/" + name
      if (root.hasExtension(name)) out.push("file://" + base)
      else for (let i = 0; i < root.fileExtensions.length; i++) out.push("file://" + base + root.fileExtensions[i])
    }

    const t = root.themeFile(name)
    if (t !== "") out.push(t)

    return out
  }
}
