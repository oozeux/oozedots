// WmAppearance — adaptador de apariencia por window manager (Global-Manager, fase 3).

pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
  id: root

  readonly property string home: Quickshell.env("HOME")

  // ─── Catálogo por WM ────────────────────────────────────────────
  readonly property var layoutNames: {
    switch (WM.wm) {
      case "mango": return ["scroller", "grid", "tile", "dwindle",
                            "vertical_scroller"]
      case "niri":  return ["normal", "tabbed"]
      case "umbriel": return ["scrolling", "dwindle", "master", "stacking"]
      default:      return ["scrolling", "dwindle", "master", "monocle"]
    }
  }
  readonly property var layoutIcons: {
    switch (WM.wm) {
      case "mango": return { scroller: "|||", grid: "󰕰", tile: "󰓦",
                               dwindle: "󰕳", vertical_scroller: "≡" }
      case "niri":  return { normal: "󰕮", tabbed: "󰓩" }
      case "umbriel": return { scrolling: "󰕰", dwindle: "󰕳", master: "󰓦", stacking: "󰖲" }
      default:      return { scrolling: "󰕰", dwindle: "󰕳", master: "󰓦", monocle: "󰖲" }
    }
  }
  readonly property var layoutLabels: {
    switch (WM.wm) {
      case "mango": return { scroller: "scroller", grid: "grid", tile: "tile",
                               dwindle: "dwindle",
                               vertical_scroller: "v-scroller" }
      case "niri":  return { normal: "columns", tabbed: "tabbed" }
      case "umbriel": return { scrolling: "scrolling", dwindle: "dwindle", master: "master", stacking: "stacking" }
      default:      return ({})
    }
  }
  readonly property string defaultLayout: {
    switch (WM.wm) {
      case "mango": return "scroller"
      case "niri":  return "normal"
      case "umbriel": return "scrolling"
      default:      return "dwindle"
    }
  }

  readonly property var legacyLayouts: ({ scrolling: "scroller", master: "tile", monocle: "scroller",
                                          deck: "tile", center_tile: "tile", vertical_tile: "vertical_scroller" })

  function normalizeLayout(name) {
    let n = String(name ?? "")
    if (WM.wm === "mango") n = root.legacyLayouts[n] ?? n
    return root.layoutNames.indexOf(n) >= 0 ? n : root.defaultLayout
  }


  readonly property bool hasBlurOptimized: WM.wm === "mango"

  readonly property var animProfileNames: ["smooth", "snappy", "playful", "minimal", "dramatic", "dramatic_side"]

  // ─── Hyprland: clave → ruta de tabla en hl.config() ─────────────


  readonly property var hyprPath: ({
    gapsIn:            ["general", "gaps_in"],
    gapsOut:           ["general", "gaps_out"],
    borderSize:        ["general", "border_size"],
    rounding:          ["decoration", "rounding"],
    roundingPower:     ["decoration", "rounding_power"],
    activeOpacity:     ["decoration", "active_opacity"],
    inactiveOpacity:   ["decoration", "inactive_opacity"],
    blurEnabled:       ["decoration", "blur", "enabled"],
    blurSize:          ["decoration", "blur", "size"],
    blurPasses:        ["decoration", "blur", "passes"],
    shadowEnabled:     ["decoration", "shadow", "enabled"],
    shadowRange:       ["decoration", "shadow", "range"],
    shadowRenderPower: ["decoration", "shadow", "render_power"],
    animationsEnabled: ["animations", "enabled"]
  })

  function luaTable(path, value) {
    const v = (typeof value === "boolean") ? (value ? "true" : "false") : Number(value)
    let expr = String(v)
    for (let i = path.length - 1; i >= 0; i--) expr = "{ " + path[i] + " = " + expr + " }"
    return expr
  }

  // ─── Mango: clave → opción(es) de mango.conf ────────────────────
  readonly property var mangoOpts: ({
    gapsIn:            [{ opt: "gap_inner_horizontal" }, { opt: "gap_inner_vertical" }],
    gapsOut:           [{ opt: "gap_outer_horizontal" }, { opt: "gap_outer_vertical" }],
    borderSize:        [{ opt: "border_px" }],
    rounding:          [{ opt: "border_radius" }],
    activeOpacity:     [{ opt: "focused_opacity" }],
    inactiveOpacity:   [{ opt: "unfocused_opacity" }],
    blurEnabled:       [{ opt: "blur", bool: true }],
    blurOptimized:     [{ opt: "blur_optimized", bool: true }],
    blurSize:          [{ opt: "blur_params_radius" }],
    blurPasses:        [{ opt: "blur_params_num_passes" }],
    shadowEnabled:     [{ opt: "shadows", bool: true }],
    shadowRange:       [{ opt: "shadows_size" }, { opt: "shadows_blur" }],
    animationsEnabled: [{ opt: "animations", bool: true }, { opt: "layer_animations", bool: true }]
  })
  function mangoValue(spec, value) {
    if (spec.bool === true) return value ? "1" : "0"
    const n = Number(value)
    return isFinite(n) ? String(Math.round(n * 1000) / 1000) : "0"
  }
  function setoptionCmd(key, value) {
    const specs = root.mangoOpts[key]
    if (!specs) return ""
    if (key === "blurPasses") value = Math.max(1, Number(value))
    return specs.map(sp => "mmsg dispatch 'setoption," + sp.opt + "," + root.mangoValue(sp, value) + "'").join("; ")
  }

  // ─── Aplicar en vivo ────────────────────────────────────────────
  property var livePending: ({})
  property int liveSeq: 0

  Process {
    id: liveProc
    property string cmd: ""
    command: ["sh", "-c", liveProc.cmd]
    stdout: SplitParser { onRead: line => console.log("[appearance]", line) }
    stderr: SplitParser { onRead: line => console.log("[appearance] error:", line) }
    onRunningChanged: if (!running) root.flushLive()
  }

  function runLive(cmd, key) {
    if (cmd === "") return
    const k = key ?? ("#" + (root.liveSeq++))
    const p = Object.assign({}, root.livePending)
    delete p[k]
    p[k] = cmd
    root.livePending = p
    root.flushLive()
  }

  function flushLive() {
    if (liveProc.running) return
    const keys = Object.keys(root.livePending)
    if (keys.length === 0) return
    liveProc.cmd = keys.map(k => root.livePending[k]).join("; ")
    root.livePending = ({})
    liveProc.running = true
  }


  readonly property var umbrielLiveKeys: ["gapsOut", "borderSize", "rounding", "blurEnabled", "blurSize",
                                          "blurPasses", "shadowEnabled", "shadowRange", "activeOpacity", "inactiveOpacity"]
  readonly property var niriLiveKeys: ["gapsOut", "borderSize", "rounding", "blurEnabled",
                                       "blurSize", "blurPasses", "shadowEnabled", "shadowRange"]
  property var niriPending: null
  Timer {
    id: niriLiveTimer
    interval: 200
    repeat: false
    onTriggered: {
      if (root.niriPending) { root.writeTheme(root.niriPending); root.niriPending = null }
    }
  }
  function squareRounding(v) { return Theme.squared ? 0 : v }

  // ─── Gaps exteriores ────────────────────────────────────────────
  function usesScrollingGaps(a) {
    return WM.wm === "hyprland" && root.normalizeLayout(a.layout) === "scrolling"
  }
  function hyprGapsOut(a) {
    const o = Number(a.gapsOut)
    if (!root.usesScrollingGaps(a)) return String(o)
    const side = Math.max(0, o - Number(a.gapsIn))
    return "{ top = " + o + ", right = " + side + ", bottom = " + o + ", left = " + side + " }"
  }
  function hyprGapsOutCmd(a) {
    return "hl.config({ general = { gaps_out = " + root.hyprGapsOut(a) + " } })"
  }

  function applyLive(key, value, current) {
    if (key === "rounding") value = root.squareRounding(value)
    switch (WM.wm) {
      case "hyprland": {
        const path = root.hyprPath[key]
        if (!path) return
        const merged = Object.assign({}, current || {})
        merged[key] = value
        let cmd = "hl.config(" + root.luaTable(path, value) + ")"
        if (current && (key === "gapsOut" || key === "gapsIn")) {
          cmd = root.hyprGapsOutCmd(merged)
          if (key === "gapsIn") cmd = "hl.config(" + root.luaTable(path, value) + "); " + cmd
        }
        root.runLive("hyprctl eval '" + cmd + "'", key)
        break
      }
      case "mango": root.runLive(root.setoptionCmd(key, value), key); break
      case "niri": {
        if (root.niriLiveKeys.indexOf(key) < 0 || !current) return
        const merged = Object.assign({}, current)
        merged[key] = value
        root.niriPending = merged
        if (!niriLiveTimer.running) niriLiveTimer.start()
        break
      }
      case "umbriel": {
        if (root.umbrielLiveKeys.indexOf(key) < 0 || !current) return
        const merged = Object.assign({}, current)
        merged[key] = value
        root.niriPending = merged
        if (!niriLiveTimer.running) niriLiveTimer.start()
        break
      }
      default: break
    }
  }


  function applyPerformance(a) {
    const t = v => v ? "true" : "false"
    switch (WM.wm) {
      case "hyprland":
        root.runLive("hyprctl eval 'hl.config({ decoration = { blur = { enabled = " + t(a.blurEnabled) +
          " }, shadow = { enabled = " + t(a.shadowEnabled) + " } }, animations = { enabled = " + t(a.animationsEnabled) + " } })'", "perf")
        break
      case "mango":
        root.runLive(["blurEnabled", "shadowEnabled", "animationsEnabled"].map(k => root.setoptionCmd(k, a[k])).join("; "), "perf")
        break
      default: break
    }
  }


  function applyLayoutLive(name, current) {
    switch (WM.wm) {
      case "hyprland": {
        let cmd = "for i = 1, 10 do hl.workspace_rule({ workspace = tostring(i), layout = \"" + name + "\" }) end"
        if (current) cmd += "; " + root.hyprGapsOutCmd(Object.assign({}, current, { layout: name }))
        root.runLive("hyprctl eval '" + cmd + "'", "layout")
        break
      }
      case "mango": root.runLive("mmsg dispatch 'setlayout," + name + "'", "layout"); break
      default: break
    }
  }

  // ─── Archivos autogen ───────────────────────────────────────────
  readonly property string autogenDir: {
    switch (WM.wm) {
      case "mango": return root.home + "/.config/mango/autogen"
      case "niri":  return root.home + "/.config/niri/autogen"
      case "umbriel": return root.home + "/.config/umbriel/autogen"
      default:      return root.home + "/.config/hypr/modules/appearance/autogen"
    }
  }
  readonly property var fileNames: {
    switch (WM.wm) {
      case "mango": return { theme: "theme.conf", layout: "layout.conf", anim: "animprofile.conf" }
      case "niri":  return { theme: "theme.kdl",  layout: "layout.kdl",  anim: "animprofile.kdl" }
      case "umbriel": return { theme: "theme.toml", layout: "layout.toml", anim: "animprofile.toml" }
      default:      return { theme: "theme.lua",  layout: "layouta.lua", anim: "animprofile.lua" }
    }
  }
  readonly property string commentPrefix: WM.wm === "hyprland" ? "--" : (WM.wm === "niri" ? "//" : "#")
  function tomlBool(v) { return v ? "true" : "false" }
  function header(extra) {
    return root.commentPrefix + " Auto-generado por OozeShell (APPEARANCE). No editar a mano.\n" +
           (extra ? root.commentPrefix + " " + extra + "\n" : "")
  }


  property var queue: []
  function writeFile(name, content, reloadCmd) {
    const reload = reloadCmd ?? []
    const dir = root.autogenDir
    const i = root.queue.findIndex(j => j.dir === dir && j.name === name)
    if (i >= 0) {
      const keep = reload.length > 0 ? reload : root.queue[i].reload
      root.queue[i] = { dir: dir, name: name, content: content, reload: keep }
    } else {
      root.queue.push({ dir: dir, name: name, content: content, reload: reload })
    }
    root.pump()
  }
  function pump() {
    if (writer.running || root.queue.length === 0) return
    const j = root.queue.shift()
    writer.job = j
    writer.running = true
  }
  Process {
    id: writer
    property var job: ({ dir: "", name: "", content: "", reload: [] })
    command: ["sh", "-c", 'mkdir -p "$1" && printf %s "$3" > "$1/$2.tmp" && mv "$1/$2.tmp" "$1/$2"',
              "sh", writer.job.dir, writer.job.name, writer.job.content]
    stderr: SplitParser { onRead: line => console.log("[autogen] error:", line) }
    onRunningChanged: {
      if (running) return
      if (writer.job.reload.length > 0) Quickshell.execDetached(writer.job.reload)
      root.pump()
    }
  }


  readonly property var reloadCommand: {
    switch (WM.wm) {
      case "mango": return ["mmsg", "dispatch", "reload_config"]
      case "niri":  return []
      case "umbriel": return []
      default:      return ["hyprctl", "reload"]
    }
  }

  // ─── theme ──────────────────────────────────────────────────────
  function themeText(a) {
    const b = v => v ? 1 : 0
    const t = v => v ? "true" : "false"
    switch (WM.wm) {
      case "mango":
        return root.header("Se regenera cada vez que cambias algo desde el panel de apariencia.") +
          "gap_inner_horizontal=" + a.gapsIn + "\ngap_inner_vertical=" + a.gapsIn + "\ngap_outer_horizontal=" + a.gapsOut + "\ngap_outer_vertical=" + a.gapsOut + "\n" +
          "border_px=" + a.borderSize + "\nborder_radius=" + root.squareRounding(a.rounding) + "\n" +
          "focused_opacity=" + a.activeOpacity + "\nunfocused_opacity=" + a.inactiveOpacity + "\n" +
          "blur=" + b(a.blurEnabled) + "\nblur_optimized=" + b(a.blurOptimized ?? true) + "\n" +
          "blur_params_radius=" + a.blurSize + "\nblur_params_num_passes=" + Math.max(1, a.blurPasses) + "\n" +
          "shadows=" + b(a.shadowEnabled) + "\nshadows_size=" + a.shadowRange + "\nshadows_blur=" + a.shadowRange + "\n" +
          "animations=" + b(a.animationsEnabled) + "\nlayer_animations=" + b(a.animationsEnabled) + "\n"

      case "niri": {


        const bw = Math.max(0, Number(a.borderSize))
        let s = root.header("Se regenera cada vez que cambias algo desde el panel de apariencia.") +
          "layout {\n" +
          "    gaps " + a.gapsOut + "\n"
        if (bw > 0) s += "    focus-ring {\n        off\n    }\n" +
                         "    border {\n        on\n        width " + bw + "\n    }\n"
        else        s += "    border {\n        off\n    }\n"
        if (a.shadowEnabled) s += "    shadow {\n        on\n        softness " + Math.max(1, Number(a.shadowRange)) + "\n    }\n"
        else                 s += "    shadow {\n        off\n    }\n"
        s += "}\n\n" +
          "window-rule {\n" +
          "    geometry-corner-radius " + root.squareRounding(a.rounding) + "\n" +
          "    clip-to-geometry true\n" +
          (a.blurEnabled ? "    background-effect {\n        blur true\n    }\n" : "") +
          "}\n"


        if (a.blurEnabled)
          s += "\nlayer-rule {\n    match namespace=\"^(oozeshell|quickshell)-\"\n" +
               "    background-effect {\n        xray false\n    }\n}\n"
        if (a.blurEnabled)
          s += "\nblur {\n    passes " + Math.max(1, Number(a.blurPasses)) + "\n    offset " + Math.max(1, Number(a.blurSize)).toFixed(1) + "\n}\n"
        return s
      }

      case "umbriel": {
        return root.header("Se regenera cada vez que cambias algo desde el panel de apariencia.") +
          "[layout]\ngap = " + a.gapsOut + "\n\n" +
          "[appearance]\nborder_width = " + Math.max(0, Number(a.borderSize)) + "\ncorner_radius = " + root.squareRounding(a.rounding) + "\n\n" +
          "[appearance.blur]\nenabled = " + root.tomlBool(a.blurEnabled) + "\npasses = " + Math.max(1, Number(a.blurPasses)) + "\nradius = " + a.blurSize + "\n\n" +
          "[appearance.shadow]\nenabled = " + root.tomlBool(a.shadowEnabled) + "\nsoftness = " + Math.max(0, Number(a.shadowRange)) + "\n"
      }

      default:
        return root.header("Se regenera cada vez que cambiás algo desde el panel de apariencia.") +
          "return {\n" +
          "    gaps_in = " + a.gapsIn + ",\n    gaps_out = " + root.hyprGapsOut(a) + ",\n    border_size = " + a.borderSize + ",\n" +
          "    rounding = " + root.squareRounding(a.rounding) + ",\n    rounding_power = " + a.roundingPower + ",\n" +
          "    active_opacity = " + a.activeOpacity + ",\n    inactive_opacity = " + a.inactiveOpacity + ",\n" +
          "    animations = " + t(a.animationsEnabled) + ",\n" +
          "    blur = {\n        enabled = " + t(a.blurEnabled) + ",\n        size = " + a.blurSize + ",\n        passes = " + a.blurPasses + ",\n    },\n" +
          "    shadow = {\n        enabled = " + t(a.shadowEnabled) + ",\n        range = " + a.shadowRange + ",\n        render_power = " + a.shadowRenderPower + ",\n    },\n" +
          "}\n"
    }
  }
  function umbrielRulesText(a) {
    const op = Number(a.activeOpacity) < 1 || Number(a.inactiveOpacity) < 1
    let r = root.header("Reglas globales: van antes de modules/rules.toml para que las de cada app ganen.")
    if (a.titleBars) r += "\n[[window_rule]]\ntitle_bar = \"on\"\n"
    if (a.blurEnabled) r += "\n[[window_rule]]\nblur = true\n"
    if (op) r += "\n[[window_rule]]\nmatch.is_focused = true\nopacity = " + a.activeOpacity + "\n" +
                 "\n[[window_rule]]\nmatch.is_focused = false\nopacity = " + a.inactiveOpacity + "\n"
    if (a.blurEnabled)
      r += "\n[[layer_rule]]\nmatch.namespace = \"^(oozeshell|quickshell)-\"\nblur = true\nblur_ignore_alpha = 0.5\nblur_popups = true\nblur_optimized = false\n"
    return r
  }
  function writeTheme(a) {
    root.writeFile(root.fileNames.theme, root.themeText(a))
    if (WM.wm === "umbriel") root.writeFile("themerules.toml", root.umbrielRulesText(a))
  }

  // ─── layout ─────────────────────────────────────────────────────
  function layoutText(name) {
    const n = root.normalizeLayout(name)
    switch (WM.wm) {
      case "mango": {
        let s = root.header()
        for (let i = 1; i <= 9; i++) s += "tag_rule=id:" + i + ",layout_name:" + n + "\n"
        return s
      }
      case "niri":

        return root.header() + "layout {\n    default-column-display \"" + n + "\"\n}\n"
      case "umbriel":
        return root.header() + "[layout]\nmode = \"" + n + "\"\n"
      default:
        return root.header() + "return {\n    layout = \"" + n + "\",\n}\n"
    }
  }
  function writeLayout(name, reload) {
    root.writeFile(root.fileNames.layout, root.layoutText(name), reload === true ? root.reloadCommand : [])
  }

  // ─── perfil de animación ────────────────────────────────────────


  readonly property var mangoAnimDefs: ({
    smooth:        { open: "slide", close: "slide", dOpen: 400, dMove: 500, dTag: 350, dClose: 800,
                     curve: "0.46,1.0,0.29,1", curveOpen: "0.46,1.0,0.29,1", curveClose: "0.08,0.92,0,1", fadeIn: 0.5 },
    snappy:        { open: "zoom",  close: "zoom",  dOpen: 250, dMove: 280, dTag: 220, dClose: 250,
                     curve: "0.2,0.9,0.3,1", curveOpen: "0.2,0.9,0.3,1", curveClose: "0.2,0.9,0.3,1", fadeIn: 0.7 },
    playful:       { open: "zoom",  close: "zoom",  dOpen: 500, dMove: 550, dTag: 400, dClose: 400,
                     curve: "0.34,1.4,0.64,1", curveOpen: "0.34,1.56,0.64,1", curveClose: "0.36,0,0.66,-0.2", fadeIn: 0.4 },
    minimal:       { open: "fade",  close: "fade",  dOpen: 120, dMove: 120, dTag: 100, dClose: 120,
                     curve: "0.5,0.5,0.5,0.5", curveOpen: "0.5,0.5,0.5,0.5", curveClose: "0.5,0.5,0.5,0.5", fadeIn: 0.0 },
    dramatic:      { open: "zoom",  close: "zoom",  dOpen: 800, dMove: 900, dTag: 600, dClose: 900,
                     curve: "0.65,0,0.35,1", curveOpen: "0.65,0,0.35,1", curveClose: "0.65,0,0.35,1", fadeIn: 0.2 },
    dramatic_side: { open: "slide", close: "slide", dOpen: 800, dMove: 900, dTag: 600, dClose: 900,
                     curve: "0.65,0,0.35,1", curveOpen: "0.65,0,0.35,1", curveClose: "0.65,0,0.35,1", fadeIn: 0.2 }
  })


  readonly property var niriAnimDefs: ({
    smooth: {
      ws:   { s: 900,  d: 1.0 }, hvm: { s: 700,  d: 1.0 }, wmv: { s: 700,  d: 1.0 },
      wrs:  { s: 700,  d: 1.0 }, ov:  { s: 700,  d: 1.0 }, cfg: { s: 1000, d: 0.6 },
      open: { ms: 180, curve: "ease-out-expo" }, close: { ms: 160, curve: "ease-out-quad" },
      shot: { ms: 200, curve: "ease-out-quad" }
    },
    snappy: {
      ws:   { s: 1400, d: 1.0 }, hvm: { s: 1300, d: 1.0 }, wmv: { s: 1300, d: 1.0 },
      wrs:  { s: 1300, d: 1.0 }, ov:  { s: 1200, d: 1.0 }, cfg: { s: 1400, d: 0.8 },
      open: { ms: 110, curve: "ease-out-quad" }, close: { ms: 100, curve: "ease-out-quad" },
      shot: { ms: 120, curve: "ease-out-quad" }
    },
    playful: {
      ws:   { s: 700,  d: 0.75 }, hvm: { s: 600, d: 0.8 }, wmv: { s: 650, d: 0.7 },
      wrs:  { s: 650,  d: 0.75 }, ov:  { s: 600, d: 0.8 }, cfg: { s: 900,  d: 0.5 },
      open: { ms: 300, curve: "ease-out-expo" }, close: { ms: 220, curve: "ease-out-cubic" },
      shot: { ms: 260, curve: "ease-out-cubic" }
    },
    minimal: {
      ws:   { s: 2000, d: 1.0 }, hvm: { s: 2000, d: 1.0 }, wmv: { s: 2000, d: 1.0 },
      wrs:  { s: 2000, d: 1.0 }, ov:  { s: 1800, d: 1.0 }, cfg: { s: 2000, d: 1.0 },
      open: { ms: 80,  curve: "linear" }, close: { ms: 70, curve: "linear" },
      shot: { ms: 80,  curve: "linear" }
    },
    dramatic: {
      ws:   { s: 300,  d: 1.0 }, hvm: { s: 280, d: 1.0 }, wmv: { s: 280, d: 1.0 },
      wrs:  { s: 280,  d: 1.0 }, ov:  { s: 280, d: 1.0 }, cfg: { s: 400,  d: 0.7 },
      open: { ms: 500, curve: "ease-out-expo" }, close: { ms: 450, curve: "ease-out-cubic" },
      shot: { ms: 400, curve: "ease-out-cubic" }
    },
    dramatic_side: {
      ws:   { s: 400,  d: 1.0 }, hvm: { s: 200, d: 1.0 }, wmv: { s: 200, d: 1.0 },
      wrs:  { s: 220,  d: 1.0 }, ov:  { s: 300, d: 1.0 }, cfg: { s: 400,  d: 0.7 },
      open: { ms: 650, curve: "ease-out-cubic" }, close: { ms: 550, curve: "ease-out-cubic" },
      shot: { ms: 400, curve: "ease-out-cubic" }
    }
  })
  readonly property var umbrielAnimDefs: ({
    smooth:        { inS: "popin", inScale: 0.9, inMs: 180, inCurve: "0.16,1,0.3,1", outS: "popin", outScale: 0.9, outMs: 160, outCurve: "0.5,1,0.89,1",
                     move: "spring:1,700", ws: "spring:1,900", ov: "spring:1,700", ovWs: "spring:1,1000" },
    snappy:        { inS: "popin", inScale: 0.95, inMs: 110, inCurve: "0.5,1,0.89,1", outS: "popin", outScale: 0.95, outMs: 100, outCurve: "0.5,1,0.89,1",
                     move: "spring:1,1300", ws: "spring:1,1400", ov: "spring:1,1200", ovWs: "spring:1,1400" },
    playful:       { inS: "popin", inScale: 0.6, inMs: 300, inCurve: "0.16,1,0.3,1", outS: "zoom", outScale: 0.8, outMs: 220, outCurve: "0.33,1,0.68,1",
                     move: "spring:0.7,650", ws: "spring:0.75,700", ov: "spring:0.8,600", ovWs: "spring:0.8,700" },
    minimal:       { inS: "fade", inScale: 1.0, inMs: 80, inCurve: "linear", outS: "fade", outScale: 1.0, outMs: 70, outCurve: "linear",
                     move: "spring:1,2000", ws: "spring:1,2000", ov: "spring:1,1800", ovWs: "spring:1,2000" },
    dramatic:      { inS: "zoom", inScale: 0.5, inMs: 500, inCurve: "0.16,1,0.3,1", outS: "zoom", outScale: 0.5, outMs: 450, outCurve: "0.33,1,0.68,1",
                     move: "spring:1,280", ws: "spring:1,300", ov: "spring:1,280", ovWs: "spring:1,300" },
    dramatic_side: { inS: "slide", inScale: 1.0, inMs: 650, inCurve: "0.33,1,0.68,1", outS: "slide", outScale: 1.0, outMs: 550, outCurve: "0.33,1,0.68,1",
                     move: "spring:1,200", ws: "spring:1,400", ov: "spring:1,300", ovWs: "spring:1,400" }
  })
  function umbrielAnimText(name, enabled) {
    if (!enabled) return "[animation]\nenabled = false\n"
    const d = root.umbrielAnimDefs[name]
    return "[animation]\nenabled = true\n\n" +
      "[animation.windows_in]\nstyle = \"" + d.inS + "\"\nscale = " + d.inScale + "\nduration_ms = " + d.inMs + "\ncurve = \"" + d.inCurve + "\"\n\n" +
      "[animation.windows_out]\nstyle = \"" + d.outS + "\"\nscale = " + d.outScale + "\nduration_ms = " + d.outMs + "\ncurve = \"" + d.outCurve + "\"\n\n" +
      "[animation.windows_move]\ncurve = \"" + d.move + "\"\n\n" +
      "[animation.windows_resize]\ncurve = \"" + d.move + "\"\n\n" +
      "[animation.workspaces]\nstyle = \"slide\"\ncurve = \"" + d.ws + "\"\n\n" +
      "[animation.overview]\ncurve = \"" + d.ov + "\"\nworkspace_curve = \"" + d.ovWs + "\"\n"
  }
  function niriSpring(n, v) { return "    " + n + " {\n        spring damping-ratio=" + v.d.toFixed(2) + " stiffness=" + v.s + " epsilon=0.0001\n    }\n" }
  function niriEase(n, v)   { return "    " + n + " {\n        duration-ms " + v.ms + "\n        curve \"" + v.curve + "\"\n    }\n" }
  function niriAnimText(name, enabled) {
    if (!enabled) return "animations {\n    off\n}\n"
    const d = root.niriAnimDefs[name]
    return "animations {\n" +
      root.niriSpring("workspace-switch", d.ws) + root.niriEase("window-open", d.open) +
      root.niriEase("window-close", d.close) + root.niriSpring("horizontal-view-movement", d.hvm) +
      root.niriSpring("window-movement", d.wmv) + root.niriSpring("window-resize", d.wrs) +
      root.niriSpring("config-notification-open-close", d.cfg) + root.niriEase("screenshot-ui-open", d.shot) +
      root.niriSpring("overview-open-close", d.ov) + "}\n"
  }

  function animText(profile, animationsEnabled) {
    const enabled = animationsEnabled !== false
    const name = root.animProfileNames.indexOf(profile) >= 0 ? profile : "smooth"
    switch (WM.wm) {
      case "mango": {
        if (!enabled) return root.header("Perfil: " + name + " (desactivado)") + "animations=0\nlayer_animations=0\n"
        const d = root.mangoAnimDefs[name]
        return root.header("Perfil: " + name) +
          "animation_type_open=" + d.open + "\nanimation_type_close=" + d.close + "\n" +
          "layer_animation_type_open=" + d.open + "\nlayer_animation_type_close=" + d.close + "\n" +
          "fade_in_begin_opacity=" + d.fadeIn + "\n" +
          "animation_duration_open=" + d.dOpen + "\nanimation_duration_move=" + d.dMove + "\n" +
          "animation_duration_tag=" + d.dTag + "\nanimation_duration_close=" + d.dClose + "\n" +
          "animation_curve_open=" + d.curveOpen + "\nanimation_curve_move=" + d.curve + "\n" +
          "animation_curve_tag=" + d.curve + "\nanimation_curve_close=" + d.curveClose + "\n"
      }
      case "niri":

        return root.header("Perfil: " + name) + root.niriAnimText(name, enabled)
      case "umbriel":
        return root.header("Perfil: " + name) + root.umbrielAnimText(name, enabled)
      default:
        return root.header() + "return {\n    profile = \"" + name + "\",\n}\n"
    }
  }
  function writeAnimProfile(profile, reload, enabled) {
    root.writeFile(root.fileNames.anim, root.animText(profile, enabled !== false), reload === true ? root.reloadCommand : [])
  }


  function ensureAutogen(a) {
    root.writeTheme(a)
    root.writeLayout(a.layout, false)
    root.writeAnimProfile(a.animProfile, false, a.animationsEnabled)
  }
}
