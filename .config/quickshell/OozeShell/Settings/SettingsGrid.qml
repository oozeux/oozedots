import QtQuick
import QtQuick.Layouts
import "../COMMON"

GridLayout {
  id: grid

  property int minColumnWidth: 400

  readonly property int cols: Math.max(1, Math.min(2, Math.floor((grid.width + grid.columnSpacing) / (grid.minColumnWidth + grid.columnSpacing))))

  Layout.fillWidth: true
  columns: grid.cols
  columnSpacing: 14
  rowSpacing: 14
  uniformCellWidths: true
}
