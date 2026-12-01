// BarPage — categoría "Barra": motor (Quickshell/Waybar), posición y visibilidad, módulos, cristal, ventanas flotantes, píldora y batería.

import QtQuick
import QtQuick.Layouts
import ".."
import "../../COMMON"
import "../../Services/Lang"

SettingsPage {
  id: page
  catId: "bar"

  readonly property bool waybarReady: WM.isInstalled("waybar")

  readonly property var winAnimChoices: Theme.windowAnimStyles.map(s => ({
    value: s,
    label: Translations.t("barWinAnim_" + s)
  }))

  SettingsSection {
    icon: "󰒓"
    titleKey: "barBackendTitle"
    hintKey: "barBackendHint"

    SettingsRow {
      stacked: true
      SettingsChoice {
        model: [
          { value: "ooze",   label: Translations.t("barOoze"),   icon: "▀" },
          { value: "waybar", label: Translations.t("barWaybar"), icon: "▬", enabled: page.waybarReady }
        ]
        current: (Theme.barBackend === "waybar" && page.waybarReady) ? "waybar" : "ooze"
        onPicked: v => Theme.setBarBackend(v)
      }
    }

    SettingsNote {
      visible: !page.waybarReady
      kind: "error"
      text: Translations.t("barWaybarMissing")
    }
    SettingsNote {
      visible: page.waybarReady && Theme.barBackend === "waybar"
      text: Translations.t("barWaybarNote")
    }
  }

  SettingsSection {
    icon: "󰍹"
    titleKey: "barPreviewTitle"
    hintKey: "barPreviewHint"

    SettingsRow {
      stacked: true
      BarPreview {}
    }

    SettingsRow {
      titleKey: "barPosition"
      SettingsChoice {
        model: [
          { value: "top",    label: Translations.t("barTop") },
          { value: "bottom", label: Translations.t("barBottom") },
          { value: "left",   label: Translations.t("barLeft") },
          { value: "right",  label: Translations.t("barRight") }
        ]
        current: Theme.barPosition
        onPicked: v => Theme.setBarPosition(v)
      }
    }

    SettingsRow {
      titleKey: "barFloating"
      hintKey: "barFloatingHint"
      SettingsSwitch {
        checked: Theme.barFloatingPref
        onToggled: Theme.setBarFloating(!Theme.barFloatingPref)
      }
    }

    SettingsRow {
      titleKey: "barIslands"
      hintKey: "barIslandsHint"
      SettingsSwitch {
        checked: Theme.islandsPref
        onToggled: Theme.setIslandsEnabled(!Theme.islandsPref)
      }
    }
  }

  SettingsSection {
    icon: "󰕰"
    titleKey: "barLayoutTitle"
    hintKey: "barLayoutHint"

    SettingsRow {
      titleKey: "barFusedIslands"
      hintKey: "barFusedIslandsHint"
      enabled: !Theme.barVertical && !Theme.cozy && !Theme.barModularPref
      SettingsSwitch {
        checked: Theme.fusedIslandsPref
        onToggled: Theme.setFusedIslands(!Theme.fusedIslandsPref)
      }
    }

    SettingsRow {
      titleKey: "barFusedBar"
      hintKey: "barFusedBarHint"
      enabled: !Theme.barVertical && !Theme.cozy && !Theme.barModularPref && !Theme.pillMode
      SettingsSwitch {
        checked: Theme.fusedBarPref
        onToggled: Theme.setFusedBar(!Theme.fusedBarPref)
      }
    }

    SettingsNote {
      visible: Theme.fusedBarPref && !Theme.fusedBar
      kind: "warn"
      text: Translations.t("barFusedBarUnavailable")
    }

    SettingsRow {
      titleKey: "barFusedOutline"
      hintKey: "barFusedOutlineHint"
      enabled: Theme.fusedIslands || Theme.fusedBar
      SettingsSwitch {
        checked: Theme.fusedOutlinePref
        onToggled: Theme.setFusedOutline(!Theme.fusedOutlinePref)
      }
    }

    SettingsNote {
      visible: Theme.fusedIslandsPref && !Theme.fusedIslands
      kind: "warn"
      text: Translations.t("barFusedUnavailable")
    }
    SettingsNote {
      visible: Theme.fusedIslands
      text: Translations.t("barFusedFloatHint")
    }

    SettingsRow {
      titleKey: "barModular"
      hintKey: "barModularHint"
      enabled: !Theme.pillMode
      SettingsSwitch {
        checked: Theme.barModularPref
        onToggled: Theme.setBarModular(!Theme.barModularPref)
      }
    }

    SettingsRow {
      visible: Theme.barModularPref
      titleKey: "barModularTranslucent"
      hintKey: "barModularTranslucentHint"
      enabled: !Theme.glassMode
      SettingsSwitch {
        checked: Theme.barModularTranslucentPref || Theme.glassMode
        onToggled: Theme.setBarModularTranslucent(!Theme.barModularTranslucentPref)
      }
    }

    SettingsRow {
      visible: Theme.barPillBack
      titleKey: "barModularOutline"
      hintKey: "barModularOutlineHint"
      SettingsSwitch {
        checked: Theme.barModularOutlinePref
        onToggled: Theme.setBarModularOutline(!Theme.barModularOutlinePref)
      }
    }
  }

  SettingsSection {
    icon: "󰏘"
    titleKey: "barStyleTitle"
    hintKey: "barStyleHint"

    SettingsRow {
      titleKey: "barMixed"
      hintKey: "barMixedHint"
      enabled: !Theme.glassMode && !Theme.pillMode
      SettingsSwitch {
        checked: Theme.barMixedPref
        onToggled: Theme.setBarMixed(!Theme.barMixedPref)
      }
    }

    SettingsRow {
      titleKey: "barTonal"
      hintKey: "barTonalHint"
      enabled: !Theme.glassMode && !Theme.pillMode
      SettingsSwitch {
        checked: Theme.barTonalPref
        onToggled: Theme.setBarTonal(!Theme.barTonalPref)
      }
    }

    SettingsRow {
      visible: Theme.barTonalPref
      enabled: Theme.barMixed
      titleKey: "barTonalIntensity"
      ScaleSlider {
        Layout.fillWidth: false
        Layout.preferredWidth: 240
        value: Theme.barTonalIntensity
        min: 10
        max: 100
        step: 5
        defaultValue: 70
        onEdited: v => Theme.setBarTonalIntensity(v)
      }
    }

    SettingsNote {
      visible: (Theme.barMixedPref || Theme.barTonalPref) && (Theme.glassMode || Theme.pillMode)
      kind: "warn"
      text: Translations.t("barMixedUnavailable")
    }

    SettingsRow {
      visible: Theme.barMixedPref || Theme.barTonalPref
      enabled: Theme.barMixed
      titleKey: "barMixedStyle"
      hintKey: "barMixedStyleHint"
      stacked: true
      SettingsChips {
        model: Theme.barStyleOptions.map(v => ({ value: v, label: Translations.t("barMixedStyle_" + v) }))
        current: Theme.barMixedStyle
        onPicked: v => Theme.setBarMixedStyle(v)
      }
    }

    SettingsRow {
      titleKey: "barTrayAdapt"
      hintKey: "barTrayAdaptHint"
      SettingsSwitch {
        checked: Theme.trayAdaptPref
        onToggled: Theme.setTrayAdapt(!Theme.trayAdaptPref)
      }
    }
  }

  SettingsSection {
    icon: "󰇀"
    titleKey: "barVisibilityTitle"
    hintKey: "barVisibilityHint"

    SettingsRow {
      titleKey: "barHide"
      hintKey: "barHideHint"
      enabled: !Theme.usingWaybar && !Theme.pillMode
      SettingsSwitch {
        checked: Theme.barHiddenPref
        onToggled: Theme.setBarHidden(!Theme.barHiddenPref)
      }
    }
    SettingsNote {
      visible: Theme.usingWaybar
      kind: "error"
      text: Translations.t("barHideWaybar")
    }

    SettingsRow {
      titleKey: "barRevealMode"
      hintKey: "barRevealHint"
      enabled: Theme.barHiddenPref
      SettingsChoice {
        model: [
          { value: "hover", label: Translations.t("barRevealHover"), icon: "󰇀" },
          { value: "click", label: Translations.t("barRevealClick"), icon: "󰍽" }
        ]
        current: Theme.barRevealMode
        onPicked: v => Theme.setBarRevealMode(v)
      }
    }

    SettingsRow {
      titleKey: "barHideFrame"
      hintKey: "barHideFrameHint"
      SettingsSwitch {
        checked: Theme.barHiddenFramePref
        onToggled: Theme.setBarHiddenFrame(!Theme.barHiddenFramePref)
      }
    }
  }

  // ── Icono del botón de menú ──
  SettingsSection {
    icon: "󰀻"
    titleKey: "menuIconTitle"
    hintKey: "menuIconHint"

    SettingsRow {
      stacked: true
      SettingsChoice {
        model: [
          { value: "distro", label: Translations.t("menuIconDistro"), icon: "󰣇" },
          { value: "single", label: Translations.t("menuIconSingle"), icon: "󰋩" },
          { value: "pair",   label: Translations.t("menuIconPair"),   icon: "󰔎" }
        ]
        current: Theme.menuIconMode
        onPicked: v => Theme.setMenuIconMode(v)
      }
    }

    SettingsRow {
      visible: Theme.menuIconMode === "single"
      titleKey: "menuIconBoth"
      stacked: true
      FileField {
        placeholder: "~/Pictures/menu.png"
        current: Theme.menuIconPath
        onChosen: p => Theme.setMenuIconPath("single", p)
      }
    }

    SettingsRow {
      visible: Theme.menuIconMode === "pair"
      titleKey: "menuIconDark"
      hintKey: "menuIconDarkHint"
      stacked: true
      FileField {
        placeholder: "~/Pictures/menu-dark.png"
        current: Theme.menuIconDarkPath
        onChosen: p => Theme.setMenuIconPath("dark", p)
      }
    }

    SettingsRow {
      visible: Theme.menuIconMode === "pair"
      titleKey: "menuIconLight"
      hintKey: "menuIconLightHint"
      stacked: true
      FileField {
        placeholder: "~/Pictures/menu-light.png"
        current: Theme.menuIconLightPath
        onChosen: p => Theme.setMenuIconPath("light", p)
      }
    }

    SettingsNote {
      visible: Theme.menuIconMode !== "distro"
      text: Translations.t("menuIconFallback")
    }
  }

  SettingsSection {
    icon: "󰉹"
    titleKey: "barModulesTitle"
    hintKey: "barModulesHint"

    SettingsNote {
      visible: Theme.pillMode
      kind: "error"
      text: Translations.t("barModulesPill")
    }

    SettingsNote {
      visible: !Theme.pillMode
      text: Translations.t("barModulesPerMode")
    }

    SettingsRow {
      stacked: true
      enabled: !Theme.pillMode
      BarModulePicker {}
    }

    SettingsRow {
      titleKey: "barModulesReset"
      enabled: !Theme.pillMode
      SettingsBtn {
        icon: "↺"
        text: ""
        onClicked: Theme.resetBarLayout()
      }
    }

    SettingsRow {
      titleKey: "barTplTitle"
      hintKey: "barTplHint"
      stacked: true
      BarTemplates {}
    }
  }

  SettingsSection {
    icon: "󰅐"
    titleKey: "barClockTitle"
    hintKey: "barClockHint"

    SettingsNote {
      visible: Theme.barVertical
      text: Translations.t("barClockVerticalNote")
    }

    SettingsRow {
      titleKey: "barClock24h"
      SettingsSwitch {
        checked: Theme.barClock24h
        onToggled: Theme.setBarClock24h(!Theme.barClock24h)
      }
    }

    SettingsRow {
      titleKey: "barClockStyle"
      stacked: true
      SettingsChoice {
        model: Theme.barClockStyles.map(s => ({
          value: s,
          label: Translations.t("barClockStyle_" + s),
          enabled: Theme.clockStyleUsable(s)
        }))
        current: Theme.barClockStyle
        onPicked: v => Theme.setBarClockStyle(v)
      }
    }
  }

  SettingsSection {
    icon: "󰕮"
    titleKey: "barWorkspaces"
    hintKey: "barWorkspacesHint"

    SettingsRow {
      titleKey: "barWorkspaceStyle"
      stacked: true
      SettingsChips {
        model: Theme.workspaceStyles.map(v => ({ value: v, label: Translations.t("barWorkspaceStyle_" + v) }))
        current: Theme.workspaceStyle
        onPicked: v => Theme.setWorkspaceStyle(v)
      }
    }

    SettingsRow {
      titleKey: "barWorkspaceName"
      hintKey: "barWorkspaceNameHint"
      SettingsSwitch {
        checked: Theme.workspaceShowName
        onToggled: Theme.setWorkspaceShowName(!Theme.workspaceShowName)
      }
    }

    SettingsRow {
      visible: Theme.workspaceShowName
      titleKey: "barWorkspaceNameAfter"
      hintKey: "barWorkspaceNameAfterHint"
      SettingsSwitch {
        checked: Theme.workspaceNameAfter
        onToggled: Theme.setWorkspaceNameAfter(!Theme.workspaceNameAfter)
      }
    }
  }

  SettingsSection {
    icon: "󰏘"
    visible: Theme.glassAllowed
    titleKey: "barGlass"
    hintKey: "barGlassHint"

    SettingsRow {
      titleKey: "setEnable"
      SettingsSwitch {
        checked: Theme.glassModePref
        onToggled: Theme.setGlassMode(!Theme.glassModePref)
      }
    }

    SettingsRow {
      titleKey: "barGlassOpacity"
      enabled: Theme.glassModePref
      ScaleSlider {
        Layout.fillWidth: false
        Layout.preferredWidth: 240
        value: Theme.glassOpacity
        min: 10
        max: 100
        step: 5
        defaultValue: Theme.glassOpacityDefault
        onEdited: v => Theme.setGlassOpacity(v)
      }
    }

    SettingsRow {
      titleKey: "barGlassBlur"
      hintKey: "barGlassBlurHint"
      enabled: Theme.glassModePref
      SettingsSwitch {
        checked: Theme.glassBlurPref
        onToggled: Theme.setGlassBlur(!Theme.glassBlurPref)
      }
    }

    SettingsRow {
      titleKey: "barGlassSeam"
      hintKey: "barGlassSeamHint"
      enabled: Theme.glassModePref && Theme.glassBlurPref
      ScaleSlider {
        Layout.fillWidth: false
        Layout.preferredWidth: 240
        value: Theme.glassSeamInset
        min: 0
        max: 24
        step: 1
        defaultValue: Theme.glassSeamDefault
        onEdited: v => Theme.setGlassSeamInset(v)
      }
    }

    SettingsNote {
      visible: Theme.glassModePref
      text: Translations.t("barGlassFloatHint")
    }
  }

  SettingsSection {
    icon: "󰣆"
    titleKey: "barFloatWin"
    hintKey: "barFloatWinHint"

    SettingsRow {
      titleKey: "setEnable"
      SettingsSwitch {
        checked: Theme.floatWindowsPref
        onToggled: Theme.setFloatWindows(!Theme.floatWindowsPref)
      }
    }
    SettingsNote {
      visible: Theme.perfFloatsWindows && (!Theme.islandsMode || Theme.sideIslands) && !Theme.pillMode
      text: Translations.t("barFloatWinPerfHint")
    }
    SettingsNote {
      visible: Theme.shellPerf && ((Theme.islandsMode && !Theme.sideIslands) || Theme.pillMode) && !Theme.glassMode
      text: Translations.t("barFloatWinPerfIslandsHint")
    }
    SettingsNote {
      visible: Theme.floatWindowsPref && !Theme.glassMode && ((Theme.islandsMode && !Theme.sideIslands) || Theme.pillMode)
      text: Translations.t("barFloatWinIslandsHint")
    }

    SettingsRow {
      titleKey: "barWinAnim"
      hintKey: "barWinAnimHint"
      stacked: true
      SettingsChips {
        model: page.winAnimChoices
        current: Theme.windowAnimStyle
        onPicked: v => Theme.setWindowAnimStyle(v)
      }
    }
  }

  SettingsSection {
    icon: "󰐊"
    titleKey: "barPillMode"
    hintKey: "barPillModeHint"

    SettingsRow {
      titleKey: "setEnable"
      enabled: !Theme.barVertical
      SettingsSwitch {
        checked: Theme.pillModePref
        onToggled: Theme.setPillModeEnabled(!Theme.pillModePref)
      }
    }

    SettingsRow {
      visible: Theme.pillMode
      titleKey: "barPillAutoHide"
      SettingsSwitch {
        checked: Theme.pillAutoHidePref
        onToggled: Theme.setPillAutoHide(!Theme.pillAutoHidePref)
      }
    }

    SettingsRow {
      visible: Theme.pillMode && Theme.pillAutoHidePref
      titleKey: "barPillTraySync"
      SettingsSwitch {
        checked: Theme.pillTraySyncPref
        onToggled: Theme.setPillTraySync(!Theme.pillTraySyncPref)
      }
    }

    SettingsRow {
      titleKey: "pillSize"
      hintKey: "pillSizeHint"
      enabled: Theme.pillMode
      ScaleSlider {
        Layout.fillWidth: false
        Layout.preferredWidth: 240
        value: Theme.pillScalePercent
        min: Theme.ownScaleMin
        max: Theme.ownScaleMax
        step: 5
        defaultValue: Theme.pillScaleDefault
        onEdited: v => Theme.setPillScalePercent(v)
      }
    }
  }

  SettingsSection {
    icon: "󰁹"
    titleKey: "batterySection"
    hintKey: "batteryHint"

    SettingsRow {
      titleKey: "setEnable"
      SettingsSwitch {
        checked: Theme.batteryEnabled
        onToggled: Theme.setBatteryEnabled(!Theme.batteryEnabled)
      }
    }

    SettingsRow {
      visible: Theme.batteryEnabled
      titleKey: "batteryStyle"
      stacked: true
      SettingsChoice {
        model: Theme.batteryStyles.map(s => ({ value: s, label: Translations.t("batteryStyle_" + s) }))
        current: Theme.batteryStyle
        onPicked: v => Theme.setBatteryStyle(v)
      }
    }

    SettingsRow {
      visible: Theme.batteryEnabled && Theme.batteryStyle !== "classic"
      titleKey: "batteryShowPercent"
      SettingsSwitch {
        checked: Theme.batteryPercent
        onToggled: Theme.setBatteryPercent(!Theme.batteryPercent)
      }
    }
  }
}
