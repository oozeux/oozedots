import QtQuick
import QtQuick.Layouts
import "../COMMON"

RowLayout {
  id: root

  property int level: -1
  property int count: 5
  property var names: []
  property bool showNames: true

  signal picked(int index)

  Layout.fillWidth: true
  spacing: 8

  Repeater {
    model: root.count

    delegate: SkinRect {
      id: seg
      required property int index

      readonly property bool current: root.level === seg.index

      Layout.fillWidth: true
      Layout.preferredWidth: 1
      Layout.preferredHeight: root.showNames ? 78 : 54
      radius: Theme.rad(Theme.cozy ? 4 : 12)
      color: seg.current ? Theme.withAlpha(Theme.primary, 0.16)
           : (area.containsMouse ? Theme.surfaceHigh : Theme.bg)
      inkColor: seg.current ? Theme.primary : Theme.ink
      border.width: seg.current ? 2 : 1
      border.color: seg.current ? Theme.primary : Theme.divider
      Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }
      Behavior on border.color { ColorAnimation { duration: Theme.animDuration(150) } }

      ColumnLayout {
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 6 }
        spacing: 4

        Item {
          Layout.alignment: Qt.AlignHCenter
          Layout.preferredWidth: glyph.implicitWidth
          Layout.preferredHeight: 30

          Text {
            id: glyph
            anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
            text: "Aa"
            color: seg.current ? Theme.primary : Theme.text
            font.pixelSize: Math.round(11 + seg.index * 14 / Math.max(1, root.count - 1))
            font.bold: true
            font.family: Theme.fontFamily
            Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }
          }
        }

        Text {
          visible: root.showNames
          Layout.fillWidth: true
          horizontalAlignment: Text.AlignHCenter
          elide: Text.ElideRight
          text: root.names[seg.index] ?? ""
          color: seg.current ? Theme.primary : Theme.subtext
          font.bold: seg.current
          font.pixelSize: Theme.sfs(10)
          font.family: Theme.fontFamily
          Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }
        }
      }

      MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked(seg.index)
      }
    }
  }
}
