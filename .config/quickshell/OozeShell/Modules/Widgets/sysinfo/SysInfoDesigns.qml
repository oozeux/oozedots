// SysInfoDesigns — cat · checker · tech · drip · ringlist

import QtQuick
import QtQuick.Layouts
import ".."
import "../../../COMMON"

Item {
  id: root

  property var host: null
  property string variant: "cat"

  readonly property var keys: ["cpu", "ram", "gpu"]
  readonly property real temp: root.host ? root.host.temp : -1
  readonly property string tempText: root.temp >= 0 ? Math.round(root.temp) + "°C" : ""
  readonly property string thermo: "󰔏"
  readonly property color tone: root.host ? root.host.colorAccent : Theme.primary
  readonly property color ink: root.host ? root.host.colorText : Theme.text
  readonly property color subInk: root.host ? root.host.colorSubtext : Theme.subtext
  readonly property bool jelly: root.variant === "drip"

  function metricTone(k) {
    const v = root.host && root.host.okOf(k) ? root.host.valueOf(k) : 0
    return v >= 0.85 ? Theme.error : Qt.lighter(root.tone, 1.12)
  }

  function skinKind() {
    return root.variant === "checker" ? "checker" : root.variant === "ringlist" ? "glass" : root.variant
  }

  WidgetSkin {
    id: skin
    anchors.fill: parent
    kind: root.skinKind()
    alpha: root.host ? Math.max(0.2, root.host.opt("bgOpacity", 72) / 100 + 0.1) : 0.8
    visible: root.host ? root.host.opt("card", true) : true
  }

  component Divider: Rectangle {
    Layout.fillHeight: true
    Layout.topMargin: 6; Layout.bottomMargin: 6
    implicitWidth: 1
    color: Theme.divider
  }

  component Label: WidgetText {
    color: root.jelly ? Qt.alpha(root.ink, 0.85) : root.subInk
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fs(Math.max(9, Math.round(skin.inner.height * 0.12)))
  }

  component TempBlock: ColumnLayout {
    visible: root.tempText !== ""
    spacing: 2
    WidgetText {
      Layout.alignment: Qt.AlignHCenter
      text: root.thermo
      color: root.jelly ? root.ink : root.tone
      font.family: Theme.monoFamily
      font.pixelSize: Theme.fs(Math.round(skin.inner.height * 0.26))
    }
    WidgetText {
      Layout.alignment: Qt.AlignHCenter
      text: root.tempText
      color: root.ink
      font.family: Theme.fontFamily; font.bold: true
      font.pixelSize: Theme.fs(Math.max(10, Math.round(skin.inner.height * 0.14)))
    }
  }

  component Pct: WidgetText {
    required property string k
    text: root.host ? root.host.pctOf(k) : ""
    color: root.jelly ? root.ink : root.metricTone(k)
    font.family: Theme.fontFamily; font.bold: true
  }

  component PixelCat: Item {
    id: pc
    readonly property var rows: [".X.....X.", "XXX...XXX", "XXXXXXXXX", "XXXXXXXXX", "XoXXXXXoX", "XXXXpXXXX", "XXXXXXXXX", ".XXXXXXX."]
    readonly property real cell: Math.max(2, Math.floor(Math.min(width / 9, height / 8)))
    implicitWidth: 40; implicitHeight: 36
    Repeater {
      model: 72
      delegate: Rectangle {
        required property int index
        readonly property string ch: pc.rows[Math.floor(index / 9)].charAt(index % 9)
        visible: ch !== "."
        x: (index % 9) * pc.cell + (pc.width - 9 * pc.cell) / 2
        y: Math.floor(index / 9) * pc.cell + (pc.height - 8 * pc.cell) / 2
        width: pc.cell; height: pc.cell
        color: ch === "o" ? Theme.bg : (ch === "p" ? Qt.rgba(1, 0.75, 0.85, 1) : (root.jelly ? Qt.alpha(root.ink, 0.95) : Qt.alpha(root.tone, 0.9)))
      }
    }
  }

  // ─── cat ───
  Loader {
    active: root.variant === "cat"
    x: skin.inner.x; y: skin.inner.y; width: skin.inner.width; height: skin.inner.height
    sourceComponent: RowLayout {
      anchors { fill: parent; leftMargin: 14; rightMargin: 14; topMargin: 6; bottomMargin: 6 }
      spacing: 0
      Repeater {
        model: root.keys
        delegate: RowLayout {
          Layout.minimumHeight: 0; Layout.minimumWidth: 0
          required property string modelData
          required property int index
          Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
          spacing: 0
          Divider { visible: index > 0 }
          ColumnLayout {
            Layout.minimumHeight: 0; Layout.minimumWidth: 0
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 6
            Label { Layout.alignment: Qt.AlignHCenter; text: modelData.toUpperCase() }
            Item {
              Layout.fillWidth: true; Layout.fillHeight: true
              RingGauge {
                anchors.fill: parent
                value: root.host ? root.host.valueOf(modelData) : 0
                ok: root.host ? root.host.okOf(modelData) : true
                tone: root.metricTone(modelData)
              }
              Pct { anchors.centerIn: parent; k: modelData; font.pixelSize: Theme.fs(Math.max(9, Math.round(parent.height * 0.24))) }
            }
          }
        }
      }
      TempBlock { Layout.leftMargin: 8 }
    }
  }

  // ─── checker ───
  Loader {
    active: root.variant === "checker"
    x: skin.inner.x; y: skin.inner.y; width: skin.inner.width; height: skin.inner.height
    sourceComponent: RowLayout {
      anchors { fill: parent; leftMargin: 34; rightMargin: 26; topMargin: 10; bottomMargin: 10 }
      spacing: 12
      Repeater {
        model: root.keys
        delegate: ColumnLayout {
          Layout.minimumHeight: 0; Layout.minimumWidth: 0
          required property string modelData
          Layout.fillWidth: true; Layout.fillHeight: true; Layout.preferredWidth: 1
          spacing: 0
          Label { text: modelData.toUpperCase() }
          Pct { k: modelData; font.pixelSize: Theme.fs(Math.max(12, Math.round(parent.height * 0.26))) }
          AreaSpark {
            Layout.fillWidth: true; Layout.fillHeight: true
            hist: root.host ? root.host.histOf(modelData) : []
            maxN: root.host ? root.host.histN : 40
            tone: root.metricTone(modelData)
            visible: root.host ? root.host.okOf(modelData) : true
          }
        }
      }
      Divider {}
      TempBlock {}
    }
  }

  // ─── tech · drip ───
  Loader {
    active: root.variant === "tech" || root.variant === "drip"
    x: skin.inner.x; y: skin.inner.y; width: skin.inner.width; height: skin.inner.height
    sourceComponent: RowLayout {
      anchors { fill: parent; leftMargin: 16; rightMargin: root.variant === "tech" ? 30 : 16; topMargin: 8; bottomMargin: 8 }
      spacing: 18
      Item {
        Layout.preferredWidth: Math.round(parent.height * 0.62); Layout.preferredHeight: Layout.preferredWidth
        Layout.alignment: Qt.AlignVCenter
        Rectangle {
          visible: root.variant === "tech"
          anchors.fill: parent
          radius: Theme.rad(8)
          color: Qt.alpha(root.tone, 0.14)
          border.width: 1; border.color: Qt.alpha(root.tone, 0.7)
          WidgetText {
            anchors.centerIn: parent
            text: OozeIcons.cpu
            color: root.tone
            font.family: Theme.monoFamily
            font.pixelSize: Theme.fs(Math.round(parent.height * 0.55))
          }
        }
        PixelCat { visible: root.variant === "drip"; anchors.fill: parent }
      }
      Repeater {
        model: root.keys
        delegate: ColumnLayout {
          Layout.minimumHeight: 0; Layout.minimumWidth: 0
          required property string modelData
          Layout.fillWidth: true; Layout.alignment: Qt.AlignVCenter; Layout.preferredWidth: 1
          spacing: 3
          Label { text: modelData.toUpperCase() }
          Pct { k: modelData; font.pixelSize: Theme.fs(Math.max(12, Math.round(skin.inner.height * 0.21))) }
          Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: 5
            radius: Theme.rad(3)
            color: root.jelly ? Qt.rgba(0, 0, 0, 0.25) : Qt.alpha(root.tone, 0.18)
            Rectangle {
              height: parent.height; radius: parent.radius
              width: parent.width * (root.host && root.host.okOf(modelData) ? root.host.valueOf(modelData) : 0)
              color: root.jelly ? root.ink : root.metricTone(modelData)
              Behavior on width { NumberAnimation { duration: Theme.animDuration(400); easing.type: Easing.OutCubic } }
            }
          }
        }
      }
      Divider {}
      TempBlock {}
    }
  }

  // ─── ringlist ───
  Loader {
    active: root.variant === "ringlist"
    x: skin.inner.x; y: skin.inner.y; width: skin.inner.width; height: skin.inner.height
    sourceComponent: RowLayout {
      anchors { fill: parent; leftMargin: 12; topMargin: 12; bottomMargin: 12; rightMargin: Math.max(14, Math.round(skin.corner * 0.4)) }
      spacing: 16
      Item {
        id: rg
        Layout.fillHeight: true; Layout.preferredWidth: height
        RingGauge {
          anchors.fill: parent
          sweep: 270; stroke: Math.max(6, Math.round(rg.height * 0.085))
          value: root.host ? root.host.valueOf("cpu") : 0
          tone: root.metricTone("cpu")
        }
        RingGauge {
          anchors.fill: parent; anchors.margins: Math.round(rg.height * 0.2)
          sweep: 360; stroke: 2; value: 1; tone: Qt.alpha(root.tone, 0.4)
        }
        ColumnLayout {
          anchors.centerIn: parent; spacing: 0
          WidgetText {
            Layout.alignment: Qt.AlignHCenter
            text: "CPU"
            color: root.subInk
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fs(Math.max(9, Math.round(rg.height * 0.1)))
          }
          Pct {
            k: "cpu"
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: Math.round(rg.height * 0.5); Layout.preferredHeight: Math.round(rg.height * 0.24)
            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
            fontSizeMode: Text.Fit; minimumPixelSize: 8
            font.pixelSize: Theme.fs(Math.max(12, Math.round(rg.height * 0.22)))
          }
        }
      }
      Divider {}
      ColumnLayout {
        id: col
        Layout.minimumHeight: 0; Layout.minimumWidth: 0
        Layout.fillWidth: true; Layout.fillHeight: true
        spacing: 0
        readonly property real rh: (skin.inner.height - 24) / (root.tempText !== "" ? 4 : 3)
        Repeater {
          model: root.tempText !== "" ? ["cpu", "ram", "gpu", "temp"] : root.keys
          delegate: RowLayout {
            required property string modelData
            Layout.minimumHeight: 0; Layout.minimumWidth: 0
            Layout.fillWidth: true; Layout.fillHeight: true
            spacing: 10
            Rectangle {
              Layout.alignment: Qt.AlignVCenter
              Layout.preferredWidth: Math.round(col.rh * 0.66); Layout.preferredHeight: Layout.preferredWidth
              radius: Theme.rad(Math.round(col.rh * 0.18))
              color: Qt.alpha(root.tone, 0.16)
              border.width: 1; border.color: Qt.alpha(root.tone, 0.45)
              WidgetText {
                anchors.centerIn: parent
                text: modelData === "temp" ? root.thermo : (root.host ? root.host.iconOf(modelData) : "")
                color: root.tone
                font.family: Theme.monoFamily
                font.pixelSize: Theme.fs(Math.round(col.rh * 0.38))
              }
            }
            WidgetText {
              Layout.fillWidth: true
              text: modelData === "temp" ? "" : modelData.toUpperCase()
              color: root.subInk
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fs(Math.max(10, Math.round(col.rh * 0.36)))
            }
            WidgetText {
              Layout.preferredWidth: Math.round(col.rh * 1.7)
              horizontalAlignment: Text.AlignRight
              text: modelData === "temp" ? root.tempText : (root.host ? root.host.pctOf(modelData) : "")
              color: root.ink
              font.family: Theme.fontFamily; font.bold: true
              font.pixelSize: Theme.fs(Math.max(11, Math.round(col.rh * 0.44)))
            }
          }
        }
      }
    }
  }
}
