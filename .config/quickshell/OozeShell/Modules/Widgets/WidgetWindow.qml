// WidgetWindow — una superficie layer-shell por widget.

import Quickshell
import Quickshell.Wayland
import QtQuick
import "../../COMMON"
import "../../Services/Lang"

PanelWindow {
  id: win

  required property string widgetId

  readonly property var cfg: WidgetConfig.byId[win.widgetId] ?? null
  readonly property var entry: win.cfg ? WidgetRegistry.get(win.cfg.type) : null
  readonly property bool nativeMissing: win.entry !== null && win.entry.needsNative && !Theme.nativeActive


  property bool dragging: false
  property real dragX: 0
  property real dragY: 0


  property bool resizing: false
  property real liveX: 0
  property real liveY: 0
  property real liveW: 0
  property real liveH: 0
  property real startW: 1
  property real startH: 1
  readonly property real minW: 60
  readonly property real minH: 40
  readonly property real resizeStep: 8

  readonly property bool editing: WidgetConfig.editMode
  readonly property bool freeMoving: WidgetConfig.freeMove && !WidgetConfig.editMode
  readonly property bool fullSurface: win.editing || WidgetConfig.freeMove


  readonly property real fx: win.resizing ? win.liveX : (win.dragging ? win.dragX : (win.cfg ? win.cfg.x : 0))
  readonly property real fy: win.resizing ? win.liveY : (win.dragging ? win.dragY : (win.cfg ? win.cfg.y : 0))
  readonly property real fw: win.resizing ? win.liveW : (win.cfg ? win.cfg.w : 200)
  readonly property real fh: win.resizing ? win.liveH : (win.cfg ? win.cfg.h : 120)

  screen: Quickshell.screens.find(s => win.cfg && s.name === win.cfg.monitor) ?? Quickshell.screens[0]
  visible: win.cfg !== null
  color: "transparent"
  exclusiveZone: -1


  anchors { top: true; left: true; right: win.fullSurface; bottom: win.fullSurface }
  margins {
    left: (win.fullSurface || !win.cfg) ? 0 : win.cfg.x
    top: (win.fullSurface || !win.cfg) ? 0 : win.cfg.y
  }
  implicitWidth: win.cfg ? win.cfg.w : 200
  implicitHeight: win.cfg ? win.cfg.h : 120

  WlrLayershell.layer: WidgetConfig.layer === "background" ? WlrLayer.Background : WlrLayer.Bottom

  WlrLayershell.namespace: "oozeshell-widget-" + win.widgetId


  WlrLayershell.keyboardFocus: (!win.editing && loader.item && loader.item.wantsKeyboard === true)
    ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

  readonly property real hitPad: 14

  // ─── Alineación y ajuste al contenido ───
  readonly property string alignX: win.cfg ? String(win.cfg.options.alignX ?? "center") : "center"
  readonly property string alignY: win.cfg ? String(win.cfg.options.alignY ?? "center") : "center"
  readonly property real alignPad: 4
  property real shiftX: 0
  property real shiftY: 0

  function collect(item, info) {
    if (!item || item.visible === false || item.opacity < 0.02) return
    let r = null
    if (item.contentWidth !== undefined && item.contentHeight !== undefined && typeof item.text === "string") {
      if (item.text !== "" && item.contentWidth > 0) {
        const ha = item.horizontalAlignment
        const va = item.verticalAlignment
        const ox = ha === Text.AlignRight ? item.width - item.contentWidth : (ha === Text.AlignHCenter ? (item.width - item.contentWidth) / 2 : 0)
        const oy = va === Text.AlignBottom ? item.height - item.contentHeight : (va === Text.AlignVCenter ? (item.height - item.contentHeight) / 2 : 0)
        r = item.mapRectToItem(stage, ox, oy, item.contentWidth, item.contentHeight)
      }
    } else if (item.radius !== undefined && item.border !== undefined && item.color !== undefined) {
      if (item.color.a > 0.03 || item.gradient || (item.border.width > 0 && item.border.color.a > 0.03))
        r = item.mapRectToItem(stage, 0, 0, item.width, item.height)
    } else if (item.paintedWidth !== undefined && item.source !== undefined) {
      if (item.status === Image.Ready) r = item.mapRectToItem(stage, 0, 0, item.width, item.height)
    } else if (item.preferredRendererType !== undefined || item.canvasSize !== undefined) {
      r = item.mapRectToItem(stage, 0, 0, item.width, item.height)
    }
    if (r && r.width > 0 && r.height > 0) {
      if (r.width >= stage.width * 0.97 && r.height >= stage.height * 0.97) info.panel = true
      else {
        info.x0 = Math.min(info.x0, r.x); info.y0 = Math.min(info.y0, r.y)
        info.x1 = Math.max(info.x1, r.x + r.width); info.y1 = Math.max(info.y1, r.y + r.height)
        info.n++
      }
    }
    for (let i = 0; i < item.children.length; i++) win.collect(item.children[i], info)
  }

  function measure() {
    if (!loader.item || win.resizing) return null
    const info = { x0: 1e9, y0: 1e9, x1: -1e9, y1: -1e9, panel: false, n: 0 }
    win.collect(loader.item, info)
    return (info.n === 0 || info.panel) ? null : info
  }

  function applyAlign() {
    if (win.alignX === "center" && win.alignY === "center") { win.shiftX = 0; win.shiftY = 0; return }
    const b = win.measure()
    if (!b) { win.shiftX = 0; win.shiftY = 0; return }
    let sx = 0
    let sy = 0
    if (win.alignX === "left") sx = win.alignPad - b.x0
    else if (win.alignX === "right") sx = stage.width - win.alignPad - b.x1
    if (win.alignY === "top") sy = win.alignPad - b.y0
    else if (win.alignY === "bottom") sy = stage.height - win.alignPad - b.y1
    win.shiftX = Math.round(sx)
    win.shiftY = Math.round(sy)
  }

  function fit() {
    if (!win.cfg) return false
    const b = win.measure()
    if (!b) return false
    const pad = 6
    const nx = win.cfg.x + win.shiftX + b.x0 - pad
    const ny = win.cfg.y + win.shiftY + b.y0 - pad
    win.shiftX = 0
    win.shiftY = 0
    return WidgetConfig.update(win.widgetId, { x: Math.round(nx), y: Math.round(ny),
      w: Math.ceil(b.x1 - b.x0 + 2 * pad), h: Math.ceil(b.y1 - b.y0 + 2 * pad) })
  }

  Timer { id: alignTimer; interval: 300; onTriggered: win.applyAlign() }
  onCfgChanged: alignTimer.restart()
  onAlignXChanged: alignTimer.restart()
  onAlignYChanged: alignTimer.restart()
  onResizingChanged: if (!win.resizing) alignTimer.restart()
  Connections { target: WidgetConfig; function onFitRequested(id) { if (id === win.widgetId) win.fit() } }

  property Region noInput: Region {}
  property Region frameInput: Region { item: frame }
  property Region editInput: Region { item: editHit }
  property Region fullInput: Region { item: surface }

  mask: !win.cfg ? win.noInput
    : (win.dragging || win.resizing) ? win.fullInput
    : win.editing ? win.editInput
    : win.frameInput

  function commitDrag() {
    if (win.cfg && win.dragging) WidgetConfig.update(win.widgetId, { x: win.dragX, y: win.dragY })
    win.dragging = false
  }
  function commitResize() {
    if (win.cfg && win.resizing)
      WidgetConfig.update(win.widgetId, { x: win.liveX, y: win.liveY, w: win.liveW, h: win.liveH })
    win.resizing = false
  }


  // ─── Blur real (compositor) ─────────────────────────────────
  readonly property var blurShapes: (!win.resizing && loader.item && loader.item.blurItems) ? loader.item.blurItems : []
  readonly property real blurOx: (win.fullSurface ? win.fx : 0) + win.shiftX
  readonly property real blurOy: (win.fullSurface ? win.fy : 0) + win.shiftY

  component BlurSlot: Region {
    property var s: null
    property real ox: 0
    property real oy: 0
    readonly property bool on: s !== null && s !== undefined && s.active === true
    x: on ? Math.round(ox + s.offX) + 1 : 0
    y: on ? Math.round(oy + s.offY) + 1 : 0
    width: on ? Math.max(0, Math.round(s.width) - 2) : 0
    height: on ? Math.max(0, Math.round(s.height) - 2) : 0
    radius: Theme.rad(on ? Math.max(0, Math.min(s.radius, Math.min(s.width, s.height) / 2) - 1) : 0)
  }

  Region {
    id: blurReg
    BlurSlot { s: win.blurShapes.length > 0 ? win.blurShapes[0] : null; ox: win.blurOx; oy: win.blurOy }
    BlurSlot { s: win.blurShapes.length > 1 ? win.blurShapes[1] : null; ox: win.blurOx; oy: win.blurOy }
    BlurSlot { s: win.blurShapes.length > 2 ? win.blurShapes[2] : null; ox: win.blurOx; oy: win.blurOy }
    BlurSlot { s: win.blurShapes.length > 3 ? win.blurShapes[3] : null; ox: win.blurOx; oy: win.blurOy }
    BlurSlot { s: win.blurShapes.length > 4 ? win.blurShapes[4] : null; ox: win.blurOx; oy: win.blurOy }
    BlurSlot { s: win.blurShapes.length > 5 ? win.blurShapes[5] : null; ox: win.blurOx; oy: win.blurOy }
  }
  Component.onCompleted: {
    if (WM.hasBackgroundBlur) BackgroundEffect.blurRegion = blurReg
  }

  Item { id: surface; anchors.fill: parent }

  Item {
    id: editHit
    x: frame.x - win.hitPad
    y: frame.y - win.hitPad
    width: frame.width + 2 * win.hitPad
    height: frame.height + 2 * win.hitPad
  }

  Item {
    id: frame
    x: win.fullSurface ? win.fx : 0
    y: win.fullSurface ? win.fy : 0
    width: win.fullSurface ? win.fw : (win.cfg ? win.cfg.w : 200)
    height: win.fullSurface ? win.fh : (win.cfg ? win.cfg.h : 120)
    opacity: (win.dragging && win.freeMoving) ? 0.82 : 1
    Behavior on opacity { NumberAnimation { duration: Theme.animDuration(140) } }

    Item {
      id: stage
      x: win.resizing ? 0 : win.shiftX
      y: win.resizing ? 0 : win.shiftY
      width: win.resizing ? win.startW : frame.width
      height: win.resizing ? win.startH : frame.height
      transform: Scale {
        xScale: win.resizing ? win.liveW / Math.max(1, win.startW) : 1
        yScale: win.resizing ? win.liveH / Math.max(1, win.startH) : 1
      }

      Loader {
        id: loader
        anchors.fill: parent
        active: win.entry !== null && !win.nativeMissing
        source: win.entry ? win.entry.source : ""
        onLoaded: alignTimer.restart()
      }
    }
    Binding { target: loader.item; property: "cfg"; value: win.cfg; when: loader.item !== null }
    Binding { target: loader.item; property: "editMode"; value: win.editing; when: loader.item !== null }



    Text {
      anchors.centerIn: parent
      width: parent.width - 16
      visible: win.nativeMissing || loader.status === Loader.Error
      wrapMode: Text.WordWrap
      horizontalAlignment: Text.AlignHCenter
      color: Theme.subtext
      font.pixelSize: Theme.fs(10)
      font.family: Theme.fontFamily
      text: win.nativeMissing
        ? "⚠ " + win.widgetId + ": " + Translations.t("wgNeedsNative")
        : "⚠ " + win.widgetId + ": " + Translations.t("wgLoadError")
    }

    // ─── Modo edición: marco + arrastre libre ───────────────────
    Rectangle {
      anchors.fill: parent
      visible: win.editing
      color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, (win.dragging || win.resizing) ? 0.16 : 0.08)
      border.color: Theme.primary
      border.width: (win.dragging || win.resizing) ? 2 : 1
      radius: Theme.rad(Theme.panelRadius - 2)
      Text {
        anchors { left: parent.left; top: parent.top; margins: 6 }
        text: win.widgetId
              + (win.dragging ? "  " + Math.round(win.dragX) + ", " + Math.round(win.dragY) : "")
              + (win.resizing ? "  " + Math.round(win.liveW) + " × " + Math.round(win.liveH) : "")
        color: Theme.primary
        font.pixelSize: Theme.fs(9)
        font.family: Theme.fontFamily
      }
    }
    Rectangle {
      anchors.fill: parent
      visible: win.dragging && win.freeMoving
      color: "transparent"
      radius: Theme.rad(Theme.panelRadius - 2)
      border.color: Theme.primary
      border.width: 2
    }
    MouseArea {
      id: contextArea
      anchors.fill: parent
      z: 4
      enabled: win.cfg !== null && !win.editing
      acceptedButtons: Qt.RightButton
      onClicked: (m) => {
        const p = contextArea.mapToItem(null, m.x, m.y)
        const ox = win.fullSurface ? 0 : (win.cfg ? win.cfg.x : 0)
        const oy = win.fullSurface ? 0 : (win.cfg ? win.cfg.y : 0)
        WidgetConfig.openMenu(win.widgetId, win.screen ? win.screen.name : "", ox + p.x, oy + p.y)
      }
    }

    MouseArea {
      id: dragArea
      anchors.fill: parent
      z: win.editing ? 5 : -1
      enabled: win.fullSurface
      cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

      property real grabX: 0
      property real grabY: 0
      function stagePos(m) { return dragArea.mapToItem(null, m.x, m.y) }
      onPressed: (m) => {
        const p = dragArea.stagePos(m)
        grabX = p.x - frame.x
        grabY = p.y - frame.y
        win.dragX = frame.x
        win.dragY = frame.y
        win.dragging = true
      }
      onPositionChanged: (m) => {
        if (!pressed) return
        const p = dragArea.stagePos(m)

        win.dragX = Math.round(Math.max(0, Math.min(win.width - frame.width, p.x - grabX)))
        win.dragY = Math.round(Math.max(0, Math.min(win.height - frame.height, p.y - grabY)))
      }
      preventStealing: true
      onReleased: win.commitDrag()
      onCanceled: win.commitDrag()
    }

    // ─── Redimensionar: 8 manijas (esquinas + bordes) ───────────
    Repeater {
      model: win.editing ? [
        { ex: -1, ey: -1 }, { ex: 0, ey: -1 }, { ex: 1, ey: -1 },
        { ex: -1, ey: 0 },                      { ex: 1, ey: 0 },
        { ex: -1, ey: 1 },  { ex: 0, ey: 1 },  { ex: 1, ey: 1 }
      ] : []

      delegate: MouseArea {
        id: grip
        required property var modelData
        readonly property int ex: grip.modelData.ex
        readonly property int ey: grip.modelData.ey
        readonly property bool corner: grip.ex !== 0 && grip.ey !== 0
        readonly property real g: 22
        readonly property real e: 14

        z: grip.corner ? 11 : 10
        preventStealing: true

        width: grip.corner ? grip.g : (grip.ex === 0 ? Math.max(0, frame.width - grip.g) : grip.e)
        height: grip.corner ? grip.g : (grip.ey === 0 ? Math.max(0, frame.height - grip.g) : grip.e)
        x: grip.ex === 0 ? grip.g / 2 : (grip.ex < 0 ? -grip.width / 2 : frame.width - grip.width / 2)
        y: grip.ey === 0 ? grip.g / 2 : (grip.ey < 0 ? -grip.height / 2 : frame.height - grip.height / 2)
        hoverEnabled: true
        cursorShape: grip.corner ? (grip.ex * grip.ey === 1 ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor)
                                 : (grip.ex !== 0 ? Qt.SizeHorCursor : Qt.SizeVerCursor)


        property real x0: 0
        property real y0: 0
        property real w0: 1
        property real h0: 1
        property real px0: 0
        property real py0: 0

        Rectangle {
          anchors.centerIn: parent
          width: grip.corner ? 9 : (grip.ex === 0 ? Math.min(28, grip.width) : 4)
          height: grip.corner ? 9 : (grip.ey === 0 ? Math.min(28, grip.height) : 4)
          radius: Theme.rad(2)
          color: Theme.primary
          opacity: (grip.pressed || grip.containsMouse) ? 1 : 0.65
        }

        onPressed: (m) => {
          const p = grip.mapToItem(null, m.x, m.y)
          grip.px0 = p.x; grip.py0 = p.y
          grip.x0 = frame.x; grip.y0 = frame.y
          grip.w0 = Math.max(1, frame.width); grip.h0 = Math.max(1, frame.height)
          win.liveX = grip.x0; win.liveY = grip.y0
          win.liveW = grip.w0; win.liveH = grip.h0
          win.startW = grip.w0; win.startH = grip.h0
          win.resizing = true
        }
        onPositionChanged: (m) => {
          if (!pressed || !win.resizing) return
          const p = grip.mapToItem(null, m.x, m.y)
          const dx = p.x - grip.px0
          const dy = p.y - grip.py0

          let nw = grip.ex !== 0 ? grip.w0 + grip.ex * dx : grip.w0
          let nh = grip.ey !== 0 ? grip.h0 + grip.ey * dy : grip.h0
          nw = Math.max(win.minW, nw)
          nh = Math.max(win.minH, nh)

          if (grip.corner && (m.modifiers & Qt.ShiftModifier)) {
            const k = Math.max(nw / grip.w0, nh / grip.h0)
            nw = Math.max(win.minW, grip.w0 * k)
            nh = Math.max(win.minH, grip.h0 * k)
          }

          nw = Math.max(win.minW, Math.round(nw / win.resizeStep) * win.resizeStep)
          nh = Math.max(win.minH, Math.round(nh / win.resizeStep) * win.resizeStep)

          let nx = grip.ex < 0 ? grip.x0 + (grip.w0 - nw) : grip.x0
          let ny = grip.ey < 0 ? grip.y0 + (grip.h0 - nh) : grip.y0

          if (nx < 0) { nw += nx; nx = 0 }
          if (ny < 0) { nh += ny; ny = 0 }
          if (nx + nw > win.width) nw = win.width - nx
          if (ny + nh > win.height) nh = win.height - ny
          win.liveX = Math.round(nx); win.liveY = Math.round(ny)
          win.liveW = Math.round(Math.max(win.minW, nw)); win.liveH = Math.round(Math.max(win.minH, nh))
        }
        onReleased: win.commitResize()
        onCanceled: win.commitResize()
      }
    }
  }
}
