// SettingsSourceCards — selector de fuente de color en tarjetas horizontales compactas (icono + nombre + subtítulo).

import QtQuick
import QtQuick.Layouts
import "../COMMON"

RowLayout {
  id: root

  property var model: []
  property var current: null

  signal picked(var value)

  Layout.fillWidth: true
  spacing: 8

  Repeater {
    model: root.model

    delegate: SkinRect {
      id: card
      required property var modelData

      readonly property bool active: card.modelData.value === root.current

      Layout.fillWidth: true
      Layout.preferredWidth: 1
      implicitHeight: inner.implicitHeight + 20
      radius: Theme.rad(Theme.cozy ? 4 : 14)
      color: card.active ? Theme.withAlpha(Theme.primary, 0.14)
           : (area.containsMouse ? Theme.surfaceHigh : Theme.bg)
      inkColor: card.active ? Theme.primary : Theme.ink
      border.width: card.active ? 2 : 1
      border.color: card.active ? Theme.primary : Theme.divider
      opacity: card.modelData.enabled === false ? 0.45 : 1
      Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }
      Behavior on border.color { ColorAnimation { duration: Theme.animDuration(150) } }

      RowLayout {
        id: inner
        anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter }
        spacing: 10

        Rectangle {
          Layout.preferredWidth: Theme.sfs(30)
          Layout.preferredHeight: Theme.sfs(30)
          Layout.alignment: Qt.AlignVCenter
          radius: Theme.rad(Theme.cozy ? 3 : 10)
          color: card.active ? Theme.primary : Theme.withAlpha(Theme.primary, 0.14)
          Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }

          Text {
            anchors.centerIn: parent
            text: card.modelData.icon ?? ""
            color: card.active ? Theme.textOnPrimary : Theme.primary
            font.pixelSize: Theme.sfs(15)
            font.family: Theme.monoFamily
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          Layout.alignment: Qt.AlignVCenter
          spacing: 0

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: card.modelData.label
            color: card.active ? Theme.primary : Theme.text
            font.bold: true
            font.pixelSize: Theme.sfs(12)
            font.family: Theme.fontFamily
          }
          Text {
            Layout.fillWidth: true
            visible: text !== ""
            elide: Text.ElideRight
            text: card.modelData.sub ?? ""
            color: Theme.subtext
            font.pixelSize: Theme.sfs(10)
            font.family: Theme.fontFamily
          }
        }
      }

      MouseArea {
        id: area
        anchors.fill: parent
        enabled: card.modelData.enabled !== false
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked(card.modelData.value)
      }
    }
  }
}
