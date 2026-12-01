// MprisWidget — reproductor. Estilos: drip · circle · tech · heart · bigtime · spectrum · ring · chip

import QtQuick
import QtQuick.Shapes
import ".."
import "../../../COMMON"
import "../../../Services/Mpris"

WidgetBase {
  id: w

  readonly property string sty: w.widgetStyle
  readonly property bool playing: MprisBackend.currentStatus === "Playing"
  readonly property color tone: w.colorAccent
  readonly property bool skinned: w.sty !== "bigtime"
  readonly property string skinKind: w.sty === "drip" ? "drip" : (w.sty === "tech" ? "tech" : "glass")
  readonly property bool live: !w.editMode
  readonly property bool jelly: w.sty === "drip"

  property string reqKey: ""
  Component.onCompleted: { w.reqKey = "mpris-" + w.widgetId; MprisBackend.setWanted(w.reqKey, true) }
  Component.onDestruction: {
    MprisBackend.setWanted(w.reqKey, false)
    AudioLevels.setWanted("mpris-" + w.widgetId, false)
  }

  readonly property bool wantAudio: w.sty === "spectrum" && w.playing
  onWantAudioChanged: AudioLevels.setWanted("mpris-" + w.widgetId, w.wantAudio)

  function timeText() {
    return MprisBackend.formatTime(MprisBackend.currentPosition) + " / " + MprisBackend.formatTime(MprisBackend.currentLength)
  }

  // ─── Geometría ───
  readonly property real ih: skin.inner.height
  readonly property real iw: skin.inner.width
  readonly property real pad: Math.round(w.ih * 0.11)
  readonly property real cs: w.ih - 2 * w.pad
  readonly property real padR: w.pad + (w.skinKind === "glass" && w.skinned ? Math.round(skin.corner * 0.35) : 0)
  readonly property real gap: Math.round(w.cs * 0.16)

  // ─── Piezas ───
  component Glyph: WidgetText {
    color: w.colorText
    font.family: Theme.monoFamily
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
  }

  component Btn: Item {
    id: b
    property string glyph: ""
    property real size: 18
    property bool main: false
    signal clicked()
    width: b.size * 1.7; height: b.size * 1.7
    Glyph {
      anchors.centerIn: parent
      text: b.glyph
      color: (b.main && !w.jelly) ? w.tone : w.colorText
      font.pixelSize: Theme.fs(b.size * (b.main ? 1.3 : 1))
    }
    MouseArea {
      anchors.fill: parent
      enabled: w.live
      cursorShape: Qt.PointingHandCursor
      onClicked: b.clicked()
    }
  }

  component Track: Item {
    id: t
    property real value: 0
    property real thickness: 4
    signal moved(real v)
    signal released()
    height: Math.max(12, t.thickness * 3)
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width; height: t.thickness; radius: height / 2
      color: w.jelly ? Qt.rgba(0, 0, 0, 0.25) : Qt.alpha(w.tone, 0.2)
      Rectangle {
        width: parent.width * Math.max(0, Math.min(1, t.value)); height: parent.height; radius: parent.radius
        color: w.jelly ? w.colorText : w.tone
      }
    }
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      x: Math.max(0, Math.min(1, t.value)) * (parent.width - width)
      width: t.thickness * 2.4; height: width; radius: width / 2
      color: w.colorText
    }
    MouseArea {
      anchors.fill: parent
      enabled: w.live
      onPressed: mouse => t.moved(Math.max(0, Math.min(1, mouse.x / width)))
      onPositionChanged: mouse => { if (pressed) t.moved(Math.max(0, Math.min(1, mouse.x / width))) }
      onReleased: t.released()
    }
  }

  component Label: WidgetText {
    color: w.jelly ? Qt.alpha(w.colorText, 0.85) : w.colorSubtext
    font.family: Theme.fontFamily
  }

  component Art: Item {
    id: a
    property string shape: "square"
    MdCover {
      anchors.fill: parent
      source: MprisBackend.currentArt
      shape: a.shape
      tone: w.tone; backdrop: Theme.bg
      decodeSize: Math.round(Math.max(64, parent.width * 2))
    }
  }

  component HeartShape: Shape {
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: Qt.alpha(w.tone, 0.9); strokeWidth: 2
      fillGradient: LinearGradient {
        x1: 0; y1: 0; x2: 0; y2: height
        GradientStop { position: 0; color: Qt.alpha(w.tone, 0.55) }
        GradientStop { position: 1; color: Qt.alpha(w.tone, 0.25) }
      }
      PathSvg {
        path: {
          const W = width, H = height
          return "M " + W / 2 + " " + H * 0.94 + " C " + W * 0.05 + " " + H * 0.62 + " " + W * 0.0 + " " + H * 0.22 + " " + W * 0.26 + " " + H * 0.08
            + " C " + W * 0.4 + " " + H * 0.02 + " " + W * 0.5 + " " + H * 0.12 + " " + W / 2 + " " + H * 0.2
            + " C " + W * 0.5 + " " + H * 0.12 + " " + W * 0.6 + " " + H * 0.02 + " " + W * 0.74 + " " + H * 0.08
            + " C " + W * 1.0 + " " + H * 0.22 + " " + W * 0.95 + " " + H * 0.62 + " " + W / 2 + " " + H * 0.94 + " Z"
        }
      }
    }
  }

  // ─── Panel: título · progreso · controles · volumen ───
  component Panel: Item {
    id: p
    property bool chip: false
    property bool lite: false
    readonly property real u: p.height
    readonly property real btn: p.u * 0.17
    readonly property real volW: Math.max(76, Math.round(p.width * 0.34))

    Rectangle {
      id: chipBox
      visible: p.chip
      anchors.right: parent.right; y: 0
      width: chipText.implicitWidth + p.u * 0.28; height: chipText.implicitHeight + p.u * 0.1
      radius: height / 2
      color: Qt.alpha(w.tone, 0.14); border.width: 1; border.color: Qt.alpha(w.tone, 0.45)
      Label { id: chipText; anchors.centerIn: parent; text: w.timeText(); color: w.colorText; font.pixelSize: Theme.fs(Math.max(9, Math.round(p.u * 0.14))) }
    }

    WidgetText {
      id: title
      y: 0
      width: p.width - (p.chip ? chipBox.width + 8 : 0)
      text: MprisBackend.currentTitle !== "" ? MprisBackend.currentTitle : "—"
      color: w.colorText; elide: Text.ElideRight
      font.family: Theme.fontFamily; font.bold: true
      font.pixelSize: Theme.fs(Math.max(11, Math.round(p.u * 0.2)))
    }
    Label {
      y: Math.round(p.u * 0.26)
      width: p.width
      text: MprisBackend.currentArtist
      elide: Text.ElideRight
      font.pixelSize: Theme.fs(Math.max(10, Math.round(p.u * 0.15)))
    }

    Item {
      visible: !p.lite
      y: Math.round(p.u * 0.52); width: p.width; height: Math.round(p.u * 0.16)
      Label {
        id: timeLbl
        visible: !p.chip
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: w.timeText()
        font.pixelSize: Theme.fs(Math.max(9, Math.round(p.u * 0.14)))
      }
      Track {
        anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - (p.chip ? 0 : timeLbl.implicitWidth + 12)
        value: MprisBackend.progressRatio
        onMoved: v => { if (MprisBackend.currentLength > 0) MprisBackend.runCtl(["position", (v * MprisBackend.currentLength / 1000000).toFixed(2)]) }
      }
    }

    Item {
      y: p.lite ? Math.round(p.u * 0.56) : Math.round(p.u * 0.72)
      width: p.width; height: Math.round(p.u * 0.28)
      Row {
        x: Math.round((p.width - p.volW - width) / 2)
        anchors.verticalCenter: parent.verticalCenter
        Btn { size: p.btn; glyph: "󰒮"; onClicked: MprisBackend.runCtl(["previous"]) }
        Btn { size: p.btn; glyph: w.playing ? "󰏤" : "󰐊"; main: true; onClicked: MprisBackend.runCtl(["play-pause"]) }
        Btn { size: p.btn; glyph: "󰒭"; onClicked: MprisBackend.runCtl(["next"]) }
      }
      Item {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: p.volW; height: parent.height
        Glyph {
          id: volIcon
          anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
          text: MprisBackend.volumeIcon
          font.pixelSize: Theme.fs(Math.max(12, Math.round(p.u * 0.16)))
          MouseArea { anchors.fill: parent; enabled: w.live; onClicked: MprisBackend.toggleVolumeMute() }
        }
        Track {
          anchors.left: volIcon.right; anchors.leftMargin: 6; anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          value: MprisBackend.volumeMuted ? 0 : MprisBackend.currentVolume
          onMoved: v => MprisBackend.setVolume(v)
          onReleased: MprisBackend.commitVolume()
        }
      }
    }
  }

  // ─── Marco ───
  WidgetSkin {
    id: skin
    anchors.fill: parent
    visible: w.skinned
    kind: w.skinKind
    alpha: Math.max(0.2, w.opt("bgOpacity", 72) / 100 + 0.1)
  }

  // ─── drip · tech · chip ───
  Loader {
    active: w.sty === "drip" || w.sty === "tech" || w.sty === "chip"
    x: skin.inner.x; y: skin.inner.y; width: skin.inner.width; height: skin.inner.height
    sourceComponent: Item {
      Art { x: w.pad; y: w.pad; width: w.cs; height: w.cs }
      Rectangle { visible: w.sty !== "chip"; x: w.pad + w.cs + Math.round(w.gap / 2); y: w.pad; width: 1; height: w.cs; color: Theme.divider }
      Panel {
        x: w.pad + w.cs + w.gap; y: w.pad
        width: w.iw - x - w.padR; height: w.cs
        chip: w.sty === "chip"
      }
    }
  }

  // ─── circle · ring · heart ───
  Loader {
    active: w.sty === "circle" || w.sty === "ring" || w.sty === "heart"
    x: skin.inner.x; y: skin.inner.y; width: skin.inner.width; height: skin.inner.height
    sourceComponent: Item {
      readonly property real boxW: w.sty === "heart" ? Math.round(w.cs * 1.12) : w.cs
      readonly property real x0: w.sty === "heart" ? Math.round(w.pad * 0.6) : w.pad
      Item {
        id: box
        x: parent.x0; y: w.pad; width: parent.boxW; height: w.cs
        HeartShape { visible: w.sty === "heart"; anchors.fill: parent }
        Art {
          anchors.centerIn: parent
          anchors.verticalCenterOffset: w.sty === "heart" ? -Math.round(box.height * 0.04) : 0
          width: Math.round(box.height * (w.sty === "heart" ? 0.58 : 0.86)); height: width
          shape: "circle"
        }
        Loader {
          active: w.sty === "ring"
          anchors.fill: parent
          sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
              strokeColor: Qt.alpha(w.tone, 0.2); strokeWidth: 4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
              PathAngleArc { centerX: box.width / 2; centerY: box.height / 2; radiusX: box.width / 2 - 2; radiusY: box.height / 2 - 2; startAngle: 120; sweepAngle: 300 }
            }
            ShapePath {
              strokeColor: w.tone; strokeWidth: 4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
              PathAngleArc { centerX: box.width / 2; centerY: box.height / 2; radiusX: box.width / 2 - 2; radiusY: box.height / 2 - 2; startAngle: 120; sweepAngle: 300 * MprisBackend.progressRatio }
            }
          }
        }
      }
      Rectangle { visible: w.sty !== "heart"; x: parent.x0 + parent.boxW + Math.round(w.gap / 2); y: w.pad; width: 1; height: w.cs; color: Theme.divider }
      Panel {
        x: parent.x0 + parent.boxW + w.gap; y: w.pad
        width: w.iw - x - w.padR; height: w.cs
      }
    }
  }

  // ─── bigtime ───
  Loader {
    active: w.sty === "bigtime"
    x: skin.inner.x; y: skin.inner.y; width: skin.inner.width; height: skin.inner.height
    sourceComponent: Item {
      readonly property real topH: Math.round(w.ih * 0.76)
      WidgetText {
        id: bt
        x: 0; y: 0; height: parent.topH
        verticalAlignment: Text.AlignVCenter
        text: MprisBackend.formatTime(MprisBackend.currentPosition).replace(/^(\d):/, "0$1:")
        color: Qt.lighter(w.tone, 1.25)
        font.family: Theme.fontFamily; font.bold: true
        font.pixelSize: Theme.fs(Math.round(w.ih * 0.46))
      }
      Rectangle { x: bt.implicitWidth + Math.round(w.gap); y: Math.round(parent.topH * 0.12); width: 1; height: Math.round(parent.topH * 0.76); color: Theme.divider }
      Panel {
        lite: true
        x: bt.implicitWidth + Math.round(w.gap) * 2; y: Math.round(parent.topH * 0.1)
        width: w.iw - x; height: Math.round(parent.topH * 0.8)
      }
      Item {
        y: w.ih - height; width: w.iw; height: 16
        Label {
          id: endLbl
          anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
          text: MprisBackend.formatTime(MprisBackend.currentLength)
          font.pixelSize: Theme.fs(Math.max(9, Math.round(w.ih * 0.1)))
        }
        Track {
          anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
          width: parent.width - endLbl.implicitWidth - 12
          value: MprisBackend.progressRatio
          onMoved: v => { if (MprisBackend.currentLength > 0) MprisBackend.runCtl(["position", (v * MprisBackend.currentLength / 1000000).toFixed(2)]) }
        }
      }
    }
  }

  // ─── spectrum ───
  Loader {
    active: w.sty === "spectrum"
    x: skin.inner.x; y: skin.inner.y; width: skin.inner.width; height: skin.inner.height
    sourceComponent: Item {
      readonly property real infoW: Math.round(w.iw * 0.27)
      readonly property real barsX: w.pad + w.cs + w.gap
      Art { x: w.pad; y: w.pad; width: w.cs; height: w.cs }
      Item {
        id: sp
        x: parent.barsX; y: w.pad
        width: Math.max(40, w.iw - parent.barsX - parent.infoW - w.gap - w.padR); height: w.cs
        readonly property int n: 24
        Repeater {
          model: sp.n
          delegate: Rectangle {
            required property int index
            readonly property real v: index < AudioLevels.smooth.length ? AudioLevels.smooth[index] : 0
            width: Math.max(2, sp.width / sp.n * 0.62)
            x: index * sp.width / sp.n
            height: Math.max(3, sp.height * (0.06 + 0.94 * v))
            y: sp.height - height
            radius: width / 2
            color: Qt.alpha(w.tone, 0.45 + 0.5 * v)
          }
        }
      }
      Item {
        x: w.iw - w.padR - parent.infoW; y: w.pad; width: parent.infoW; height: w.cs
        WidgetText {
          width: parent.width; y: Math.round(w.cs * 0.12)
          text: MprisBackend.currentTitle !== "" ? MprisBackend.currentTitle : "—"
          color: w.colorText; elide: Text.ElideRight
          font.family: Theme.fontFamily; font.bold: true
          font.pixelSize: Theme.fs(Math.max(11, Math.round(w.cs * 0.2)))
        }
        Label {
          width: parent.width; y: Math.round(w.cs * 0.38)
          text: MprisBackend.currentArtist; elide: Text.ElideRight
          font.pixelSize: Theme.fs(Math.max(10, Math.round(w.cs * 0.15)))
        }
        Label {
          width: parent.width; y: Math.round(w.cs * 0.64)
          text: w.timeText(); elide: Text.ElideRight
          font.pixelSize: Theme.fs(Math.max(9, Math.round(w.cs * 0.14)))
        }
      }
    }
  }
}
