// DashboardBack.qml — DASHBOARD

import QtQuick
import "../../COMMON"


Item {
    id: root

    signal backRequested()

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: Theme.cozy ? 2 : 1
        color: Theme.cozy ? Theme.ink : Theme.divider
    }

    Rectangle {
        id: backBtn
        anchors.left: parent.left
        anchors.leftMargin: Theme.ds(12)
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.ds(30)
        height: Theme.ds(30)
        radius: Theme.rad(Theme.cozy ? Theme.ds(8) : width / 2)
        color: backMouse.containsMouse ? (Theme.cozy ? Theme.surface : MdTokens.controlStrong) : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }
        scale: Theme.cozy ? 1.0 : (backMouse.pressed ? 0.90 : 1.0)
        Behavior on scale { NumberAnimation { duration: Theme.animDuration(150); easing.type: Easing.OutBack } }

        Text {
            anchors.centerIn: parent
            text: OozeIcons.close
            color: Theme.text
            font.pixelSize: Theme.dfs(18)
            font.family: Theme.monoFamily
        }
        MouseArea {
            id: backMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.backRequested()
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Theme.ds(14)
        anchors.verticalCenter: parent.verticalCenter
        width: escText.implicitWidth + Theme.ds(12)
        height: Theme.ds(20)
        radius: Theme.rad(Theme.cozy ? 0 : Theme.ds(6))
        color: "transparent"
        border.width: 1
        border.color: MdTokens.edgeSoft

        Text {
            id: escText
            anchors.centerIn: parent
            text: "Esc"
            color: Theme.mix(Theme.subtext, Theme.text, 0.4)
            font.pixelSize: Theme.dfs(9)
            font.family: Theme.fontFamily
        }
    }
}
