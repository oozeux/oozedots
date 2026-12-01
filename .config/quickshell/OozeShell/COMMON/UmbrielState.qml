// UmbrielState — backend de Umbriel (`umbriel subscribe workspaces,windows,outputs,keyboard_layout`).

pragma Singleton
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "../Backends/native"

Singleton {
  id: root

  // ─── Estado crudo (snapshots completos, se reemplazan enteros) ──
  property var workspacesRaw: []
  property var windowsRaw: []
  property var outputsRaw: []
  property bool connected: false
  property bool overviewOpen: false

  property var kbNames: []
  property int kbIdx: -1
  property string kbName: ""
  readonly property string kbLayout: root.kbName !== "" ? root.kbName
    : ((root.kbIdx >= 0 && root.kbIdx < root.kbNames.length) ? root.kbNames[root.kbIdx] : "")

  // ─── Utilidades de lectura tolerante ────────────────────────────
  function list(v) {
    if (Array.isArray(v)) return v
    if (v && typeof v === "object" && typeof v.length === "number") return Array.prototype.slice.call(v)
    return []
  }
  function pair(v, a, b) {
    const arr = root.list(v)
    if (arr.length >= 2) return [Number(arr[0]), Number(arr[1])]
    if (v && typeof v === "object") {
      const x = v[a] ?? v[a === "x" ? "left" : "width"]
      const y = v[b] ?? v[b === "y" ? "top" : "height"]
      if (x !== undefined && y !== undefined) return [Number(x), Number(y)]
    }
    return null
  }
  function winSize(w) {
    if (w.w !== undefined && w.h !== undefined) return [Number(w.w), Number(w.h)]
    if (w.width !== undefined && w.height !== undefined) return [Number(w.width), Number(w.height)]
    return root.pair(w.size, "width", "height") || root.pair(w.geometry, "width", "height") || [0, 0]
  }
  function winPos(w) {
    if (w.x !== undefined && w.y !== undefined) return [Number(w.x), Number(w.y)]
    return root.pair(w.position, "x", "y") || root.pair(w.geometry, "x", "y")
  }

  // ─── Derivados ──────────────────────────────────────────────────
  readonly property var wsById: {
    const m = {}
    for (const w of root.workspacesRaw) m[String(w.id)] = w
    return m
  }

  readonly property string focusedMonitorName: {
    for (const w of root.workspacesRaw) if (w.focused === true && w.output) return w.output
    for (const o of root.outputsRaw) if (o.focused === true) return o.name
    return ""
  }

  readonly property string focusedWindowId: {
    for (const w of root.workspacesRaw) if (w.focused === true && w.focused_window) return String(w.focused_window)
    return ""
  }

  readonly property var monitors: root.outputsRaw.filter(o => o.enabled !== false).map(o => {
    const p = root.pair(o.position, "x", "y") || [0, 0]
    const s = root.pair(o.logical_size, "width", "height") || root.pair(o.logical_size, "w", "h") || [0, 0]
    return {
      name: o.name, id: o.name, x: p[0], y: p[1], width: s[0], height: s[1],
      scale: Number(o.scale ?? 1), transform: 0, focused: o.name === root.focusedMonitorName,
      activeWorkspaceId: root.activeWorkspaceId(o.name)
    }
  })

  function activeWorkspaceId(outputName) {
    for (const w of root.workspacesRaw)
      if (w.output === outputName && w.active === true) return Number(w.index)
    return -999
  }

  function wsLabel(w) { return w.named === true ? String(w.name) : String(w.index) }

  function workspacesFor(screenName) {
    const mon = screenName !== "" ? screenName : root.focusedMonitorName
    const out = []
    for (const w of root.workspacesRaw) {
      if (w.output !== mon) continue
      out.push({
        id: Number(w.index),
        name: root.wsLabel(w),
        active: w.active === true,
        urgent: w.urgent === true,
        special: false,
        clients: Number(w.window_count ?? 0),
        occupied: w.occupied === true || w.named === true || Number(w.window_count ?? 0) > 0,
        monitor: w.output,
        layout: w.layout ?? "",
        activate: () => root.focusWorkspace(w.output, w.index)
      })
    }
    out.sort((a, b) => a.id - b.id)
    return out
  }

  function wsOfWindow(w) {
    const direct = root.wsById[String(w.workspace)]
    if (direct) return direct
    for (const x of root.workspacesRaw)
      if (x.output === w.output && (String(x.index) === String(w.workspace) || String(x.name) === String(w.workspace))) return x
    return null
  }

  readonly property var clients: {
    const out = []
    let rank = 1
    for (const w of root.windowsRaw) {
      const ws = root.wsOfWindow(w)
      const isFocused = String(w.id) === root.focusedWindowId
      const sz = root.winSize(w)
      const pos = root.winPos(w)
      out.push({
        address: String(w.id),
        "class": w.app_id || "",
        initialClass: w.app_id || "",
        title: w.title || "",
        workspace: ws ? { id: Number(ws.index), name: root.wsLabel(ws) } : { id: -1, name: "" },
        monitor: w.output || (ws ? ws.output : ""),
        at: pos,
        size: sz,
        floating: w.floating === true,
        focusHistoryID: isFocused ? 0 : rank++,
        mapped: true,
        hidden: w.minimized === true
      })
    }
    return out
  }

  // ─── Fullscreen ─────────────────────────────────────────────────
  function hasFullscreen(outputName) {
    for (const w of root.windowsRaw)
      if (w.fullscreen === true && w.visible !== false && w.output === outputName) return true
    return false
  }

  // ─── Acciones ───────────────────────────────────────────────────
  function safe(s) { return /^[A-Za-z0-9_.:\-]+$/.test(s) }

  function focusWorkspace(outputName, idx) {
    const n = parseInt(idx)
    if (isNaN(n) || n < 1) return
    const o = String(outputName || "")
    const cmd = ["umbriel", "msg", "workspace-switch", String(n)]
    if (o !== "" && root.safe(o)) cmd.push("--output", o)
    Quickshell.execDetached(cmd)
  }

  function focusWindow(id) {
    const a = String(id ?? "")
    if (a !== "" && root.safe(a)) Quickshell.execDetached(["umbriel", "msg", "window-focus", a])
  }

  function nextLayout() {
    Quickshell.execDetached(["umbriel", "msg", "keyboard-layout-next"])
    kbRefreshTimer.restart()
  }

  function toplevelFor(address) {
    let w = null
    for (const x of root.windowsRaw) if (String(x.id) === String(address)) { w = x; break }
    if (!w) return null
    const model = ToplevelManager.toplevels
    const list = model ? model.values : []
    let byApp = null, appCount = 0
    for (let i = 0; i < list.length; i++) {
      const t = list[i]
      if (t.appId !== (w.app_id || "")) continue
      if (t.title === (w.title || "")) return t
      byApp = t; appCount++
    }
    return appCount === 1 ? byApp : null
  }

  // ─── Eventos ────────────────────────────────────────────────────
  function applyKeyboard(d) {
    if (typeof d === "string") { root.kbName = d; return }
    if (!d || typeof d !== "object") return
    const names = d.names ?? d.layouts
    if (typeof d.current_index === "number") { root.kbIdx = d.current_index; root.kbName = "" }
    if (root.list(names).length > 0) root.kbNames = root.list(names).map(n => typeof n === "string" ? n : (n.name ?? n.description ?? ""))
    const cur = d.current ?? d.active ?? d.name ?? d.layout
    if (typeof cur === "string") root.kbName = cur
    else if (typeof cur === "number") { root.kbIdx = cur; root.kbName = "" }
    else if (typeof d.index === "number") { root.kbIdx = d.index; root.kbName = "" }
  }

  function applyEvent(ev) {
    if (!ev || typeof ev.event !== "string") return
    switch (ev.event) {
      case "workspaces":
        root.workspacesRaw = root.list(ev.data)
        root.connected = true
        break
      case "windows":
        root.windowsRaw = root.list(ev.data)
        break
      case "outputs":
        root.outputsRaw = root.list(ev.data)
        break
      case "overview":
        root.overviewOpen = ev.data === true || (ev.data && ev.data.open === true)
        break
      case "keyboard_layout":
        root.applyKeyboard(ev.data)
        break
    }
  }

  readonly property var subscribeCommand: ["umbriel", "subscribe", "workspaces,windows,outputs,keyboard_layout,overview"]
  property int restarts: 0
  property bool nativeTried: false
  property var wmStream: null
  readonly property bool useNativeStream: root.wmStream !== null

  function ensureNativeStream() {
    if (root.nativeTried) return
    root.nativeTried = true
    try {
      const o = NativeSpec.probe(
        'WmStream { command: ["umbriel", "subscribe", "workspaces,windows,outputs,keyboard_layout,overview"] }',
        root, "OozeWmStream")
      o.parsed.connect(ev => root.applyEvent(ev))
      o.active = Qt.binding(() => WM.wm === "umbriel")
      root.wmStream = o
    } catch (e) { root.wmStream = null }
  }
  Component.onCompleted: root.ensureNativeStream()

  Process {
    id: stream
    command: root.subscribeCommand
    running: !root.useNativeStream && WM.wm === "umbriel"
    stdout: SplitParser {
      onRead: line => {
        let ev = null
        try { ev = JSON.parse(line) } catch (e) { return }
        root.applyEvent(ev)
      }
    }
    onExited: {
      if (WM.wm === "umbriel" && root.restarts < 5) { root.restarts++; restartTimer.restart() }
    }
  }
  Timer {
    id: restartTimer
    interval: 1500
    onTriggered: { if (!root.useNativeStream && WM.wm === "umbriel") stream.running = true }
  }
  Connections {
    target: WM
    function onWmChanged() {
      if (WM.wm === "umbriel") {
        root.restarts = 0
        if (!root.useNativeStream && !stream.running) stream.running = true
        kbProc.running = true
      } else {
        stream.running = false
        root.connected = false
      }
    }
  }

  // ─── Layout de teclado (respaldo textual: la línea activa lleva `*`) ──
  Timer { id: kbRefreshTimer; interval: 250; onTriggered: if (!kbProc.running) kbProc.running = true }
  Process {
    id: kbProc
    command: ["umbriel", "keyboard-layouts"]
    running: WM.wm === "umbriel"
    property var names: []
    property string active: ""
    stdout: SplitParser {
      onRead: line => {
        const t = line.trim()
        if (t === "") return
        const isActive = t.startsWith("*")
        const name = t.replace(/^\*\s*/, "")
        kbProc.names = kbProc.names.concat([name])
        if (isActive) kbProc.active = name
      }
    }
    onRunningChanged: {
      if (running) { kbProc.names = []; kbProc.active = ""; return }
      if (kbProc.names.length > 0) root.kbNames = kbProc.names
      if (kbProc.active !== "") root.kbName = kbProc.active
    }
  }
}
