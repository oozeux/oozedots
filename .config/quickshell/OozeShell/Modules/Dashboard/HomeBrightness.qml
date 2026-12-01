// HomeBrightness.qml — DASHBOARD

import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Brightness"


HomeCard {
    id: root

    implicitHeight: Theme.ds(46)

    Component.onCompleted: BrightnessBackend.acquireWatch()
    Component.onDestruction: BrightnessBackend.releaseWatch()

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.ds(12)
        anchors.rightMargin: Theme.ds(12)
        spacing: Theme.ds(10)

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: OozeIcons.brightnessHigh
            color: root.tint
            font.pixelSize: Theme.dfs(18)
            font.family: Theme.monoFamily
        }

        HomeSlider {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            value: BrightnessBackend.brightness
            fill: root.tint
            onGrabbed: BrightnessBackend.dragging = true
            onMoved: v => BrightnessBackend.setBrightness(v)
            onReleased: { BrightnessBackend.commit(); BrightnessBackend.dragging = false }
        }
    }
}
