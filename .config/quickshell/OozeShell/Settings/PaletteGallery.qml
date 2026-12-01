import QtQuick
import QtQuick.Layouts
import "../COMMON"
import "../Services/Lang"

ColumnLayout {
  id: gal

  property var model: []
  property var current: null
  property string filter: "all"
  property var hovered: null
  property var host: null

  signal picked(var value)

  readonly property int cols: gal.width >= 560 ? 3 : 2

  readonly property var currentItem: {
    for (const m of gal.model) if (m.value === gal.current) return m
    return null
  }
  readonly property var shown: gal.hovered ?? gal.currentItem

  readonly property color pBg: gal.shown ? gal.shown.bg : Theme.bg
  readonly property color pSurface: gal.shown ? gal.shown.surface : Theme.surface
  readonly property color pHigh: gal.shown ? gal.shown.surfaceHigh : Theme.surfaceHigh
  readonly property color pPrimary: gal.shown ? gal.shown.color : Theme.primary
  readonly property color pTertiary: gal.shown ? gal.shown.tertiary : Theme.primary
  readonly property color pText: gal.shown ? gal.shown.text : Theme.text
  readonly property color pSubtext: gal.shown ? gal.shown.subtext : Theme.subtext
  readonly property color pOnPrimary: gal.shown ? gal.shown.onColor : Theme.textOnPrimary

  readonly property int darkCount: gal.model.filter(m => m.dark).length
  readonly property int lightCount: gal.model.length - gal.darkCount

  readonly property var filters: [
    { value: "all",   label: Translations.t("advPalAll") + " · " + gal.model.length },
    { value: "dark",  label: Translations.t("advPalDark") + " · " + gal.darkCount },
    { value: "light", label: Translations.t("advPalLight") + " · " + gal.lightCount }
  ]

  readonly property var groups: {
    const out = []
    for (const m of gal.model) {
      if (gal.filter === "dark" && !m.dark) continue
      if (gal.filter === "light" && m.dark) continue
      let g = null
      for (const x of out) if (x.id === m.group) { g = x; break }
      if (!g) { g = { id: m.group, items: [] }; out.push(g) }
      g.items.push(m)
    }
    return out
  }

  Layout.fillWidth: true
  spacing: 14

  Item {
    id: stageSlot
    Layout.fillWidth: true
    Layout.preferredHeight: stage.height + 4
    z: 10

    readonly property real shift: {
      const h = gal.host
      if (!h || !h.detailContent) return 0
      const slotTop = stageSlot.mapToItem(h.detailContent, 0, 0).y
      const want = h.detailScrollY - slotTop + 8
      return Math.max(0, Math.min(want, gal.height - stage.height))
    }

    Rectangle {
      visible: stageSlot.shift > 0
      x: 2
      y: stage.y + 3
      width: stage.width - 4
      height: stage.height
      radius: stage.radius
      color: Theme.withAlpha("#000000", 0.28)
    }

  Rectangle {
    id: stage
    y: stageSlot.shift
    width: stageSlot.width
    height: 112
    radius: Theme.rad(14)
    color: gal.pBg
    border.width: 1
    border.color: Theme.withAlpha(gal.pText, 0.14)
    clip: true
    Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }

    Rectangle {
      id: stageBar
      anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
      height: 22
      radius: Theme.rad(11)
      color: gal.pSurface
      Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }

      Row {
        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 6
        Rectangle {
          width: 10; height: 10; radius: Theme.rad(5)
          anchors.verticalCenter: parent.verticalCenter
          color: gal.pPrimary
          Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }
        }
        Rectangle {
          width: 46; height: 6; radius: Theme.rad(3)
          anchors.verticalCenter: parent.verticalCenter
          color: gal.pSubtext
          opacity: 0.5
          Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }
        }
      }
      Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 5
        Repeater {
          model: 3
          delegate: Rectangle {
            required property int index
            width: 10; height: 10; radius: Theme.rad(5)
            color: index === 0 ? gal.pTertiary : gal.pHigh
            Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }
          }
        }
      }
    }

    RowLayout {
      anchors { left: parent.left; right: parent.right; top: stageBar.bottom; bottom: parent.bottom; margins: 10 }
      spacing: 10

      Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Theme.rad(10)
        color: gal.pSurface
        Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }

        ColumnLayout {
          anchors { fill: parent; margins: 10 }
          spacing: 6

          Text {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: gal.shown ? gal.shown.label : ""
            color: gal.pText
            font.bold: true
            font.pixelSize: Theme.sfs(12)
            font.family: Theme.fontFamily
          }
          Rectangle {
            Layout.preferredWidth: 90
            Layout.preferredHeight: 6
            radius: Theme.rad(3)
            color: gal.pSubtext
            opacity: 0.55
          }
          Rectangle {
            Layout.preferredWidth: 60
            Layout.preferredHeight: 6
            radius: Theme.rad(3)
            color: gal.pSubtext
            opacity: 0.3
          }
          Item { Layout.fillHeight: true }
        }
      }

      ColumnLayout {
        Layout.preferredWidth: Math.max(96, stage.width * 0.34)
        Layout.fillHeight: true
        spacing: 8

        Rectangle {
          Layout.fillWidth: true
          Layout.fillHeight: true
          radius: Theme.rad(10)
          color: gal.pPrimary
          Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }

          Text {
            anchors.centerIn: parent
            text: Translations.t(gal.hovered ? "advPalPreview" : "advPalSelected")
            color: gal.pOnPrimary
            font.bold: true
            font.pixelSize: Theme.sfs(10)
            font.family: Theme.fontFamily
          }
        }
        Rectangle {
          Layout.fillWidth: true
          Layout.preferredHeight: 14
          radius: Theme.rad(7)
          color: gal.pTertiary
          Behavior on color { ColorAnimation { duration: Theme.animDuration(180) } }
        }
      }
    }
  }
  }

  SettingsChips {
    model: gal.filters
    current: gal.filter
    onPicked: v => gal.filter = v
  }

  Repeater {
    model: gal.groups

    delegate: ColumnLayout {
      id: grp
      required property var modelData

      Layout.fillWidth: true
      spacing: 8

      Text {
        Layout.fillWidth: true
        Layout.leftMargin: 2
        elide: Text.ElideRight
        text: Translations.t("advPalGroup_" + grp.modelData.id)
        color: Theme.subtext
        font.bold: true
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 1.1
        font.pixelSize: Theme.sfs(9)
        font.family: Theme.fontFamily
      }

      Flow {
        id: tiles
        Layout.fillWidth: true
        spacing: 10
        readonly property real tileW: Math.floor((width - spacing * (gal.cols - 1)) / gal.cols)

        Repeater {
          model: grp.modelData.items

          delegate: Rectangle {
            id: tile
            required property var modelData

            readonly property bool active: tile.modelData.value === gal.current
            readonly property bool hot: tileArea.containsMouse

            width: tiles.tileW
            height: tileCol.implicitHeight + 16
            radius: Theme.rad(12)
            color: tile.modelData.bg
            border.width: tile.active ? 2 : 1
            border.color: tile.active ? Theme.primary : Theme.withAlpha(tile.modelData.text, tile.hot ? 0.4 : 0.14)
            scale: tile.hot && !tile.active ? 1.015 : 1
            Behavior on scale { NumberAnimation { duration: Theme.animDuration(120) } }
            Behavior on border.color { ColorAnimation { duration: Theme.animDuration(150) } }

            ColumnLayout {
              id: tileCol
              anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
              spacing: 6

              RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 28
                spacing: 4

                Repeater {
                  model: [tile.modelData.surface, tile.modelData.surfaceHigh, tile.modelData.color, tile.modelData.tertiary]
                  delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.rad(7)
                    color: modelData
                  }
                }
              }

              RowLayout {
                Layout.fillWidth: true
                spacing: 6

                ColumnLayout {
                  Layout.fillWidth: true
                  Layout.minimumWidth: 0
                  spacing: 0

                  Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: tile.modelData.label
                    color: tile.modelData.text
                    font.bold: true
                    font.pixelSize: Theme.sfs(11)
                    font.family: Theme.fontFamily
                  }
                  Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: Translations.t(tile.modelData.dark ? "advPalDark" : "advPalLight")
                    color: tile.modelData.subtext
                    font.pixelSize: Theme.sfs(9)
                    font.family: Theme.fontFamily
                  }
                }

                Rectangle {
                  visible: tile.active
                  Layout.preferredWidth: 18
                  Layout.preferredHeight: 18
                  radius: Theme.rad(9)
                  color: Theme.primary

                  Text {
                    anchors.centerIn: parent
                    text: "󰄬"
                    color: Theme.textOnPrimary
                    font.pixelSize: 11
                    font.family: Theme.monoFamily
                  }
                }
              }
            }

            MouseArea {
              id: tileArea
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onEntered: gal.hovered = tile.modelData
              onExited: if (gal.hovered && gal.hovered.value === tile.modelData.value) gal.hovered = null
              onClicked: gal.picked(tile.modelData.value)
            }
          }
        }
      }
    }
  }
}
