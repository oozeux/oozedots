// InterfacePage — categoría "Interfaz": rendimiento, tamaño y animaciones, ajuste fino, ventana de ajustes y marco de pantalla.

import QtQuick
import QtQuick.Layouts
import ".."
import "../../COMMON"
import "../../Services/Lang"

SettingsPage {
  id: page
  catId: "interface"

  readonly property var levelNames: page.host ? page.host.levelNames : []
  readonly property int masterLevel: page.host ? page.host.masterLevel : -1
  readonly property bool screenCorners: page.host ? page.host.screenCorners : false

  readonly property var sizeNames: [
    Translations.t("settingsSizeMin"), Translations.t("settingsSizeCompact"),
    Translations.t("settingsSizeNormal"), Translations.t("settingsSizeLarge")
  ]

  function levelOf(kind) { return page.host ? page.host.levelOf(kind) : 0 }

  SettingsSection {
    icon: "󰒓"
    titleKey: "perfTitle"
    hintKey: "perfHint"
    borderColor: Theme.performanceMode ? Theme.primary : Theme.edge

    SettingsRow {
      titleKey: "setEnable"
      SettingsSwitch {
        checked: Theme.performanceMode
        onToggled: Theme.setPerformanceMode(!Theme.performanceMode)
      }
    }

    SettingsRow {
      titleKey: "perfScopeTitle"
      hintKey: "perfScopeHint"
      SettingsChoice {
        model: [
          { value: "both",       label: Translations.t("perfScopeBoth") },
          { value: "shell",      label: Translations.t("perfScopeShell") },
          { value: "compositor", label: Translations.t("perfScopeCompositor") }
        ]
        current: Theme.performanceScope
        onPicked: v => Theme.setPerformanceScope(v)
      }
    }

    SettingsRow {
      titleKey: "lazyPanelsTitle"
      hintKey: "lazyPanelsHint"
      SettingsSwitch {
        checked: Theme.lazyPanels
        onToggled: Theme.setLazyPanels(!Theme.lazyPanels)
      }
    }
  }

  SettingsSection {
    icon: "󰕰"
    titleKey: "uiSizeTitle"
    hintKey: "uiSizeHint"

    SettingsNote {
      visible: page.masterLevel < 0
      kind: "accent"
      text: Translations.t("uiCustom")
    }

    SettingsRow {
      stacked: true
      LevelPicker {
        level: page.masterLevel
        names: page.levelNames
        showNames: true
        onPicked: index => Theme.setInterfaceLevel(index)
      }
    }

    SettingsRow {
      titleKey: "uiAnimTitle"
      hintKey: "uiAnimNote"
      SettingsChoice {
        model: [
          { value: "normal",  label: Translations.t("uiAnimNormal") },
          { value: "minimal", label: Translations.t("uiAnimMinimal") },
          { value: "off",     label: Translations.t("uiAnimOff") }
        ]
        current: Theme.uiAnimationMode
        onPicked: v => Theme.setUiAnimationMode(v)
      }
    }
  }

  SettingsSection {
    icon: "󰏘"
    titleKey: "uiFineTune"
    hintKey: "uiFineHint"

    SettingsRow {
      titleKey: "uiFontManual"
      hintKey: "uiFontManualHint"
      divider: false

      SettingsBtn {
        visible: Theme.fontCustom
        icon: "󰑙"
        text: Translations.t("uiFontReset")
        onClicked: Theme.setFontPercent(0)
      }
      NumberStepper {
        Layout.fillWidth: false
        Layout.preferredWidth: 150
        Layout.preferredHeight: 34
        value: Theme.fontPercentEffective
        min: Theme.fontPercentMin
        max: Theme.fontPercentMax
        step: 5
        suffix: "%"
        onEdited: v => Theme.setFontPercent(v)
      }
    }
    SettingsRow {
      stacked: true
      divider: false

      SkinRect {
        Layout.fillWidth: true
        implicitHeight: sample.implicitHeight + 28
        radius: Theme.rad(Theme.cozy ? 4 : 12)
        color: Theme.bg
        border.width: 1
        border.color: Theme.divider

        RowLayout {
          id: sample
          anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 16 }
          spacing: 14

          Text {
            text: "Aa"
            color: Theme.primary
            font.bold: true
            font.pixelSize: Theme.sfs(28)
            font.family: Theme.fontFamily
          }
          ColumnLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: 2

            Text {
              Layout.fillWidth: true
              wrapMode: Text.WordWrap
              text: Translations.t("uiPreviewSample")
              color: Theme.text
              font.pixelSize: Theme.sfs(13)
              font.family: Theme.fontFamily
            }
            Text {
              Layout.fillWidth: true
              text: Translations.t("uiFontExample") + ": 13 px → " + Theme.sfs(13) + " px"
              color: Theme.subtext
              font.pixelSize: Theme.sfs(10)
              font.family: Theme.fontFamily
            }
          }
        }
      }
    }

    Repeater {
      model: [
        { kind: "font",   label: "uiFont" },
        { kind: "bar",    label: "uiBar" },
        { kind: "window", label: "uiWindows" }
      ]

      delegate: SettingsRow {
        required property var modelData
        titleKey: modelData.label
        hint: (modelData.kind === "font" && Theme.fontCustom) ? (Theme.fontPercent + "%") : (page.levelNames[page.levelOf(modelData.kind)] ?? "")
        stacked: true

        LevelPicker {
          level: (modelData.kind === "font" && Theme.fontCustom) ? -1 : page.levelOf(modelData.kind)
          names: page.levelNames
          showNames: false
          onPicked: index => Theme.setLevel(modelData.kind, index)
        }
      }
    }

    SettingsRow {
      titleKey: "uiReset"
      SettingsBtn {
        icon: "󰑙"
        text: ""
        onClicked: Theme.resetLevels()
      }
    }
  }

  SettingsSection {
    icon: "󰍹"
    titleKey: "settingsWinTitle"
    hintKey: "settingsWinHint"

    SettingsRow {
      titleKey: "settingsDockMode"
      hintKey: "settingsDockModeHint"
      stacked: true

      SettingsChoice {
        model: [
          { value: "window", label: Translations.t("settingsDockWindow") },
          { value: "left",   label: Translations.t("settingsDockLeft") },
          { value: "right",  label: Translations.t("settingsDockRight") }
        ]
        current: Theme.settingsDockMode
        onPicked: v => Theme.setSettingsDockMode(v)
      }
    }

    SettingsRow {
      titleKey: "settingsWinSize"
      hint: page.sizeNames[Theme.settingsSize] ?? ""
      stacked: true

      LevelPicker {
        count: 4
        level: Theme.settingsSize
        names: page.sizeNames
        showNames: true
        onPicked: index => Theme.setSettingsSize(index)
      }
    }

    SettingsNote {
      text: Translations.t("settingsWinNote")
    }

    SettingsRow {
      titleKey: "settingsWinReset"
      SettingsBtn {
        icon: "󰑙"
        text: ""
        onClicked: Theme.resetSettingsWin()
      }
    }
  }

  SettingsSection {
    icon: "󰍹"
    titleKey: "advFrameTitle"
    hintKey: "advFrameEnableHint"

    SettingsRow {
      titleKey: "setEnable"
      enabled: !Theme.barSeparated && WM.has("screenFrame")
      SettingsSwitch {
        checked: page.screenCorners && WM.has("screenFrame")
        onToggled: page.host.requestCornersToggle()
      }
    }
    SettingsNote {
      visible: Theme.barSeparated || !WM.has("screenFrame")
      text: Translations.t("advFrameOffHint")
    }

    SettingsRow {
      titleKey: "advFrameStyleLabel"
      stacked: true

      FrameStyleCards {
        current: Theme.frameStyle
        shown: page.screenCorners && WM.has("screenFrame")
        onPicked: v => Theme.setFrameStyle(v)
      }
    }

    SettingsRow {
      visible: Theme.frameCurved
      titleKey: "advFrameRadiusLabel"
      hintKey: "advFrameRadiusHint"
      stacked: true
      ScaleSlider {
        value: Theme.frameCurveRadius
        min: 10
        max: 60
        step: 2
        defaultValue: 28
        suffix: "px"
        onEdited: v => Theme.setFrameCurveRadius(v)
      }
    }

    SettingsRow {
      visible: Theme.frameCurved
      titleKey: "advFrameThicknessLabel"
      hintKey: "advFrameThicknessHint"
      stacked: true
      ScaleSlider {
        value: Theme.frameThickness
        min: 0
        max: 150
        step: 2
        defaultValue: 3
        suffix: "px"
        onEdited: v => Theme.setFrameThickness(v)
      }
    }
  }
}
