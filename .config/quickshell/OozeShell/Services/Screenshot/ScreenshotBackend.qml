// ScreenshotBackend.qml — SCREENSHOT

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../../COMMON"
import "../Lang"

QtObject {
  id: root


  property int borderWidth: 2

  property real backgroundOpacity: 0.1

  property real settleDelay: 0.3

  // ─── Selección de área (con la pantalla congelada) ───────────────


  property bool pickerOpen: false

  property string pickerMode: "copy"


  property bool capturing: false

  property bool snapping: false

  property int freezeSettleMs: 90

  property int cursorHideMs: 120

  property bool shooting: false

  readonly property bool snapMode: root.pickerMode === "copy" || root.pickerMode === "save" || root.pickerMode === "edit" || root.pickerMode === "agent"

  readonly property bool holdFrozen: root.pickerMode === "color"

  property var region: ({})

  readonly property string snapScript:
    "d=\"$1\"; shift\n" +
    "command -v grim >/dev/null 2>&1 || exit 127\n" +
    "command -v ffmpeg >/dev/null 2>&1 || exit 126\n" +
    "pids=\"\"\n" +
    "for n in \"$@\"; do grim -c -o \"$n\" -t ppm \"$d/oozeshell-snap-$n.ppm\" & pids=\"$pids $!\"; done\n" +
    "rc=0\n" +
    "for p in $pids; do wait \"$p\" || rc=1; done\n" +
    "exit $rc"

  function openPicker(mode) {
    if (root.pickerOpen || root.shooting || root.snapping) return
    root.pickerMode = mode
    root.capturing = false
    root.region = ({})
    if (!root.snapMode) {
      root.pickerOpen = true
      return
    }
    const names = []
    for (let i = 0; i < Quickshell.screens.length; i++) names.push(Quickshell.screens[i].name)
    root.snapping = true
    snapProc.command = ["sh", "-c", root.snapScript, "sh", root.tmpDir].concat(names)
    snapProc.running = true
  }
  function closePicker() {
    root.pickerOpen = false
    root.capturing = false
    root.shooting = false
    root.snapping = false
    Quickshell.execDetached(["sh", "-c", "rm -f \"$1\"/oozeshell-snap-*.ppm", "sh", root.tmpDir])
    if (root.agentPending) {
      root.agentPending = false
      root.agentCaptureDone("")
    }
  }

  property Process snapProc: Process {
    onExited: (code, status) => {
      if (code === 0) {
        root.snapping = false
        root.pickerOpen = true
        return
      }
      root.closePicker()
      const key = code === 127 ? "scrMissingFull" : (code === 126 ? "scrMissingFfmpeg" : "scrSaveFailed")
      Quickshell.execDetached(["notify-send", "-u", "critical", "-a", "OozeShell", Translations.t("scrTitle"), Translations.t(key)])
    }
  }

  function areaCopy() { root.openPicker("copy") }
  function areaSave() { root.openPicker("save") }

  // ─── Editor de anotaciones ───────────────────────────────────────

  property bool editorOpen: false

  property string editRaw: ""

  property string editScreen: ""

  property real editDpr: 1

  readonly property string tmpDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"

  function areaEdit() {
    if (root.pickerOpen || root.editorOpen || root.snapping) return
    root.editRaw = root.tmpDir + "/oozeshell-edit-" + Date.now() + ".png"
    root.openPicker("edit")
  }
  function colorPick() { root.openPicker("color") }

  // ─── Captura para el agente de IA ────────────────────────────────

  signal agentCaptureDone(string path)

  property string agentOut: ""

  property bool agentPending: false

  function agentCapture(out) {
    if (root.pickerOpen || root.editorOpen || root.snapping || root.shooting) return false
    root.agentOut = out
    root.agentPending = true
    root.openPicker("agent")
    return true
  }

  function openEditor() { root.editorOpen = true }
  function closeEditor(discard) {
    root.editorOpen = false
    if (discard && root.editRaw !== "") Quickshell.execDetached(["rm", "-f", root.editRaw])
  }

  function captureCommand(geo) {
    if (root.pickerMode === "edit") return CaptureConfig.editShotCommand(geo, root.editRaw, root.region)
    if (root.pickerMode === "agent") return CaptureConfig.editShotCommand(geo, root.agentOut, root.region)
    if (root.pickerMode === "color") return CaptureConfig.colorCommand(geo)
    return CaptureConfig.shotCommand(root.pickerMode === "copy", geo, root.region)
  }

  // ─── Pantalla completa ───────────────────────────────────────────

  function fullSave() {
    Quickshell.execDetached(CaptureConfig.shotCommand(false, ""))
  }
}
