// WallpapersPage — categoría "Wallpapers". Orden de las secciones:

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "../../COMMON"
import "../../Services/Lang"

SettingsPage {
  id: page
  catId: "wallpapers"

  property string browsing: ""

  function toolOk(name) {
    for (let i = 0; i < toolsModel.count; i++)
      if (toolsModel.get(i).name === name) return toolsModel.get(i).ok
    return true
  }

  function toggleBit(str, i) {
    const c = str.split("")
    c[i] = c[i] === "1" ? "0" : "1"
    return c.join("")
  }

  readonly property var animLabelKeys: ({
    "wave-left": "wallsAnimWaveLeft", "wave-right": "wallsAnimWaveRight",
    "wave-up": "wallsAnimWaveUp", "wave-down": "wallsAnimWaveDown",
    "slime": "wallsAnimSlime", "blob": "wallsAnimBlob", "rings": "wallsAnimRings",
    "bars-left": "wallsAnimBarsLeft", "bars-right": "wallsAnimBarsRight",
    "diagonal-left": "wallsAnimDiagLeft", "diagonal-right": "wallsAnimDiagRight",
    "fade": "wallsAnimFade", "zoom": "wallsAnimZoom", "circle": "wallsAnimCircle", "blinds": "wallsAnimBlinds",
    "slide-left": "wallsAnimSlideLeft", "slide-right": "wallsAnimSlideRight",
    "slide-up": "wallsAnimSlideUp", "slide-down": "wallsAnimSlideDown",
    "wipe-left": "wallsAnimWipeLeft", "wipe-right": "wallsAnimWipeRight",
    "wipe-up": "wallsAnimWipeUp", "wipe-down": "wallsAnimWipeDown",
    "none": "wallsAnimNone", "random": "wallsAnimRandom"
  })

  function animModel(kinds) {
    return kinds.map(k => ({ value: k, label: Translations.t(page.animLabelKeys[k]) }))
  }

  function outputModel() {
    const m = [
      { value: "*",       label: Translations.t("wallsOutputAll"),     icon: "󰍹" },
      { value: "focused", label: Translations.t("wallsOutputFocused"), icon: "󰋜" }
    ]
    const list = Quickshell.screens
    for (let i = 0; i < list.length; i++) {
      const sc = list[i]
      m.push({ value: sc.name, label: sc.name + "  " + sc.width + "×" + sc.height, icon: "󰍹" })
    }
    return m
  }

  readonly property bool outputMissing: {
    const o = Theme.wallOutput
    if (o === "*" || o === "focused") return false
    const list = Quickshell.screens
    for (let i = 0; i < list.length; i++) if (list[i].name === o) return false
    return true
  }

  readonly property string defaultRoot: Theme.wallpaperDir !== "" ? Theme.wallpaperDir : "~/Pictures/Wallpapers"

  component FolderEntry: ColumnLayout {
    id: fe

    property string kind: ""
    property string defaultPath: ""
    property string current: ""
    property string openKind: ""
    property bool clearable: false
    property bool clearConfirm: false
    signal chosen(string path)
    signal browseRequested(string kind)

    readonly property bool isOpen: fe.openKind === fe.kind

    Layout.fillWidth: true
    spacing: 8

    GridLayout {
      id: bar
      readonly property bool compact: fe.width < 440

      Layout.fillWidth: true
      columns: bar.compact ? 2 : (fe.clearable ? 4 : 3)
      columnSpacing: 8
      rowSpacing: 8

      SettingsField {
        id: pathField
        Layout.columnSpan: bar.compact ? 2 : 1
        Layout.minimumWidth: 0
        placeholder: fe.defaultPath
        value: fe.current
        onSubmitted: text => fe.chosen(text)
      }
      SettingsBtn {
        Layout.fillWidth: bar.compact
        icon: "󰉋"
        text: Translations.t("wallsFolderBrowse")
        primary: fe.isOpen
        onClicked: {
          if (fe.isOpen) { fe.browseRequested(""); return }
          fe.browseRequested(fe.kind)
          const cur = fe.current !== "" ? fe.current : fe.defaultPath
          browser.go(cur.replace(/^\$\{?HOME\}?/, browser.home))
        }
      }
      SettingsBtn {
        Layout.fillWidth: bar.compact
        visible: fe.current !== ""
        icon: "󰑐"
        text: Translations.t("wallsFolderReset")
        onClicked: fe.chosen("")
      }
      SettingsBtn {
        Layout.fillWidth: bar.compact
        Layout.columnSpan: bar.compact ? 2 : 1
        visible: fe.clearable
        enabled: !clearProc.running
        icon: "󰆴"
        text: fe.clearConfirm ? Translations.t("wallsFolderClearConfirm") : Translations.t("wallsFolderClear")
        primary: fe.clearConfirm
        onClicked: {
          if (fe.clearConfirm) {
            fe.clearConfirm = false
            clearTimer.stop()
            clearProc.running = true
          } else {
            fe.clearConfirm = true
            clearTimer.restart()
          }
        }
        Timer { id: clearTimer; interval: 3000; onTriggered: fe.clearConfirm = false }
      }
    }

    Process {
      id: clearProc
      command: ["bash", "-c",
        "D=\"$1\"; case \"$D\" in \"~\") D=$HOME;; \"~/\"*) D=\"$HOME/${D#\"~/\"}\";; '$HOME/'*) D=\"$HOME/${D#'$HOME/'}\";; esac; " +
        "[ -d \"$D\" ] || exit 0; R=$(readlink -f \"$D\"); H=$(readlink -f \"$HOME\"); " +
        "case \"$R\" in \"$H\"/?*) ;; *) exit 1;; esac; " +
        "find \"$R\" -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' " +
        "-o -iname '*.mp4' -o -iname '*.mkv' -o -iname '*.webm' -o -iname '*.mov' -o -iname '*.avi' -o -iname '*.m4v' -o -iname '*.part' \\) -delete",
        "_", fe.current !== "" ? fe.current : fe.defaultPath]
      running: false
      onExited: Theme.wallsDownloadsRev++
    }

    ImageBrowser {
      id: browser
      visible: fe.isOpen
      allowFolder: true
      Layout.fillWidth: true
      Layout.preferredHeight: fe.isOpen ? 300 : 0
      onFolderPicked: path => { fe.chosen(path); fe.browseRequested("") }
      onPicked: path => { fe.chosen(browser.parentOf(path)); fe.browseRequested("") }
      onCancelled: fe.browseRequested("")
    }
    Text {
      visible: fe.isOpen
      Layout.fillWidth: true
      wrapMode: Text.WordWrap
      text: Translations.t("wallsFolderBrowseHint")
      color: Theme.subtext
      font.pixelSize: Theme.sfs(10)
      font.family: Theme.fontFamily
    }
  }

  ListModel { id: toolsModel }
  Process {
    id: toolsCheck
    command: ["bash", "-c",
      "export PATH=\"$HOME/.local/bin:$HOME/.cargo/bin:/run/current-system/sw/bin:$PATH\"; " +
      "for t in awww oozewalls mpvpaper ffmpeg socat curl jq matugen; do " +
      "if command -v \"$t\" >/dev/null 2>&1; then echo \"$t 1\"; else echo \"$t 0\"; fi; done"]
    running: true
    onRunningChanged: if (running) toolsModel.clear()
    stdout: SplitParser {
      onRead: line => {
        const f = line.trim().split(" ")
        if (f.length === 2) toolsModel.append({ "name": f[0], "ok": f[1] === "1" })
      }
    }
  }

  SettingsGrid {
    SettingsSection {
      icon: "󰉋"
      titleKey: "wallsFoldersTitle"

      SettingsRow {
        titleKey: "wallsFolderStatic"
        stacked: true
        FolderEntry {
          kind: "static"
          defaultPath: "~/Pictures/Wallpapers"
          current: Theme.wallpaperDir
          openKind: page.browsing
          onBrowseRequested: kind => page.browsing = kind
          onChosen: path => Theme.setWallpaperDir(path)
        }
      }

      SettingsRow {
        titleKey: "wallsFolderLive"
        stacked: true
        FolderEntry {
          kind: "live"
          defaultPath: "~/Videos/LiveWalls"
          current: Theme.liveWallpaperDir
          openKind: page.browsing
          onBrowseRequested: kind => page.browsing = kind
          onChosen: path => Theme.setLiveWallpaperDir(path)
        }
      }

      SettingsRow {
        titleKey: "wallsOnlineSaveDir"
        stacked: true
        FolderEntry {
          kind: "online"
          clearable: true
          defaultPath: page.defaultRoot + "/Online"
          current: Theme.onlineSaveDir
          openKind: page.browsing
          onBrowseRequested: kind => page.browsing = kind
          onChosen: path => Theme.setWallsOpt("onlineSaveDir", path)
        }
      }

      SettingsRow {
        titleKey: "wallsOnlineLiveSaveDir"
        stacked: true
        FolderEntry {
          kind: "onlinelive"
          clearable: true
          defaultPath: (Theme.liveWallpaperDir !== "" ? Theme.liveWallpaperDir : "~/Videos/LiveWalls") + "/Online"
          current: Theme.onlineLiveSaveDir
          openKind: page.browsing
          onBrowseRequested: kind => page.browsing = kind
          onChosen: path => Theme.setWallsOpt("onlineLiveSaveDir", path)
        }
      }
    }

    SettingsSection {
      icon: "󰍹"
      titleKey: "wallsOutputTitle"
      hintKey: "wallsOutputHint"

      SettingsRow {
        titleKey: "wallsOutputTarget"
        stacked: true
        SettingsChips {
          model: page.outputModel()
          current: Theme.wallOutput
          onPicked: v => Theme.setWallsOpt("wallOutput", v)
        }
      }
      SettingsNote {
        visible: page.outputMissing
        kind: "warn"
        text: Translations.t("wallsOutputMissing").replace("%1", Theme.wallOutput)
      }
      SettingsNote {
        visible: Theme.wallOutput !== "*" && Theme.liveBackend === "mpvpaper"
        kind: "warn"
        text: Translations.t("wallsOutputMpvNote")
      }
    }
  }

  SettingsSection {
    icon: "󰕰"
    titleKey: "wallsLayoutTitle"

    SettingsRow {
      titleKey: "wallsLayoutChoice"
      hintKey: "wallsLayoutChoiceHint"
      SettingsChoice {
        model: [
          { value: "normal",      label: Translations.t("wallsLayoutNormal") },
          { value: "compact-top", label: Translations.t("wallsLayoutCompactTop") },
          { value: "fullview",    label: Translations.t("wallsLayoutFullview") },
          { value: "rail",        label: Translations.t("wallsLayoutRail") },
          { value: "list",        label: Translations.t("wallsLayoutList") }
        ]
        current: Theme.wallsLayout
        onPicked: v => Theme.setWallsOpt("wallsLayout", v)
      }
    }

    SettingsRow {
      titleKey: "wallsLayoutSize"
      ScaleSlider {
        Layout.fillWidth: false
        Layout.preferredWidth: 260
        value: Theme.wallsScale
        min: 50
        max: 150
        step: 5
        defaultValue: 100
        onEdited: v => Theme.setWallsOpt(Theme.wallsScaleKey(Theme.wallsLayout), v)
      }
    }

    SettingsRow {
      titleKey: "wallsHqPreview"
      hintKey: "wallsHqPreviewHint"
      SettingsSwitch {
        checked: Theme.wallsHqPreview
        onToggled: Theme.setWallsOpt("wallsHqPreview", !Theme.wallsHqPreview)
      }
    }

    SettingsRow {
      visible: Theme.wallsLayout === "rail"
      titleKey: "wallsRailSide"
      SettingsChoice {
        model: [
          { value: "left",  label: Translations.t("wallsRailLeft") },
          { value: "right", label: Translations.t("wallsRailRight") }
        ]
        current: Theme.wallsRailSide
        onPicked: v => Theme.setWallsOpt("wallsRailSide", v)
      }
    }
  }

  SettingsSection {
    icon: "󰏘"
    titleKey: "advMatugenTitle"
    hintKey: "advPaletteHint"

    SettingsNote {
      visible: Theme.paletteMode
      kind: "accent"
      text: Translations.t("advPaletteManualHint")
    }

    SettingsRow {
      stacked: true
      enabled: !Theme.paletteMode
      SettingsChips {
        model: Theme.schemeOrder.map(i => ({ value: i, label: Theme.schemes[i].label }))
        columns: Theme.schemeColumns
        current: Theme.defaultSchemeIndex
        onPicked: v => Theme.setDefaultSchemeIndex(v)
      }
    }
  }

  SettingsSection {
    icon: "󰋩"
    titleKey: "wallsStaticTitle"

    SettingsRow {
      titleKey: "wallsStaticEngine"
      hintKey: "wallsStaticEngineHint"
      SettingsChoice {
        model: [
          { value: "awww",      label: "awww" },
          { value: "oozewalls", label: "OozeWalls" }
        ]
        current: Theme.wallStaticBackend
        onPicked: v => Theme.setWallsOpt("wallStaticBackend", v)
      }
    }
    SettingsNote {
      visible: !page.toolOk(Theme.wallStaticBackend)
      kind: "error"
      text: "✗ " + Theme.wallStaticBackend + " — " + Translations.t("wallsToolMissing")
    }

    SettingsRow {
      titleKey: "wallsStaticFit"
      SettingsChoice {
        model: {
          const m = [
            { value: "crop",    label: Translations.t("wallsStaticFitCrop") },
            { value: "fit",     label: Translations.t("wallsStaticFitFit") },
            { value: "stretch", label: Translations.t("wallsStaticFitStretch") },
            { value: "no",      label: Translations.t("wallsStaticFitNo") }
          ]
          if (Theme.wallStaticBackend === "oozewalls" || Theme.wallFit === "slide")
            m.push({ value: "slide", label: Translations.t("wallsStaticFitSlide") })
          return m
        }
        current: Theme.wallFit
        onPicked: v => Theme.setWallsOpt("wallFit", v)
      }
    }
    SettingsNote {
      visible: Theme.wallFit === "slide" && Theme.wallStaticBackend !== "oozewalls"
      kind: "warn"
      text: Translations.t("wallsSlideNeedsEngine")
    }
    SettingsNote {
      visible: Theme.wallFit === "slide" && Theme.wallStaticBackend === "oozewalls" && !Theme.wallSlideSupported
      kind: "error"
      text: Translations.t("wallsSlideOutdated")
    }

    SettingsRow {
      visible: Theme.wallStaticBackend === "awww" && (Theme.wallFit === "fit" || Theme.wallFit === "no")
      titleKey: "wallsStaticFill"
      hintKey: "wallsStaticFillHint"
      SettingsField {
        value: Theme.wallFillColor
        mono: true
        onSubmitted: text => Theme.setWallsOpt("wallFillColor", text)
      }
    }
  }

  SettingsSection {
    icon: "󰘮"
    visible: Theme.wallFit === "slide"
    titleKey: "wallsSlideTitle"
    hintKey: "wallsSlideHint"

    SettingsRow {
      titleKey: "wallsSlideZoom"
      hintKey: "wallsSlideZoomHint"
      NumberStepper {
        Layout.fillWidth: false
        Layout.preferredWidth: 150
        Layout.preferredHeight: 34
        value: Theme.wallSlideZoom
        min: 100; max: 200; step: 10
        suffix: " %"
        onEdited: v => Theme.setWallsOpt("wallSlideZoom", v)
      }
    }
    SettingsRow {
      titleKey: "wallsSlideWorkspaces"
      hintKey: "wallsSlideWorkspacesHint"
      NumberStepper {
        Layout.fillWidth: false
        Layout.preferredWidth: 150
        Layout.preferredHeight: 34
        value: Theme.wallSlideWorkspaces
        min: 2; max: 32; step: 1
        onEdited: v => Theme.setWallsOpt("wallSlideWorkspaces", v)
      }
    }
    SettingsRow {
      titleKey: "wallsSlideDirection"
      SettingsChoice {
        model: [
          { value: "auto",       label: Translations.t("wallsSlideDirAuto") },
          { value: "horizontal", label: Translations.t("wallsSlideDirHorizontal") },
          { value: "vertical",   label: Translations.t("wallsSlideDirVertical") }
        ]
        current: Theme.wallSlideDirection
        onPicked: v => Theme.setWallsOpt("wallSlideDirection", v)
      }
    }
    SettingsRow {
      titleKey: "wallsSlideReverse"
      SettingsSwitch {
        checked: Theme.wallSlideReverse
        onToggled: Theme.setWallsOpt("wallSlideReverse", !Theme.wallSlideReverse)
      }
    }
    SettingsRow {
      titleKey: "wallsSlideEasing"
      stacked: true
      SettingsChips {
        model: [
          { value: "linear",        label: Translations.t("wallsSlideEaseLinear") },
          { value: "ease-in",       label: Translations.t("wallsSlideEaseIn") },
          { value: "ease-out",      label: Translations.t("wallsSlideEaseOut") },
          { value: "ease-in-out",   label: Translations.t("wallsSlideEaseInOut") },
          { value: "ease-out-expo", label: Translations.t("wallsSlideEaseOutExpo") }
        ]
        current: Theme.wallSlideEasing
        onPicked: v => Theme.setWallsOpt("wallSlideEasing", v)
      }
    }
    SettingsRow {
      titleKey: "wallsSlideDuration"
      NumberStepper {
        Layout.fillWidth: false
        Layout.preferredWidth: 150
        Layout.preferredHeight: 34
        value: Theme.wallSlideMs
        min: 100; max: 3000; step: 100
        suffix: " ms"
        onEdited: v => Theme.setWallsOpt("wallSlideMs", v)
      }
    }
    SettingsNote {
      visible: WM.wm === "mango"
      kind: "accent"
      text: Translations.t("wallsSlideMangoNote")
    }
  }

  SettingsSection {
    icon: "󰐊"
    titleKey: "wallsAnimTitle"
    hintKey: "wallsAnimHint"

    Repeater {
      model: Theme.wallTransitionGroups
      delegate: SettingsRow {
        required property var modelData
        title: Translations.t("wallsAnimGroup_" + modelData.id)
        stacked: true
        SettingsChips {
          model: page.animModel(modelData.kinds)
          current: Theme.wallTransition
          onPicked: v => Theme.setWallsOpt("wallTransition", v)
        }
      }
    }
    SettingsNote {
      visible: Theme.wallTransitionShapeKinds.indexOf(Theme.wallTransition) >= 0
               && Theme.wallStaticBackend === "awww"
      kind: "warn"
      text: Translations.t("wallsAnimApprox")
    }
    SettingsNote {
      visible: Theme.wallTransitionVideoKinds.indexOf(Theme.wallTransition) < 0
               && Theme.liveBackend === "mpvpaper"
      kind: "warn"
      text: Translations.t("wallsAnimVideoFallback")
    }

    SettingsRow {
      visible: Theme.wallTransition !== "none"
      titleKey: "wallsAnimDuration"
      NumberStepper {
        Layout.fillWidth: false
        Layout.preferredWidth: 150
        Layout.preferredHeight: 34
        value: Theme.wallTransitionMs
        min: 100; max: 3000; step: 100
        suffix: " ms"
        onEdited: v => Theme.setWallsOpt("wallTransitionMs", v)
      }
    }
  }

  SettingsSection {
    icon: "󰕧"
    titleKey: "wallsLiveTitle"

    SettingsRow {
      titleKey: "wallsLiveEngine"
      hintKey: "wallsLiveEngineHint"
      SettingsChoice {
        model: [
          { value: "mpvpaper",  label: "mpvpaper" },
          { value: "oozewalls", label: "OozeWalls" }
        ]
        current: Theme.liveBackend
        onPicked: v => Theme.setWallsOpt("liveBackend", v)
      }
    }
    SettingsNote {
      visible: !page.toolOk("mpvpaper")
      kind: "error"
      text: "✗ mpvpaper — " + Translations.t("wallsToolMissing")
    }
    SettingsNote {
      visible: Theme.liveBackend === "oozewalls" && !page.toolOk("oozewalls")
      kind: "error"
      text: "✗ oozewalls — " + Translations.t("wallsToolMissing")
    }

    SettingsRow {
      titleKey: "wallsLiveFit"
      SettingsChoice {
        model: [
          { value: "fill", label: Translations.t("wallsFitFill") },
          { value: "fit",  label: Translations.t("wallsFitFit") }
        ]
        current: Theme.liveFit
        onPicked: v => Theme.setWallsOpt("liveFit", v)
      }
    }

    SettingsRow {
      titleKey: "wallsLiveLayer"
      hintKey: "wallsLiveLayerHint"
      SettingsChoice {
        model: [
          { value: "bottom",     label: "bottom" },
          { value: "background", label: "background" }
        ]
        current: Theme.liveLayer
        onPicked: v => Theme.setWallsOpt("liveLayer", v)
      }
    }

    SettingsRow {
      titleKey: "wallsLiveHwdec"
      hintKey: "wallsLiveHwdecHint"
      SettingsChoice {
        model: [
          { value: "auto-safe", label: "auto-safe" },
          { value: "vaapi",     label: "vaapi" },
          { value: "nvdec",     label: "nvdec" },
          { value: "no",        label: "no" }
        ]
        current: Theme.liveHwdec
        onPicked: v => Theme.setWallsOpt("liveHwdec", v)
      }
    }
  }

  SettingsSection {
    icon: "󰓅"
    titleKey: "wallsLiveSaveTitle"

    SettingsRow {
      titleKey: "wallsLiveOptimize"
      hintKey: "wallsLiveOptimizeHint"
      SettingsSwitch {
        checked: Theme.liveOptimize
        onToggled: Theme.setWallsOpt("liveOptimize", !Theme.liveOptimize)
      }
    }

    SettingsRow {
      titleKey: "wallsLiveMaxHeight"
      enabled: Theme.liveOptimize
      NumberStepper {
        Layout.fillWidth: false
        Layout.preferredWidth: 150
        Layout.preferredHeight: 34
        value: Theme.liveOptMaxHeight
        min: 360; max: 2160; step: 120
        suffix: "p"
        onEdited: v => Theme.setWallsOpt("liveOptMaxHeight", v)
      }
    }

    SettingsRow {
      titleKey: "wallsLiveMaxFps"
      enabled: Theme.liveOptimize
      NumberStepper {
        Layout.fillWidth: false
        Layout.preferredWidth: 150
        Layout.preferredHeight: 34
        value: Theme.liveOptMaxFps
        min: 10; max: 60; step: 5
        onEdited: v => Theme.setWallsOpt("liveOptMaxFps", v)
      }
    }

    SettingsRow {
      titleKey: "wallsLiveSwap"
      hintKey: "wallsLiveSwapHint"
      enabled: Theme.liveOptimize
      SettingsSwitch {
        checked: Theme.liveOptSwap
        onToggled: Theme.setWallsOpt("liveOptSwap", !Theme.liveOptSwap)
      }
    }

    SettingsRow {
      titleKey: "wallsLiveStopHidden"
      hintKey: "wallsLiveStopHiddenHint"
      SettingsSwitch {
        checked: Theme.liveStopWhenHidden
        onToggled: Theme.setWallsOpt("liveStopWhenHidden", !Theme.liveStopWhenHidden)
      }
    }

    SettingsRow {
      titleKey: "wallsLiveRam"
      hintKey: "wallsLiveRamHint"
      NumberStepper {
        Layout.fillWidth: false
        Layout.preferredWidth: 150
        Layout.preferredHeight: 34
        value: Theme.liveRamLimitMB
        min: 0; max: 8192; step: 100
        suffix: " MB"
        onEdited: v => Theme.setWallsOpt("liveRamLimitMB", v)
      }
    }
  }

  SettingsSection {
    icon: "󰅟"
    titleKey: "wallsOnlineTitle"
    hintKey: "wallsOnlineHint"

    SettingsRow {
      titleKey: "wallsOnlineSource"
      SettingsChoice {
        model: [
          { value: "wallhaven", label: "Wallhaven" },
          { value: "bing",      label: "Bing" }
        ]
        current: Theme.onlineSource
        onPicked: v => Theme.setWallsOpt("onlineSource", v)
      }
    }

    SettingsRow {
      titleKey: "wallsOnlineQuery"
      hintKey: "wallsOnlineQueryHint"
      enabled: Theme.onlineSource === "wallhaven"
      SettingsField {
        placeholder: Translations.t("wallsOnlineQueryPlaceholder")
        value: Theme.onlineQuery
        onSubmitted: text => Theme.setWallsOpt("onlineQuery", text)
      }
    }

    SettingsRow {
      titleKey: "wallsOnlineSorting"
      stacked: true
      enabled: Theme.onlineSource === "wallhaven"
      SettingsChips {
        model: [
          { value: "toplist",    label: Translations.t("wallsSortToplist") },
          { value: "hot",        label: Translations.t("wallsSortHot") },
          { value: "random",     label: Translations.t("wallsSortRandom") },
          { value: "date_added", label: Translations.t("wallsSortLatest") },
          { value: "views",      label: Translations.t("wallsSortViews") },
          { value: "relevance",  label: Translations.t("wallsSortRelevance") }
        ]
        current: Theme.onlineSorting
        onPicked: v => Theme.setWallsOpt("onlineSorting", v)
      }
    }

    SettingsRow {
      titleKey: "wallsOnlineCats"
      stacked: true
      enabled: Theme.onlineSource === "wallhaven"
      SettingsChips {
        model: [
          { value: 0, label: Translations.t("wallsCatGeneral") },
          { value: 1, label: Translations.t("wallsCatAnime") },
          { value: 2, label: Translations.t("wallsCatPeople") }
        ]
        activeFn: v => Theme.onlineCategories.charAt(v) === "1"
        onPicked: v => Theme.setWallsOpt("onlineCategories", page.toggleBit(Theme.onlineCategories, v))
      }
    }

    SettingsRow {
      titleKey: "wallsOnlineRes"
      enabled: Theme.onlineSource === "wallhaven"
      SettingsChoice {
        model: [
          { value: "any",       label: Translations.t("wallsFilterAll") },
          { value: "1920x1080", label: "1080p" },
          { value: "2560x1440", label: "1440p" },
          { value: "3840x2160", label: "4K" }
        ]
        current: Theme.onlineMinRes
        onPicked: v => Theme.setWallsOpt("onlineMinRes", v)
      }
    }

    SettingsRow {
      titleKey: "wallsOnlinePurity"
      hintKey: "wallsOnlinePurityHint"
      stacked: true
      enabled: Theme.onlineSource === "wallhaven"
      SettingsChips {
        model: [
          { value: 0, label: Translations.t("wallsPuritySfw") },
          { value: 1, label: Translations.t("wallsPuritySketchy") },
          { value: 2, label: Translations.t("wallsPurityNsfw") }
        ]
        activeFn: v => Theme.onlinePurity.charAt(v) === "1"
        onPicked: v => Theme.setWallsOpt("onlinePurity", page.toggleBit(Theme.onlinePurity, v))
      }
    }

    SettingsRow {
      titleKey: "wallsOnlineApiKey"
      hintKey: "wallsOnlineApiKeyHint"
      enabled: Theme.onlineSource === "wallhaven"
      SettingsField {
        secret: true
        value: Theme.onlineApiKey
        onSubmitted: text => Theme.setWallsOpt("onlineApiKey", text)
      }
    }
  }

  SettingsSection {
    icon: "󰇚"
    titleKey: "wallsOnlineLiveTitle"
    hintKey: "wallsOnlineLiveHint"

    SettingsRow {
      titleKey: "wallsOnlineSource"
      SettingsChoice {
        model: [
          { value: "moewalls",            label: "Moewalls" },
          { value: "wallpaperwaifu",      label: "WallpaperWaifu" },
          { value: "desktophut",          label: "DesktopHut" }
        ]
        current: Theme.onlineLiveSource
        onPicked: v => Theme.setWallsOpt("onlineLiveSource", v)
      }
    }

    SettingsRow {
      titleKey: "wallsOnlineLiveRes"
      hintKey: "wallsOnlineLiveResHint"
      SettingsChoice {
        model: [
          { value: "4k",  label: "4K" },
          { value: "any", label: Translations.t("wallsFilterAll") }
        ]
        current: Theme.onlineLiveRes
        onPicked: v => Theme.setWallsOpt("onlineLiveRes", v)
      }
    }
  }

  SettingsSection {
    icon: "󰖷"
    titleKey: "wallsToolsTitle"
    hintKey: "wallsToolsHint"

    SettingsRow {
      stacked: true
      divider: false

      Flow {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
          model: toolsModel
          delegate: SkinRect {
            id: tool
            required property string name
            required property bool ok
            implicitWidth: toolLabel.implicitWidth + 24
            implicitHeight: 28
            radius: Theme.rad(Theme.cozy ? 4 : 14)
            color: Theme.bg
            border.width: Theme.bw1
            border.color: tool.ok ? Theme.primary : Theme.error
            Text {
              id: toolLabel
              anchors.centerIn: parent
              text: (tool.ok ? "✓ " : "✗ ") + tool.name
              color: tool.ok ? Theme.text : Theme.error
              font.pixelSize: Theme.sfs(11)
              font.family: Theme.fontFamily
            }
          }
        }
      }
    }
  }
}
