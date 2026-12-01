import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"


ColumnLayout {
    id: ident

    property var home
    property int avatarSize: Theme.ds(54)
    property int clockSize: Theme.dfs(40)

    spacing: Theme.ds(4)

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.ds(10)

        HomeAvatar {
            size: ident.avatarSize
            onEditRequested: ident.home.requestProfile()
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: ident.home.greeting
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
                    text: ident.home.userName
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

    RowLayout {
        Layout.topMargin: Theme.ds(6)
        spacing: Theme.ds(5)

        Text {
            text: ident.home.timeText
            color: Theme.text
            font.pixelSize: ident.clockSize
            font.bold: true
            font.family: Theme.fontFamily
        }
        Text {
            visible: ident.home.ampmText !== ""
            Layout.alignment: Qt.AlignBottom
            Layout.bottomMargin: Theme.ds(8)
            text: ident.home.ampmText
            color: Theme.subtext
            font.pixelSize: Theme.dfs(12)
            font.bold: true
            font.family: Theme.fontFamily
        }
    }

    Text {
        Layout.fillWidth: true
        text: ident.home.dateText + "  ·  " + ident.home.dayText
        color: Theme.subtext
        font.pixelSize: Theme.dfs(11)
        font.family: Theme.fontFamily
        elide: Text.ElideRight
    }

    Rectangle {
        Layout.topMargin: Theme.ds(4)
        Layout.preferredHeight: Theme.ds(28)
        Layout.preferredWidth: chip.implicitWidth + Theme.ds(20)
        radius: Theme.rad(Theme.cozy ? 0 : height / 2)
        color: chipArea.containsMouse ? MdTokens.controlStrong : MdTokens.container
        border.width: Theme.cozy ? Theme.bw1 : 0
        border.color: Theme.ink
        Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }

        RowLayout {
            id: chip
            anchors.centerIn: parent
            spacing: Theme.ds(6)
            Text {
                text: OozeIcons.calendar
                color: Theme.primary
                font.pixelSize: Theme.dfs(12)
                font.family: Theme.monoFamily
            }
            Text {
                text: ident.home.eventsText
                color: Theme.text
                font.pixelSize: Theme.dfs(10)
                font.family: Theme.fontFamily
            }
        }
        MouseArea {
            id: chipArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: AppState.dashboardSection = "calendar"
        }
    }
}
