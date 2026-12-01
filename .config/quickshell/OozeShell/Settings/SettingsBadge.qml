// SettingsBadge

import QtQuick
import QtQuick.Layouts
import "../COMMON"

Rectangle {
  id: badge

  property string text: ""
  property string kind: "accent"

  readonly property color tone: badge.kind === "ok" ? "#5ac47f"
                              : (badge.kind === "muted" ? Theme.subtext : Theme.primary)

  visible: badge.text !== ""
  Layout.alignment: Qt.AlignVCenter
  implicitWidth: label.implicitWidth + 16
  implicitHeight: label.implicitHeight + 6
  radius: Theme.rad(Theme.cozy ? 3 : height / 2)
  color: Theme.withAlpha(badge.tone, 0.16)

  Text {
    id: label
    anchors.centerIn: parent
    text: badge.text
    color: badge.tone
    font.bold: true
    font.pixelSize: Theme.sfs(10)
    font.family: Theme.fontFamily
  }
}
