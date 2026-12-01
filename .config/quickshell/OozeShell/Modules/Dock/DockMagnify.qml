// DockMagnify — matemática de la animación «Ampliación» del Dock (iconos que salen del dock, estilo Apple)

pragma Singleton
import QtQuick
import Quickshell

Singleton {
  id: root

  readonly property real peak: 1.85
  readonly property real reach: 56
  readonly property real popOutFactor: 0.5

  function influence(pointerX, centerX, scale) {
    const d = (pointerX - centerX) / (root.reach * scale)
    return Math.exp(-d * d)
  }

  function iconScale(factor) {
    return 1 + (root.peak - 1) * Math.max(0, Math.min(1, factor))
  }

  function popOut(iconSize) {
    return Math.round(iconSize * root.popOutFactor)
  }

  function rise(iconSize, pillHeight) {
    return Math.max(0, pillHeight / 2 + iconSize * (1 - root.peak))
  }

  function zoneHeight(iconSize, scale) {
    return root.popOut(iconSize) + Math.round(8 * scale)
  }
}
