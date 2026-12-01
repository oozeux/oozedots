// HomeSlider.qml — DASHBOARD

import QtQuick
import "../../COMMON"


Item {
    id: root

    property real value: 0
    property color fill: Theme.primary
    property bool showHandle: true
    readonly property bool pressed: area.pressed
    readonly property real ratio: Math.max(0, Math.min(1, root.value))

    signal grabbed()
    signal moved(real v)
    signal released()

    implicitHeight: Theme.ds(18)

    Rectangle {
        id: rail
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: Theme.ds(6)
        radius: Theme.rad(Theme.cozy ? 0 : height / 2)
        color: Theme.withAlpha(Theme.text, 0.14)
        border.width: Theme.cozy ? Theme.bw1 : 0
        border.color: Theme.ink

        Rectangle {
            width: Math.round(parent.width * root.ratio)
            height: parent.height
            radius: parent.radius
            color: root.fill
        }
    }

    Rectangle {
        visible: root.showHandle
        width: Theme.ds(14)
        height: width
        radius: Theme.rad(Theme.cozy ? 0 : width / 2)
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round((root.width - width) * root.ratio)
        color: Theme.cozy ? Theme.surface : Theme.text
        border.width: Theme.cozy ? Theme.bw1 : 0
        border.color: Theme.ink
        scale: area.pressed ? 1.15 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.animDuration(120) } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.topMargin: -Theme.ds(6)
        anchors.bottomMargin: -Theme.ds(6)
        cursorShape: Qt.PointingHandCursor
        function pick(mx) { return Math.max(0, Math.min(1, mx / root.width)) }
        onPressed: mouse => { root.grabbed(); root.moved(area.pick(mouse.x)) }
        onPositionChanged: mouse => { if (pressed) root.moved(area.pick(mouse.x)) }
        onReleased: root.released()
        onCanceled: root.released()
    }
}
