// SettingsScrollBar

import QtQuick
import "../COMMON"

Item {
  id: bar

  required property Flickable flickable
  property real topInset: 8
  property real bottomInset: 8
  property real edgeGap: 3
  property real hitInset: 12

  readonly property real overflow: bar.flickable.contentHeight - bar.flickable.height
  readonly property bool scrollable: bar.overflow > 1
  readonly property bool active: bar.flickable.moving || bar.flickable.flicking || track.pressed || track.containsMouse
  readonly property real thumbWidth: Theme.cozy ? 8 : 10
  readonly property real thumbHeight: Math.max(36, bar.height * bar.flickable.height / Math.max(1, bar.flickable.contentHeight))
  readonly property real travel: Math.max(1, bar.height - bar.thumbHeight)

  visible: bar.scrollable
  width: 18
  anchors {
    top: parent.top
    bottom: parent.bottom
    right: parent.right
    topMargin: bar.topInset
    bottomMargin: bar.bottomInset
    rightMargin: bar.edgeGap
  }

  MouseArea {
    id: track
    anchors { fill: parent; leftMargin: -bar.hitInset }
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    preventStealing: true
    cursorShape: Qt.PointingHandCursor
    property real grabOffset: 0
    function seek(y) {
      bar.flickable.contentY = bar.clampY((y - track.grabOffset) / bar.travel * bar.overflow)
    }
    onPressed: mouse => {
      if (mouse.y >= thumb.y && mouse.y <= thumb.y + thumb.height) {
        track.grabOffset = mouse.y - thumb.y
      } else {
        track.grabOffset = bar.thumbHeight / 2
        track.seek(mouse.y)
      }
    }
    onPositionChanged: mouse => { if (track.pressed) track.seek(mouse.y) }
  }

  Rectangle {
    anchors { top: parent.top; bottom: parent.bottom; horizontalCenter: parent.horizontalCenter }
    width: bar.thumbWidth
    radius: width / 2
    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.10)
    opacity: bar.active ? 1 : 0.5
    Behavior on opacity { NumberAnimation { duration: Theme.animDuration(160) } }
  }

  Rectangle {
    id: thumb
    width: bar.thumbWidth
    height: bar.thumbHeight
    radius: width / 2
    anchors.horizontalCenter: parent.horizontalCenter
    y: bar.overflow > 0 ? bar.travel * (bar.flickable.contentY / bar.overflow) : 0
    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b,
                   track.pressed ? 0.95 : (bar.active ? 0.75 : 0.40))
    Behavior on color { ColorAnimation { duration: Theme.animDuration(160) } }
  }

  function clampY(y) {
    return Math.max(0, Math.min(bar.overflow, y))
  }
}
