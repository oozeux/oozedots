// LauncherImagePreview — LAUNCHER

import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../COMMON"
import "../Services/Launcher"

ClippingRectangle {
  id: root

  // ─── Estado ───────────────────────────────────────────────

  property string wallPath: ""
  readonly property string customPath: {
    const p = Theme.launcherImagePath.trim()
    return p.startsWith("~/") ? Quickshell.env("HOME") + p.slice(1) : p
  }
  readonly property bool useCustom: Theme.launcherImageSource === "custom" && root.customPath !== ""
  readonly property string shownPath: root.useCustom ? root.customPath : root.wallPath

  function toUrl(path) {
    return path === "" ? "" : "file://" + path.split("/").map(encodeURIComponent).join("/")
  }

  // ─── Wallpaper actual ─────────────────────────────────────

  Process {
    id: wallProc
    property string out: ""
    command: ["sh", "-c",
      'wp=$(cat "$HOME/.cache/awww/last" 2>/dev/null); ' +
      '[ -f "$wp" ] || wp=$(awww query 2>/dev/null | grep -oP "(?<=image: ).*" | head -n1); ' +
      'printf "%s\\n" "$wp"']
    stdout: SplitParser { onRead: line => wallProc.out = line }
    onRunningChanged: if (!running) root.wallPath = wallProc.out.trim()
  }
  Component.onCompleted: wallProc.running = true

  // ─── Marco ────────────────────────────────────────────────

  readonly property real paneRatio: [440 / 420, 540 / 504, 640 / 600][Math.max(0, Math.min(2, Theme.launcherSize))]

  Layout.fillWidth: true
  Layout.maximumWidth: 340
  Layout.alignment: Qt.AlignHCenter
  Layout.preferredHeight: root.width / root.paneRatio
  radius: Theme.rad(12)
  color: Theme.surface
  border.width: 1
  border.color: Theme.divider

  LauncherImage {
    id: img
    anchors.fill: parent
    source: root.toUrl(root.shownPath)
    fit: Theme.launcherImageFit
    posX: Theme.launcherImageX
    posY: Theme.launcherImageY
    zoom: Theme.launcherImageZoom
    maxHeight: 600
  }

  // ─── Interacción ──────────────────────────────────────────

  MouseArea {
    id: pan

    property real startX: 50
    property real startY: 50
    property real pressX: 0
    property real pressY: 0

    anchors.fill: parent
    cursorShape: pan.pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
    preventStealing: true

    onPressed: mouse => {
      pan.startX = Theme.launcherImageX
      pan.startY = Theme.launcherImageY
      pan.pressX = mouse.x
      pan.pressY = mouse.y
    }
    onPositionChanged: mouse => {
      if (!pan.pressed) return
      const rx = img.width - img.drawW
      const ry = img.height - img.drawH
      const nx = Math.abs(rx) > 1 ? pan.startX + (mouse.x - pan.pressX) / rx * 100 : pan.startX
      const ny = Math.abs(ry) > 1 ? pan.startY + (mouse.y - pan.pressY) / ry * 100 : pan.startY
      Theme.setLauncherImagePos(nx, ny)
    }
    onWheel: wheel => {
      const dir = wheel.angleDelta.y > 0 ? 1 : -1
      Theme.setLauncherImageZoom(Theme.launcherImageZoom + dir * 5)
    }
  }
}
