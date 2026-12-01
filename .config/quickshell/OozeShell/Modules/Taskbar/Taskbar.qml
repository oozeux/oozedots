// Taskbar — lista de ventanas abiertas (módulo "wlr/taskbar" de Waybar).

import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../../COMMON"
import "../../Services/Lang"

BarFlow {
  id: taskbar

  property var targetScreen
  property int iconSize: 16
  property bool allOutputs: false
  property int maxItems: 8
  property bool debugIcons: false

  property bool compact: false

  property bool showToggle: true

  signal tipEnter(var item)
  signal tipLeave(var item)

  signal toggleCompact()


  signal menuRequested(var item)

  gap: 2


  function onThisScreen(t) {
    if (taskbar.allOutputs) return true
    const scr = t.screens
    if (!scr || scr.length === undefined || scr.length === 0) return true
    for (let i = 0; i < scr.length; i++) {
      if (scr[i] && taskbar.targetScreen && scr[i].name === taskbar.targetScreen.name)
        return true
    }
    return false
  }

  readonly property var windows: {
    const all = ToplevelManager.toplevels.values
    const out = []
    for (let i = 0; i < all.length; i++)
      if (taskbar.onThisScreen(all[i])) out.push(all[i])
    return out
  }

  readonly property int count: windows.length
  readonly property var hiddenWindows: windows.slice(maxItems)


  readonly property int desktopRevision: DesktopEntries.applications.values.length


  function iconFor(appId) {
    void taskbar.desktopRevision

    const id = appId || ""
    const names = []
    if (id !== "") {
      const entry = DesktopEntries.heuristicLookup(id)
      if (entry && entry.icon) names.push(entry.icon)
      names.push(id, id.toLowerCase())
      const last = id.split(".").pop().toLowerCase()
      if (last !== id.toLowerCase()) names.push(last)
    }

    for (let i = 0; i < names.length; i++) {
      const n = names[i]
      if (!n) continue

      if (n.charAt(0) === "/") return taskbar.logIcon(id, n, "file://" + n)
      const p = Quickshell.iconPath(n, true)
      if (p !== "") return taskbar.logIcon(id, n, p)
    }
    return taskbar.logIcon(id, "(genérico)",
                           Quickshell.iconPath("application-x-executable", true))
  }

  function logIcon(id, name, url) {
    if (taskbar.debugIcons)
      console.log("[taskbar] appId='" + id + "' → " + name + " → " + (url || "SIN ÍCONO"))
    return url
  }


  function minimizeRaise(t) {
    if (t.activated && !t.minimized) {
      t.minimized = true
    } else {
      t.minimized = false
      t.activate()
    }
  }

  // ── Plegar / desplegar ────────────────────────────────────────

  BarToggle {
    id: toggle

    visible: taskbar.showToggle
    collapsed: taskbar.compact
    contentAfter: true
    tip: Translations.t(taskbar.compact ? "barExpand" : "barCollapse")
    hoverColor: taskbar.hoverColor

    onToggled: taskbar.toggleCompact()
    onHoverEntered: taskbar.tipEnter(toggle)
    onHoverExited: taskbar.tipLeave(toggle)
  }


  Repeater {
    model: ToplevelManager.toplevels

    delegate: SkinRect {
      id: cell
    notch: 3
      required property var modelData

      readonly property string tip: modelData ? modelData.title : ""


      readonly property bool shown: taskbar.windows.indexOf(modelData) >= 0
                                    && taskbar.windows.indexOf(modelData) < taskbar.maxItems


      readonly property string iconSrc: taskbar.iconFor(modelData ? modelData.appId : "")

      readonly property bool present: shown && !taskbar.compact
      readonly property real fullW: taskbar.iconSize + 14

      visible: present || Layout.preferredWidth > 0.5
      Layout.preferredWidth: present ? fullW : 0
      Behavior on Layout.preferredWidth {
        enabled: Theme.uiAnimationsEnabled
        NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic }
      }
      opacity: present ? 1 : 0
      Behavior on opacity {
        enabled: Theme.uiAnimationsEnabled
        NumberAnimation { duration: Theme.animDuration(140); easing.type: Easing.OutCubic }
      }
      clip: Layout.preferredWidth < fullW - 0.5
      Layout.preferredHeight: 30
      radius: Theme.rad(10)

      color: (area.containsMouse || cell.modelData.activated) ? taskbar.hoverColor : "transparent"
      Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }

      scale: Theme.cozy ? 1.0 : (area.pressed ? 0.90 : (area.containsMouse ? 1.06 : 1.0))
      Behavior on scale { NumberAnimation { duration: Theme.animDuration(160); easing.type: Easing.OutBack } }


      IconImage {
        anchors.centerIn: parent
        width: taskbar.iconSize
        height: taskbar.iconSize
        visible: cell.iconSrc !== ""
        source: cell.iconSrc

        opacity: cell.modelData.minimized ? 0.45 : 1.0
        Behavior on opacity { NumberAnimation { duration: Theme.animDuration(150) } }
      }


      Text {
        anchors.centerIn: parent
        visible: cell.iconSrc === ""
        text: "󰀻"
        color: Theme.subtext
        font.pixelSize: taskbar.iconSize
        font.family: Theme.monoFamily
        opacity: cell.modelData.minimized ? 0.45 : 1.0
      }


      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        width: cell.modelData.activated ? 10 : 0
        height: 2
        radius: Theme.rad(1)
        color: Theme.primary
        Behavior on width { NumberAnimation { duration: Theme.animDuration(150); easing.type: Easing.OutCubic } }
      }

      MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

        onEntered: taskbar.tipEnter(cell)
        onExited: taskbar.tipLeave(cell)

        onClicked: mouse => {
          const t = cell.modelData
          if (mouse.button === Qt.MiddleButton) {
            t.close()
          } else if (mouse.button === Qt.RightButton) {
            taskbar.minimizeRaise(t)
          } else {
            if (t.minimized) t.minimized = false
            t.activate()
          }
        }
      }
    }
  }

  // ── Overflow: "+N" ────────────────────────────────────────────
  SkinRect {
    id: more
    notch: 3

    visible: taskbar.hiddenWindows.length > 0 && !taskbar.compact

    readonly property string tip: {
      let s = Translations.t("taskbarMore")
      for (let i = 0; i < taskbar.hiddenWindows.length; i++)
        s += "\n• " + taskbar.hiddenWindows[i].title
      return s
    }


    Layout.preferredWidth: Theme.barVertical ? 30 : moreLabel.implicitWidth + 16
    Layout.preferredHeight: 30
    radius: Theme.rad(10)
    color: moreArea.containsMouse ? taskbar.hoverColor : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }

    Text {
      id: moreLabel
      anchors.centerIn: parent
      text: "+" + taskbar.hiddenWindows.length
      color: Theme.subtext
      font.pixelSize: Theme.fs(11)
      font.family: Theme.fontFamily
    }

    MouseArea {
      id: moreArea
      anchors.fill: parent
      hoverEnabled: true
      onEntered: taskbar.tipEnter(more)
      onExited: taskbar.tipLeave(more)
    }
  }

  // ── Plegado: un solo ícono ────────────────────────────────────


  SkinRect {
    id: summary
    notch: 3

    readonly property real fullW: taskbar.iconSize + 14

    visible: taskbar.compact || Layout.preferredWidth > 0.5
    opacity: taskbar.compact ? 1 : 0
    Behavior on opacity {
      enabled: Theme.uiAnimationsEnabled
      NumberAnimation { duration: Theme.animDuration(140); easing.type: Easing.OutCubic }
    }
    clip: Layout.preferredWidth < fullW - 0.5

    readonly property int maxTipLines: 10

    readonly property string tip: {
      const w = taskbar.windows
      let s = Translations.t("taskbarWindows") + " (" + w.length + ")"
      for (let i = 0; i < Math.min(w.length, summary.maxTipLines); i++)
        s += "\n• " + (w[i].title || w[i].appId)
      if (w.length > summary.maxTipLines)
        s += "\n… +" + (w.length - summary.maxTipLines)
      return s
    }

    Layout.preferredWidth: taskbar.compact ? summary.fullW : 0
    Behavior on Layout.preferredWidth {
      enabled: Theme.uiAnimationsEnabled
      NumberAnimation { duration: Theme.animDuration(180); easing.type: Easing.OutCubic }
    }
    Layout.preferredHeight: 30
    radius: Theme.rad(10)
    color: summaryArea.containsMouse ? taskbar.hoverColor : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.animDuration(150) } }

    scale: Theme.cozy ? 1.0 : (summaryArea.pressed ? 0.90 : (summaryArea.containsMouse ? 1.06 : 1.0))
    Behavior on scale { NumberAnimation { duration: Theme.animDuration(160); easing.type: Easing.OutBack } }


    Text {
      anchors.centerIn: parent
      text: "󰖲"
      color: Theme.text
      font.pixelSize: Theme.fs(taskbar.iconSize)
      font.family: Theme.monoFamily
    }

    MouseArea {
      id: summaryArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onEntered: taskbar.tipEnter(summary)
      onExited: taskbar.tipLeave(summary)
      onClicked: taskbar.menuRequested(summary)
    }
  }
}
