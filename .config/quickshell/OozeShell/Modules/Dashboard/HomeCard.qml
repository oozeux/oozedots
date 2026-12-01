import QtQuick
import "../../COMMON"


SkinRect {
    id: root

    property color tint: Theme.primary
    property real wash: 0
    property bool clickable: false
    readonly property bool hovered: hoverArea.containsMouse
    signal clicked()

    radius: Theme.rad(Theme.cozy ? 0 : Theme.ds(16))
    raised: Theme.cozy
    depth: 2
    inkColor: Theme.ink
    color: Theme.cozy ? "transparent" : (root.clickable && root.hovered ? MdTokens.containerHighest : MdTokens.containerHigh)
    border.width: Theme.cozy ? 0 : Theme.bw1
    border.color: Theme.withAlpha(root.tint, 0.2 + root.wash * 0.8)
    Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }

    Rectangle {
        visible: root.wash > 0 && !Theme.cozy
        anchors.fill: parent
        radius: root.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.withAlpha(root.tint, root.wash) }
            GradientStop { position: 1.0; color: Theme.withAlpha(root.tint, root.wash * 0.2) }
        }
    }

    CozyBox {
        visible: Theme.cozy
        anchors.fill: parent
        anchors.bottomMargin: Theme.shadowY
        notch: 4
        fillTop: Theme.mix(Theme.surface, root.tint, root.clickable && root.hovered ? 0.2 : 0.1)
        fillBottom: Theme.mix(Theme.surface, root.tint, 0.02)
    }

    MouseArea {
        id: hoverArea
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.clickable
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
}
