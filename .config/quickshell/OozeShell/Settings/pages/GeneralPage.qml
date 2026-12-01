// GeneralPage

import Quickshell
import QtQuick
import QtQuick.Layouts
import ".."
import "../../COMMON"
import "../../Services/Lang"

SettingsPage {
  id: page
  catId: "general"

  readonly property string targetMonitor: page.host ? page.host.targetMonitor : "auto"
  readonly property string resolvedMonitor: page.host ? page.host.resolvedMonitor : ""
  readonly property bool autoMonitor: page.targetMonitor === "auto"

  readonly property var monitorChoices: [{ value: "auto", label: Translations.t("monitorAutoOption"), icon: "󰍹" }]
    .concat(Quickshell.screens.map(s => ({ value: s.name, label: s.name, icon: "󰍹" })))
  readonly property var terminalChoices: page.host
    ? page.host.terminalChoices.map(t => ({ value: t.id, label: t.name, icon: "󰆍" })) : []

  // ── Pantalla e idioma ──
  SettingsGrid {
    SettingsSection {
      icon: "󰍹"
      titleKey: "settingsMonitor"
      hintKey: "monitorAutoSubtitle"
      badge: page.resolvedMonitor !== "" ? Translations.t("genConnected") : ""

      SettingsRow {
        titleKey: "genActiveMonitor"

        SettingsBadge {
          kind: "muted"
          text: page.autoMonitor ? page.resolvedMonitor : page.targetMonitor
        }
        SettingsBadge {
          kind: page.autoMonitor ? "ok" : "accent"
          text: Translations.t(page.autoMonitor ? "monitorAutoOption" : "genManual")
        }
      }

      SettingsRow {
        titleKey: "genMonitorSelect"
        stacked: true

        SettingsChips {
          model: page.monitorChoices
          current: page.targetMonitor
          onPicked: v => page.host.monitorChosen(v)
        }
      }
    }

    SettingsSection {
      icon: "󰗊"
      titleKey: "settingsLanguage"
      hintKey: "settingsLanguageHint"

      SettingsRow {
        stacked: true

        SettingsChips {
          model: Translations.availableLanguages.map(l => ({ value: l.code, label: l.name, icon: "󰗊" }))
          current: Translations.current
          onPicked: v => page.host.languageChosen(v)
        }
      }
    }
  }

  // ── Entorno ──
  SettingsGrid {
    SettingsSection {
      icon: "󰆍"
      titleKey: "settingsTerminalSection"
      hintKey: "settingsTerminalHint"

      SettingsRow {
        stacked: true

        SettingsChips {
          model: page.terminalChoices
          current: Theme.terminalId
          onPicked: v => Theme.setTerminal(v)
        }
      }
    }

    SettingsSection {
      icon: "󰋗"
      titleKey: "welSettingsTitle"
      hintKey: "welSettingsHint"

      SettingsRow {
        divider: false

        SettingsBtn {
          primary: true
          icon: "󰋗"
          text: Translations.t("welSettingsOpen")
          onClicked: page.host.requestWelcome()
        }
      }
    }
  }

  SettingsSection {
    icon: "󰛖"
    titleKey: "fontTitle"
    hintKey: "fontHint"

    SettingsRow {
      stacked: true
      divider: false
      FontPicker { Layout.fillWidth: true }
    }
  }
}
