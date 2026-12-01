import QtQuick
import "../../COMMON"


Item {
    id: root

    property real size: Theme.ds(56)
    property bool editable: true
    signal editRequested()

    implicitWidth: root.size
    implicitHeight: root.size
    width: root.size
    height: root.size

    Avatar {
        x: 0
        y: 0
        size: root.size
        source: UserProfile.avatarUrl
        letter: UserProfile.shownName.length > 0 ? UserProfile.shownName.charAt(0).toUpperCase() : "?"
    }

    Rectangle {
        visible: root.editable
        width: Math.round(root.size * 0.36)
        height: width
        radius: Theme.rad(Theme.cozy ? 0 : width / 2)
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        color: editArea.containsMouse ? MdTokens.controlStrong : MdTokens.containerHighest
        border.width: Theme.bw1
        border.color: Theme.cozy ? Theme.ink : MdTokens.edgeSoft
        Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }

        Text {
            anchors.centerIn: parent
            text: OozeIcons.pencil
            color: Theme.text
            font.pixelSize: Math.round(parent.width * 0.58)
            font.family: Theme.monoFamily
        }
    }

    MouseArea {
        id: editArea
        anchors.fill: parent
        enabled: root.editable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.editRequested()
    }
}
