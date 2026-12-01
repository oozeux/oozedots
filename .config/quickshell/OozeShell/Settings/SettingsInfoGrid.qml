// SettingsInfoGrid — rejilla de datos de solo lectura: cada celda lleva icono, nombre y valor. Pasa de 3 a 2 columnas según el ancho.

import QtQuick
import QtQuick.Layouts
import "../COMMON"

GridLayout {
  id: grid

  property var model: []
  property int minCellWidth: 220

  readonly property int cols: Math.max(1, Math.min(3, Math.floor((grid.width + grid.columnSpacing) / (grid.minCellWidth + grid.columnSpacing))))

  Layout.fillWidth: true
  columns: grid.cols
  columnSpacing: 10
  rowSpacing: 10
  uniformCellWidths: true

  Repeater {
    model: grid.model

    delegate: SkinRect {
      id: cell
      required property var modelData

      Layout.fillWidth: true
      Layout.preferredWidth: 1
      Layout.alignment: Qt.AlignTop
      implicitHeight: content.implicitHeight + 20
      radius: Theme.rad(Theme.cozy ? 4 : 14)
      color: Theme.cozy ? Theme.bg : MdTokens.well
      border.width: Theme.cozy ? Theme.bw1 : 0
      border.color: Theme.divider
      inkColor: Theme.ink

      RowLayout {
        id: content
        anchors { left: parent.left; right: parent.right; margins: 10; verticalCenter: parent.verticalCenter }
        spacing: 10

        Rectangle {
          Layout.preferredWidth: Theme.sfs(30)
          Layout.preferredHeight: Theme.sfs(30)
          Layout.alignment: Qt.AlignVCenter
          radius: Theme.rad(Theme.cozy ? 3 : 10)
          color: Theme.withAlpha(Theme.primary, 0.14)

          Text {
            anchors.centerIn: parent
            text: cell.modelData.icon ?? ""
            color: Theme.primary
            font.pixelSize: Theme.sfs(14)
            font.family: Theme.monoFamily
          }
        }

        ColumnLayout {
          Layout.fillWidth: true
          Layout.minimumWidth: 0
          Layout.alignment: Qt.AlignVCenter
          spacing: 1

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: cell.modelData.key
            color: Theme.subtext
            font.pixelSize: Theme.sfs(10)
            font.family: Theme.fontFamily
          }
          Text {
            Layout.fillWidth: true
            text: cell.modelData.value ?? ""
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
