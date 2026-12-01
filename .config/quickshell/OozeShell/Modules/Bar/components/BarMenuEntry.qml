// BarMenuEntry — contenido del menú de clic derecho de la barra (entrada personalizada que dibuja TrayMenu).

import QtQuick

import "../../../COMMON"
import "../../../Services/Lang"

QtObject {
  id: entry

  property string moduleId: ""
  signal settingsRequested(string category)

  readonly property bool custom: true
  readonly property string title: Translations.t("barCtxTitle")
  readonly property string glyph: String.fromCodePoint(0xF0493)
  readonly property var items: entry.build()

  // ─── Ajustes por módulo ────────────────────────────────────────
  readonly property var moduleSettings: ({
    mpris: { category: "mpris", titleKey: "advCatMpris", glyph: String.fromCodePoint(0xF0388) },
    audio: { category: "audio", titleKey: "advCatAudio", glyph: String.fromCodePoint(0xF057E) },
    clock: { category: "agenda", titleKey: "advCatAgenda", glyph: String.fromCodePoint(0xF00ED) },
    power: { category: "powermenu", titleKey: "advCatPowerMenu", glyph: String.fromCodePoint(0xF0425) },
    privacy: { category: "capture", titleKey: "advCatCapture", glyph: String.fromCodePoint(0xF0100) },
    menu: { category: "dashboard", titleKey: "advCatDashboard", glyph: "\uDB80\uDEDC" },
    notifications: { category: "dashboard", titleKey: "advCatDashboard", glyph: "\uDB80\uDEDC" }
  })

  // ─── Entradas ──────────────────────────────────────────────────
  function item(text, glyph, fn) {
    return { isSeparator: false, hasChildren: false, enabled: true, icon: "", text: text, glyph: glyph, triggered: fn }
  }

  function separator() {
    return { isSeparator: true, hasChildren: false, enabled: false, icon: "", text: "", glyph: "", triggered: () => {} }
  }

  function build() {
    const out = []
    const m = entry.moduleSettings[entry.moduleId]
    if (m) {
      out.push(entry.item(Translations.t("barCtxOpenPrefix") + " " + Translations.t(m.titleKey), m.glyph,
        () => entry.settingsRequested(m.category)))
      out.push(entry.separator())
    }
    out.push(entry.item(Translations.t("barCtxOpenBar"), String.fromCodePoint(0xF0493),
      () => entry.settingsRequested("bar")))
    return out
  }
}
