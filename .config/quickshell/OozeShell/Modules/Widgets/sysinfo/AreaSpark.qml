// AreaSpark

import QtQuick
import QtQuick.Shapes
import "../../../COMMON"

Item {
  id: root
  property var hist: []
  property int maxN: 40
  property color tone: Theme.primary
  clip: true

  readonly property var pts: {
    const n = root.hist.length
    const out = []
    if (n < 2 || root.width <= 0 || root.height <= 0) return out
    const step = root.width / (root.maxN - 1)
    for (let i = 0; i < n; i++) {
      const x = root.width - (n - 1 - i) * step
      out.push(Qt.point(x, 2 + (root.height - 4) * (1 - Math.max(0, Math.min(1, root.hist[i])))))
    }
    return out
  }
  readonly property var area: {
    const p = root.pts
    if (p.length < 2) return []
    return [Qt.point(p[0].x, root.height)].concat(p).concat([Qt.point(p[p.length - 1].x, root.height)])
  }

  Shape {
    anchors.fill: parent
    ShapePath {
      strokeColor: "transparent"
      fillGradient: LinearGradient {
        x1: 0; y1: 0; x2: 0; y2: root.height
        GradientStop { position: 0; color: Qt.alpha(root.tone, 0.55) }
        GradientStop { position: 1; color: Qt.alpha(root.tone, 0.05) }
      }
      PathPolyline { path: root.area }
    }
    ShapePath {
      strokeColor: Qt.alpha(root.tone, 0.9)
      strokeWidth: 1.5
      fillColor: "transparent"
      joinStyle: ShapePath.RoundJoin
      PathPolyline { path: root.pts }
    }
  }
}
