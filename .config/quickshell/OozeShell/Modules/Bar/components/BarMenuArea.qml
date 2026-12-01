// BarMenuArea — zona de clic derecho del fondo de una isla: abre el menú de la barra.

import QtQuick

MouseArea {
  id: area

  property var host: null

  anchors.fill: parent
  acceptedButtons: Qt.RightButton

  onClicked: mouse => area.host.openContextMenu("", area, mouse.x, mouse.y)
}
