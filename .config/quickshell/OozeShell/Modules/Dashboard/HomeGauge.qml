// HomeGauge.qml — DASHBOARD

import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../Widgets/sysinfo"


Item {
    id: root

    property string icon: ""
    property string label: ""
    property real value: -1
    property string target: "performance"
    property int ringMax: 0
    property color accent: Theme.primary

    readonly property bool hot: root.value >= 85
    readonly property color tone: root.hot ? Theme.error : root.accent

    implicitWidth: Theme.ds(76)
    implicitHeight: Theme.ds(92)

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.ds(2)

        Item { Layout.fillHeight: true; visible: root.ringMax > 0 }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: root.ringMax === 0
            Layout.preferredHeight: root.ringMax

            RingGauge {
                anchors.centerIn: parent
                width: root.ringMax > 0 ? Math.min(parent.width, parent.height, root.ringMax) : Math.min(parent.width, parent.height)
                height: width
                value: root.value < 0 ? 0 : root.value / 100
                ok: root.value >= 0
                tone: root.tone
                sweep: 270
                stroke: Math.max(4, Math.round(width * 0.11))
            }
            Text {
                anchors.centerIn: parent
                text: root.value < 0 ? "—" : Math.round(root.value) + "%"
                color: Theme.text
                font.pixelSize: Theme.dfs(14)
                font.bold: true
                font.family: Theme.fontFamily
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theme.ds(4)

            Text {
                text: root.icon
                color: root.tone
                font.pixelSize: Theme.dfs(12)
                font.family: Theme.monoFamily
            }
            Text {
                text: root.label
                color: Theme.subtext
                font.pixelSize: Theme.dfs(10)
                font.family: Theme.fontFamily
            }
        }

        Item { Layout.fillHeight: true; visible: root.ringMax > 0 }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (!Theme.dashSectionHidden(root.target)) AppState.dashboardSection = root.target
    }
}
