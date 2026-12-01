// DockPage — categoría "Dock": estado, tamaño y estilo.

import QtQuick
import QtQuick.Layouts
import ".."
import "../../COMMON"
import "../../Services/Lang"

SettingsPage {
  id: page
  catId: "dock"

  SettingsGrid {
    SettingsSection {
      icon: "shape:dock"
      titleKey: "dockSection"

      SettingsNote {
        visible: Theme.frameBorderActive
        kind: "accent"
        text: Translations.t("dockFrameBlocked")
      }

      SettingsRow {
        titleKey: "dockEnable"
        SettingsSwitch {
          checked: Theme.dockEnabled
          onToggled: Theme.setDockEnabled(!Theme.dockEnabled)
        }
      }

      SettingsRow {
        titleKey: "dockAutoHide"
        SettingsSwitch {
          checked: Theme.dockAutoHide
          onToggled: Theme.setDockAutoHide(!Theme.dockAutoHide)
        }
      }

      SettingsRow {
        titleKey: "dockPosition"
        hint: Theme.barVertical ? Translations.t("dockPositionHint") : Translations.t("dockPositionAutoHint")
        enabled: Theme.barVertical
        SettingsChoice {
          model: [
            { value: "top",    label: Translations.t("barTop"),    icon: "▀" },
            { value: "bottom", label: Translations.t("barBottom"), icon: "▄" }
          ]
          current: Theme.dockPosition
          onPicked: v => Theme.setDockPosition(v)
        }
      }
    }

    SettingsSection {
      icon: "󰠱"
      titleKey: "advDockSizeTitle"

      SettingsRow {
        titleKey: "dockSize"
        hintKey: "dockSizeHint"
        enabled: Theme.dockUsable
        ScaleSlider {
          Layout.fillWidth: false
          Layout.preferredWidth: 200
          value: Theme.dockScalePercent
          min: Theme.ownScaleMin
          max: Theme.ownScaleMax
          step: 5
          defaultValue: Theme.dockScaleDefault
          onEdited: v => Theme.setDockScalePercent(v)
        }
      }

      SettingsRow {
        titleKey: "dockHeight"
        hintKey: "dockHeightHint"
        enabled: Theme.dockUsable
        ScaleSlider {
          Layout.fillWidth: false
          Layout.preferredWidth: 200
          value: Theme.dockHeightPercent
          min: Theme.dockHeightMin
          max: Theme.dockHeightMax
          step: 5
          defaultValue: Theme.dockHeightDefault
          onEdited: v => Theme.setDockHeightPercent(v)
        }
      }

      SettingsRow {
        titleKey: "advDockOpacity"
        enabled: Theme.dockUsable
        ScaleSlider {
          Layout.fillWidth: false
          Layout.preferredWidth: 200
          value: Theme.dockOpacity
          min: 0
          max: 100
          step: 5
          defaultValue: Theme.dockOpacityDefault
          onEdited: v => Theme.setDockOpacity(v)
        }
      }
    }
  }

  SettingsSection {
    icon: "󰏘"
    titleKey: "advDockLookTitle"
    hintKey: "advDockLookHint"

    SettingsRow {
      titleKey: "advDockModeLabel"
      hintKey: "advDockModeHint"
      enabled: Theme.dockUsable
      SettingsChoice {
        model: [
          { value: "panel", label: Translations.t("advDockModePanel"), icon: "󰘔" },
          { value: "pill",  label: Translations.t("advDockModePill"),  icon: "󰋙" }
        ]
        current: Theme.dockMode
        onPicked: v => Theme.setDockMode(v)
      }
    }

    SettingsRow {
      titleKey: "advDockShapePill"
      hint: (Theme.dockFloating ? Translations.t("advDockShapeActive") : Translations.t("advDockShapeIdle"))
            + " " + Translations.t("advDockShapeHint")
      enabled: Theme.dockUsable
      SettingsChoice {
        model: [
          { value: "rounded", label: Translations.t("advDockShapeRounded"), icon: "󰋙" },
          { value: "squared", label: Translations.t("advDockShapeSquared"), icon: "󰘔" }
        ]
        current: Theme.dockPillShape
        onPicked: v => Theme.setDockPillShape(v)
      }
    }

    SettingsRow {
      titleKey: "advDockShapePanel"
      hint: (!Theme.dockFloating ? Translations.t("advDockShapeActive") : Translations.t("advDockShapeIdle"))
            + " " + Translations.t("advDockShapeHint")
      enabled: Theme.dockUsable
      SettingsChoice {
        model: [
          { value: "rounded", label: Translations.t("advDockShapeRounded"), icon: "󰋙" },
          { value: "squared", label: Translations.t("advDockShapeSquared"), icon: "󰘔" }
        ]
        current: Theme.dockPanelShape
        onPicked: v => Theme.setDockPanelShape(v)
      }
    }

    SettingsRow {
      titleKey: "advDockAnim"
      hintKey: "advDockAnimHint"
      enabled: Theme.dockUsable && !Theme.cozy
      SettingsChoice {
        model: [
          { value: "base",    label: Translations.t("advDockAnimBase"),    icon: "󰐊" },
          { value: "magnify", label: Translations.t("advDockAnimMagnify"), icon: "󰍉" },
          { value: "bounce",  label: Translations.t("advDockAnimBounce"),  icon: "󰁝" },
          { value: "wobble",  label: Translations.t("advDockAnimWobble"),  icon: "󰓅" }
        ]
        current: Theme.dockAnimPref
        onPicked: v => Theme.setDockAnimStyle(v)
      }
    }

    SettingsRow {
      titleKey: "advDockOutline"
      hintKey: "advDockOutlineHint"
      enabled: Theme.dockUsable
      SettingsSwitch {
        checked: Theme.dockOutline
        onToggled: Theme.setDockOutline(!Theme.dockOutline)
      }
    }

    SettingsRow {
      titleKey: "advDockBlur"
      hintKey: "advDockLookNote"
      enabled: Theme.dockUsable
      SettingsSwitch {
        checked: Theme.dockBlur > 0
        onToggled: Theme.setDockBlur(Theme.dockBlur > 0 ? 0 : 100)
      }
    }
  }
}
