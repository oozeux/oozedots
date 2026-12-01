// RingGauge

import QtQuick
import QtQuick.Shapes
import "../../../COMMON"

Item {
  id: root
  property real value: 0
  property bool ok: true
  property color tone: Theme.primary
  property real sweep: 270
  property real stroke: Math.max(4, Math.round(Math.min(width, height) * 0.1))
  property real shown: root.ok ? root.value : 0
  Behavior on shown { NumberAnimation { duration: Theme.animDuration(450); easing.type: Easing.OutCubic } }

  readonly property real size: Math.max(16, Math.min(root.width, root.height))
  readonly property real start: 90 + (360 - root.sweep) / 2

  Shape {
    anchors.centerIn: parent
    width: root.size; height: root.size
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Qt.alpha(root.tone, 0.18)
      strokeWidth: root.stroke
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: root.size / 2; centerY: root.size / 2
        radiusX: (root.size - root.stroke) / 2; radiusY: (root.size - root.stroke) / 2
        startAngle: root.start; sweepAngle: root.sweep
      }
    }
    ShapePath {
      strokeColor: root.shown > 0.004 ? root.tone : "transparent"
      strokeWidth: root.stroke
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: root.size / 2; centerY: root.size / 2
        radiusX: (root.size - root.stroke) / 2; radiusY: (root.size - root.stroke) / 2
        startAngle: root.start; sweepAngle: root.sweep * Math.max(0, Math.min(1, root.shown))
      }
    }
  }
}
