// HomeNotifs.qml — DASHBOARD

import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"
import "../../Services/Notify"


HomeCard {
    id: root

    readonly property var recent: NotificationsBackend.list.slice(0, 2)

    visible: !Theme.dashSectionHidden("notifs")
    clickable: true
    implicitHeight: Theme.ds(96)
    onClicked: AppState.dashboardSection = "notifs"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.ds(10)
        spacing: Theme.ds(6)

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.ds(8)

            Text {
                text: NotificationsBackend.dnd ? OozeIcons.bellOff : OozeIcons.bell
                color: root.tint
                font.pixelSize: Theme.dfs(15)
                font.family: Theme.monoFamily
            }
            Text {
                Layout.fillWidth: true
                text: Translations.t("dashboardSectionNotifs")
                color: Theme.text
                font.pixelSize: Theme.dfs(12)
                font.bold: true
                font.family: Theme.fontFamily
                elide: Text.ElideRight
            }
            Rectangle {
                visible: NotificationsBackend.count > 0
                Layout.preferredWidth: Math.max(height, badge.implicitWidth + Theme.ds(10))
                Layout.preferredHeight: Theme.ds(18)
                radius: Theme.rad(Theme.cozy ? 0 : height / 2)
                color: Theme.withAlpha(root.tint, 0.3)

                Text {
                    id: badge
                    anchors.centerIn: parent
                    text: NotificationsBackend.count
                    color: Theme.text
                    font.pixelSize: Theme.dfs(10)
                    font.bold: true
                    font.family: Theme.fontFamily
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.divider
        }

        Text {
            visible: root.recent.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            verticalAlignment: Text.AlignVCenter
            text: Translations.t("notifEmpty")
            color: Theme.subtext
            font.pixelSize: Theme.dfs(11)
            font.family: Theme.fontFamily
            elide: Text.ElideRight
        }

        Repeater {
            model: root.recent

            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: Theme.ds(8)

                Rectangle {
                    Layout.preferredWidth: Theme.ds(26)
                    Layout.preferredHeight: Theme.ds(26)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Theme.rad(Theme.cozy ? 0 : Theme.ds(8))
                    color: Theme.withAlpha(root.tint, 0.22)

                    Text {
                        anchors.centerIn: parent
                        text: OozeIcons.bell
                        color: root.tint
                        font.pixelSize: Theme.dfs(13)
                        font.family: Theme.monoFamily
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 0

                    Text {
                        Layout.fillWidth: true
                        text: modelData.appName !== "" ? modelData.appName : Translations.t("notifSystem")
                        color: Theme.text
                        font.pixelSize: Theme.dfs(11)
                        font.bold: true
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        text: modelData.summary
                        color: Theme.subtext
                        font.pixelSize: Theme.dfs(10)
                        font.family: Theme.fontFamily
                        elide: Text.ElideRight
                    }
                }
            }
        }

        Item { Layout.fillHeight: true; visible: root.recent.length > 0 }
    }
}
