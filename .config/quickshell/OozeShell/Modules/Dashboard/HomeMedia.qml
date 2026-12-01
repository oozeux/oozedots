import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../COMMON"
import "../../Services/Lang"
import "../../Services/Mpris"


HomeCard {
    id: root

    readonly property bool hasPlayer: MprisBackend.activePlayers.length > 0
    readonly property bool playing: MprisBackend.currentStatus === "Playing"
    readonly property bool hasArt: root.hasPlayer && MprisBackend.currentArt !== ""

    visible: !Theme.dashSectionHidden("mpris")
    clickable: true
    implicitHeight: Theme.ds(66)
    onClicked: AppState.dashboardSection = "mpris"

    component Ctl: Rectangle {
        id: ctl
        property color accent: Theme.primary
        property string glyph: ""
        property bool main: false
        signal pressed()
        Layout.preferredWidth: ctl.main ? Theme.ds(38) : Theme.ds(30)
        Layout.preferredHeight: Layout.preferredWidth
        Layout.alignment: Qt.AlignVCenter
        radius: Theme.rad(Theme.cozy ? 0 : width / 2)
        color: ctl.main ? ctl.accent : (ctlArea.containsMouse ? MdTokens.controlStrong : MdTokens.container)
        border.width: Theme.cozy ? Theme.bw1 : 0
        border.color: Theme.ink
        Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }
        scale: ctlArea.pressed ? 0.92 : 1.0
        Behavior on scale { NumberAnimation { duration: Theme.animDuration(120) } }

        Text {
            anchors.centerIn: parent
            text: ctl.glyph
            color: ctl.main ? Theme.textOnPrimary : Theme.text
            font.pixelSize: Theme.dfs(ctl.main ? 18 : 15)
            font.family: Theme.monoFamily
        }
        MouseArea {
            id: ctlArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ctl.pressed()
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theme.ds(10)
        spacing: Theme.ds(10)

        ClippingRectangle {
            Layout.preferredWidth: Theme.ds(46)
            Layout.preferredHeight: Theme.ds(46)
            Layout.alignment: Qt.AlignVCenter
            radius: Theme.rad(Theme.cozy ? 0 : Theme.ds(10))
            color: Theme.withAlpha(root.tint, 0.22)

            Text {
                visible: !root.hasArt || art.status !== Image.Ready
                anchors.centerIn: parent
                text: OozeIcons.music
                color: root.tint
                font.pixelSize: Theme.dfs(18)
                font.family: Theme.monoFamily
            }
            Image {
                id: art
                anchors.fill: parent
                source: root.hasArt ? MprisBackend.currentArt : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize: Qt.size(Theme.ds(46) * 2, Theme.ds(46) * 2)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Text {
                Layout.fillWidth: true
                text: root.hasPlayer && MprisBackend.currentTitle !== "" ? MprisBackend.currentTitle : Translations.t("homeNothingPlaying")
                color: Theme.text
                font.pixelSize: Theme.dfs(13)
                font.bold: true
                font.family: Theme.fontFamily
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: root.hasPlayer && MprisBackend.currentArtist !== ""
                    ? MprisBackend.currentArtist : Translations.t("homeNoMedia")
                color: Theme.subtext
                font.pixelSize: Theme.dfs(10)
                font.family: Theme.fontFamily
                elide: Text.ElideRight
            }
        }

        Ctl { accent: root.tint; glyph: OozeIcons.skipPrev; onPressed: MprisBackend.runCtl(["previous"]) }
        Ctl { accent: root.tint; main: true; glyph: root.playing ? OozeIcons.pause : OozeIcons.play; onPressed: MprisBackend.runCtl(["play-pause"]) }
        Ctl { accent: root.tint; glyph: OozeIcons.skipNext; onPressed: MprisBackend.runCtl(["next"]) }
    }
}
