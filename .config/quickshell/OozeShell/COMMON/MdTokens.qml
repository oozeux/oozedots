// MdTokens — COMMON

pragma Singleton

import QtQuick

QtObject {
  id: root

  readonly property int rXs: Theme.rad(Theme.cozy ? 2 : 8)
  readonly property int rS: Theme.rad(Theme.cozy ? 3 : 12)
  readonly property int rM: Theme.rad(Theme.cozy ? 4 : 16)
  readonly property int rL: Theme.rad(Theme.cozy ? 4 : 20)
  readonly property int rXl: Theme.rad(Theme.cozy ? 6 : 28)
  readonly property int listGap: 2
  readonly property int innerRadius: Theme.rad(Theme.cozy ? 2 : 6)

  readonly property real glassLo: Theme.glassCtl ? Theme.glassCtlAlpha : 1
  readonly property real glassHi: Theme.glassCtl ? Theme.glassCtlHiAlpha : 1

  readonly property color base: Theme.mix(Theme.surface, Theme.bg, 0.40)
  readonly property color container: Theme.withAlpha(Theme.mix(root.base, Theme.primary, 0.05), root.glassLo)
  readonly property color containerHigh: Theme.withAlpha(Theme.mix(root.base, Theme.primary, 0.13), root.glassHi)
  readonly property color containerHighest: Theme.withAlpha(Theme.mix(root.base, Theme.primary, 0.24), root.glassHi)
  readonly property color well: Theme.withAlpha(Theme.mix(Theme.mix(root.base, Theme.primary, 0.05), Theme.bg, 0.70), root.glassLo)
  readonly property color control: Theme.withAlpha(Theme.mix(root.base, Theme.primary, 0.20), root.glassHi)
  readonly property color controlHover: Theme.withAlpha(Theme.mix(root.base, Theme.primary, 0.36), root.glassHi)
  readonly property color controlEdge: Theme.withAlpha(Theme.primary, 0.40)
  readonly property color controlStrong: Theme.withAlpha(Theme.mix(root.base, Theme.primary, 0.32), root.glassHi)
  readonly property color edgeSoft: Theme.withAlpha(Theme.primary, 0.28)
  readonly property color onContainer: Theme.primary
  readonly property color outlineSoft: Theme.withAlpha(Theme.primary, 0.28)

  function tone(base, w) { return Theme.mix(Theme.surface, base, w) }
  function stateLayer(c, hover, pressed) {
    return Theme.withAlpha(c, pressed ? 0.16 : (hover ? 0.08 : 0))
  }
}
