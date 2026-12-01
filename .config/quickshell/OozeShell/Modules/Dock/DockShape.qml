// DockShape — geometría del Dock según su forma (rounded / squared)

pragma Singleton
import QtQuick
import Quickshell

Singleton {
  id: root

  function cellSize(scale) {
    return 46 * scale
  }

  function inset(pillHeight, cell) {
    return Math.max(4, Math.round((pillHeight - cell) / 2))
  }

  function cellRadius(rounded, cell, scale) {
    return rounded ? cell / 2 : Math.max(6, Math.round(9 * scale))
  }

  function bodyRadius(rounded, pillHeight, scale) {
    const cell = root.cellSize(scale)
    return rounded
      ? pillHeight
      : root.cellRadius(false, cell, scale) + root.inset(pillHeight, cell)
  }

  function sidePad(pillHeight, scale) {
    return root.inset(pillHeight, root.cellSize(scale))
  }
}
