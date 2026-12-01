import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../COMMON"
import "../Services/Lang"

RowLayout {
  id: root

  property string current: "corners"
  property bool shown: true

  signal picked(string value)

  readonly property int thick: Math.round(4 + Math.min(1, Theme.frameThickness / 60) * 12)
  readonly property int curve: Math.round(6 + (Math.max(10, Math.min(60, Theme.frameCurveRadius)) - 10) / 50 * 14)
  readonly property int cornerSize: 22
  readonly property color markColor: "#EF4444"

  Layout.fillWidth: true
  spacing: 12

  Repeater {
    model: [
      { value: "corners", nameKey: "advFrameStyleCorners", subKey: "advFrameCornersSub" },
      { value: "curved",  nameKey: "advFrameStyleCurved",  subKey: "advFrameFullSub" }
    ]

    delegate: SkinRect {
      id: card
      required property var modelData

      readonly property bool active: card.modelData.value === root.current
      readonly property bool full: card.modelData.value === "curved"

      Layout.fillWidth: true
      Layout.preferredWidth: 1
      Layout.alignment: Qt.AlignTop
      implicitHeight: col.implicitHeight + 24
      radius: Theme.rad(Theme.cozy ? 4 : 14)
      color: Theme.bg
      inkColor: card.active ? Theme.primary : Theme.ink
      border.width: card.active ? 2 : 1
      border.color: card.active ? Theme.primary : (area.containsMouse ? Theme.withAlpha(Theme.primary, 0.5) : Theme.divider)
      Behavior on border.color { ColorAnimation { duration: Theme.animDuration(150) } }

      ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
        spacing: 10

        Rectangle {
          id: desk
          Layout.fillWidth: true
          Layout.preferredHeight: 96
          radius: Theme.rad(Theme.cozy ? 2 : 8)
          clip: true
          opacity: root.shown ? 1 : 0.45
          border.width: 1
          border.color: Theme.divider
          gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0; color: Theme.surfaceHigh }
            GradientStop { position: 1; color: Theme.surface }
          }

          Rectangle {
            x: desk.width * 0.26
            y: desk.height * 0.3
            width: desk.width * 0.48
            height: desk.height * 0.42
            radius: Theme.rad(6)
            color: Theme.withAlpha(Theme.text, 0.1)
          }

          Repeater {
            model: card.full ? 0 : 4

            delegate: Shape {
              required property int index

              width: root.cornerSize
              height: root.cornerSize
              x: (index === 1 || index === 2) ? desk.width - width : 0
              y: (index === 2 || index === 3) ? desk.height - height : 0
              rotation: index * 90
              transformOrigin: Item.Center
              layer.enabled: true
              layer.samples: 4

              ShapePath {
                fillColor: root.markColor
                strokeColor: "transparent"
                startX: 0
                startY: 0
                PathLine { x: root.cornerSize; y: 0 }
                PathArc {
                  x: 0
                  y: root.cornerSize
                  radiusX: root.cornerSize
                  radiusY: root.cornerSize
                  direction: PathArc.Counterclockwise
                }
                PathLine { x: 0; y: 0 }
              }
            }
          }

          Shape {
            visible: card.full
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 4

            ShapePath {
              fillRule: ShapePath.OddEvenFill
              fillColor: root.markColor
              strokeColor: "transparent"
              startX: 0
              startY: 0
              PathLine { x: desk.width; y: 0 }
              PathLine { x: desk.width; y: desk.height }
              PathLine { x: 0; y: desk.height }
              PathLine { x: 0; y: 0 }
              PathMove { x: root.thick + root.curve; y: root.thick }
              PathLine { x: desk.width - root.thick - root.curve; y: root.thick }
              PathArc { x: desk.width - root.thick; y: root.thick + root.curve; radiusX: root.curve; radiusY: root.curve }
              PathLine { x: desk.width - root.thick; y: desk.height - root.thick - root.curve }
              PathArc { x: desk.width - root.thick - root.curve; y: desk.height - root.thick; radiusX: root.curve; radiusY: root.curve }
              PathLine { x: root.thick + root.curve; y: desk.height - root.thick }
              PathArc { x: root.thick; y: desk.height - root.thick - root.curve; radiusX: root.curve; radiusY: root.curve }
              PathLine { x: root.thick; y: root.thick + root.curve }
              PathArc { x: root.thick + root.curve; y: root.thick; radiusX: root.curve; radiusY: root.curve }
            }
          }
        }

        RowLayout {
          Layout.fillWidth: true
          spacing: 6

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: Translations.t(card.modelData.nameKey)
            color: card.active ? Theme.primary : Theme.text
            font.bold: true
            font.pixelSize: Theme.sfs(12)
            font.family: Theme.fontFamily
          }
          Rectangle {
            visible: card.active
            Layout.preferredWidth: 18
            Layout.preferredHeight: 18
            radius: Theme.rad(9)
            color: Theme.primary

            Text {
              anchors.centerIn: parent
              text: "󰄬"
              color: Theme.textOnPrimary
              font.pixelSize: 11
              font.family: Theme.monoFamily
            }
          }
        }

        Text {
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          text: Translations.t(card.modelData.subKey)
          color: Theme.subtext
          font.pixelSize: Theme.sfs(10)
          font.family: Theme.fontFamily
        }
      }

      MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked(card.modelData.value)
      }
    }
  }
}
