import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"
import "../../Services/Audio"


HomeCard {
    id: root

    property bool showOutput: true

    readonly property var sink: AudioBackend.sinkNode
    readonly property string outputName: root.sink
        ? (root.sink.nickname || root.sink.description || root.sink.name || "—") : "—"

    implicitHeight: root.showOutput ? Theme.ds(66) : Theme.ds(44)

    Component.onCompleted: AudioBackend.acquireWatch()
    Component.onDestruction: AudioBackend.releaseWatch()

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.ds(12)
        anchors.rightMargin: Theme.ds(12)
        anchors.topMargin: Theme.ds(8)
        anchors.bottomMargin: Theme.ds(8)
        spacing: Theme.ds(4)

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theme.ds(10)

            Text {
                Layout.alignment: Qt.AlignVCenter
                text: AudioBackend.icon
                color: AudioBackend.muted ? Theme.subtext : root.tint
                font.pixelSize: Theme.dfs(18)
                font.family: Theme.monoFamily

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -Theme.ds(4)
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AudioBackend.toggleMute()
                }
            }

            Item {
                id: slider
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: Theme.ds(18)

                readonly property real ratio: Math.max(0, Math.min(1, AudioBackend.volume))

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
                        width: Math.round(parent.width * slider.ratio)
                        height: parent.height
                        radius: parent.radius
                        color: AudioBackend.muted ? Theme.subtext : root.tint
                    }
                }

                Rectangle {
                    width: Theme.ds(14)
                    height: width
                    radius: Theme.rad(Theme.cozy ? 0 : width / 2)
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.round((slider.width - width) * slider.ratio)
                    color: Theme.cozy ? Theme.surface : Theme.text
                    border.width: Theme.cozy ? Theme.bw1 : 0
                    border.color: Theme.ink
                    scale: dragArea.pressed ? 1.15 : 1.0
                    Behavior on scale { NumberAnimation { duration: Theme.animDuration(120) } }
                }

                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    function apply(mx) { AudioBackend.setVolume(Math.max(0, Math.min(1, mx / slider.width))) }
                    onPressed: mouse => { AudioBackend.dragging = true; dragArea.apply(mouse.x) }
                    onPositionChanged: mouse => { if (pressed) dragArea.apply(mouse.x) }
                    onReleased: { AudioBackend.commit(); AudioBackend.dragging = false }
                    onCanceled: { AudioBackend.commit(); AudioBackend.dragging = false }
                }
            }

            Text {
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: Theme.ds(38)
                horizontalAlignment: Text.AlignRight
                text: Math.round(AudioBackend.volume * 100) + "%"
                color: Theme.text
                font.pixelSize: Theme.dfs(12)
                font.bold: true
                font.family: Theme.fontFamily
            }
        }

        RowLayout {
            visible: root.showOutput
            Layout.fillWidth: true
            spacing: Theme.ds(6)

            Text {
                text: Translations.t("homeOutput")
                color: Theme.subtext
                font.pixelSize: Theme.dfs(10)
                font.family: Theme.fontFamily
            }
            Text {
                Layout.fillWidth: true
                text: root.outputName
                color: Theme.text
                font.pixelSize: Theme.dfs(10)
                font.family: Theme.fontFamily
                elide: Text.ElideRight
            }
            Text {
                text: OozeIcons.chevronDown
                color: Theme.subtext
                font.pixelSize: Theme.dfs(14)
                font.family: Theme.monoFamily
            }
        }
    }

    MouseArea {
        visible: root.showOutput
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Theme.ds(24)
        cursorShape: Qt.PointingHandCursor
        onClicked: AppState.dashboardSection = "audio"
    }
}
