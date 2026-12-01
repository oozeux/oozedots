// Welcome — WELCOME

import Quickshell
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import "../../COMMON"
import "../../Services/Lang"
import "../../Settings"

Item {
  id: root

  // ─── PROPIEDADES ───
  property bool open: false
  property string targetScreen: ""
  property string targetMonitor: "auto"
  property string resolvedMonitor: ""
  property bool screenCorners: false
  property int startStep: 0
  property int step: root.startStep
  property bool keyGrab: false

  signal closeRequested()
  signal finished()
  signal skipped()
  signal monitorChosen(string name)
  signal languageChosen(string code)
  signal requestCornersToggle()
  signal requestMonitorEditor()
  signal requestPackageSearch(string query)
  signal requestSettings()
  signal requestKeybinds()

  // ─── PASOS ───
  readonly property var steps: [
    { id: "language", icon: "󰗊", titleKey: "welStepLanguage", hintKey: "welStepLanguageHint", source: "steps/StepLanguage.qml" },
    { id: "bar", icon: "shape:bar", titleKey: "welStepBar", hintKey: "welStepBarHint", source: "steps/StepBar.qml" },
    { id: "screen", icon: "󰍹", titleKey: "welStepScreen", hintKey: "welStepScreenHint", source: "steps/StepScreen.qml" },
    { id: "dock", icon: "shape:dock", titleKey: "welStepDock", hintKey: "welStepDockHint", source: "steps/StepDock.qml" },
    { id: "launcher", icon: "󰀻", titleKey: "welStepLauncher", hintKey: "welStepLauncherHint", source: "steps/StepLauncher.qml" },
    { id: "quick", icon: "󰍉", titleKey: "welStepQuick", hintKey: "welStepQuickHint", source: "steps/StepQuickSearch.qml" },
    { id: "apps", icon: "󰓎", titleKey: "welStepApps", hintKey: "welStepAppsHint", source: "steps/StepApps.qml" },
    { id: "terminal", icon: "󰞷", titleKey: "welStepTerminal", hintKey: "welStepTerminalHint", source: "steps/StepTerminal.qml" },
    { id: "lock", icon: String.fromCodePoint(0xF033E), titleKey: "welStepLock", hintKey: "welStepLockHint", source: "steps/StepLock.qml" },
    { id: "folders", icon: "󰉋", titleKey: "welStepFolders", hintKey: "welStepFoldersHint", source: "steps/StepFolders.qml" },
    { id: "profile", icon: "󰀄", titleKey: "welStepProfile", hintKey: "welStepProfileHint", source: "../../Settings/pages/ProfilePage.qml" },
    { id: "ai", icon: "󰚩", titleKey: "welStepAi", hintKey: "welStepAiHint", source: "steps/StepAi.qml" },
    { id: "packages", icon: "󰏖", titleKey: "welStepPackages", hintKey: "welStepPackagesHint", source: "steps/StepPackages.qml" },
    { id: "keybinds", icon: "󰌌", titleKey: "welStepKeybinds", hintKey: "welStepKeybindsHint", source: "steps/StepKeybinds.qml" },
    { id: "thanks", icon: String.fromCodePoint(0xF02D1), titleKey: "welStepThanks", hintKey: "welStepThanksHint", source: "steps/StepThanks.qml" }
  ]

  readonly property int lastStep: root.steps.length - 1
  readonly property bool isLast: root.step >= root.lastStep
  readonly property var current: root.steps[Math.max(0, Math.min(root.step, root.lastStep))]

  function go(index) { root.step = Math.max(0, Math.min(root.lastStep, index)) }
  function next() { if (root.isLast) root.finished(); else root.go(root.step + 1) }
  function back() { root.go(root.step - 1) }

  // ─── GEOMETRÍA ───
  readonly property var screenRef: Quickshell.screens.find(s => s.name === root.targetScreen) ?? Quickshell.screens[0]
  readonly property real k: Theme.settingsTextScale
  readonly property int winW: Math.min(Math.round(820 * root.k), Math.max(480, (root.screenRef ? root.screenRef.width : 1920) - 32))
  readonly property int winH: Math.min(Math.round(680 * root.k), Math.max(380, (root.screenRef ? root.screenRef.height : 1080) - 48))
  readonly property int contentPad: 24
  readonly property int percent: Math.floor((root.step + 1) / root.steps.length * 100)

  onOpenChanged: {
    if (root.open) {
      keyCatcher.forceActiveFocus()
      root.keyGrab = true
      keyGrabTimer.restart()
    } else {
      root.keyGrab = false
    }
  }
  onStepChanged: flick.contentY = 0

  Timer { id: keyGrabTimer; interval: 250; onTriggered: root.keyGrab = false }

  // ─── VENTANA ───
  PanelWindow {
    id: win

    screen: root.screenRef
    visible: true
    color: "transparent"
    exclusiveZone: -1
    implicitWidth: root.winW
    implicitHeight: root.winH

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "oozeshell-welcome"
    WlrLayershell.keyboardFocus: !root.open ? WlrKeyboardFocus.None
      : (root.keyGrab ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand)

    property Region noInput: Region {}
    property Region cardInput: Region { item: card }
    mask: root.open ? win.cardInput : win.noInput

    GlassRegion {
      id: blurReg
      rect: card
      rectOn: Theme.glassBlurOn && root.open && !Theme.cozy
      rectRadius: card.radius
    }
    Component.onCompleted: {
      if (WM.hasBackgroundBlur) BackgroundEffect.blurRegion = blurReg
    }

    FocusScope {
      id: keyCatcher
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: root.closeRequested()

      // ─── TARJETA ───
      SkinRect {
        id: card
        anchors.fill: parent
        anchors.bottomMargin: Theme.cozy ? 4 : 0
        radius: Theme.panelRadius
        color: Theme.panelBg
        border.width: Theme.cozy ? 0 : Theme.bw1
        border.color: Theme.glassMode ? Theme.glassEdge : Theme.edge
        raised: true

        opacity: root.open ? 1 : 0
        visible: opacity > 0
        scale: root.open ? 1.0 : 0.97
        Behavior on opacity { NumberAnimation { duration: Theme.animDuration(180) } }
        Behavior on scale { NumberAnimation { duration: Theme.animDuration(220); easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        // ─── RECORTE REDONDEADO ───
        ClippingRectangle {
          id: clipper
          anchors.fill: parent
          anchors.margins: Theme.cozy ? Theme.inkWidth + 2 : Theme.bw1
          radius: Theme.cozy ? 0 : Math.max(0, card.radius - Theme.bw1)
          color: "transparent"

          // ─── DECORACIÓN ───
          Rectangle {
            visible: !Theme.cozy
            width: 260; height: 260; radius: 130
            x: parent.width - 150; y: -130
            color: Theme.primary
            opacity: 0.10
          }
          Rectangle {
            visible: !Theme.cozy
            width: 170; height: 170; radius: 85
            x: parent.width - 60; y: 30
            color: Theme.primary
            opacity: 0.06
          }
        }

        ColumnLayout {
          anchors.fill: parent
          anchors.margins: Theme.cozy ? Theme.inkWidth + 2 : Theme.bw1
          spacing: 0

          // ─── ENCABEZADO ───
          RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.preferredHeight: Math.round(52 * root.k)
            Layout.leftMargin: root.contentPad
            Layout.rightMargin: 14
            spacing: 8

            Text {
              text: "󰒓"
              color: Theme.primary
              font.pixelSize: Theme.sfs(20)
              font.family: Theme.monoFamily
            }
            Text {
              Layout.fillWidth: true
              text: "OozeShell"
              color: Theme.text
              font.bold: true
              font.pixelSize: Theme.sfs(15)
              font.family: Theme.fontFamily
            }
            Rectangle {
              Layout.preferredWidth: 28
              Layout.preferredHeight: 28
              radius: Theme.rad(Theme.cozy ? 4 : 14)
              color: closeArea.containsMouse ? Theme.surfaceHigh : "transparent"
              Behavior on color { ColorAnimation { duration: Theme.animDuration(120) } }
              Text {
                anchors.centerIn: parent
                text: "󰅖"
                color: Theme.subtext
                font.pixelSize: Theme.sfs(14)
                font.family: Theme.monoFamily
              }
              MouseArea {
                id: closeArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.closeRequested()
              }
            }
          }

          // ─── PROGRESO ───
          ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.leftMargin: root.contentPad
            Layout.rightMargin: root.contentPad
            spacing: 6

            RowLayout {
              Layout.fillWidth: true
              Layout.fillHeight: false
              spacing: 8

              Text {
                Layout.fillWidth: true
                text: Translations.t(root.current.titleKey)
                elide: Text.ElideRight
                color: Theme.primary
                font.bold: true
                font.pixelSize: Theme.sfs(12)
                font.family: Theme.fontFamily
              }
              Text {
                text: Translations.t("welStepOf").replace("%1", root.step + 1).replace("%2", root.steps.length)
                color: Theme.subtext
                font.pixelSize: Theme.sfs(11)
                font.family: Theme.fontFamily
              }
              Text {
                text: "·  " + Translations.t("welProgress").replace("%1", root.percent)
                color: Theme.subtext
                font.pixelSize: Theme.sfs(11)
                font.family: Theme.fontFamily
              }
            }

            RowLayout {
              id: segments
              Layout.fillWidth: true
              Layout.fillHeight: false
              Layout.preferredHeight: 16
              spacing: 4

              Repeater {
                model: root.steps.length

                delegate: Item {
                  id: seg
                  required property int index
                  readonly property bool done: seg.index < root.step
                  readonly property bool cur: seg.index === root.step

                  Layout.fillWidth: true
                  Layout.fillHeight: true

                  Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: seg.cur || segArea.containsMouse ? 8 : 6
                    radius: Theme.rad(Theme.cozy ? 0 : height / 2)
                    color: seg.cur ? Theme.primary
                         : (seg.done ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                                     : (segArea.containsMouse ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.30) : Theme.divider))
                    Behavior on color { ColorAnimation { duration: Theme.animDuration(160) } }
                    Behavior on height { NumberAnimation { duration: Theme.animDuration(120) } }
                  }

                  MouseArea {
                    id: segArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.go(seg.index)
                  }
                }
              }
            }
          }

          Item { Layout.preferredHeight: 10 }

          Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.divider }

          // ─── CONTENIDO ───
          Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Flickable {
              id: flick
              anchors.fill: parent
              contentWidth: width
              contentHeight: stepCol.implicitHeight + root.contentPad * 2
              clip: true
              boundsBehavior: Flickable.StopAtBounds

              Rectangle {
                parent: flick
                z: 60
                visible: flick.contentHeight > flick.height + 1
                width: 4
                radius: Theme.rad(Theme.cozy ? 0 : 2)
                x: flick.width - width - 4
                height: Math.max(28, flick.height * flick.height / Math.max(1, flick.contentHeight))
                readonly property real pad: 8
                y: (flick.contentHeight - flick.height) > 0
                   ? pad + (flick.height - height - 2 * pad) * (flick.contentY / (flick.contentHeight - flick.height))
                   : pad
                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, (flick.moving || flick.flicking) ? 0.75 : 0.30)
                Behavior on color { ColorAnimation { duration: Theme.animDuration(200) } }
              }

              ColumnLayout {
                id: stepCol
                width: Math.min(flick.width - root.contentPad * 2, Math.round(700 * root.k))
                x: Math.max(root.contentPad, Math.round((flick.width - width) / 2))
                y: root.contentPad
                spacing: 16

                RowLayout {
                  Layout.fillWidth: true
                  spacing: 14

                  SkinRect {
                    Layout.preferredWidth: 46
                    Layout.preferredHeight: 46
                    Layout.alignment: Qt.AlignTop
                    radius: Theme.rad(14)
                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                    CatIcon {
                      anchors.centerIn: parent
                      icon: root.current.icon
                      size: Theme.sfs(22)
                    }
                  }

                  ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    spacing: 2

                    Text {
                      Layout.fillWidth: true
                      text: root.step === 0 ? Translations.t("welTitle") : Translations.t(root.current.titleKey)
                      wrapMode: Text.WordWrap
                      color: Theme.text
                      font.bold: true
                      font.pixelSize: Theme.sfs(20)
                      font.family: Theme.fontFamily
                    }
                    Text {
                      Layout.fillWidth: true
                      text: root.step === 0 ? Translations.t("welIntro") : Translations.t(root.current.hintKey)
                      wrapMode: Text.WordWrap
                      color: Theme.subtext
                      font.pixelSize: Theme.sfs(11)
                      font.family: Theme.fontFamily
                    }
                  }
                }

                Loader {
                  id: stepLoader
                  Layout.fillWidth: true
                  Layout.preferredHeight: stepLoader.item ? stepLoader.item.implicitHeight : 0
                  active: root.open || card.visible
                  source: root.current.source
                  onLoaded: {
                    stepLoader.item.host = root
                    stepLoader.item.active = Qt.binding(() => root.open)
                    stepLoader.item.showTitle = false
                  }
                }
              }
            }
          }

          // ─── PIE ───
          Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: Theme.divider }

          RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: false
            Layout.preferredHeight: Math.round(58 * root.k)
            Layout.leftMargin: root.contentPad
            Layout.rightMargin: root.contentPad
            spacing: 8

            SettingsBtn {
              visible: !root.isLast
              icon: "󰒭"
              text: Translations.t("welSkip")
              onClicked: root.skipped()
            }
            Item { Layout.fillWidth: true }
            SettingsBtn {
              visible: root.step > 0
              icon: "󰅁"
              text: Translations.t("welBack")
              onClicked: root.back()
            }
            SettingsBtn {
              primary: true
              icon: root.isLast ? "󰄬" : "󰅂"
              text: Translations.t(root.isLast ? "welFinish" : "welNext")
              onClicked: root.next()
            }
          }
        }
      }
    }
  }
}
