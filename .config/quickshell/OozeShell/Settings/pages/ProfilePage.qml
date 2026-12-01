// ProfilePage — categoría "Perfil": foto y nombre para mostrar.

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import ".."
import "../../COMMON"
import "../../Services/Lang"

SettingsPage {
  id: page
  catId: "profile"

  property bool browsing: false

  onBrowsingChanged: { if (page.browsing) profileBrowser.go(profileBrowser.home + "/Pictures") }

  SkinRect {
    id: hero
    Layout.fillWidth: true
    implicitHeight: heroRow.implicitHeight + 40
    radius: Theme.rad(Theme.cozy ? 4 : 18)
    color: Theme.surface
    border.width: 1
    border.color: Theme.edge

    ClippingRectangle {
      anchors.fill: parent
      anchors.margins: 1
      radius: Math.max(0, hero.radius - 1)
      color: "transparent"

      Rectangle {
        width: parent.width * 0.55
        height: width
        radius: width / 2
        x: parent.width * 0.5
        y: -height * 0.6
        color: Theme.withAlpha(Theme.primary, 0.13)
      }
      Rectangle {
        width: parent.width * 0.3
        height: width
        radius: width / 2
        x: parent.width * 0.78
        y: parent.height - height * 0.45
        color: Theme.withAlpha(Theme.primary, 0.08)
      }
    }

    RowLayout {
      id: heroRow
      anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 20 }
      spacing: 20

      Item {
        Layout.preferredWidth: 92
        Layout.preferredHeight: 92
        Layout.alignment: Qt.AlignVCenter

        Rectangle {
          anchors.fill: parent
          radius: Theme.rad(Theme.cozy ? 6 : width / 2)
          color: "transparent"
          border.width: 2
          border.color: Theme.primary
        }
        Avatar {
          anchors.centerIn: parent
          size: 80
          source: UserProfile.avatarUrl
          letter: UserProfile.shownName.length > 0 ? UserProfile.shownName.charAt(0).toUpperCase() : "?"
        }
      }

      ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignVCenter
        spacing: 6

        Text {
          Layout.fillWidth: true
          elide: Text.ElideRight
          text: UserProfile.shownName.length > 0 ? UserProfile.shownName : "—"
          color: Theme.text
          font.bold: true
          font.pixelSize: Theme.sfs(22)
          font.family: Theme.fontFamily
        }

        Row {
          spacing: 8

          Text {
            visible: UserProfile.userName !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: UserProfile.userName
            color: Theme.subtext
            font.pixelSize: Theme.sfs(11)
            font.family: Theme.monoFamily
          }
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: statusText.implicitWidth + 18
            height: statusText.implicitHeight + 8
            radius: Theme.rad(height / 2)
            color: Theme.withAlpha(Theme.primary, 0.16)

            Text {
              id: statusText
              anchors.centerIn: parent
              text: UserProfile.busy ? Translations.t("profileSaving")
                  : UserProfile.avatarSource !== "" ? Translations.t("profilePhoto")
                  : Translations.t("profileNoPhoto")
              color: Theme.primary
              font.bold: true
              font.pixelSize: Theme.sfs(10)
              font.family: Theme.fontFamily
            }
          }
        }

        Flow {
          Layout.fillWidth: true
          Layout.topMargin: 6
          spacing: 8

          SettingsBtn {
            primary: true
            icon: "󰋩"
            text: UserProfile.avatarSource !== "" ? Translations.t("profileChange")
                                                  : Translations.t("profileChoose")
            onClicked: page.browsing = !page.browsing
          }
          SettingsBtn {
            visible: UserProfile.avatarPath !== ""
            icon: "󰆴"
            text: Translations.t("profileRemove")
            onClicked: UserProfile.clearAvatar()
          }
        }
      }
    }
  }

  SettingsSection {
    visible: page.browsing
    icon: "󰋩"
    titleKey: "profilePhoto"

    SettingsNote {
      text: Translations.t("profileBrowseHint")
    }

    SettingsRow {
      stacked: true
      divider: false
      ImageBrowser {
        id: profileBrowser
        Layout.fillWidth: true
        Layout.preferredHeight: 290
        onPicked: path => {
          UserProfile.chooseAvatar(path)
          page.browsing = false
        }
        onCancelled: page.browsing = false
      }
    }
  }

  SettingsGrid {
    SettingsSection {
      icon: "󰀄"
      titleKey: "profileDisplayName"
      hintKey: "profileDisplayNameHint"

      SettingsRow {
        stacked: true
        divider: false
        SettingsField {
          placeholder: Translations.t("profileDisplayNamePlaceholder")
          value: UserProfile.displayName
          onSubmitted: text => UserProfile.setDisplayName(text)
        }
      }
    }

    SettingsSection {
      icon: "󰈈"
      titleKey: "profilePreviewTitle"
      hintKey: "profilePreviewHint"

      SettingsRow {
        stacked: true
        divider: false

        Rectangle {
          Layout.preferredWidth: pill.implicitWidth + 24
          Layout.preferredHeight: 40
          radius: Theme.rad(20)
          color: Theme.bg
          border.width: 1
          border.color: Theme.divider

          RowLayout {
            id: pill
            anchors.centerIn: parent
            spacing: 8

            Avatar {
              Layout.preferredWidth: 28
              Layout.preferredHeight: 28
              size: 28
              source: UserProfile.avatarUrl
              letter: UserProfile.shownName.length > 0 ? UserProfile.shownName.charAt(0).toUpperCase() : "?"
            }
            Text {
              text: UserProfile.shownName
              color: Theme.text
              font.bold: true
              font.pixelSize: Theme.sfs(12)
              font.family: Theme.fontFamily
            }
          }
        }
      }
    }
  }
}
