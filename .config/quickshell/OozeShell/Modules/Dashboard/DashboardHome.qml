import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"
import "../../Services/Agenda"
import "../Menu"


Item {
    id: root

    readonly property bool barMode: !Theme.pillMode
    readonly property string style: root.barMode ? Theme.dashBarHomeStyle : Theme.dashHomeStyle

    readonly property int preferredWidth: Theme.ds(root.style === "control" ? 580 : (root.style === "compact" ? 520 : 660))
    readonly property int maxWidth: Theme.ds(root.style === "control" ? 620 : (root.style === "compact" ? 560 : 700))
    readonly property int preferredHeight: Math.round(body.implicitHeight) + Theme.ds(24)
    readonly property int stageHeight: root.preferredHeight

    signal requestProfile()
    signal requestNetwork()
    signal requestBluetooth()

    readonly property var sys: sysStats
    SystemStats {
        id: sysStats
        active: true
        intervalMs: 1000
        maxSamples: 40
    }

    property date now: new Date()
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    readonly property var loc: Qt.locale(({ en: "en_US", es: "es_ES", id: "id_ID", ja: "ja_JP" })[Translations.current] || "en_US")
    function cap(s) { return s.length > 0 ? s.charAt(0).toUpperCase() + s.slice(1) : s }

    readonly property int hour: root.now.getHours()
    readonly property string greeting: Translations.t(
        root.hour >= 5 && root.hour < 12 ? "homeGreetMorning"
        : (root.hour >= 12 && root.hour < 19 ? "homeGreetAfternoon" : "homeGreetNight"))
    readonly property string timeText: Qt.formatTime(root.now, Theme.barClock24h ? "HH:mm" : "h:mm")
    readonly property string ampmText: Theme.barClock24h ? "" : Qt.formatTime(root.now, "AP")
    readonly property string monthShort: root.cap(root.loc.monthName(root.now.getMonth(), Locale.ShortFormat))
    readonly property string dateText: root.monthShort + " " + root.now.getDate() + ", " + root.now.getFullYear()
    readonly property string dayShort: root.cap(root.loc.dayName(root.now.getDay(), Locale.ShortFormat))
    readonly property string dayText: root.cap(root.loc.dayName(root.now.getDay(), Locale.LongFormat))

    readonly property int todayCount: TodoBackend.pending[TodoBackend.dateKey(root.now)] || 0
    readonly property string eventsText: root.todayCount > 0
        ? root.todayCount + " " + Translations.t("agendaPending")
        : Translations.t("homeNoEvents")

    readonly property string userName: UserProfile.shownName

    ColumnLayout {
        id: body
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theme.ds(12)
        spacing: Theme.ds(root.style === "compact" ? 6 : 8)

        Loader {
            Layout.fillWidth: true
            Layout.preferredHeight: item ? Math.round(item.implicitHeight) : 0
            sourceComponent: root.style === "control" ? controlStyle
                           : (root.style === "compact" ? compactStyle
                           : (root.style === "gallery" ? galleryStyle : profileStyle))
        }

        HomeButtons {
            Layout.fillWidth: true
            visible: items.length > 0
            rowHeightLabels: Theme.ds(root.style === "compact" ? 50 : (root.style === "control" ? 54 : 64))
            rowHeightPlain: Theme.ds(root.style === "compact" ? 38 : (root.style === "control" ? 40 : 46))
            iconSize: Theme.dfs(root.style === "compact" ? 16 : (root.style === "control" ? 17 : 20))
        }
    }

    Component { id: profileStyle; HomeProfile { home: root } }
    Component { id: compactStyle; HomeCompact { home: root } }
    Component { id: controlStyle; HomeControl { home: root } }
    Component { id: galleryStyle; HomeGallery { home: root } }
}
