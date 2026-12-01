// WidgetColorPicker — selector de color de widget: botón Auto (color del tema), muestras rápidas y campo hexadecimal.

import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"
import ".."

ColumnLayout {
  id: root
  spacing: 8

  property string value: ""
  property bool open: false
  property var presets: ["#0d0e11", "#1b1d29", "#2a1f3d", "#10243a", "#12301f", "#3a1c2c", "#ffffff", "#d9c7ff", "#a8c8ff", "#9fe6c2", "#ffc4dd", "#ffd98a", "#ff8a8a"]

  signal picked(string hex)

  readonly property bool valid: /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(root.value)

  function normalize(t) {
    let v = String(t).trim()
    if (v === "") return ""
    if (v.charAt(0) !== "#") v = "#" + v
    return /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(v) ? v.toLowerCase() : null
  }

  // ─── Cabecera ───
  Rectangle {
    Layout.fillWidth: true
    Layout.preferredHeight: 36
    radius: Theme.rad(10)
    color: Theme.surfaceHigh
    border.width: 1
    border.color: Theme.divider

    RowLayout {
      anchors { fill: parent; leftMargin: 8; rightMargin: 12 }
      spacing: 10
      Rectangle {
        Layout.preferredWidth: 22; Layout.preferredHeight: 22
        radius: Theme.rad(6)
        color: root.valid ? root.value : "transparent"
        border.width: 1
        border.color: Theme.divider
      }
      Text {
        Layout.fillWidth: true
        text: root.valid ? root.value : Translations.t("wgColorAuto")
        color: Theme.text
        font.pixelSize: Theme.sfs(12)
        font.family: Theme.monoFamily
      }
      Text {
        text: root.open ? "󰅃" : "󰅀"
        color: Theme.subtext
        font.pixelSize: Theme.sfs(14)
        font.family: Theme.monoFamily
      }
    }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.open = !root.open }
  }

  // ─── Muestras ───
  Flow {
    visible: root.open
    Layout.fillWidth: true
    spacing: 6

    Rectangle {
      width: 30; height: 30
      radius: Theme.rad(8)
      color: "transparent"
      border.width: !root.valid ? 2 : 1
      border.color: !root.valid ? Theme.primary : Theme.divider
      Text {
        anchors.centerIn: parent
        text: Translations.t("wgColorAuto")
        color: Theme.text
        font.pixelSize: Theme.sfs(9)
        font.family: Theme.fontFamily
      }
      MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.picked("") }
    }

    Repeater {
      model: root.presets
      delegate: Rectangle {
        required property string modelData
        width: 30; height: 30
        radius: Theme.rad(8)
        color: modelData
        border.width: root.valid && root.value.toLowerCase() === modelData ? 2 : 1
        border.color: root.valid && root.value.toLowerCase() === modelData ? Theme.primary : Theme.divider
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(modelData) }
      }
    }
  }

  // ─── Hexadecimal ───
  RowLayout {
    visible: root.open
    Layout.fillWidth: true
    spacing: 8

    Rectangle {
      Layout.preferredWidth: 34; Layout.preferredHeight: 34
      radius: Theme.rad(9)
      color: root.valid ? root.value : "transparent"
      border.width: 1
      border.color: Theme.divider
    }
    SettingsField {
      mono: true
      placeholder: "#rrggbb"
      value: root.value
      onSubmitted: text => {
        const v = root.normalize(text)
        if (v !== null) root.picked(v)
      }
    }
  }
}
