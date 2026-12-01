import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"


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

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.ds(8)

            HomeCard {
                Layout.preferredWidth: Theme.ds(236)
                Layout.fillHeight: true
                implicitHeight: identity.implicitHeight + Theme.ds(24)
                wash: 0.1

                HomeIdentity {
                    id: identity
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.ds(12)
                    home: root.home
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                spacing: Theme.ds(8)

                HomeMedia {
                    Layout.fillWidth: true
                    tint: Theme.dashTone(3)
                    wash: 0.14
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.ds(8)

                    HomeRing {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        icon: OozeIcons.cpu
                        accent: Theme.dashTone(0)
                        wash: 0.16
                        label: "CPU"
                        value: root.home.sys.cpu
                    }
                    HomeRing {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        icon: OozeIcons.memory
                        accent: Theme.dashTone(1)
                        wash: 0.16
                        label: "RAM"
                        value: root.home.sys.ram
                    }
                    HomeRing {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        icon: OozeIcons.gpu
                        accent: Theme.dashTone(2)
                        wash: 0.16
                        label: "GPU"
                        value: root.home.sys.gpu
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.ds(8)

            HomeVolume {
                Layout.preferredWidth: Theme.ds(268)
                tint: Theme.dashTone(1)
                wash: 0.07
            }
            HomeToggles {
                Layout.fillWidth: true
                cardHeight: Theme.ds(66)
            }
        }
    }
}
