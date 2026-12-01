// SettingsSection — tarjeta base de una sección de Ajustes avanzados: encabezado (título + descripción) y debajo una columna de filas (SettingsRow / SettingsNote) sin espacio entre ellas.

import QtQuick
import QtQuick.Layouts
import "../COMMON"
import "../Services/Lang"

SkinRect {
  id: sec

  property string titleKey: ""
  property string hintKey: ""
  property string icon: ""
  property bool inlineHint: false
  property string badge: ""
  property string badgeKind: "ok"

  property color borderColor: Theme.edge

  property int padding: 16
  property alias spacing: rows.spacing

  default property alias content: rows.data
  property alias actions: actionsRow.data

  Layout.fillWidth: true
  Layout.alignment: Qt.AlignTop
  implicitHeight: body.implicitHeight + sec.padding * 2 - 2
  radius: Theme.rad(Theme.cozy ? Theme.cardRadius : MdTokens.rXl)
  color: Theme.cozy ? Theme.surface : MdTokens.container
  border.width: Theme.cozy ? Theme.bw1 : 0
  border.color: sec.borderColor

  inkColor: sec.borderColor === Theme.edge ? Theme.ink : sec.borderColor
  clip: true

  ColumnLayout {
    id: body
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: sec.padding }
    spacing: 0

    ColumnLayout {
      visible: sec.titleKey !== "" || sec.hintKey !== ""
      Layout.fillWidth: true
      Layout.bottomMargin: 4
      spacing: 3

      RowLayout {
        visible: sec.titleKey !== ""
        Layout.fillWidth: true
        spacing: 10

        SkinRect {
          visible: sec.icon !== ""
          Layout.preferredWidth: Theme.sfs(26)
          Layout.preferredHeight: Theme.sfs(26)
          radius: Theme.rad(9)
          color: Theme.withAlpha(Theme.primary, 0.16)

          CatIcon {
            anchors.centerIn: parent
            icon: sec.icon
            size: Theme.sfs(14)
          }
        }

        SectionLabel { textScale: Theme.settingsTextScale
          Layout.fillWidth: true
          elide: Text.ElideRight
          text: Translations.t(sec.titleKey)
          color: Theme.primary
        }

        SettingsBadge {
          text: sec.badge
          kind: sec.badgeKind
        }

        RowLayout {
          id: actionsRow
          visible: actionsRow.visibleChildren.length > 0
          Layout.alignment: Qt.AlignVCenter
          spacing: 4
        }

        SettingsHelp {
          visible: !sec.inlineHint && sec.hintKey !== ""
          Layout.alignment: Qt.AlignVCenter
          title: Translations.t(sec.titleKey)
          text: sec.hintKey !== "" ? Translations.t(sec.hintKey) : ""
        }
      }
      Text {
        visible: sec.hintKey !== "" && (sec.inlineHint || sec.titleKey === "")
        Layout.fillWidth: true
        text: Translations.t(sec.hintKey)
        wrapMode: Text.WordWrap
        onWidthChanged: forceLayout()
        color: Theme.subtext
        font.pixelSize: Theme.sfs(10)
        font.family: Theme.fontFamily
      }
    }

    ColumnLayout {
      id: rows
      Layout.fillWidth: true
      spacing: 0
    }
  }
}
