// VisualizerSkinned — glass · tech · drip · cat

import QtQuick
import ".."
import "../../../COMMON"
import "../../../Services/Mpris"

Item {
  id: root

  property var host: null
  property string variant: "glass"
  readonly property color tone: root.host ? root.host.colorAccent : Theme.primary
  readonly property color ink: root.host ? root.host.colorText : Theme.text
  readonly property color subInk: root.host ? root.host.colorSubtext : Theme.subtext
  readonly property bool cover: root.host ? root.host.showCover : true
  readonly property bool titled: root.host ? root.host.showTitle : true

  // ─── Geometría ───
  readonly property real ih: skin.inner.height
  readonly property real iw: skin.inner.width
  readonly property real pad: Math.round(root.ih * 0.14)
  readonly property real cs: root.ih - 2 * root.pad
  readonly property real padR: root.pad + Math.round(skin.corner * 0.35)
  readonly property real coverW: root.cover ? root.cs : 0
  readonly property real infoW: root.titled ? Math.round(root.iw * 0.27) : 0
  readonly property real barsX: root.pad + (root.cover ? root.cs + root.pad : 0)
  readonly property real barsW: Math.max(40, root.iw - root.barsX - root.padR - (root.titled ? root.infoW + root.pad : 0))

  WidgetSkin {
    id: skin
    anchors.fill: parent
    kind: root.variant
    alpha: root.host ? Math.max(0.2, root.host.bgAlpha + 0.2) : 0.8
  }

  // ─── Portada ───
  MdCover {
    visible: root.cover
    x: skin.inner.x + root.pad; y: skin.inner.y + root.pad
    width: root.cs; height: root.cs
    source: MprisBackend.currentArt
    shape: "square"
    tone: root.tone; backdrop: Theme.bg
    decodeSize: Math.round(root.cs * 2)
  }

  // ─── Barras ───
  Item {
    id: bars
    x: skin.inner.x + root.barsX; y: skin.inner.y + root.pad
    width: root.barsW; height: root.cs
    readonly property int n: AudioLevels.bars
    Repeater {
      model: bars.n
      delegate: Rectangle {
        required property int index
        readonly property real v: index < AudioLevels.smooth.length ? AudioLevels.smooth[index] : 0
        width: Math.max(2, bars.width / bars.n * 0.62)
        x: index * bars.width / bars.n
        height: Math.max(3, bars.height * (0.05 + 0.95 * v))
        y: bars.height - height
        radius: width / 2
        color: Qt.alpha(root.tone, 0.45 + 0.5 * v)
      }
    }
  }

  // ─── Título ───
  Item {
    visible: root.titled
    x: skin.inner.x + root.iw - root.padR - root.infoW; y: skin.inner.y + root.pad
    width: root.infoW; height: root.cs
    WidgetText {
      width: parent.width
      anchors.verticalCenter: parent.verticalCenter
      anchors.verticalCenterOffset: -Math.round(root.cs * 0.12)
      text: MprisBackend.currentTitle
      color: root.ink; elide: Text.ElideRight
      font.family: Theme.fontFamily; font.bold: true
      font.pixelSize: Theme.fs(Math.max(11, Math.round(root.cs * 0.2)))
    }
    WidgetText {
      width: parent.width
      anchors.verticalCenter: parent.verticalCenter
      anchors.verticalCenterOffset: Math.round(root.cs * 0.14)
      text: MprisBackend.currentArtist
      color: root.subInk; elide: Text.ElideRight
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fs(Math.max(10, Math.round(root.cs * 0.15)))
    }
  }
}
