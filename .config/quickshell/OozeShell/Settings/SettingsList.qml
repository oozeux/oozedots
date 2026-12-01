// SettingsList — selector desplegable compacto con lista desplazable. model: [{ value, label }]

import QtQuick
import QtQuick.Layouts
import "../COMMON"

ColumnLayout {
  id: root

  property var model: []
  property var current: null
  property int maxListHeight: 220
  property bool expanded: false

  signal picked(var value)

  Layout.fillWidth: true
  spacing: 6

  readonly property string currentLabel: {
    for (const m of root.model) if (m.value === root.current) return m.label
    return ""
  }

  SkinRect {
    id: head
    Layout.fillWidth: true
    implicitHeight: 36
    radius: Theme.rad(Theme.cozy ? 4 : MdTokens.rXs + 2)
    color: headArea.containsMouse ? (Theme.cozy ? Theme.surfaceHigh : MdTokens.controlHover)
                                  : (Theme.cozy ? Theme.bg : MdTokens.control)
    border.width: Theme.cozy ? Theme.bw1 : 1
    border.color: Theme.cozy ? Theme.edge : MdTokens.controlEdge
    Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }

    Text {
      anchors.left: parent.left
      anchors.leftMargin: 14
      anchors.right: arrow.left
      anchors.rightMargin: 8
      anchors.verticalCenter: parent.verticalCenter
      text: root.currentLabel
      elide: Text.ElideRight
      color: Theme.text
      font.bold: true
      font.pixelSize: Theme.sfs(11)
      font.family: Theme.fontFamily
    }
    Text {
      id: arrow
      anchors.right: parent.right
      anchors.rightMargin: 14
      anchors.verticalCenter: parent.verticalCenter
      text: "󰅀"
      rotation: root.expanded ? 180 : 0
      color: Theme.primary
      font.pixelSize: Theme.sfs(14)
      font.family: Theme.monoFamily
      Behavior on rotation { NumberAnimation { duration: Theme.animDuration(160); easing.type: Easing.OutCubic } }
    }
    MouseArea {
      id: headArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: root.expanded = !root.expanded
    }
  }

  SkinRect {
    Layout.fillWidth: true
    visible: root.expanded
    implicitHeight: Math.min(root.maxListHeight, list.contentHeight + 8)
    radius: Theme.rad(Theme.cozy ? 4 : MdTokens.rXs + 2)
    color: Theme.cozy ? Theme.bg : MdTokens.control
    border.width: Theme.cozy ? Theme.bw1 : 1
    border.color: Theme.cozy ? Theme.edge : MdTokens.controlEdge

    ListView {
      id: list
      anchors.fill: parent
      anchors.margins: 4
      clip: true
      model: root.model
      boundsBehavior: Flickable.StopAtBounds

      delegate: Rectangle {
        id: row
        required property var modelData
        readonly property bool active: row.modelData.value === root.current
        width: list.width
        height: 32
        radius: Theme.rad(Theme.cozy ? 3 : 8)
        color: row.active ? Theme.primary : (rowArea.containsMouse ? Theme.surfaceHigh : "transparent")

        Text {
          anchors.left: parent.left
          anchors.leftMargin: 12
          anchors.verticalCenter: parent.verticalCenter
          text: row.modelData.label
          color: row.active ? Theme.textOnPrimary : Theme.text
          font.bold: row.active
          font.pixelSize: Theme.sfs(11)
          font.family: Theme.fontFamily
        }
        MouseArea {
          id: rowArea
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: { root.picked(row.modelData.value); root.expanded = false }
        }
      }
    }
  }
}
