// HomeControl.qml — DASHBOARD

import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Brightness"


Item {
    id: root

    property var home

    implicitHeight: col.implicitHeight

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.ds(8)

        Item {
            id: cols
            Layout.fillWidth: true
            Layout.preferredHeight: Math.max(leftCol.implicitHeight, midCol.implicitHeight)

            readonly property bool mediaOn: !Theme.dashSectionHidden("mpris")
            readonly property bool notifsOn: !Theme.dashSectionHidden("notifs")
            readonly property bool midOn: cols.mediaOn || cols.notifsOn || BrightnessBackend.available
            readonly property int sideW: cols.midOn ? Theme.ds(208) : cols.width
            readonly property int gap: Theme.ds(8)

            ColumnLayout {
                id: leftCol
                x: 0
                width: cols.sideW
                height: cols.height
                spacing: Theme.ds(4)

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.ds(10)

                    HomeAvatar {
                        Layout.alignment: Qt.AlignVCenter
                        size: Theme.ds(46)
                        onEditRequested: root.home.requestProfile()
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: root.home.greeting
                            color: Theme.text
                            font.pixelSize: Theme.dfs(15)
                            font.bold: true
                            font.family: Theme.fontFamily
                            elide: Text.ElideRight
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Theme.ds(4)

                            Text {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: root.home.userName
                                color: Theme.primary
                                font.pixelSize: Theme.dfs(13)
                                font.family: Theme.fontFamily
                                elide: Text.ElideRight
                            }
                            Text {
                                text: OozeIcons.heartOutline
                                color: Theme.primary
                                font.pixelSize: Theme.dfs(13)
                                font.family: Theme.monoFamily
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    Layout.topMargin: Theme.ds(2)
                    color: Theme.divider
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theme.ds(5)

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
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: root.home.dayShort + ", " + root.home.now.getDate() + " " + root.home.monthShort + " " + root.home.now.getFullYear()
                    color: Theme.subtext
                    font.pixelSize: Theme.dfs(11)
                    font.family: Theme.fontFamily
                    elide: Text.ElideRight
                }

                Item { Layout.fillHeight: true; Layout.minimumHeight: Theme.ds(2) }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    HomeGauge {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: Theme.ds(72)
                        icon: OozeIcons.cpu
                        accent: Theme.dashTone(0)
                        label: "CPU"
                        value: root.home.sys.cpu
                    }
                    HomeGauge {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: Theme.ds(72)
                        icon: OozeIcons.memory
                        accent: Theme.dashTone(1)
                        label: "RAM"
                        value: root.home.sys.ram
                    }
                    HomeGauge {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        implicitHeight: Theme.ds(72)
                        icon: OozeIcons.gpu
                        accent: Theme.dashTone(2)
                        label: "GPU"
                        value: root.home.sys.gpu
                    }
                }

                HomeToggles {
                    Layout.fillWidth: true
                    Layout.topMargin: Theme.ds(6)
                    showNight: false
                    cardHeight: Theme.ds(58)
                }
            }

            ColumnLayout {
                id: midCol
                visible: cols.midOn
                x: cols.sideW + cols.gap
                width: cols.width - cols.sideW - cols.gap
                height: cols.height
                spacing: Theme.ds(8)

                HomeMediaWide {
                    Layout.fillWidth: true
                    tint: Theme.dashTone(0)
                    wash: 0.14
                    Layout.fillHeight: !cols.notifsOn && cols.mediaOn
                }
                HomeNotifs {
                    Layout.fillWidth: true
                    tint: Theme.dashTone(3)
                    wash: 0.14
                    Layout.fillHeight: true
                }
                HomeBrightness {
                    Layout.fillWidth: true
                    tint: Theme.dashTone(4)
                    wash: 0.14
                    Layout.fillHeight: !cols.mediaOn && !cols.notifsOn
                    visible: BrightnessBackend.available
                }
            }
        }
    }
}
