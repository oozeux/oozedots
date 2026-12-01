import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"
import "../Power"


HomeCard {
    id: root

    readonly property var defs: ({
        shutdown:    { power: true,  icon: OozeIcons.power,       labelKey: "powerShutdown" },
        reboot:      { power: true,  icon: OozeIcons.reboot,      labelKey: "powerReboot" },
        lock:        { power: true,  icon: OozeIcons.lock,        labelKey: "powerLock" },
        suspend:     { power: true,  icon: OozeIcons.suspend,     labelKey: "powerSuspend" },
        logout:      { power: true,  icon: OozeIcons.logout,      labelKey: "powerLogout" },
        mpris:       { power: false, icon: OozeIcons.music,       labelKey: "dashboardSectionMpris" },
        performance: { power: false, icon: OozeIcons.performance, labelKey: "dashboardSectionPerf" },
        audio:       { power: false, icon: OozeIcons.volume,      labelKey: "dashboardSectionAudio" },
        focus:       { power: false, icon: OozeIcons.pomodoro,    labelKey: "dashboardSectionFocus" },
        calendar:    { power: false, icon: OozeIcons.calendar,    labelKey: "dashboardSectionCalendar" },
        quickaccess: { power: false, icon: OozeIcons.settings,    labelKey: "dashboardSectionSettings" }
    })

    readonly property var items: (Theme.pillMode ? Theme.dashHomeButtons : Theme.dashBarHomeButtons).filter(id => root.defs[id] !== undefined && (root.defs[id].power || !Theme.dashSectionHidden(id)))
    readonly property bool labels: Theme.pillMode ? Theme.dashHomeLabels : Theme.dashBarHomeLabels

    property bool tinted: true
    property int rowHeightLabels: Theme.ds(64)
    property int rowHeightPlain: Theme.ds(46)
    property int iconSize: Theme.dfs(20)
    property string pendingId: ""
    Timer { id: pendingTimer; interval: 3000; onTriggered: root.pendingId = "" }

    function fire(id) {
        const d = root.defs[id]
        if (!d) return
        if (!d.power) {
            AppState.dashboardSection = id
            return
        }
        if (root.pendingId === id) {
            pendingTimer.stop()
            root.pendingId = ""
            const a = PowerActions.byId(id)
            AppState.closeDashboard()
            PowerActions.run(a)
            return
        }
        root.pendingId = id
        pendingTimer.restart()
    }

    implicitHeight: root.labels ? root.rowHeightLabels : root.rowHeightPlain

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.ds(6)
        anchors.rightMargin: Theme.ds(6)
        spacing: 0

        Repeater {
            model: root.items
            delegate: Item {
                id: cell
                required property string modelData
                required property int index
                readonly property var def: root.defs[modelData]
                readonly property bool armed: root.pendingId === modelData
                readonly property color tone: cell.armed ? Theme.error : (root.tinted ? Theme.dashTone(cell.index) : Theme.primary)

                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1

                Rectangle {
                    visible: cell.index > 0
                    width: 1
                    height: parent.height * 0.5
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.left: parent.left
                    color: Theme.divider
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: Theme.ds(4)
                    radius: Theme.rad(Theme.cozy ? 0 : Theme.ds(12))
                    color: cell.armed ? Theme.withAlpha(Theme.error, 0.18)
                         : (cellArea.containsMouse ? MdTokens.controlStrong : "transparent")
                    Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }
                    scale: cellArea.pressed ? 0.96 : 1.0
                    Behavior on scale { NumberAnimation { duration: Theme.animDuration(120) } }

                    Column {
                        anchors.centerIn: parent
                        spacing: Theme.ds(2)
                        width: parent.width - Theme.ds(6)

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: cell.def.icon
                            color: cell.tone
                            font.pixelSize: root.iconSize
                            font.family: Theme.monoFamily
                        }
                        Text {
                            visible: root.labels
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: cell.armed ? Translations.t("dashboardConfirm") : Translations.t(cell.def.labelKey)
                            color: cell.armed ? Theme.error : Theme.text
                            font.pixelSize: Theme.dfs(10)
                            font.family: Theme.fontFamily
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: cellArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.fire(cell.modelData)
                    }
                }
            }
        }
    }
}
