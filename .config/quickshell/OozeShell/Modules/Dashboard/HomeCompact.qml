import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"
import "../../Services/Audio"


Item {
    id: root

    property var home
    readonly property bool mediaOn: !Theme.dashSectionHidden("mpris")

    implicitHeight: col.implicitHeight

    Component.onCompleted: AudioBackend.acquireWatch()
    Component.onDestruction: AudioBackend.releaseWatch()

    component TileHead: RowLayout {
        id: head
        property string icon: ""
        property string label: ""
        property color accent: Theme.primary
        spacing: Theme.ds(6)

        Rectangle {
            Layout.preferredWidth: Theme.ds(18)
            Layout.preferredHeight: Theme.ds(18)
            radius: Theme.rad(Theme.cozy ? 0 : Theme.ds(7))
            color: Theme.withAlpha(head.accent, Theme.cozy ? 0.32 : 0.2)
            border.width: Theme.cozy ? 2 : 0
            border.color: Theme.ink

            Text {
                anchors.centerIn: parent
                text: head.icon
                color: head.accent
                font.pixelSize: Theme.dfs(10)
                font.family: Theme.monoFamily
            }
        }
        Text {
            Layout.fillWidth: true
            text: head.label
            color: Theme.text
            font.pixelSize: Theme.dfs(10)
            font.bold: true
            font.family: Theme.fontFamily
            elide: Text.ElideRight
        }
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.ds(6)

        Item {
            Layout.fillWidth: true
            implicitHeight: headRow.implicitHeight + (root.mediaOn ? 0 : Theme.ds(20))

            HomeCard {
                anchors.fill: parent
                visible: !root.mediaOn
            }

            RowLayout {
                id: headRow
                anchors.fill: parent
                anchors.margins: root.mediaOn ? 0 : Theme.ds(10)
                spacing: Theme.ds(10)

                HomeAvatar {
                    Layout.alignment: Qt.AlignVCenter
                    size: Theme.ds(40)
                    onEditRequested: root.home.requestProfile()
                }
                ColumnLayout {
                    Layout.fillWidth: !root.mediaOn
                    Layout.preferredWidth: root.mediaOn ? Theme.ds(104) : -1
                    Layout.minimumWidth: 0
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: root.home.greeting
                        color: Theme.text
                        font.pixelSize: Theme.dfs(13)
                        font.bold: true
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.home.userName
                        color: Theme.primary
                        font.pixelSize: Theme.dfs(12)
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }
                }
                HomeMedia {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredWidth: Theme.ds(300)
                }
                ColumnLayout {
                    visible: !root.mediaOn
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    RowLayout {
                        Layout.alignment: Qt.AlignRight
                        spacing: Theme.ds(4)

                        Text {
                            text: root.home.timeText
                            color: Theme.text
                            font.pixelSize: Theme.dfs(34)
                            font.bold: true
                            font.family: Theme.fontFamily
                        }
                        Text {
                            visible: root.home.ampmText !== ""
                            Layout.alignment: Qt.AlignBottom
                            Layout.bottomMargin: Theme.ds(7)
                            text: root.home.ampmText
                            color: Theme.subtext
                            font.pixelSize: Theme.dfs(12)
                            font.bold: true
                            font.family: Theme.fontFamily
                        }
                    }
                    Text {
                        Layout.alignment: Qt.AlignRight
                        text: root.home.dayShort + ", " + root.home.dateText
                        color: Theme.subtext
                        font.pixelSize: Theme.dfs(11)
                        font.family: Theme.fontFamily
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.ds(8)

            HomeCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Theme.ds(80)
                tint: Theme.dashTone(0)
                wash: 0.16

                HomeGauge {
                    anchors.fill: parent
                    anchors.margins: Theme.ds(2)
                    icon: OozeIcons.cpu
                    accent: Theme.dashTone(0)
                    label: "CPU"
                    value: root.home.sys.cpu
                }
            }
            HomeCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Theme.ds(80)
                tint: Theme.dashTone(1)
                wash: 0.16

                HomeGauge {
                    anchors.fill: parent
                    anchors.margins: Theme.ds(2)
                    icon: OozeIcons.memory
                    accent: Theme.dashTone(1)
                    label: "RAM"
                    value: root.home.sys.ram
                }
            }
            HomeCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Theme.ds(80)
                tint: Theme.dashTone(2)
                wash: 0.16

                HomeGauge {
                    anchors.fill: parent
                    anchors.margins: Theme.ds(2)
                    icon: OozeIcons.gpu
                    accent: Theme.dashTone(2)
                    label: "GPU"
                    value: root.home.sys.gpu
                }
            }

            HomeCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Theme.ds(80)
                clickable: true
                onClicked: AppState.dashboardSection = "audio"
                tint: Theme.dashTone(3)
                wash: 0.16

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.ds(8)
                    spacing: Theme.ds(2)

                    TileHead {
                        Layout.fillWidth: true
                        icon: AudioBackend.icon
                        accent: Theme.dashTone(3)
                        label: Translations.t("dashboardSectionAudio")
                    }
                    Text {
                        text: Math.round(AudioBackend.volume * 100) + "%"
                        color: Theme.text
                        font.pixelSize: Theme.dfs(18)
                        font.bold: true
                        font.family: Theme.fontFamily
                    }
                    Item { Layout.fillHeight: true }
                    HomeSlider {
                        Layout.fillWidth: true
                        value: AudioBackend.volume
                        fill: AudioBackend.muted ? Theme.subtext : Theme.dashTone(3)
                        onGrabbed: AudioBackend.dragging = true
                        onMoved: v => AudioBackend.setVolume(v)
                        onReleased: { AudioBackend.commit(); AudioBackend.dragging = false }
                    }
                }
            }

            HomeCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: Theme.ds(80)
                clickable: true
                onClicked: AppState.dashboardSection = "calendar"
                tint: Theme.dashTone(4)
                wash: 0.16

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.ds(8)
                    spacing: Theme.ds(1)

                    TileHead {
                        Layout.fillWidth: true
                        icon: OozeIcons.calendar
                        accent: Theme.dashTone(4)
                        label: Translations.t("homeDate")
                    }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theme.ds(4)

                        Text {
                            text: root.home.now.getDate()
                            color: Theme.text
                            font.pixelSize: Theme.dfs(18)
                            font.bold: true
                            font.family: Theme.fontFamily
                        }
                        Text {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignBottom
                            text: root.home.monthShort + " " + root.home.now.getFullYear()
                            color: Theme.subtext
                            font.pixelSize: Theme.dfs(10)
                            font.family: Theme.fontFamily
                            elide: Text.ElideRight
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.home.eventsText
                        color: Theme.dashTone(4)
                        font.pixelSize: Theme.dfs(9)
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }
                }
            }
        }

        HomeToggles {
            Layout.fillWidth: true
            cardHeight: Theme.ds(44)
        }
    }
}
