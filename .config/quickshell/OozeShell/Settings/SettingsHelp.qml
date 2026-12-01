// SettingsHelp

import QtQuick
import QtQuick.Layouts
import "../COMMON"

Item {
  id: help

  property string title: ""
  property string text: ""
  property bool open: false

  readonly property real size: Theme.sfs(16)

  visible: help.text !== ""
  implicitWidth: help.size
  implicitHeight: help.size
  Layout.preferredWidth: help.size
  Layout.preferredHeight: help.size
  Layout.alignment: Qt.AlignTop

  // ── Botón ──
  Rectangle {
    anchors.fill: parent
    radius: Theme.rad(Theme.cozy ? 3 : height / 2)
    color: help.open ? Theme.primary
         : (area.containsMouse ? Theme.withAlpha(Theme.primary, 0.22) : "transparent")
    border.width: 1
    border.color: help.open || area.containsMouse ? Theme.primary : Theme.mix(Theme.subtext, Theme.surface, 0.45)
    Behavior on color { ColorAnimation { duration: Theme.animDuration(120) } }

    Text {
      anchors.centerIn: parent
      text: "?"
      color: help.open ? Theme.textOnPrimary : (area.containsMouse ? Theme.primary : Theme.subtext)
      font.bold: true
      font.pixelSize: Math.round(help.size * 0.68)
      font.family: Theme.fontFamily
    }
  }

  MouseArea {
    id: area
    anchors.fill: parent
    anchors.margins: -4
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: help.open = !help.open
  }

  // ── Popup ──
  Loader {
    active: help.open && help.Window.window !== null
    sourceComponent: popup
  }

  Component {
    id: popup

    Item {
      id: layer

      property real anchorX: 0
      property real anchorY: 0

      parent: help.Window.window ? help.Window.window.contentItem : null
      anchors.fill: parent
      z: 100000

      Component.onCompleted: {
        const p = help.mapToItem(layer, 0, 0)
        layer.anchorX = p.x
        layer.anchorY = p.y
      }

      MouseArea {
        anchors.fill: parent
        onClicked: help.open = false
        onWheel: wheel => { help.open = false; wheel.accepted = false }
      }

      Rectangle {
        id: bubble

        readonly property real gap: 8
        readonly property real below: layer.anchorY + help.height + gap

        width: Math.min(Theme.sfs(290), layer.width - 24)
        height: content.implicitHeight + 28
        x: Math.max(12, Math.min(layer.width - width - 12, layer.anchorX + help.width / 2 - width / 2))
        y: below + height > layer.height - 12 ? Math.max(12, layer.anchorY - gap - height) : below

        radius: Theme.rad(Theme.cozy ? 4 : 14)
        color: Theme.surfaceHigh
        border.width: Theme.bw1
        border.color: Theme.primary

        opacity: 0
        scale: 0.96
        Component.onCompleted: { opacity = 1; scale = 1 }
        Behavior on opacity { NumberAnimation { duration: Theme.animDuration(140) } }
        Behavior on scale { NumberAnimation { duration: Theme.animDuration(160); easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        ColumnLayout {
          id: content
          anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
          spacing: 6

          Text {
            visible: help.title !== ""
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: help.title
            wrapMode: Text.WordWrap
            color: Theme.primary
            font.bold: true
            font.pixelSize: Theme.sfs(12)
            font.family: Theme.fontFamily
          }
          Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            text: help.text
            wrapMode: Text.WordWrap
            color: Theme.text
            font.pixelSize: Theme.sfs(11)
            font.family: Theme.fontFamily
            lineHeight: 1.12
          }
        }
      }
    }
  }
}
