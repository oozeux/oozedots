import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import "../COMMON"
import "../Services/Lang"

Item {
  id: root

  readonly property string pos: Theme.barPosition
  readonly property bool vertical: root.pos === "left" || root.pos === "right"
  readonly property bool floating: Theme.barFloatingPref
  readonly property bool islands: Theme.islandsPref
  readonly property int thick: 18
  readonly property int gap: root.floating ? 9 : 0
  readonly property string hoverSide: topZone.containsMouse ? "top"
    : (bottomZone.containsMouse ? "bottom"
    : (leftZone.containsMouse ? "left"
    : (rightZone.containsMouse ? "right" : "")))

  Layout.fillWidth: true
  Layout.preferredHeight: Math.max(150, Math.min(230, root.width * 0.46))
  implicitHeight: Layout.preferredHeight

  Rectangle {
    id: bezel
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.top: parent.top
    height: parent.height - 26
    width: Math.min(parent.width, height * 1.7)
    radius: Theme.rad(14)
    color: Theme.bg
    border.width: 2
    border.color: Theme.divider

    Rectangle {
      id: screenMask
      anchors { fill: parent; margins: 7 }
      radius: Theme.rad(9)
      visible: false
      layer.enabled: true
    }

    Rectangle {
      id: screen
      anchors { fill: parent; margins: 7 }
      radius: Theme.rad(9)
      layer.enabled: true
      layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: screenMask
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
      }
      gradient: Gradient {
        orientation: Gradient.Vertical
        GradientStop { position: 0; color: Theme.withAlpha(Theme.primary, 0.38) }
        GradientStop { position: 1; color: Theme.surface }
      }

      Rectangle {
        x: screen.width * 0.22
        y: screen.height * 0.28
        width: screen.width * 0.5
        height: screen.height * 0.46
        radius: Theme.rad(8)
        color: Theme.withAlpha(Theme.bg, 0.78)
        border.width: 1
        border.color: Theme.withAlpha(Theme.text, 0.12)

        Rectangle {
          x: 10; y: 10
          width: parent.width * 0.4; height: 5
          radius: Theme.rad(3)
          color: Theme.withAlpha(Theme.text, 0.3)
        }
        Rectangle {
          x: 10; y: 22
          width: parent.width * 0.62; height: 5
          radius: Theme.rad(3)
          color: Theme.withAlpha(Theme.text, 0.16)
        }
      }

      Item {
        id: bar

        x: root.pos === "right" ? screen.width - root.thick - root.gap : root.gap
        y: root.pos === "bottom" ? screen.height - root.thick - root.gap : root.gap
        width: root.vertical ? root.thick : screen.width - root.gap * 2
        height: root.vertical ? screen.height - root.gap * 2 : root.thick

        Behavior on x { NumberAnimation { duration: Theme.animDuration(240); easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: Theme.animDuration(240); easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: Theme.animDuration(240); easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: Theme.animDuration(240); easing.type: Easing.OutCubic } }

        Rectangle {
          anchors.fill: parent
          visible: !root.islands
          radius: Theme.rad(root.floating ? 7 : 0)
          color: Theme.bg
          border.width: root.floating ? 1 : 0
          border.color: Theme.withAlpha(Theme.text, 0.14)
        }

        Repeater {
          model: 3

          delegate: Rectangle {
            id: grp
            required property int index

            readonly property int len: grp.index === 1 ? 40 : 52
            readonly property int cross: root.thick - 4
            readonly property real mainTotal: root.vertical ? bar.height : bar.width
            readonly property real mainPos: grp.index === 0 ? 6
              : (grp.index === 1 ? (grp.mainTotal - grp.len) / 2 : grp.mainTotal - grp.len - 6)

            x: root.vertical ? (bar.width - grp.cross) / 2 : grp.mainPos
            y: root.vertical ? grp.mainPos : (bar.height - grp.cross) / 2
            width: root.vertical ? grp.cross : grp.len
            height: root.vertical ? grp.len : grp.cross
            radius: Theme.rad(grp.cross / 2)
            color: root.islands ? Theme.bg : "transparent"
            border.width: root.islands ? 1 : 0
            border.color: Theme.withAlpha(Theme.text, 0.14)

            Behavior on x { NumberAnimation { duration: Theme.animDuration(240); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.animDuration(240); easing.type: Easing.OutCubic } }
            Behavior on width { NumberAnimation { duration: Theme.animDuration(240); easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: Theme.animDuration(240); easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.animDuration(200) } }

            Grid {
              anchors.centerIn: parent
              columns: root.vertical ? 1 : 4
              spacing: 4

              Repeater {
                model: grp.index === 1 ? 2 : 4

                delegate: Rectangle {
                  required property int index
                  width: grp.index === 1 && index === 0 ? 14 : 6
                  height: 6
                  radius: Theme.rad(3)
                  color: (grp.index === 0 && index === 0) ? Theme.primary
                       : (grp.index === 2 && index === 3) ? Theme.primary
                       : Theme.withAlpha(Theme.text, 0.42)
                }
              }
            }
          }
        }
      }

      Repeater {
        model: [
          { side: "top" }, { side: "bottom" }, { side: "left" }, { side: "right" }
        ]

        delegate: Rectangle {
          required property var modelData
          readonly property bool hot: root.hoverSide === modelData.side
          readonly property bool vert: modelData.side === "left" || modelData.side === "right"

          x: modelData.side === "right" ? screen.width - width : 0
          y: modelData.side === "bottom" ? screen.height - height : 0
          width: vert ? 26 : screen.width
          height: vert ? screen.height : 26
          color: Theme.withAlpha(Theme.primary, hot && root.pos !== modelData.side ? 0.22 : 0)
          Behavior on color { ColorAnimation { duration: Theme.animDuration(120) } }
        }
      }

      MouseArea {
        id: topZone
        x: 0; y: 0
        width: screen.width; height: 26
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Theme.setBarPosition("top")
      }
      MouseArea {
        id: bottomZone
        x: 0; y: screen.height - 26
        width: screen.width; height: 26
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Theme.setBarPosition("bottom")
      }
      MouseArea {
        id: leftZone
        x: 0; y: 26
        width: 26; height: screen.height - 52
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Theme.setBarPosition("left")
      }
      MouseArea {
        id: rightZone
        x: screen.width - 26; y: 26
        width: 26; height: screen.height - 52
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: Theme.setBarPosition("right")
      }
    }
  }

  Text {
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
    text: Translations.t("barPreviewClick")
    color: Theme.subtext
    font.pixelSize: Theme.sfs(10)
    font.family: Theme.fontFamily
  }
}
