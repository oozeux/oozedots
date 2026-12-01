import QtQuick
import "../../COMMON"


HomeCard {
    id: root

    property string icon: ""
    property string label: ""
    property real value: -1
    property string target: "performance"
    property color accent: Theme.primary

    tint: root.accent

    property int ringMax: root.ringMax

    implicitHeight: root.ringMax + Theme.ds(16)

    HomeGauge {
        anchors.fill: parent
        anchors.margins: Theme.ds(4)
        icon: root.icon
        label: root.label
        value: root.value
        target: root.target
        ringMax: Theme.ds(84)
        accent: root.accent
    }
}
