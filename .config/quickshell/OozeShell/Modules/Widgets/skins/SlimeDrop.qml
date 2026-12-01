// SlimeDrop — gota de slime colgante (cuello fino y bulbo)

import QtQuick
import QtQuick.Shapes

Item {
  id: root

  property color color: "white"
  property real len: 20
  property real wr: 8
  property real nw: 3
  property real br: 5

  width: root.wr * 2
  height: Math.max(root.len, root.br * 3.4)

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: "transparent"
      fillColor: root.color
      PathSvg {
        path: {
          const L = root.height, w = root.wr, c = root.wr, n = root.nw, b = root.br
          return "M 0 0 C " + w * 0.55 + " 0 " + (c - n * 1.15) + " " + L * 0.18 + " " + (c - n) + " " + L * 0.4
            + " C " + (c - n * 0.9) + " " + L * 0.62 + " " + (c - b) + " " + (L - b * 2.2) + " " + (c - b) + " " + (L - b)
            + " A " + b + " " + b + " 0 0 0 " + (c + b) + " " + (L - b)
            + " C " + (c + b) + " " + (L - b * 2.2) + " " + (c + n * 0.9) + " " + L * 0.62 + " " + (c + n) + " " + L * 0.4
            + " C " + (c + n * 1.15) + " " + L * 0.18 + " " + (2 * w - w * 0.55) + " 0 " + (2 * w) + " 0 Z"
        }
      }
    }
  }

  Rectangle {
    x: root.wr - root.br * 0.7; y: root.height - root.br * 1.9
    width: root.br * 0.5; height: root.br * 0.9; radius: width / 2
    color: Qt.rgba(1, 1, 1, 0.22)
  }
}
