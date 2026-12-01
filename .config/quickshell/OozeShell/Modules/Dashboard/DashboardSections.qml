// DashboardSections.qml — DASHBOARD

import QtQuick
import "../../COMMON"


QtObject {
    readonly property var all: [
        { id: "home",        icon: OozeIcons.home,        labelKey: "dashboardSectionHome",     action: false },
        { id: "power",       icon: OozeIcons.power,       labelKey: "dashboardSectionPower",    action: false },
        { id: "mpris",       icon: OozeIcons.music,       labelKey: "dashboardSectionMpris",    action: false },
        { id: "performance", icon: OozeIcons.performance, labelKey: "dashboardSectionPerf",     action: false },
        { id: "audio",       icon: OozeIcons.volume,      labelKey: "dashboardSectionAudio",    action: false },
        { id: "notifs",      icon: OozeIcons.bell,        labelKey: "dashboardSectionNotifs",   action: false },
        { id: "focus",       icon: OozeIcons.pomodoro,    labelKey: "dashboardSectionFocus",    action: false },
        { id: "calendar",    icon: OozeIcons.calendar,    labelKey: "dashboardSectionCalendar", action: false },
        { id: "quickaccess", icon: OozeIcons.settings,    labelKey: "dashboardSectionSettings", action: false }
    ]

    readonly property var barExcluded: Theme.dashBarHomeEnabled ? ["power", "mpris"] : ["home", "power", "mpris"]
    readonly property var pillExcluded: Theme.dashHomeEnabled ? ["notifs"] : ["notifs", "home"]

    readonly property var forBar: all.filter(it => barExcluded.indexOf(it.id) < 0 && Theme.dashBarHidden.indexOf(it.id) < 0)
    readonly property var forPill: all.filter(it => pillExcluded.indexOf(it.id) < 0 && Theme.dashPillHidden.indexOf(it.id) < 0)

    readonly property bool homeOn: Theme.pillMode ? Theme.dashHomeEnabled : Theme.dashBarHomeEnabled
    readonly property string homeStyle: Theme.pillMode ? Theme.dashHomeStyle : Theme.dashBarHomeStyle

    readonly property var covered: {
        const shown = Theme.dashCoveredShown(Theme.pillMode)
        return Theme.dashCoveredIds(Theme.pillMode).filter(id => shown.indexOf(id) < 0)
    }

    function shownFor(current) {
        const list = Theme.pillMode ? forPill : forBar
        return list.filter(it => covered.indexOf(it.id) < 0 || it.id === current)
    }
}
