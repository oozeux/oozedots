// FusedClock

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import ".."
import "../../../COMMON"

Item {
  id: root

  // ─── Entradas desde ClockWidget ───
  property bool floral: false
  property var now: new Date()
  property bool h24: true
  property bool showSeconds: false
  property bool showDate: true
  property bool showBg: true
  property real bgAlpha: 0.88
  property string family: "serif"
  property var loc: Qt.locale()

  // ─── Colores (siguen la paleta activa, manual o matugen) ───
  function mix(a, b, t) {
    return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1)
  }
  function fillColor(c, k, t, a) {
    const m = root.mix(Qt.rgba(c.r * k, c.g * k, c.b * k, 1), root.accent, t)
    return Qt.rgba(m.r, m.g, m.b, a)
  }

  readonly property color accent: Theme.primary
  readonly property color dayColor: root.mix(Theme.primary, Theme.text, 0.3)
  readonly property color timeColor: root.mix(Theme.text, Theme.primary, root.floral ? 0.08 : 0.16)
  readonly property bool animated: !Theme.shellPerf && root.visible

  // ─── Textos ───
  readonly property string dayName: {
    const d = root.loc.toString(root.now, "dddd")
    return d.charAt(0).toUpperCase() + d.slice(1)
  }
  readonly property string timeText: Qt.formatDateTime(root.now, (root.h24 ? "HH:mm" : "h:mm") + (root.showSeconds ? ":ss" : ""))
  readonly property string ampm: root.h24 ? "" : (root.now.getHours() >= 12 ? "PM" : "AM")
  readonly property string dateText: root.loc.toString(root.now, "d MMMM yyyy").toUpperCase()

  // ─── Geometría ───
  readonly property real side: root.width * (root.floral ? 0.12 : 0.135)
  readonly property real vm: root.height * 0.08
  readonly property real cell: Math.max(3, Math.round(root.height * 0.026))
  readonly property int pixelCell: Math.max(4, Math.round(root.height * 0.026))
  readonly property real progress: (root.now.getMinutes() * 60 + root.now.getSeconds()) / 3600

  Item {
    id: body
    anchors {
      fill: parent
      leftMargin: root.side
      rightMargin: root.side
      topMargin: root.vm
      bottomMargin: root.vm
    }
    readonly property real radius: Theme.rad(root.floral ? root.height * 0.3 : 0)
  }

  // ─── Cristal (floral) ───
  Rectangle {
    visible: root.floral && root.showBg
    x: body.x
    y: body.y
    width: body.width
    height: body.height
    radius: body.radius
    gradient: Gradient {
      GradientStop { position: 0; color: root.fillColor(Theme.surfaceHigh, 1, 0.1, root.bgAlpha) }
      GradientStop { position: 1; color: root.fillColor(Theme.surface, 0.8, 0.05, root.bgAlpha) }
    }

    WidgetBlur {
      anchors.fill: parent
      radius: body.radius
      allowed: root.showBg && root.floral
    }

    Rectangle {
      anchors.fill: parent
      radius: parent.radius
      gradient: Gradient {
        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.09) }
        GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0) }
        GradientStop { position: 1; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.06) }
      }
    }
  }

  // ─── Marco ───
  GlassFrame {
    visible: root.floral && root.showBg
    x: body.x - pad
    y: body.y - pad
    width: body.width + 2 * pad
    height: body.height + 2 * pad
    tone: root.accent
    radius: body.radius
  }

  WidgetSkin {
    visible: !root.floral && root.showBg
    kind: "tech"
    tone: root.accent
    alpha: root.bgAlpha
    x: body.x - insetX
    y: body.y
    width: body.width + 2 * insetX
    height: body.height
  }

  // ─── Hora ───
  ColumnLayout {
    anchors.centerIn: body
    spacing: -root.height * 0.01
    layer.enabled: !Theme.shellPerf
    layer.effect: MultiEffect {
      shadowEnabled: true
      shadowColor: root.accent
      shadowOpacity: root.floral ? 0.45 : 0.8
      shadowBlur: root.floral ? 0.5 : 0.35
      shadowHorizontalOffset: 0
      shadowVerticalOffset: 0
    }

    RowLayout {
      Layout.alignment: Qt.AlignHCenter
      spacing: root.height * 0.04

      Rectangle {
        visible: !root.floral
        implicitWidth: root.width * 0.07
        implicitHeight: 2
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0; color: Qt.alpha(root.accent, 0) }
          GradientStop { position: 1; color: Qt.alpha(root.accent, 0.85) }
        }
      }
      WidgetText {
        text: root.dayName
        color: root.dayColor
        font.family: root.family
        font.italic: root.floral
        font.capitalization: root.floral ? Font.MixedCase : Font.AllUppercase
        font.letterSpacing: root.floral ? 0 : 2
        font.pixelSize: Math.round(root.height * 0.125)
      }
      Rectangle {
        visible: !root.floral
        implicitWidth: root.width * 0.07
        implicitHeight: 2
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0; color: Qt.alpha(root.accent, 0.85) }
          GradientStop { position: 1; color: Qt.alpha(root.accent, 0) }
        }
      }
    }

    Item {
      Layout.alignment: Qt.AlignHCenter
      Layout.preferredWidth: timeT.implicitWidth + (ampmT.visible ? ampmT.implicitWidth + 8 : 0)
      Layout.preferredHeight: timeT.implicitHeight

      WidgetText {
        id: timeT
        text: root.timeText
        color: root.timeColor
        font.family: root.family
        font.pixelSize: Math.round(root.height * 0.31)
      }
      WidgetText {
        id: ampmT
        visible: root.ampm !== ""
        x: timeT.width + 8
        y: timeT.y + timeT.baselineOffset - ampmT.baselineOffset
        text: root.ampm
        color: root.timeColor
        font.family: root.family
        font.pixelSize: Math.round(root.height * 0.115)
      }
    }

    Row {
      Layout.alignment: Qt.AlignHCenter
      Layout.topMargin: root.height * 0.012
      Layout.bottomMargin: root.height * 0.02
      visible: !root.floral
      spacing: 2
      readonly property int segments: 24
      readonly property real segW: Math.max(3, (body.width * 0.6 - (segments - 1) * spacing) / segments)

      Repeater {
        model: parent.segments
        delegate: Rectangle {
          required property int index
          width: parent.segW
          height: Math.max(4, root.height * 0.026)
          radius: Theme.rad(1)
          color: index < Math.round(root.progress * parent.segments) ? Qt.lighter(root.accent, 1.12) : Qt.alpha(root.accent, 0.18)
        }
      }
    }

    WidgetText {
      Layout.alignment: Qt.AlignHCenter
      visible: root.showDate
      text: root.dateText
      color: Theme.subtext
      font.family: root.family
      font.letterSpacing: 2
      font.pixelSize: Math.max(9, Math.round(root.height * 0.07))
    }
  }

  // ─── Pixel ───
  Item {
    visible: !root.floral
    anchors.fill: parent

    SequentialAnimation on opacity {
      running: root.animated && !root.floral
      loops: Animation.Infinite
      NumberAnimation { to: 0.78; duration: 2600; easing.type: Easing.InOutSine }
      NumberAnimation { to: 1; duration: 2600; easing.type: Easing.InOutSine }
    }

    PixelEdge {
      readonly property int cols: Math.floor(body.x / cell)
      x: body.x - cols * cell
      y: root.height * 0.1
      width: (cols + ext) * cell
      height: root.height * 0.8
      cell: root.pixelCell
      tone: root.accent
      bodyTop: body.y - y
      bodyH: body.height
      big: Math.min(body.height * 0.3, 30)
      small: big / 2
    }
    PixelEdge {
      readonly property int cols: Math.floor((root.width - body.x - body.width) / cell)
      x: body.x + body.width - ext * cell
      y: root.height * 0.1
      width: (cols + ext) * cell
      height: root.height * 0.8
      cell: root.pixelCell
      mirror: true
      tone: root.accent
      bodyTop: body.y - y
      bodyH: body.height
      big: Math.min(body.height * 0.3, 30)
      small: big / 2
    }
  }

  // ─── Floral ───
  Item {
    visible: root.floral
    anchors.fill: parent

    Petal { x: body.x + body.width * 0.2; y: body.y - root.height * 0.04; size: root.height * 0.07; rot: 35; tone: root.accent }
    Petal { x: body.x + body.width * 0.9; y: body.y + body.height * 0.08; size: root.height * 0.06; rot: -50; tone: root.accent }
    Petal { x: body.x + body.width * 0.74; y: body.y + body.height * 1.02; size: root.height * 0.065; rot: 150; tone: root.accent }
    Petal { x: body.x + body.width * 0.04; y: body.y + body.height * 0.96; size: root.height * 0.055; rot: 80; tone: root.accent }

    Sakura { x: body.x - width * 0.38; y: body.y - height * 0.3; size: root.height * 0.36; rot: 14; tone: root.accent; sway: root.animated; swayMs: 4300 }
    Sakura { x: body.x - width * 0.55; y: body.y + body.height * 0.5; size: root.height * 0.2; rot: -22; tone: root.accent; sway: root.animated; swayMs: 3700 }
    Sakura { x: body.x + body.width * 0.04; y: body.y + body.height * 0.84; size: root.height * 0.12; rot: 31; tone: root.accent; sway: root.animated; swayMs: 3300 }

    Sakura { x: body.x + body.width - width * 0.62; y: body.y + body.height - height * 0.7; size: root.height * 0.36; rot: -9; tone: root.accent; sway: root.animated; swayMs: 4600 }
    Sakura { x: body.x + body.width - width * 0.2; y: body.y - height * 0.2; size: root.height * 0.19; rot: 26; tone: root.accent; sway: root.animated; swayMs: 3900 }
    Sakura { x: body.x + body.width + width * 0.04; y: body.y + body.height * 0.5; size: root.height * 0.13; rot: -35; tone: root.accent; sway: root.animated; swayMs: 3500 }

    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.height * 0.905
      width: root.width * 0.42
      height: 1
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0) }
        GradientStop { position: 0.5; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.8) }
        GradientStop { position: 1; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0) }
      }
    }
    Sparkle {
      anchors.horizontalCenter: parent.horizontalCenter
      y: root.height * 0.905 - height / 2
      size: root.height * 0.07
      color: root.dayColor
      twinkle: root.animated
    }
    Sparkle { x: body.x + body.width * 0.12; y: body.y + body.height * 0.18; size: root.height * 0.045; color: root.dayColor; twinkle: root.animated; delay: 400 }
    Sparkle { x: body.x + body.width * 0.84; y: body.y + body.height * 0.8; size: root.height * 0.04; color: root.dayColor; twinkle: root.animated; delay: 900 }
  }
}
