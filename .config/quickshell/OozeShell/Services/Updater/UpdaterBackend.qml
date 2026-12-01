// UpdaterBackend — ACTUALIZADOR

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../Core"
import "../../COMMON"
import "../Terminal"

Singleton {
  id: root

  readonly property string tool: Quickshell.shellDir + "/Tools/updater.py"
  readonly property string home: Quickshell.env("HOME") ?? ""

  readonly property var cfg: ConfigService.config.updater ?? ({})
  readonly property string nixMode: cfg.nixMode ?? "boot"
  readonly property bool nixDeps: cfg.nixDeps ?? false
  readonly property bool dotSystem: cfg.dotSystem ?? false
  readonly property string nixDirSaved: cfg.nixDir ?? ""

  property var nixCandidates: []
  readonly property string nixDir: root.nixDirSaved !== "" ? root.nixDirSaved
                                  : (root.nixCandidates.length > 0 ? root.nixCandidates[0] : "")
  readonly property string dotDir: TerminalConfig.dotfilesRoot !== "" ? TerminalConfig.dotfilesRoot : root.home + "/dotfiles"

  property var dotStatus: ({})
  property var nixStatus: ({})
  property var dotLast: ({})
  property var nixLast: ({})
  property bool dotChecking: false
  property bool nixChecking: false

  function set(key, value) {
    const c = Object.assign({}, root.cfg)
    c[key] = value
    ConfigService.set("updater", c)
  }

  function setNixDir(path) {
    root.set("nixDir", path.replace(/^~/, root.home))
    root.nixStatus = ({})
    root.checkNix()
  }

  function checkDotfiles() {
    if (dotProc.running) return
    root.dotChecking = true
    dotProc.running = true
  }

  function checkNix() {
    if (nixProc.running || root.nixDir === "") return
    root.nixChecking = true
    nixProc.running = true
  }

  function refreshLast() {
    if (!lastDotProc.running) lastDotProc.running = true
    if (!lastNixProc.running) lastNixProc.running = true
  }

  function openLog(kind) {
    const l = kind === "nix" ? root.nixLast : root.dotLast
    if (l.log) Quickshell.execDetached(Theme.terminalCmd.concat(["less", "-R", l.log]))
  }

  function scanNix() {
    if (!findProc.running) findProc.running = true
  }

  function openTerminal(args) {
    Quickshell.execDetached(Theme.terminalCmd.concat(["python3", root.tool], args))
  }

  function updateDotfiles(extra) {
    const flags = extra ?? []
    if (root.dotSystem && flags.indexOf("--system") < 0) flags.push("--system")
    root.openTerminal(["run-dotfiles", root.dotDir].concat(flags))
  }

  function updateNix() {
    const a = ["run-nix", root.nixDir, root.nixMode]
    if (root.nixDeps) a.push("--deps")
    root.openTerminal(a)
  }

  Process {
    id: findProc
    property string buffer: ""
    command: ["python3", root.tool, "find-nix"]
    stdout: SplitParser { onRead: line => findProc.buffer += line }
    onRunningChanged: {
      if (running) { findProc.buffer = ""; return }
      try { root.nixCandidates = JSON.parse(findProc.buffer) } catch (e) { root.nixCandidates = [] }
      if (root.nixDir !== "" && root.nixStatus.path === undefined) root.checkNix()
    }
  }

  Process {
    id: dotProc
    property string buffer: ""
    command: ["python3", root.tool, "status-dotfiles", root.dotDir]
    stdout: SplitParser { onRead: line => dotProc.buffer += line }
    onRunningChanged: {
      if (running) { dotProc.buffer = ""; return }
      try { root.dotStatus = JSON.parse(dotProc.buffer) } catch (e) { root.dotStatus = ({ ok: false, error: "tool" }) }
      root.dotChecking = false
    }
  }

  Process {
    id: nixProc
    property string buffer: ""
    command: ["python3", root.tool, "status-nix", root.nixDir]
    stdout: SplitParser { onRead: line => nixProc.buffer += line }
    onRunningChanged: {
      if (running) { nixProc.buffer = ""; return }
      try { root.nixStatus = JSON.parse(nixProc.buffer) } catch (e) { root.nixStatus = ({ ok: false, error: "tool" }) }
      root.nixChecking = false
    }
  }

  Process {
    id: lastDotProc
    property string buffer: ""
    command: ["python3", root.tool, "last", "dotfiles"]
    stdout: SplitParser { onRead: line => lastDotProc.buffer += line }
    onRunningChanged: {
      if (running) { lastDotProc.buffer = ""; return }
      try { root.dotLast = JSON.parse(lastDotProc.buffer) } catch (e) { root.dotLast = ({}) }
    }
  }

  Process {
    id: lastNixProc
    property string buffer: ""
    command: ["python3", root.tool, "last", "nix"]
    stdout: SplitParser { onRead: line => lastNixProc.buffer += line }
    onRunningChanged: {
      if (running) { lastNixProc.buffer = ""; return }
      try { root.nixLast = JSON.parse(lastNixProc.buffer) } catch (e) { root.nixLast = ({}) }
    }
  }
}
