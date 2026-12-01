// SettingsInfoList — lista compacta de datos de solo lectura

import QtQuick
import QtQuick.Layouts
import "../COMMON"

SkinRect {
  id: list

  property var model: []
  property int minColWidth: 200
  readonly property int colGap: 24
  readonly property int cols: list.width - 24 >= list.minColWidth * 2 + list.colGap ? 2 : 1

  Layout.fillWidth: true
  implicitHeight: grid.implicitHeight + 12
  radius: Theme.rad(Theme.cozy ? 4 : 14)
  color: Theme.cozy ? Theme.bg : MdTokens.well
  border.width: Theme.cozy ? Theme.bw1 : 0
  border.color: Theme.divider
  inkColor: Theme.ink

  // ── Rejilla de filas ──
  GridLayout {
    id: grid
    anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: 12; rightMargin: 12; topMargin: 6 }
    columns: list.cols
    columnSpacing: list.colGap
    rowSpacing: 0
    uniformCellWidths: true

    Repeater {
      model: list.model

      delegate: Item {
        id: row
        required property var modelData
        required property int index

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.alignment: Qt.AlignTop
        implicitHeight: Math.max(Theme.sfs(30), line.implicitHeight + 12)

        // ── Separador superior ──
        Rectangle {
          visible: row.index >= list.cols
          anchors { left: parent.left; right: parent.right; top: parent.top }
          height: 1
          color: Theme.divider
          opacity: 0.6
        }

        RowLayout {
          id: line
          anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
          spacing: 8

          Text {
            Layout.preferredWidth: Theme.sfs(18)
            Layout.alignment: Qt.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
            text: row.modelData.icon ?? ""
            color: Theme.primary
            font.pixelSize: Theme.sfs(14)
            font.family: Theme.monoFamily
          }

          Text {
            Layout.preferredWidth: Theme.sfs(72)
            Layout.alignment: Qt.AlignVCenter
            elide: Text.ElideRight
            text: row.modelData.key
            color: Theme.subtext
            font.pixelSize: Theme.sfs(10)
            font.family: Theme.fontFamily
          }

          Text {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            text: row.modelData.value ?? ""
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
            onWidthChanged: forceLayout()
            color: Theme.text
            font.bold: true
            font.pixelSize: Theme.sfs(11)
            font.family: Theme.fontFamily
          }
        }
      }
    }
  }
}
