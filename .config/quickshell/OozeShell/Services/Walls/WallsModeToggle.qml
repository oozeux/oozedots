// WallsModeToggle — WALLS

import QtQuick
import "../Lang"
import "../../COMMON"

Rectangle {
  id: modeToggle

  required property var walls
  property bool compact: false

  implicitWidth: (modeToggle.compact ? 80 : 88) * Math.max(1, modeToggle.modes.length)
  implicitHeight: modeToggle.compact ? 24 : 26
  radius: Theme.rad(Theme.cozy ? 0 : modeToggle.height / 2)
  color: Theme.tint(0.08)
  border.color: Theme.tint(0.18)
  border.width: Theme.bw1

  readonly property var allModes: ({
    "static": { id: "static", label: Translations.t("wallsModeStatic") },
    "live": { id: "live", label: "▶ " + Translations.t("wallsModeLive") },
    "online": { id: "online", label: "☁ " + Translations.t("wallsModeOnline") },
    "downloaded": { id: "downloaded", label: "⬇ " + Translations.t("wallsModeDownloaded") }
  })
  readonly property var modes: modeToggle.walls.availableModes.map(id => modeToggle.allModes[id])
  readonly property real segW: width / Math.max(1, modes.length)

  property int hoverIdx: -1

  Rectangle {
    visible: modeToggle.hoverIdx >= 0 && modeToggle.hoverIdx !== modeToggle.walls.modeIndex
    y: 2; height: parent.height - 4
    width: modeToggle.segW - 2
    radius: Theme.rad(Theme.cozy ? 0 : (modeToggle.height - 4) / 2)
    x: 1 + Math.max(0, modeToggle.hoverIdx) * modeToggle.segW
    color: Theme.tint(0.16)
  }

  Rectangle {
    y: 2; height: parent.height - 4
    width: modeToggle.segW - 2
    radius: Theme.rad(Theme.cozy ? 0 : (modeToggle.height - 4) / 2)
    x: 1 + modeToggle.walls.modeIndex * modeToggle.segW
    color: Theme.primary
    Behavior on x { NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic } }
  }

  Repeater {
    model: modeToggle.modes
    delegate: Text {
      required property var modelData
      required property int index
      x: index * modeToggle.segW; width: modeToggle.segW; height: modeToggle.height
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter
      elide: Text.ElideRight
      text: modelData.label
      font.pixelSize: 10
      font.family: Theme.fontFamily
      color: modeToggle.walls.mode === modelData.id ? Theme.bg : Theme.tint(0.8)
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onPositionChanged: mouse => modeToggle.hoverIdx = Math.max(0, Math.min(modeToggle.modes.length - 1, Math.floor(mouse.x / modeToggle.segW)))
    onExited: modeToggle.hoverIdx = -1
    onClicked: (mouse) => {
      const i = Math.max(0, Math.min(modeToggle.modes.length - 1,
                                    Math.floor(mouse.x / modeToggle.segW)))
      modeToggle.walls.setMode(modeToggle.modes[i].id)
    }
  }
}
