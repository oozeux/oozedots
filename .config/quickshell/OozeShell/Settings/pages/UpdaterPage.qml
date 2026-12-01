// UpdaterPage — categoría "Actualizador"

import QtQuick
import QtQuick.Layouts
import ".."
import "../../COMMON"
import "../../Services/Lang"
import "../../Services/Updater"

SettingsPage {
  id: page
  catId: "updater"

  readonly property bool isNix: WM.distro === "nixos"
  readonly property bool isArch: WM.distro === "arch"

  function errorText(s) {
    const e = s.error ?? ""
    if (e === "") return ""
    return Translations.t("updErr_" + e)
  }

  function summaryText(s, checking) {
    if (checking) return Translations.t("updChecking")
    if (s.path === undefined) return Translations.t("updNotChecked")
    if (!s.ok) return page.errorText(s)
    if (s.offline) return Translations.t("updOffline")
    if (s.behind > 0) return Translations.t("updBehind").replace("%1", s.behind)
    return Translations.t("updUpToDate")
  }

  function summaryHint(s) {
    if (s.path === undefined || !s.ok) return ""
    let t = s.branch + " · " + s.head
    if (s.ahead > 0) t += " · " + Translations.t("updAhead").replace("%1", s.ahead)
    if (s.dirty) t += " · " + Translations.t("updDirty")
    return t
  }

  function dotTint() {
    const s = UpdaterBackend.dotStatus
    if (s.path === undefined || UpdaterBackend.dotChecking) return Theme.subtext
    if (!s.ok) return Theme.error
    return s.behind > 0 ? "#e0b04f" : Theme.primary
  }

  function nixTint() {
    const s = UpdaterBackend.nixStatus
    if (s.path === undefined || UpdaterBackend.nixChecking) return Theme.subtext
    if (!s.ok) return Theme.error
    return s.behind > 0 ? "#e0b04f" : Theme.primary
  }

  Timer {
    interval: 3000
    repeat: true
    triggeredOnStart: true
    running: page.active
    onTriggered: UpdaterBackend.refreshLast()
  }

  onActiveChanged: if (active) {
    UpdaterBackend.checkDotfiles()
    if (page.isNix) {
      UpdaterBackend.scanNix()
      UpdaterBackend.checkNix()
    }
  }

  component StatusDot: Rectangle {
    property color tint: Theme.subtext
    property bool pulsing: false
    Layout.preferredWidth: 9
    Layout.preferredHeight: 9
    Layout.alignment: Qt.AlignVCenter
    radius: Theme.rad(Theme.cozy ? 0 : 4.5)
    color: tint
    Behavior on color { ColorAnimation { duration: Theme.animDuration(200) } }

    SequentialAnimation on opacity {
      running: pulsing && Theme.uiAnimationsEnabled
      loops: Animation.Infinite
      NumberAnimation { from: 1.0; to: 0.25; duration: Theme.animDuration(550); easing.type: Easing.InOutQuad }
      NumberAnimation { from: 0.25; to: 1.0; duration: Theme.animDuration(550); easing.type: Easing.InOutQuad }
    }
  }

  component CommitList: ColumnLayout {
    property var lines: []
    Layout.fillWidth: true
    spacing: 2
    visible: lines.length > 0

    Repeater {
      model: parent.lines
      delegate: Text {
        required property string modelData
        Layout.fillWidth: true
        text: modelData
        elide: Text.ElideRight
        color: Theme.subtext
        font.pixelSize: Theme.sfs(10)
        font.family: Theme.monoFamily
      }
    }
  }

  component LastRun: ColumnLayout {
    id: lr
    property var last: ({})
    property string kind: ""
    readonly property string state: last.state ?? ""
    Layout.fillWidth: true
    spacing: 0
    visible: state !== ""

    SettingsRow {
      title: Translations.t("updLast_" + lr.state)
      hint: lr.state === "" ? "" : Qt.formatDateTime(new Date(lr.last.time * 1000), "dd/MM hh:mm")

      StatusDot { tint: lr.state === "ok" ? Theme.primary : (lr.state === "partial" ? "#e0b04f" : Theme.error) }

      SettingsBtn {
        text: Translations.t("updViewLog")
        icon: "󰈙"
        onClicked: UpdaterBackend.openLog(lr.kind)
      }
    }

    SettingsRow {
      visible: (lr.last.problems ?? []).length > 0
      stacked: true
      CommitList { lines: lr.last.problems ?? [] }
    }
  }

  // ── Dotfiles ──

  SettingsSection {
    icon: "󰊢"
    titleKey: "updDotTitle"
    hintKey: "updDotHint"

    SettingsRow {
      title: page.summaryText(UpdaterBackend.dotStatus, UpdaterBackend.dotChecking)
      hint: page.summaryHint(UpdaterBackend.dotStatus)

      StatusDot { tint: page.dotTint(); pulsing: UpdaterBackend.dotChecking }

      SettingsIconBtn {
        spinning: UpdaterBackend.dotChecking
        onClicked: UpdaterBackend.checkDotfiles()
      }
    }

    SettingsRow {
      visible: (UpdaterBackend.dotStatus.log ?? []).length > 0
      stacked: true
      CommitList { lines: UpdaterBackend.dotStatus.log ?? [] }
    }

    LastRun { last: UpdaterBackend.dotLast; kind: "dotfiles" }

    SettingsRow {
      titleKey: "updDotFolder"
      hint: UpdaterBackend.dotDir
      inlineHint: true
    }

    SettingsRow {
      visible: page.isArch
      titleKey: "updDotSystem"
      hintKey: "updDotSystemHint"
      SettingsSwitch {
        checked: UpdaterBackend.dotSystem
        onToggled: UpdaterBackend.set("dotSystem", !UpdaterBackend.dotSystem)
      }
    }

    SettingsRow {
      stacked: true
      divider: false

      SettingsBtn {
        text: Translations.t("updRun")
        icon: "󰚰"
        primary: true
        onClicked: UpdaterBackend.updateDotfiles()
      }
      SettingsBtn {
        text: Translations.t("updForce")
        icon: "󰑓"
        onClicked: UpdaterBackend.updateDotfiles(["--force"])
      }
    }

    SettingsNote {
      visible: (UpdaterBackend.dotStatus.dirty ?? false)
      kind: "warn"
      text: Translations.t("updDirtyNote")
    }
  }

  // ── NixOS ──

  SettingsSection {
    icon: "󰚰"
    visible: page.isNix
    titleKey: "updNixTitle"
    hintKey: "updNixHint"

    SettingsRow {
      title: page.summaryText(UpdaterBackend.nixStatus, UpdaterBackend.nixChecking)
      hint: page.summaryHint(UpdaterBackend.nixStatus)

      StatusDot { tint: page.nixTint(); pulsing: UpdaterBackend.nixChecking }

      SettingsIconBtn {
        spinning: UpdaterBackend.nixChecking
        onClicked: UpdaterBackend.checkNix()
      }
    }

    SettingsRow {
      visible: (UpdaterBackend.nixStatus.log ?? []).length > 0
      stacked: true
      CommitList { lines: UpdaterBackend.nixStatus.log ?? [] }
    }

    LastRun { last: UpdaterBackend.nixLast; kind: "nix" }

    SettingsRow {
      titleKey: "updNixFolder"
      hintKey: "updNixFolderHint"
      stacked: true

      FolderField {
        placeholder: "~/nix-home"
        current: UpdaterBackend.nixDirSaved
        onChosen: path => UpdaterBackend.setNixDir(path.trim())
      }
    }

    SettingsRow {
      visible: UpdaterBackend.nixCandidates.length > 0
      titleKey: "updNixFound"
      stacked: true

      SettingsChoice {
        model: UpdaterBackend.nixCandidates.map(p => ({ value: p, label: p.replace(UpdaterBackend.home, "~") }))
        current: UpdaterBackend.nixDir
        onPicked: v => UpdaterBackend.setNixDir(v)
      }
    }

    SettingsRow {
      titleKey: "updNixMode"
      hintKey: "updNixModeHint"
      stacked: true

      SettingsChoice {
        model: [
          { value: "boot",   label: Translations.t("updModeBoot") },
          { value: "switch", label: Translations.t("updModeSwitch") },
          { value: "ask",    label: Translations.t("updModeAsk") },
          { value: "none",   label: Translations.t("updModeNone") }
        ]
        current: UpdaterBackend.nixMode
        onPicked: v => UpdaterBackend.set("nixMode", v)
      }
    }

    SettingsRow {
      titleKey: "updNixDeps"
      hintKey: "updNixDepsHint"
      SettingsSwitch {
        checked: UpdaterBackend.nixDeps
        onToggled: UpdaterBackend.set("nixDeps", !UpdaterBackend.nixDeps)
      }
    }

    SettingsRow {
      stacked: true
      divider: false

      SettingsBtn {
        text: Translations.t("updRun")
        icon: "󰚰"
        primary: true
        enabled: UpdaterBackend.nixDir !== "" && (UpdaterBackend.nixStatus.error ?? "") !== "missing"
        onClicked: UpdaterBackend.updateNix()
      }
    }

    SettingsNote {
      visible: (UpdaterBackend.nixStatus.dirty ?? false)
      kind: "warn"
      text: Translations.t("updDirtyNote")
    }
    SettingsNote {
      text: UpdaterBackend.nixMode === "boot" ? Translations.t("updModeBootNote")
          : (UpdaterBackend.nixMode === "switch" ? Translations.t("updModeSwitchNote") : "")
      visible: text !== ""
    }
  }
}
