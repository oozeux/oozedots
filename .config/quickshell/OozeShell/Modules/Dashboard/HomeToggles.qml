import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"
import "../../Services/NightLight"
import "../Power"


RowLayout {
    id: root

    property bool showProfile: true
    property bool showNight: true
    property int cardHeight: Theme.ds(58)

    spacing: Theme.ds(8)

    HomeCard {
        id: night
        visible: root.showNight
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: root.cardHeight
        tint: NightLightBackend.enabled ? Theme.primary : Theme.subtext
        clickable: true
        onClicked: NightLightBackend.toggle()

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.ds(12)
            anchors.rightMargin: Theme.ds(12)
            spacing: Theme.ds(10)

            Text {
                text: OozeIcons.moon
                color: NightLightBackend.enabled ? Theme.primary : Theme.subtext
                font.pixelSize: Theme.dfs(20)
                font.family: Theme.monoFamily
            }
            Text {
                Layout.fillWidth: true
                text: Translations.t("homeNightMode")
                color: Theme.text
                font.pixelSize: Theme.dfs(12)
                font.bold: true
                font.family: Theme.fontFamily
                elide: Text.ElideRight
            }
            Rectangle {
                Layout.preferredWidth: Theme.ds(40)
                Layout.preferredHeight: Theme.ds(22)
                radius: Theme.rad(Theme.cozy ? 0 : height / 2)
                color: NightLightBackend.enabled ? Theme.primary : Theme.withAlpha(Theme.text, 0.16)
                border.width: Theme.cozy ? Theme.bw1 : 0
                border.color: Theme.ink
                Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }

                Rectangle {
                    width: parent.height - Theme.ds(6)
                    height: width
                    radius: Theme.rad(Theme.cozy ? 0 : width / 2)
                    anchors.verticalCenter: parent.verticalCenter
                    x: NightLightBackend.enabled ? parent.width - width - Theme.ds(3) : Theme.ds(3)
                    color: NightLightBackend.enabled ? Theme.textOnPrimary : Theme.text
                    Behavior on x { NumberAnimation { duration: Theme.animDuration(160); easing.type: Easing.OutCubic } }
                }
            }
        }
    }

    HomeCard {
        id: profile
        visible: root.showProfile
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        Layout.preferredHeight: root.cardHeight
        clickable: !profile.picking
        property bool picking: false
        onClicked: profile.picking = true

        Timer { id: pickTimeout; interval: 5000; running: profile.picking; onTriggered: profile.picking = false }

        RowLayout {
            visible: !profile.picking
            anchors.fill: parent
            anchors.leftMargin: Theme.ds(12)
            anchors.rightMargin: Theme.ds(12)
            spacing: Theme.ds(10)

            Text {
                text: OozeIcons.performance
                color: Theme.primary
                font.pixelSize: Theme.dfs(20)
                font.family: Theme.monoFamily
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: Translations.t("dashboardSectionPerf")
                    color: Theme.text
                    font.pixelSize: Theme.dfs(12)
                    font.bold: true
                    font.family: Theme.fontFamily
                    elide: Text.ElideRight
                }
                Text {
                    Layout.fillWidth: true
                    text: {
                        const p = PowerProfile.profiles.find(x => x.key === PowerProfile.current)
                        return p ? Translations.t(p.labelKey) : PowerProfile.current
                    }
                    color: Theme.subtext
                    font.pixelSize: Theme.dfs(10)
                    font.family: Theme.fontFamily
                    elide: Text.ElideRight
                }
            }
            Text {
                text: OozeIcons.chevronDown
                color: Theme.subtext
                font.pixelSize: Theme.dfs(16)
                font.family: Theme.monoFamily
            }
        }

        RowLayout {
            visible: profile.picking
            anchors.fill: parent
            anchors.margins: Theme.ds(6)
            spacing: Theme.ds(5)

            Repeater {
                model: PowerProfile.profiles
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool current: PowerProfile.current === modelData.key
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.preferredWidth: 1
                    radius: Theme.rad(Theme.cozy ? 0 : Theme.ds(10))
                    color: current ? Theme.primary : (pickArea.containsMouse ? MdTokens.controlStrong : MdTokens.container)
                    border.width: Theme.cozy ? Theme.bw1 : 0
                    border.color: Theme.ink
                    Behavior on color { ColorAnimation { duration: Theme.animDuration(120) } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 0
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.icon
                            color: current ? Theme.textOnPrimary : Theme.primary
                            font.pixelSize: Theme.dfs(15)
                            font.family: Theme.monoFamily
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.min(implicitWidth, parent.parent.width - Theme.ds(4))
                            elide: Text.ElideRight
                            text: Translations.t(modelData.labelKey)
                            color: current ? Theme.textOnPrimary : Theme.text
                            font.pixelSize: Theme.dfs(9)
                            font.family: Theme.fontFamily
                        }
                    }
                    MouseArea {
                        id: pickArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { PowerProfile.set(modelData.key); profile.picking = false }
                    }
                }
            }
        }
    }

    Component.onCompleted: PowerProfile.setWanted("dashboard-home", true)
    Component.onDestruction: PowerProfile.setWanted("dashboard-home", false)
}
