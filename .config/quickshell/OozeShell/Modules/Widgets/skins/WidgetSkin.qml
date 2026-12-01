// WidgetSkin — marcos compartidos: glass · checker · tech · drip · cat

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../../../COMMON"
import ".."

Item {
  id: root

  property string kind: "glass"
  property Item host: null
  property color tone: root.host ? root.host.colorAccent : Theme.primary
  readonly property color paper: root.host ? root.host.colorBg : Theme.bg
  readonly property color line: root.host ? root.host.colorBorder : root.tone
  property real alpha: 0.78
  property bool blur: true
  property int seed: 7

  // ─── Geometría ───
  readonly property real ear: root.kind === "cat" ? Math.round(root.height * 0.28) : 0
  readonly property real drop: root.kind === "drip" ? Math.round(root.height * 0.34) : 0
  readonly property real wave: root.kind === "drip" ? Math.round(root.height * 0.055) : 0
  readonly property real insetX: root.kind === "drip" ? Math.round(root.height * 0.07) : (root.kind === "tech" ? Math.round(root.height * 0.1) : 0)
  readonly property real bodyY: root.ear + root.wave
  readonly property real bodyH: Math.max(1, root.height - root.ear - root.drop - root.wave)
  readonly property real corner: Theme.rad(Math.min(root.bodyH * (root.kind === "cat" ? 0.4 : (root.kind === "checker" ? 0.22 : 0.5)), root.kind === "glass" ? 999 : 60))

  readonly property rect inner: Qt.rect(root.insetX, root.bodyY, Math.max(1, root.width - 2 * root.insetX), root.bodyH)

  Component.onCompleted: {
    let p = root.parent
    while (p && p.isWidgetBase !== true) p = p.parent
    root.host = p
  }

  // ─── Colores ───
  function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }
  readonly property real fillAlpha: root.kind === "drip" ? Math.max(0.88, root.alpha) : root.alpha
  readonly property color fillTop: root.kind === "drip" ? Qt.alpha(root.mix(root.paper, root.tone, 0.3), root.fillAlpha) : Qt.alpha(root.mix(root.paper, root.tone, 0.14), root.fillAlpha)
  readonly property color fillBot: root.kind === "drip" ? Qt.alpha(root.mix(root.paper, root.tone, 0.1), root.fillAlpha) : Qt.alpha(root.mix(root.paper, root.tone, 0.04), root.fillAlpha)
  readonly property color edge: root.kind === "drip" ? Qt.alpha(root.mix(root.line, Qt.rgba(1, 1, 1, 1), 0.12), 0.85) : Qt.alpha(root.mix(root.line, Qt.rgba(1, 1, 1, 1), 0.1), 0.65)
  readonly property color shine: Qt.rgba(1, 1, 1, root.kind === "drip" ? 0.16 : 0.14)

  // ─── Rutas ───
  function rnd(i) {
    const x = Math.sin((i + 1) * 12.9898 + root.seed * 78.233) * 43758.5453
    return x - Math.floor(x)
  }

  function techPath(inset) {
    const w = root.width - 2 * root.insetX, h = root.height
    const c = Math.min(h * 0.3, 30), n = c * 0.5, i = inset
    const x0 = root.insetX + i, x1 = root.insetX + w - i, y0 = i, y1 = h - i
    return "M " + (x0 + c) + " " + y0 + " L " + (x1 - n) + " " + y0 + " L " + x1 + " " + (y0 + n)
      + " L " + x1 + " " + (y1 - c) + " L " + (x1 - c) + " " + y1 + " L " + (x0 + n) + " " + y1
      + " L " + x0 + " " + (y1 - n) + " L " + x0 + " " + (y0 + c) + " Z"
  }

  readonly property var dripSpec: {
    if (root.kind !== "drip" || root.width <= 0) return []
    const W = root.width, H = root.height
    const k = Math.max(2, Math.min(6, Math.round(W / 115)))
    const R = Math.min(root.bodyH * 0.38, 46)
    const out = []
    for (let j = 0; j < k; j++) {
      const big = root.rnd(70 + j) > 0.5
      const br = H * (big ? 0.062 : 0.048)
      const L = Math.max(br * 3.4, root.drop * (big ? 0.95 : 0.5 + 0.3 * root.rnd(60 + j)))
      out.push({ x: R * 1.2 + (W - R * 2.4) * ((j + 0.2 + 0.6 * root.rnd(40 + j)) / k),
                 L: L, wr: H * (big ? 0.115 : 0.085), nw: H * (big ? 0.042 : 0.03), br: br })
    }
    out.sort((a, b) => a.x - b.x)
    return out
  }

  function dripPath() {
    const W = root.width, top = root.wave, B = root.wave + root.bodyH, H = root.height
    const R = Math.min(root.bodyH * 0.38, 46)
    let d = "M 0 " + (top + R) + " Q 0 " + top + " " + R + " " + top
    const seg = Math.max(4, Math.round(W / 60))
    let px = R, py = top
    for (let i = 1; i <= seg; i++) {
      const nx = R + (W - 2 * R) * i / seg
      const ny = i === seg ? top : Math.max(0, top - root.wave * (0.1 + 1.0 * root.rnd(i)) + root.wave * 0.35)
      const mx = (px + nx) / 2
      d += " C " + mx + " " + py + " " + mx + " " + ny + " " + nx + " " + ny
      px = nx; py = ny
    }
    d += " Q " + W + " " + top + " " + W + " " + (top + R)
    d += " L " + W + " " + (B - R) + " Q " + W + " " + B + " " + (W - R) + " " + B
    let cx = W - R
    const sp = root.dripSpec
    for (let j = sp.length - 1; j >= 0; j--) {
      const q = sp[j], x1 = q.x + q.wr
      const sag = H * 0.035 * root.rnd(90 + j)
      d += " C " + (cx - (cx - x1) * 0.3) + " " + (B + sag) + " " + (cx - (cx - x1) * 0.7) + " " + (B + sag) + " " + x1 + " " + B
      d += " C " + (q.x + q.wr * 0.45) + " " + B + " " + (q.x + q.nw * 1.15) + " " + (B + q.L * 0.18) + " " + (q.x + q.nw) + " " + (B + q.L * 0.4)
      d += " C " + (q.x + q.nw * 0.9) + " " + (B + q.L * 0.62) + " " + (q.x + q.br) + " " + (B + q.L - q.br * 2.2) + " " + (q.x + q.br) + " " + (B + q.L - q.br)
      d += " A " + q.br + " " + q.br + " 0 0 1 " + (q.x - q.br) + " " + (B + q.L - q.br)
      d += " C " + (q.x - q.br) + " " + (B + q.L - q.br * 2.2) + " " + (q.x - q.nw * 0.9) + " " + (B + q.L * 0.62) + " " + (q.x - q.nw) + " " + (B + q.L * 0.4)
      d += " C " + (q.x - q.nw * 1.15) + " " + (B + q.L * 0.18) + " " + (q.x - q.wr * 0.45) + " " + B + " " + (q.x - q.wr) + " " + B
      cx = q.x - q.wr
    }
    d += " C " + (cx - (cx - R) * 0.3) + " " + (B + H * 0.02) + " " + (cx - (cx - R) * 0.7) + " " + (B + H * 0.02) + " " + R + " " + B
    d += " Q 0 " + B + " 0 " + (B - R) + " Z"
    return d
  }

  function catPath() {
    const W = root.width, y0 = root.ear, H = root.height
    const R = Math.min(root.bodyH * 0.4, 48)
    const eb = Math.max(18, Math.min(W * 0.14, root.ear * 1.9))
    const a0 = R * 0.45, a1 = W - R * 0.45 - eb
    let d = "M 0 " + (y0 + R) + " Q 0 " + y0 + " " + R + " " + y0
    d += " L " + a0 + " " + y0 + " L " + (a0 + eb * 0.2) + " " + (root.ear * 0.14)
      + " Q " + (a0 + eb * 0.27) + " 0 " + (a0 + eb * 0.36) + " " + (root.ear * 0.1)
      + " L " + (a0 + eb) + " " + y0
    d += " L " + a1 + " " + y0 + " L " + (a1 + eb * 0.64) + " " + (root.ear * 0.1)
      + " Q " + (a1 + eb * 0.73) + " 0 " + (a1 + eb * 0.8) + " " + (root.ear * 0.14)
      + " L " + (a1 + eb) + " " + y0
    d += " L " + (W - R) + " " + y0 + " Q " + W + " " + y0 + " " + W + " " + (y0 + R)
    d += " L " + W + " " + (H - R) + " Q " + W + " " + H + " " + (W - R) + " " + H
      + " L " + R + " " + H + " Q 0 " + H + " 0 " + (H - R) + " Z"
    return d
  }

  readonly property string outline: root.kind === "tech" ? root.techPath(1)
    : (root.kind === "drip" ? root.dripPath() : (root.kind === "cat" ? root.catPath() : ""))
  readonly property bool shaped: root.outline !== ""

  // ─── Blur ───
  WidgetBlur {
    x: root.inner.x; y: root.inner.y
    width: root.inner.width; height: root.inner.height
    radius: root.corner
    allowed: root.blur
  }

  // ─── Glass / Checker ───
  Rectangle {
    visible: !root.shaped
    anchors.fill: parent
    radius: root.corner
    gradient: Gradient {
      GradientStop { position: 0; color: root.fillTop }
      GradientStop { position: 1; color: root.fillBot }
    }
    border.width: 1
    border.color: root.edge
    Rectangle {
      anchors { fill: parent; margins: 2 }
      radius: Math.max(0, root.corner - 2)
      color: "transparent"
      border.width: 1
      border.color: root.shine
    }
  }

  // ─── Checker ───
  Item {
    id: ck
    visible: root.kind === "checker"
    anchors.fill: parent
    readonly property real cell: Math.max(6, Math.round(root.height * 0.11))
    readonly property int cols: 8
    readonly property int rows: 8
    layer.enabled: root.kind === "checker"
    layer.effect: MultiEffect {
      maskEnabled: true
      maskSource: ckMask
      maskThresholdMin: 0.5
      maskSpreadAtMin: 1.0
    }
    Repeater {
      model: root.kind === "checker" ? 64 : 0
      delegate: Rectangle {
        required property int index
        readonly property int cx: index % ck.cols
        readonly property int cy: Math.floor(index / ck.cols)
        visible: (cx + cy) % 2 === 0 && cx + cy < 8
        x: cx * ck.cell; y: cy * ck.cell
        width: ck.cell; height: ck.cell
        color: Qt.alpha(root.tone, 0.06 + Math.max(0, 0.7 - 0.1 * (cx + cy)))
      }
    }
  }
  Item {
    id: ckMask
    anchors.fill: parent
    visible: false
    layer.enabled: root.kind === "checker"
    Rectangle { anchors.fill: parent; radius: root.corner; color: "black" }
  }

  // ─── Silueta (tech · drip · cat) ───
  Shape {
    visible: root.shaped
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: root.edge
      strokeWidth: root.kind === "drip" ? 2 : 1.4
      joinStyle: ShapePath.RoundJoin
      fillGradient: LinearGradient {
        x1: 0; y1: 0; x2: 0; y2: root.height
        GradientStop { position: 0; color: root.fillTop }
        GradientStop { position: 1; color: root.fillBot }
      }
      PathSvg { path: root.outline }
    }
  }

  // ─── Detalles tech ───
  Shape {
    visible: root.kind === "tech"
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Qt.alpha(root.tone, 0.35)
      strokeWidth: 1
      fillColor: "transparent"
      PathSvg { path: root.kind === "tech" ? root.techPath(5) : "" }
    }
    ShapePath {
      strokeColor: "transparent"
      fillColor: Qt.alpha(root.tone, 0.85)
      PathSvg {
        path: {
          if (root.kind !== "tech") return ""
          const x1 = root.width - root.insetX, c = Math.min(root.height * 0.3, 30), n = c * 0.5, s = Math.max(3, root.height * 0.05)
          let d = ""
          for (let i = 0; i < 3; i++) {
            const o = i * s * 1.9
            d += "M " + (x1 - n - c * 0.9 - o) + " 0 L " + (x1 - n - c * 0.9 - o + s) + " 0 L " + (x1 - n - c * 0.9 - o + s - n) + " " + n
              + " L " + (x1 - n - c * 0.9 - o - n) + " " + n + " Z "
          }
          const x0 = root.insetX
          for (let j = 0; j < 3; j++) {
            const o2 = j * s * 1.9
            d += "M " + (x0 + n + c * 0.9 + o2) + " " + root.height + " L " + (x0 + n + c * 0.9 + o2 + s) + " " + root.height
              + " L " + (x0 + n + c * 0.9 + o2 + s + n) + " " + (root.height - n) + " L " + (x0 + n + c * 0.9 + o2 + n) + " " + (root.height - n) + " Z "
          }
          return d
        }
      }
    }
  }

  // ─── Brillos (drip) ───
  Repeater {
    model: root.dripSpec
    delegate: Rectangle {
      required property var modelData
      x: modelData.x - modelData.br * 0.55
      y: root.wave + root.bodyH + modelData.L - modelData.br * 2.0
      width: modelData.br * 0.55; height: modelData.br * 1.0
      radius: width / 2
      color: root.shine
    }
  }
}
