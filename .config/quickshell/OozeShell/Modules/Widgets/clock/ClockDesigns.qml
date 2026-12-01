// ClockDesigns — stack · stacked · stackcard · stackorbit · stackpills · thinstack · orbit · ghost · drip · tilt · flip · flipdigits · thin · gradient · island · pixeldigits · cloud · wavecard

import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import QtQuick.Layouts
import ".."
import "../../../COMMON"

Item {
  id: root

  property string variant: "stack"
  property date now: new Date()
  property bool h24: true
  property bool showSeconds: false
  property bool showDate: true
  property string family: Theme.fontFamily
  property var loc: Qt.locale()
  property bool showBg: true
  property real bgAlpha: 0.6
  property string customFamily: ""
  property color tone: Theme.primary
  property color ink: Theme.text
  property color paper: Theme.bg
  property color inkSub: Theme.subtext

  // ─── Datos ───
  function two(n) { return n < 10 ? "0" + n : String(n) }
  readonly property int hr: root.now.getHours()
  readonly property string hh: root.two(root.h24 ? root.hr : (root.hr % 12 || 12))
  readonly property string mm: root.two(root.now.getMinutes())
  readonly property string ss: root.two(root.now.getSeconds())
  readonly property string ap: root.h24 ? "" : (root.hr >= 12 ? "PM" : "AM")
  readonly property string dow: root.loc.toString(root.now, "ddd")
  readonly property string mon: root.loc.toString(root.now, "MMM")
  readonly property string dnum: root.loc.toString(root.now, "d")
  readonly property string dateLine: root.dow + ", " + root.mon + " " + root.dnum
  readonly property string tracked: (root.dow + " • " + root.mon + " " + root.dnum).toUpperCase()
  readonly property real rawProgress: root.showSeconds ? root.now.getSeconds() / 60 : (root.now.getMinutes() * 60 + root.now.getSeconds()) / 3600
  property real secProgress: 0
  property bool wrap: false
  onRawProgressChanged: {
    root.wrap = root.rawProgress < root.secProgress
    root.secProgress = root.rawProgress
  }
  Behavior on secProgress {
    enabled: root.animated && !root.wrap
    NumberAnimation { duration: root.showSeconds ? 1000 : 60000; easing.type: Easing.Linear }
  }

  // ─── Tonos ───
  readonly property color light: Qt.lighter(root.tone, 1.75)
  readonly property color dark: Qt.darker(root.tone, 2.2)
  readonly property real u: Math.min(root.height, root.width / (root.showDate ? 2.2 : 1.45))
  readonly property string heavy: root.customFamily !== "" ? root.customFamily : Theme.pickInstalled(["Fredoka", "Baloo 2", "Nunito", "M PLUS Rounded 1c"], root.family)
  readonly property color pillInk: Qt.darker(root.tone, 3.4)

  function mix(a, b, t) { return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1) }

  // ─── Piezas ───
  readonly property bool animated: !Theme.shellPerf && root.visible

  component T: WidgetText {
    id: tx
    property bool pulse: false
    color: root.ink
    font.family: root.family
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    transformOrigin: Item.Center
    renderType: font.pixelSize >= 96 ? Text.CurveRendering : Text.QtRendering
    smooth: true
    onTextChanged: if (tx.pulse && root.animated) tickAnim.restart()
    ParallelAnimation {
      id: tickAnim
      NumberAnimation { target: tx; property: "opacity"; from: 0.15; to: 1; duration: 420; easing.type: Easing.OutCubic }
      NumberAnimation { target: tx; property: "scale"; from: 1.14; to: 1; duration: 420; easing.type: Easing.OutBack }
    }
  }

  component Chip: Rectangle {
    id: chip
    property string text: ""
    property real fill: 0.2
    property real line: 0.4
    property bool solid: false
    property real size: root.u * 0.13
    visible: root.showDate
    implicitWidth: ct.implicitWidth + chip.size * 1.8
    implicitHeight: ct.implicitHeight + chip.size * 1.0
    radius: Theme.rad(Math.min(height / 2, chip.size * 1.15))
    color: chip.solid ? Qt.alpha(root.mix(root.paper, root.tone, 0.3), 0.97) : Qt.alpha(root.mix(root.paper, root.tone, 0.22), 0.92)
    border.width: 1; border.color: chip.solid ? Qt.alpha(root.light, 0.5) : Qt.alpha(root.tone, 0.5)
    layer.enabled: chip.solid && !Theme.shellPerf
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: "black"
      shadowOpacity: 0.5
      shadowBlur: 0.7
      shadowVerticalOffset: 4
    }
    T { id: ct; anchors.centerIn: parent; text: chip.text; color: root.ink; font.pixelSize: Theme.fs(chip.size); horizontalAlignment: Text.AlignHCenter }
  }

  component Spark: WidgetText {
    property real s: root.u * 0.14
    text: "✦"
    color: Qt.alpha(root.light, 0.85)
    font.pixelSize: Theme.fs(s)
  }

  component Glyph: T {
    id: gl
    property real gtop: 0
    TextMetrics { id: tmx; text: gl.text; font: gl.font }
    y: gl.gtop - (gl.baselineOffset + tmx.tightBoundingRect.y)
  }

  component V: Loader {
    required property string name
    active: root.variant === name
    anchors.fill: parent
  }

  component StackDigits: Item {
    id: st
    property real colStep: 0.98
    property real rowStep: 1.16
    property real shift: 0.1
    property real xs: 1
    property int weight: Font.Bold
    property string fam: root.family
    property bool chip: true
    property bool shadow: false
    property real fillW: 0.94
    property real fillH: 0.84
    property var tones: [root.tone, root.light, root.light, root.tone]
    readonly property real reserve: st.chip && root.showDate ? root.u * 0.75 : 0
    TextMetrics { id: ref; text: "0"; font.family: st.fam; font.weight: st.weight; font.pixelSize: Theme.fs(100) }
    readonly property real hRatio: ref.tightBoundingRect.height / 100
    readonly property real aRatio: ref.advanceWidth / 100 * st.xs
    readonly property real availW: st.width * st.fillW - st.reserve
    readonly property real fs: Math.max(8, Math.min(st.height * st.fillH / ((st.rowStep + 1) * st.hRatio), st.availW / ((st.colStep + 1 + st.shift) * st.aRatio)))
    readonly property real gh: st.fs * st.hRatio
    readonly property real adv: st.fs * st.aRatio
    readonly property real gw: st.adv * (st.colStep + 1 + st.shift)
    readonly property real gt: st.gh * (st.rowStep + 1)
    readonly property var digits: [root.hh[0], root.hh[1], root.mm[0], root.mm[1]]
    readonly property var cols: [0, st.colStep, st.shift, st.colStep + st.shift]
    Item {
      id: g
      x: Math.round((st.width - st.gw - st.reserve) / 2)
      y: Math.round((st.height - st.gt) / 2)
      width: st.gw; height: st.gt
      layer.enabled: st.shadow && !Theme.shellPerf
      layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: "black"
        shadowOpacity: 0.45
        shadowBlur: 0.55
        shadowHorizontalOffset: st.fs * 0.02
        shadowVerticalOffset: st.fs * 0.045
      }
      Repeater {
        model: 4
        delegate: Glyph {
          required property int index
          pulse: true
          x: st.cols[index] * st.adv
          gtop: (index > 1 ? st.rowStep * st.gh : 0)
          text: st.digits[index]
          color: st.tones[index]
          font.family: st.fam
          font.weight: st.weight
          font.pixelSize: Theme.fs(st.fs)
          transform: Scale { xScale: st.xs }
                  }
      }
    }
    Chip { visible: st.chip && root.showDate; anchors.left: g.right; anchors.leftMargin: root.u * 0.12; anchors.verticalCenter: g.verticalCenter; text: root.dow + "\n" + root.mon + " " + root.dnum }
  }

  component Tile: Rectangle {
    id: tile
    property string text: ""
    property real fs: root.u * 0.5
    property color ink: root.light
    property bool split: true
    property string label: ""
    readonly property real u: root.u
    radius: Theme.rad(root.u * 0.14)
    gradient: Gradient {
      GradientStop { position: 0; color: Qt.alpha(root.mix(root.paper, root.tone, 0.2), 0.95) }
      GradientStop { position: 1; color: Qt.alpha(root.mix(root.paper, root.tone, 0.08), 0.95) }
    }
    border.width: 1; border.color: Qt.alpha(root.light, 0.35)
    Rectangle { visible: tile.split; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: Qt.rgba(0, 0, 0, 0.3) }
    T {
      pulse: true
      anchors.horizontalCenter: parent.horizontalCenter
      y: tile.label !== "" ? tile.height * 0.22 : (tile.height - height) / 2
      width: tile.width * 0.84; height: tile.height * (tile.label !== "" ? 0.68 : 0.76)
      text: tile.text; font.bold: true; color: tile.ink
      font.pixelSize: Theme.fs(Math.max(8, Math.min(tile.fs, width / (Math.max(1, tile.text.length) * 0.66), height * 0.9)))
    }
    T { visible: tile.label !== ""; x: tile.width * 0.1; y: tile.height * 0.05; text: tile.label; font.pixelSize: Theme.fs(tile.u * 0.1); color: root.inkSub }
  }

  // ─── stack ───
  V { name: "stack"; sourceComponent: StackDigits {} }

  // ─── stacked ───
  V { name: "stacked"; sourceComponent: StackDigits { colStep: 1.02; rowStep: 1.08; shift: 0; weight: Font.Black; fam: root.heavy; shadow: true } }

  // ─── stackcard ───
  V {
    name: "stackcard"
    sourceComponent: Item {
      Row {
        anchors.centerIn: parent
        spacing: root.u * 0.12
        scale: Math.min(1, root.height * 0.9 / height, root.width * 0.92 / width)
        Rectangle {
          id: panel
          anchors.verticalCenter: parent.verticalCenter
          width: root.u * 0.86; height: root.u * 1.2
          radius: Theme.rad(width * 0.22)
          color: Qt.alpha(root.mix(root.paper, root.tone, 0.12), 0.94)
          border.width: Math.max(2, width * 0.025)
          border.color: Qt.alpha(root.light, 0.65)
          StackDigits {
            anchors.fill: parent
            chip: false
            colStep: 1.02; rowStep: 1.08; shift: 0
            weight: Font.Black; fam: root.heavy
            fillW: 0.74; fillH: 0.66
            tones: [Qt.alpha(root.ink, 0.3), root.ink, root.ink, Qt.alpha(root.ink, 0.3)]
          }
        }
        Chip { visible: root.showDate; anchors.verticalCenter: parent.verticalCenter; text: root.dow + "\n" + root.mon + " " + root.dnum }
      }
    }
  }

  // ─── stackorbit ───
  V {
    name: "stackorbit"
    sourceComponent: Item {
      Row {
        anchors.centerIn: parent
        spacing: root.u * 0.1
        scale: Math.min(1, root.height * 0.9 / height, root.width * 0.92 / width)
        Item {
          id: oc
          anchors.verticalCenter: parent.verticalCenter
          width: root.u * 1.1; height: root.u * 1.1
          property real spin: 0
          readonly property real rx: oc.width * 0.5
          readonly property real ry: oc.height * 0.2
          readonly property real tilt: -18
          NumberAnimation on spin { running: root.animated; from: 0; to: 360; duration: 24000; loops: Animation.Infinite }
          Shape {
            anchors.fill: parent
            rotation: oc.tilt
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
              strokeColor: Qt.alpha(root.light, 0.6)
              strokeWidth: 2
              fillColor: "transparent"
              PathAngleArc { centerX: oc.width / 2; centerY: oc.height / 2; radiusX: oc.rx; radiusY: oc.ry; startAngle: 0; sweepAngle: 360 }
            }
          }
          StackDigits {
            anchors.centerIn: parent
            width: oc.width * 0.86; height: oc.height * 0.86
            chip: false
            colStep: 1.02; rowStep: 1.08; shift: 0
            weight: Font.Black; fam: root.heavy; shadow: true
            fillW: 0.9; fillH: 0.8
          }
          Repeater {
            model: 2
            delegate: Rectangle {
              required property int index
              readonly property real a: (oc.spin + index * 180) * Math.PI / 180
              readonly property real px: Math.cos(a) * oc.rx
              readonly property real py: Math.sin(a) * oc.ry
              readonly property real t: oc.tilt * Math.PI / 180
              width: Math.max(6, root.u * 0.05); height: width; radius: width / 2
              color: root.light
              x: oc.width / 2 + px * Math.cos(t) - py * Math.sin(t) - width / 2
              y: oc.height / 2 + px * Math.sin(t) + py * Math.cos(t) - height / 2
            }
          }
        }
        Chip { visible: root.showDate; anchors.verticalCenter: parent.verticalCenter; text: root.dow + "\n" + root.mon + " " + root.dnum }
      }
    }
  }

  // ─── stackpills ───
  V {
    name: "stackpills"
    sourceComponent: Item {
      Row {
        anchors.centerIn: parent
        spacing: root.u * 0.12
        scale: Math.min(1, root.height * 0.9 / height, root.width * 0.92 / width)
        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: root.u * 0.07
          layer.enabled: !Theme.shellPerf
          layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: 0.4
            shadowBlur: 0.6
            shadowVerticalOffset: 5
          }
          Repeater {
            model: [[root.hh, root.tone, 0.5], [root.mm, root.light, 0.62]]
            delegate: Rectangle {
              required property var modelData
              width: root.u * 1.0; height: root.u * modelData[2]
              radius: height / 2
              color: modelData[1]
              T {
                pulse: true
                anchors.centerIn: parent
                width: parent.width * 0.7; height: parent.height * 0.8
                text: modelData[0]
                fontSizeMode: Text.Fit; minimumPixelSize: 8; font.pixelSize: 200
                font.family: root.heavy; font.weight: Font.Black
                color: root.pillInk
              }
            }
          }
        }
        Chip { visible: root.showDate; anchors.verticalCenter: parent.verticalCenter; text: root.dow + "\n" + root.mon + " " + root.dnum }
      }
    }
  }

  // ─── thinstack ───
  V {
    name: "thinstack"
    sourceComponent: Item {
      readonly property real fs: root.u * 0.42
      Row {
        anchors.centerIn: parent
        spacing: root.u * 0.12
        scale: Math.min(1, root.height * 0.88 / height, root.width * 0.92 / width)
        Column {
          anchors.verticalCenter: parent.verticalCenter
          spacing: -fs * 0.16
          T { pulse: true; text: root.hh; font.pixelSize: Theme.fs(fs); font.weight: Font.Thin; color: Qt.lighter(root.light, 1.15) }
          T { pulse: true; text: root.mm; font.pixelSize: Theme.fs(fs); font.weight: Font.Thin; color: Qt.alpha(root.light, 0.85) }
        }
        Chip { visible: root.showDate; anchors.verticalCenter: parent.verticalCenter; text: root.dow + "\n" + root.mon + "\n" + root.dnum + "\n•" }
      }
    }
  }

  // ─── orbit ───
  V {
    name: "orbit"
    sourceComponent: Item {
      readonly property real d: Math.min(root.height * 0.86, root.width * (root.showDate ? 0.46 : 0.9))
      Item {
        id: ring
        x: root.showDate ? Math.round(root.width * 0.06) : Math.round((root.width - width) / 2)
        y: Math.round((root.height - height) / 2)
        width: parent.d; height: parent.d
        RingGauge { anchors.fill: parent; sweep: 360; stroke: 1.5; value: 1; tone: Qt.alpha(root.light, 0.5) }
        RingGauge { anchors.fill: parent; sweep: 360; stroke: 2.5; value: root.secProgress; tone: root.light }
        Rectangle {
          width: Math.max(6, ring.width * 0.07); height: width; radius: width / 2; color: root.ink
          x: ring.width / 2 + Math.sin(root.secProgress * 6.2832) * (ring.width / 2 - 1.25) - width / 2
          y: ring.height / 2 - Math.cos(root.secProgress * 6.2832) * (ring.height / 2 - 1.25) - height / 2
        }
        Column {
          anchors.centerIn: parent; spacing: -ring.height * 0.04
          T { pulse: true; anchors.horizontalCenter: parent.horizontalCenter; text: root.hh; font.pixelSize: Theme.fs(ring.height * 0.27); font.weight: Font.DemiBold; color: Qt.lighter(root.light, 1.2) }
          T { pulse: true; anchors.horizontalCenter: parent.horizontalCenter; text: root.mm; font.pixelSize: Theme.fs(ring.height * 0.27); font.weight: Font.DemiBold; color: Qt.alpha(root.light, 0.8) }
        }
      }
      Rectangle { visible: root.showDate; x: ring.x + ring.width + Math.round(root.width * 0.05); anchors.verticalCenter: parent.verticalCenter; width: 1; height: ring.height * 0.62; color: Theme.divider }
      Column {
        visible: root.showDate
        x: ring.x + ring.width + Math.round(root.width * 0.09); anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        T { text: root.dow + "\n" + root.mon + " " + root.dnum; font.pixelSize: Theme.fs(ring.height * 0.16); color: root.light; horizontalAlignment: Text.AlignLeft }
        T { pulse: true; visible: root.showSeconds; text: ":" + root.ss; font.pixelSize: Theme.fs(ring.height * 0.17); color: root.tone; horizontalAlignment: Text.AlignLeft }
      }
    }
  }

  // ─── ghost ───
  V {
    name: "ghost"
    sourceComponent: Item {
      id: gh
      readonly property real m: Math.min(root.width, root.height) * 0.08
      readonly property real pw: root.width - 2 * gh.m
      readonly property real ph: root.height - 2 * gh.m
      readonly property real aw: gh.pw * (root.showDate ? 0.62 : 0.96)
      T { x: gh.m; y: gh.m + gh.ph * 0.02; width: gh.aw * 0.72; height: gh.ph * 0.68
          pulse: true; text: root.hh; font.bold: true; fontSizeMode: Text.Fit; minimumPixelSize: 8; font.pixelSize: 220
          horizontalAlignment: Text.AlignLeft; verticalAlignment: Text.AlignTop; color: Qt.alpha(root.tone, 0.5) }
      T { x: gh.m + gh.aw * 0.28; y: gh.m + gh.ph * 0.3; width: gh.aw * 0.72; height: gh.ph * 0.66
          pulse: true; text: root.mm; renderType: Text.QtRendering; fontSizeMode: Text.Fit; minimumPixelSize: 8; font.pixelSize: 220
          horizontalAlignment: Text.AlignLeft; verticalAlignment: Text.AlignTop; color: Qt.alpha(root.light, 0.1); style: Text.Outline; styleColor: root.light }
      Rectangle { visible: root.showDate; x: gh.m + gh.aw + gh.pw * 0.03; anchors.verticalCenter: parent.verticalCenter; width: 1; height: gh.ph * 0.5; color: Theme.divider }
      Column {
        visible: root.showDate
        x: gh.m + gh.aw + gh.pw * 0.07; anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        T { text: root.dow + "\n" + root.mon + " " + root.dnum; font.pixelSize: Theme.fs(gh.ph * 0.13); color: root.light; horizontalAlignment: Text.AlignLeft }
        Chip { visible: root.showSeconds; text: ":" + root.ss; size: gh.ph * 0.1 }
      }
    }
  }

  // ─── drip ───
  V {
    name: "drip"
    sourceComponent: Item {
      id: dc
      WidgetSkin { id: dsk; anchors.fill: parent; kind: "drip"; alpha: root.bgAlpha + 0.15; visible: root.showBg }
      Item {
        id: di
        x: dsk.inner.x; y: dsk.inner.y; width: dsk.inner.width; height: dsk.inner.height
        Row {
          anchors.centerIn: parent
          spacing: di.height * 0.18
          scale: Math.min(1, di.width * 0.92 / width, di.height * 0.92 / height)
          T { pulse: true; anchors.verticalCenter: parent.verticalCenter; text: root.hh + ":" + root.mm; font.bold: true; font.pixelSize: Theme.fs(di.height * 0.66); color: root.ink }
          Chip { visible: root.showDate; anchors.verticalCenter: parent.verticalCenter; size: di.height * 0.15; text: root.dow + "\n" + root.mon + " " + root.dnum }
        }
      }
    }
  }

  // ─── tilt ───
  V {
    name: "tilt"
    sourceComponent: Item {
      readonly property real t: root.u * 0.62
      Item {
        id: tg
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round(root.width * 0.06)
        width: parent.t * 2.05; height: parent.t * 1.25
        Tile { x: 0; y: tg.height * 0.1; width: parent.parent.t; height: parent.parent.t; fs: parent.parent.t * 0.55; rotation: -8; split: false; text: root.hh; ink: root.paper; border.color: Qt.alpha(root.light, 0.6)
          gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(root.tone, 1.25) } GradientStop { position: 1; color: root.tone } } }
        Tile { x: parent.parent.t * 1.05; y: tg.height * 0.22; width: parent.parent.t; height: parent.parent.t; fs: parent.parent.t * 0.55; rotation: 5; split: false; text: root.mm }
      }
      Rectangle { visible: root.showDate; x: tg.x + tg.width + Math.round(root.width * 0.04); anchors.verticalCenter: parent.verticalCenter; width: 1; height: root.u * 0.6; color: Theme.divider }
      Chip { visible: root.showDate; x: tg.x + tg.width + Math.round(root.width * 0.08); anchors.verticalCenter: parent.verticalCenter; text: root.dow + "\n" + root.mon + " " + root.dnum }
    }
  }

  // ─── flip ───
  V {
    name: "flip"
    sourceComponent: Item {
      Column {
        anchors.centerIn: parent
        spacing: root.u * 0.06
        scale: Math.min(1, root.height * 0.88 / height, root.width * 0.92 / width)
        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: root.u * 0.08
          Tile { width: root.u * 0.62; height: root.u * 0.66; fs: root.u * 0.34; text: root.hh; label: root.ap }
          Column { anchors.verticalCenter: parent.verticalCenter; spacing: root.u * 0.14
            Repeater { model: 2; delegate: Rectangle { width: root.u * 0.07; height: width; radius: width / 2; color: root.light } } }
          Tile { width: root.u * 0.62; height: root.u * 0.66; fs: root.u * 0.34; text: root.mm }
        }
        Chip { visible: root.showDate; anchors.horizontalCenter: parent.horizontalCenter; text: root.dateLine }
      }
    }
  }

  // ─── flipdigits ───
  V {
    name: "flipdigits"
    sourceComponent: Item {
      Column {
        anchors.centerIn: parent
        spacing: root.u * 0.06
        scale: Math.min(1, root.height * 0.88 / height, root.width * 0.92 / width)
        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          spacing: root.u * 0.05
          Tile { width: root.u * 0.4; height: root.u * 0.62; fs: root.u * 0.34; text: root.hh[0] }
          Tile { width: root.u * 0.4; height: root.u * 0.62; fs: root.u * 0.34; text: root.hh[1] }
          Column { anchors.verticalCenter: parent.verticalCenter; spacing: root.u * 0.12
            Repeater { model: 2; delegate: Rectangle { width: root.u * 0.06; height: width; radius: width / 2; color: root.inkSub } } }
          Tile { width: root.u * 0.4; height: root.u * 0.62; fs: root.u * 0.34; text: root.mm[0] }
          Tile { width: root.u * 0.4; height: root.u * 0.62; fs: root.u * 0.34; text: root.mm[1] }
        }
        Chip { visible: root.showDate; anchors.horizontalCenter: parent.horizontalCenter; text: root.dateLine }
      }
    }
  }

  // ─── thin ───
  V {
    name: "thin"
    sourceComponent: Item {
      id: tn
      readonly property real fs: root.u * 0.46
      readonly property real off: tn.fs * 0.13
      Item {
        id: tb
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.showDate ? -root.height * 0.08 : 0
        width: tr.width; height: tr.height + tn.off
        scale: Math.min(1, root.width * 0.9 / width, root.height * (root.showDate ? 0.6 : 0.8) / height)
        Row {
          id: tr
          T { pulse: true; text: root.hh; font.pixelSize: Theme.fs(tn.fs); font.weight: Font.Thin; color: Qt.lighter(root.light, 1.2) }
          T { y: tn.off / 2; text: ":"; font.pixelSize: Theme.fs(tn.fs); font.weight: Font.Thin; color: Qt.lighter(root.light, 1.2) }
          T { pulse: true; y: tn.off; text: root.mm; font.pixelSize: Theme.fs(tn.fs); font.weight: Font.Thin; color: Qt.lighter(root.light, 1.2) }
          T { visible: root.showSeconds; y: root.u * 0.14 + tn.off; text: ":" + root.ss; font.pixelSize: Theme.fs(root.u * 0.22); font.weight: Font.Light; color: Qt.alpha(root.tone, 0.85) }
        }
      }
      T { visible: root.showDate; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: root.height * 0.1
          text: root.tracked; font.pixelSize: Theme.fs(root.u * 0.12); font.letterSpacing: root.u * 0.03; color: root.light }
    }
  }

  // ─── gradient ───
  V {
    name: "gradient"
    sourceComponent: Item {
      id: gd
      readonly property real fs: root.u * 0.5
      readonly property real off: gd.fs * 0.13
      Item {
        id: gb
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.showDate ? -root.height * 0.08 : 0
        width: gr.width; height: gr.height + gd.off
        scale: Math.min(1, root.width * 0.9 / width, root.height * (root.showDate ? 0.6 : 0.8) / height)
        Row {
          id: gr
          Repeater {
            model: [root.hh[0], root.hh[1], ":", root.mm[0], root.mm[1]]
            delegate: T {
              required property var modelData
              required property int index
              y: index > 2 ? gd.off : (index === 2 ? gd.off / 2 : 0)
              pulse: index !== 2; text: modelData; font.bold: true; font.pixelSize: Theme.fs(gd.fs)
              color: Qt.rgba(root.tone.r + (root.ink.r - root.tone.r) * index / 4 * 0.8, root.tone.g + (root.ink.g - root.tone.g) * index / 4 * 0.8, root.tone.b + (root.ink.b - root.tone.b) * index / 4 * 0.8, 1)
            }
          }
        }
      }
      T { visible: root.showDate; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: root.height * 0.1
          text: root.tracked; font.pixelSize: Theme.fs(root.u * 0.13); font.letterSpacing: root.u * 0.035; color: root.tone }
    }
  }

  // ─── island ───
  V {
    name: "island"
    sourceComponent: Item {
      id: isl
      readonly property real pad: root.height * 0.24
      readonly property real iconW: root.u * 0.4
      readonly property real gap: root.u * 0.16
      readonly property real textX: isl.pad + isl.iconW + isl.gap * 2 + 1
      WidgetSkin { anchors.fill: parent; kind: "glass"; alpha: root.bgAlpha + 0.15; visible: root.showBg }
      T { x: isl.pad; width: isl.iconW; anchors.verticalCenter: parent.verticalCenter; text: "󰥔"; font.family: Theme.monoFamily; font.pixelSize: Theme.fs(root.u * 0.4); color: root.light }
      Rectangle { x: isl.pad + isl.iconW + isl.gap; anchors.verticalCenter: parent.verticalCenter; width: 1; height: root.u * 0.6; color: Theme.divider }
      Column {
        x: isl.textX; width: Math.max(10, root.width - isl.textX - isl.pad)
        anchors.verticalCenter: parent.verticalCenter
        T { pulse: true; width: parent.width; height: Math.ceil(root.u * 0.44)
            text: root.hh + ":" + root.mm + (root.showSeconds ? ":" + root.ss : "")
            fontSizeMode: Text.Fit; minimumPixelSize: 8; font.bold: true; font.pixelSize: Theme.fs(root.u * 0.36); color: root.ink }
        T { visible: root.showDate; width: parent.width; height: Math.ceil(root.u * 0.2)
            text: root.dow + ", " + root.mon + " " + root.dnum
            fontSizeMode: Text.Fit; minimumPixelSize: 7; font.pixelSize: Theme.fs(root.u * 0.14); color: root.inkSub }
      }
    }
  }

  // ─── pixeldigits ───
  V {
    name: "pixeldigits"
    sourceComponent: Item {
      Spark { x: root.width * 0.04; y: root.height * 0.22 }
      Spark { x: root.width * 0.9; y: root.height * 0.22 }
      T { pulse: true; x: root.width * 0.13; y: root.height * 0.05; width: root.width * 0.74; height: root.height * 0.55
          text: root.hh + ":" + root.mm; font.family: Theme.pixelFamily; font.bold: true
          fontSizeMode: Text.Fit; minimumPixelSize: 8; font.pixelSize: 160; color: Qt.lighter(root.light, 1.15) }
      Row {
        visible: root.showDate
        anchors.horizontalCenter: parent.horizontalCenter; y: root.height * 0.72
        spacing: root.u * 0.12
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: root.width * 0.2; height: 1; color: Theme.divider }
        T { text: root.dateLine; font.pixelSize: Theme.fs(root.height * 0.14); color: root.light }
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: root.width * 0.2; height: 1; color: Theme.divider }
      }
    }
  }

  // ─── cloud ───
  V {
    name: "cloud"
    sourceComponent: Item {
      id: ct
      readonly property real cw: Math.min(root.width * 0.88, root.height * 2.2)
      readonly property real ch: Math.min(root.height * (root.showDate ? 0.68 : 0.86), ct.cw * 0.46)
      readonly property bool day: root.hr >= 6 && root.hr < 18
      readonly property color fillTop: root.mix(root.paper, root.tone, 0.45)
      readonly property color fillBot: root.mix(root.paper, root.tone, 0.15)
      function cloudPath(W, H, i) {
        function c(cx, cy, r) { r -= i; return "M " + (cx - r) + " " + cy + " A " + r + " " + r + " 0 1 0 " + (cx + r) + " " + cy + " A " + r + " " + r + " 0 1 0 " + (cx - r) + " " + cy + " Z " }
        const bh = H * 0.58, r = bh / 2 - i, x0 = i, x1 = W - i, y0 = H - bh + i, y1 = H - i
        return "M " + (x0 + r) + " " + y0 + " A " + r + " " + r + " 0 0 0 " + x0 + " " + (y0 + r) + " L " + x0 + " " + (y1 - r)
          + " A " + r + " " + r + " 0 0 0 " + (x0 + r) + " " + y1 + " L " + (x1 - r) + " " + y1
          + " A " + r + " " + r + " 0 0 0 " + x1 + " " + (y1 - r) + " L " + x1 + " " + (y0 + r)
          + " A " + r + " " + r + " 0 0 0 " + (x1 - r) + " " + y0 + " Z "
          + c(W * 0.27, H * 0.5, H * 0.3) + c(W * 0.5, H * 0.44, H * 0.44) + c(W * 0.74, H * 0.54, H * 0.29)
      }
      Item {
        id: cl
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.08
        width: ct.cw; height: ct.ch
        SequentialAnimation on y {
          running: root.animated
          loops: Animation.Infinite
          NumberAnimation { to: root.height * 0.08 + 4; duration: 2600; easing.type: Easing.InOutSine }
          NumberAnimation { to: root.height * 0.08 - 2; duration: 2600; easing.type: Easing.InOutSine }
        }
        Shape {
          visible: root.showBg
          anchors.fill: parent
          preferredRendererType: Shape.CurveRenderer
          layer.enabled: !Theme.shellPerf && root.showBg
          layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: "black"
            shadowOpacity: 0.55
            shadowBlur: 0.9
            shadowVerticalOffset: 7
          }
          ShapePath {
            strokeColor: "transparent"
            fillRule: ShapePath.WindingFill
            fillColor: Qt.alpha(root.light, 0.85)
            PathSvg { path: ct.cloudPath(cl.width, cl.height, 0) }
          }
          ShapePath {
            strokeColor: "transparent"
            fillRule: ShapePath.WindingFill
            fillGradient: LinearGradient {
              x1: 0; y1: 0; x2: 0; y2: cl.height
              GradientStop { position: 0; color: Qt.alpha(ct.fillTop, Math.max(0.7, root.bgAlpha + 0.3)) }
              GradientStop { position: 0.55; color: Qt.alpha(root.mix(ct.fillTop, ct.fillBot, 0.55), Math.max(0.7, root.bgAlpha + 0.3)) }
              GradientStop { position: 1; color: Qt.alpha(ct.fillBot, Math.max(0.7, root.bgAlpha + 0.3)) }
            }
            PathSvg { path: ct.cloudPath(cl.width, cl.height, 1.6) }
          }
        }
        T { pulse: true; x: (cl.width - width) / 2; y: cl.height * 0.49; width: cl.width * 0.5; height: cl.height * 0.44
            text: root.hh + ":" + root.mm; font.bold: true; fontSizeMode: Text.Fit; minimumPixelSize: 8; font.pixelSize: 120; color: root.ink
            }
      }
      Spark { visible: !ct.day; x: cl.x + cl.width * 0.03; y: cl.y - root.u * 0.02; s: root.u * 0.1
        SequentialAnimation on opacity { running: root.animated; loops: Animation.Infinite; NumberAnimation { to: 0.2; duration: 1300 } NumberAnimation { to: 1; duration: 1300 } } }
      Spark { visible: !ct.day; x: cl.x + cl.width * 0.8; y: cl.y - root.u * 0.04; s: root.u * 0.08
        SequentialAnimation on opacity { running: root.animated; loops: Animation.Infinite; NumberAnimation { to: 0.2; duration: 1700 } NumberAnimation { to: 1; duration: 1700 } } }
      T { visible: !ct.day; x: cl.x + cl.width * 0.86; y: cl.y - root.u * 0.12; text: "☾"; font.pixelSize: Theme.fs(root.u * 0.26); color: "#f3d9a8" }
      Item {
        id: sun
        visible: ct.day
        readonly property real s: root.u * 0.26
        x: cl.x + cl.width * 0.86; y: cl.y - root.u * 0.1
        width: sun.s; height: sun.s
        Rectangle { anchors.centerIn: parent; width: sun.s * 0.5; height: width; radius: width / 2; color: "#ffcf5a" }
        Repeater {
          model: 8
          delegate: Item {
            required property int index
            anchors.centerIn: parent
            rotation: index * 45
            Rectangle { x: -width / 2; y: -sun.s * 0.5; width: sun.s * 0.08; height: sun.s * 0.17; radius: width / 2; color: "#ffcf5a" }
          }
        }
        SequentialAnimation on rotation { running: root.animated && sun.visible; loops: Animation.Infinite; NumberAnimation { from: 0; to: 45; duration: 12000 } }
      }
      Chip { visible: root.showDate; anchors.horizontalCenter: parent.horizontalCenter; y: Math.min(root.height - height - 2, cl.y + cl.height + 8); text: root.dateLine; size: root.u * 0.11; solid: true }
    }
  }

  // ─── wavecard ───
  V {
    name: "wavecard"
    sourceComponent: Item {
      id: wc
      WidgetSkin { id: wsk; anchors.fill: parent; kind: "glass"; alpha: root.bgAlpha + 0.15; visible: root.showBg }
      Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect {
          maskEnabled: true
          maskSource: waveMask
          maskThresholdMin: 0.5
          maskSpreadAtMin: 1.0
        }
        Shape {
          id: wv
          y: wc.height * 0.78
          width: wc.width * 2; height: wc.height * 0.22 + 14
          preferredRendererType: Shape.CurveRenderer
          NumberAnimation on x { running: root.animated; from: 0; to: -wv.width / 2; duration: 7000; loops: Animation.Infinite }
          ShapePath {
            strokeColor: "transparent"
            fillGradient: LinearGradient {
              x1: 0; y1: 0; x2: 0; y2: wv.height
              GradientStop { position: 0; color: Qt.alpha(root.light, 0.7) }
              GradientStop { position: 1; color: Qt.alpha(root.tone, 0.35) }
            }
            PathSvg {
              path: {
                const W = wv.width / 4, H = wv.height, a = H * 0.3
                let d = "M 0 " + H * 0.45
                for (let i = 0; i < 4; i++) d += " C " + (i * W + W * 0.25) + " " + (H * 0.45 - a) + " " + (i * W + W * 0.75) + " " + (H * 0.45 + a) + " " + ((i + 1) * W) + " " + H * 0.45
                return d + " L " + wv.width + " " + H + " L 0 " + H + " Z"
              }
            }
          }
        }
      }
      Item {
        id: waveMask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Rectangle { anchors.fill: parent; radius: wsk.corner; color: "black" }
      }
      T { pulse: true; anchors.horizontalCenter: parent.horizontalCenter; y: wc.height * 0.05; text: root.hh + ":" + root.mm; font.pixelSize: Theme.fs(wc.height * 0.36); font.weight: Font.Light; color: Qt.lighter(root.light, 1.3) }
      T { visible: root.showDate; anchors.horizontalCenter: parent.horizontalCenter; y: wc.height * 0.58; text: root.dateLine; font.pixelSize: Theme.fs(wc.height * 0.13); color: root.inkSub }
    }
  }

}
