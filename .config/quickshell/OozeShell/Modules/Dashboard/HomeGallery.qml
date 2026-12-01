// HomeGallery.qml — DASHBOARD

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../COMMON"
import "../../Services/Lang"


Item {
    id: root

    property var home
    property url heroImage: ""
    readonly property bool hasImage: root.heroImage.toString() !== ""

    implicitHeight: col.implicitHeight

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.ds(6)

        // ── Fila superior ───────────────────────────────────────

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.ds(8)

            HomeCard {
                Layout.fillWidth: true
                Layout.preferredWidth: 5
                Layout.fillHeight: true
                implicitHeight: heroRow.implicitHeight + Theme.ds(20)

                RowLayout {
                    id: heroRow
                    anchors.fill: parent
                    anchors.margins: Theme.ds(10)
                    spacing: Theme.ds(12)

                    HomeIdentity {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        home: root.home
                        avatarSize: Theme.ds(44)
                        clockSize: Theme.dfs(36)
                    }

                    ClippingRectangle {
                        visible: root.hasImage
                        Layout.preferredWidth: Theme.ds(170)
                        Layout.fillHeight: true
                        radius: Theme.rad(Theme.cozy ? 0 : Theme.ds(12))
                        color: Theme.withAlpha(Theme.primary, 0.12)

                        Image {
                            anchors.fill: parent
                            source: root.heroImage
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            smooth: true
                            sourceSize.height: Math.ceil(height * Math.max(1, Screen.devicePixelRatio) * 1.5)
                        }
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 6
                Layout.fillHeight: true
                spacing: Theme.ds(8)

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.ds(8)

                    HomeRing {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        ringMax: Theme.ds(64)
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
                        ringMax: Theme.ds(64)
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
                        ringMax: Theme.ds(64)
                        icon: OozeIcons.gpu
                        accent: Theme.dashTone(2)
                        wash: 0.16
                        label: "GPU"
                        value: root.home.sys.gpu
                    }
                }

                HomeToggles {
                    Layout.fillWidth: true
                    cardHeight: Theme.ds(50)
                }
            }
        }

        // ── Fila de medios ──────────────────────────────────────

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.ds(8)

            HomeMedia {
                Layout.fillWidth: true
                Layout.preferredWidth: 3
                tint: Theme.dashTone(3)
                wash: 0.14
            }
            HomeVolume {
                Layout.fillWidth: true
                Layout.preferredWidth: 2
                Layout.fillHeight: true
                tint: Theme.dashTone(1)
                wash: 0.07
            }
        }
    }
}
