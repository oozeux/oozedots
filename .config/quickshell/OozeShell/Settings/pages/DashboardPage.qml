import QtQuick
import QtQuick.Layouts
import ".."
import "../../COMMON"
import "../../Services/Lang"

SettingsPage {
  id: page
  catId: "dashboard"

  readonly property var buttonLabels: ({
    shutdown: "powerShutdown", reboot: "powerReboot", lock: "powerLock", suspend: "powerSuspend",
    logout: "powerLogout", mpris: "dashboardSectionMpris", performance: "dashboardSectionPerf",
    audio: "dashboardSectionAudio", focus: "dashboardSectionFocus", calendar: "dashboardSectionCalendar",
    quickaccess: "dashboardSectionSettings"
  })
  readonly property var buttonIcons: ({
    shutdown: OozeIcons.power, reboot: OozeIcons.reboot, lock: OozeIcons.lock, suspend: OozeIcons.suspend,
    logout: OozeIcons.logout, mpris: OozeIcons.music, performance: OozeIcons.performance,
    audio: OozeIcons.volume, focus: OozeIcons.pomodoro, calendar: OozeIcons.calendar,
    quickaccess: OozeIcons.settings
  })

  readonly property var sectionLabels: ({
    power: "dashboardSectionPower", mpris: "dashboardSectionMpris", performance: "dashboardSectionPerf",
    audio: "dashboardSectionAudio", notifs: "dashboardSectionNotifs", focus: "dashboardSectionFocus",
    calendar: "dashboardSectionCalendar", quickaccess: "dashboardSectionSettings"
  })
  readonly property var sectionIcons: ({
    power: OozeIcons.power, mpris: OozeIcons.music, performance: OozeIcons.performance,
    audio: OozeIcons.volume, notifs: OozeIcons.bell, focus: OozeIcons.pomodoro,
    calendar: OozeIcons.calendar, quickaccess: OozeIcons.settings
  })

  SettingsSection {
    icon: "󰒓"
    titleKey: "dashSection"
    hintKey: "dashSectionHint"

    SettingsRow {
      titleKey: "dashSize"
      hintKey: "dashSizeHint"
      stacked: true
      divider: false
      LevelPicker {
        level: Theme.dashboardLevel
        names: ["1", "2", "3", "4", "5"]
        showNames: true
        onPicked: index => Theme.setDashboardLevel(index)
      }
    }
  }

  SettingsSection {
    icon: "󰋜"
    titleKey: "dashHomeTitle"
    hintKey: "dashHomeHint"

    SettingsRow {
      titleKey: "dashHomeEnable"
      hintKey: "dashHomeEnableHint"
      divider: Theme.dashHomeEnabled
      SettingsSwitch {
        checked: Theme.dashHomeEnabled
        onToggled: Theme.setDashHomeEnabled(!Theme.dashHomeEnabled)
      }
    }

    SettingsRow {
      visible: Theme.dashHomeEnabled
      titleKey: "dashHomeStyle"
      hintKey: "dashHomeStyleHint"
      divider: false
      SettingsChoice {
        model: Theme.dashHomeStyles.map(v => ({ value: v, label: Translations.t("dashHomeSty_" + v) }))
        current: Theme.dashHomeStyle
        onPicked: v => Theme.setDashHomeStyle(v)
      }
    }
  }

  SettingsSection {
    icon: "󰋜"
    titleKey: "dashBarHomeTitle"
    hintKey: "dashBarHomeHint"

    SettingsRow {
      titleKey: "dashHomeEnable"
      hintKey: "dashBarHomeEnableHint"
      divider: Theme.dashBarHomeEnabled
      SettingsSwitch {
        checked: Theme.dashBarHomeEnabled
        onToggled: Theme.setDashBarHomeEnabled(!Theme.dashBarHomeEnabled)
      }
    }

    SettingsRow {
      visible: Theme.dashBarHomeEnabled
      titleKey: "dashHomeStyle"
      hintKey: "dashHomeStyleHint"
      divider: false
      SettingsChoice {
        model: Theme.dashBarHomeStyles.map(v => ({ value: v, label: Translations.t("dashHomeSty_" + v) }))
        current: Theme.dashBarHomeStyle
        onPicked: v => Theme.setDashBarHomeStyle(v)
      }
    }
  }

  SettingsSection {
    icon: "󰉹"
    titleKey: "dashPillSectionsTitle"
    hintKey: "dashPillSectionsHint"

    SettingsRow {
      titleKey: "dashSectionsVisible"
      hintKey: "dashSectionsVisibleHint"
      stacked: true
      SettingsChips {
        model: Theme.dashPillToggleable.map(id => ({
          value: id, label: Translations.t(page.sectionLabels[id]), icon: page.sectionIcons[id]
        }))
        activeFn: v => !Theme.dashSectionHiddenIn(true, v)
        onPicked: v => Theme.toggleDashSection(true, v)
      }
    }

    SettingsRow {
      visible: Theme.dashCoveredIds(true).length > 0
      titleKey: "dashCoveredShow"
      hintKey: "dashCoveredShowHint"
      stacked: true
      SettingsChips {
        model: Theme.dashCoveredIds(true).map(id => ({
          value: id, label: Translations.t(page.sectionLabels[id]), icon: page.sectionIcons[id]
        }))
        activeFn: v => Theme.dashCoveredShownIn(true, v)
        onPicked: v => Theme.toggleDashCovered(true, v)
      }
    }

    SettingsRow {
      titleKey: "dashSectionsReset"
      divider: false
      SettingsBtn {
        text: Translations.t("dashHomeButtonsResetBtn")
        onClicked: Theme.resetDashSections(true)
      }
    }
  }

  SettingsSection {
    icon: "󰉹"
    titleKey: "dashBarSectionsTitle"
    hintKey: "dashBarSectionsHint"

    SettingsRow {
      titleKey: "dashSectionsVisible"
      hintKey: "dashSectionsVisibleHint"
      stacked: true
      SettingsChips {
        model: Theme.dashBarToggleable.map(id => ({
          value: id, label: Translations.t(page.sectionLabels[id]), icon: page.sectionIcons[id]
        }))
        activeFn: v => !Theme.dashSectionHiddenIn(false, v)
        onPicked: v => Theme.toggleDashSection(false, v)
      }
    }

    SettingsRow {
      visible: Theme.dashCoveredIds(false).length > 0
      titleKey: "dashCoveredShow"
      hintKey: "dashCoveredShowHint"
      stacked: true
      SettingsChips {
        model: Theme.dashCoveredIds(false).map(id => ({
          value: id, label: Translations.t(page.sectionLabels[id]), icon: page.sectionIcons[id]
        }))
        activeFn: v => Theme.dashCoveredShownIn(false, v)
        onPicked: v => Theme.toggleDashCovered(false, v)
      }
    }

    SettingsRow {
      titleKey: "dashSectionsReset"
      divider: false
      SettingsBtn {
        text: Translations.t("dashHomeButtonsResetBtn")
        onClicked: Theme.resetDashSections(false)
      }
    }
  }

  SettingsSection {
    icon: "󰖷"
    visible: Theme.dashHomeEnabled
    titleKey: "dashPillButtonsTitle"
    hintKey: "dashPillButtonsHint"

    SettingsRow {
      titleKey: "dashHomeLabels"
      SettingsSwitch {
        checked: Theme.dashHomeLabels
        onToggled: Theme.setDashHomeLabels(!Theme.dashHomeLabels)
      }
    }

    SettingsRow {
      titleKey: "dashHomeButtons"
      hintKey: "dashHomeButtonsPick"
      stacked: true
      SettingsChips {
        model: Theme.dashHomeButtonChoices.map(id => ({
          value: id, label: Translations.t(page.buttonLabels[id]), icon: page.buttonIcons[id]
        }))
        activeFn: v => Theme.dashHomeButtons.indexOf(v) >= 0
        onPicked: v => Theme.toggleDashHomeButton(v)
      }
    }

    SettingsRow {
      titleKey: "dashHomeButtonsReset"
      divider: false
      SettingsBtn {
        text: Translations.t("dashHomeButtonsResetBtn")
        onClicked: Theme.resetDashHomeButtons()
      }
    }
  }

  SettingsSection {
    icon: "󰖷"
    visible: Theme.dashBarHomeEnabled
    titleKey: "dashBarButtonsTitle"
    hintKey: "dashBarButtonsHint"

    SettingsRow {
      titleKey: "dashHomeLabels"
      SettingsSwitch {
        checked: Theme.dashBarHomeLabels
        onToggled: Theme.setDashBarHomeLabels(!Theme.dashBarHomeLabels)
      }
    }

    SettingsRow {
      titleKey: "dashHomeButtons"
      hintKey: "dashHomeButtonsPick"
      stacked: true
      SettingsChips {
        model: Theme.dashBarHomeButtonChoices.map(id => ({
          value: id, label: Translations.t(page.buttonLabels[id]), icon: page.buttonIcons[id]
        }))
        activeFn: v => Theme.dashBarHomeButtons.indexOf(v) >= 0
        onPicked: v => Theme.toggleDashBarHomeButton(v)
      }
    }

    SettingsRow {
      titleKey: "dashHomeButtonsReset"
      divider: false
      SettingsBtn {
        text: Translations.t("dashHomeButtonsResetBtn")
        onClicked: Theme.resetDashBarHomeButtons()
      }
    }
  }
}
