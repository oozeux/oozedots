// Theme — UNA sola fuente de verdad para colores y medidas de todo el shell.

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../Backends/native"
import "../Core/Toml.js" as Toml

Singleton {
  id: root

  // ─── Escala de la interfaz (Ajustes → Interfaz) ───────────────


  property int fontLevel: 2
  property int barLevel: 2
  property int windowLevel: 2


  property string uiAnimationMode: "normal"


  property bool performanceMode: false
  signal performanceToggled(bool on)
  property string performanceScope: "both"
  property bool lazyPanels: false
  readonly property bool shellPerf: performanceMode && performanceScope !== "compositor"
  readonly property bool compositorPerf: performanceMode && performanceScope !== "shell"
  readonly property bool uiAnimationsEnabled: uiAnimationMode !== "off" && !shellPerf
  function animDuration(ms) {
    const base = Math.max(0, Number(ms) || 0)


    if (root.nativeAnim) return Math.round(base * root.nativeAnim.scale)

    if (root.shellPerf || root.uiAnimationMode === "off") return 0
    if (root.uiAnimationMode === "minimal") return Math.round(base * 0.4)
    return base
  }

  // ─── Núcleo nativo OPCIONAL (native/AnimationController → OozeShell.Native) ───


  property var nativeAnim: null
  property var nativeFonts: null
  property var nativeTrim: null
  readonly property bool nativeActive: root.nativeAnim !== null

  function loadNative() {
    try {
      const probe = NativeSpec.probe(
        'QtObject { readonly property var ctl: AnimationController }',
        root, "OozeNativeProbe")
      root.nativeAnim = probe.ctl
      root.syncNative()
      console.log("[theme] núcleo nativo: activo")


      try {
        const fp = NativeSpec.probe(
          'QtObject { readonly property var fp: FontProbe }', root, "OozeFontProbe")
        root.nativeFonts = fp.fp
      } catch (e2) { root.nativeFonts = null }

      try {
        const mt = NativeSpec.probe(
          'QtObject { readonly property var mt: MemoryTrim }', root, "OozeMemoryTrim")
        root.nativeTrim = mt.mt
        if (!Quickshell.env("MALLOC_ARENA_MAX") && Quickshell.env("OOZE_MALLOC_TUNE") !== "0")
          root.nativeTrim.tune(2, 131072, 131072, 0)
      } catch (e3) { root.nativeTrim = null }
    } catch (e) {
      root.nativeAnim = null

      const why = (e.qmlErrors && e.qmlErrors.length)
        ? e.qmlErrors.map(x => x.message).join(" | ")
        : String(e).replace(/\s*\n\s*/g, " | ")
      console.log("[theme] núcleo nativo: no disponible (QML puro) —", why)
    }
  }
  function trimMemory() {
    gc()
    if (root.nativeTrim) root.nativeTrim.trim()
  }
  function syncNative() {
    if (!root.nativeAnim) return
    root.nativeAnim.mode = root.uiAnimationMode
    root.nativeAnim.performance = root.shellPerf
  }
  onUiAnimationModeChanged: root.syncNative()
  onShellPerfChanged: root.syncNative()
  Component.onCompleted: { root.loadNative(); root.fontRescueRun() }
  function setUiAnimationMode(mode) {
    const valid = ["normal", "minimal", "off"]
    const next = valid.indexOf(mode) >= 0 ? mode : "normal"
    if (root.uiAnimationMode === next) return
    root.uiAnimationMode = next
    root.savePrefs()
  }

  readonly property var geometryScales: [0.85, 0.92, 1.0, 1.15, 1.35]
  readonly property var fontScales:     [0.85, 0.92, 1.0, 1.15, 1.30]


  readonly property int fontPercentMin: 50
  readonly property int fontPercentMax: 250
  property int fontPercent: 0
  readonly property bool fontCustom: fontPercent > 0
  readonly property real fontScale: fontPercent > 0 ? fontPercent / 100 : fontScales[fontLevel]

  readonly property int fontPercentEffective: Math.round(root.fontScale * 100)
  function clampFontPercent(v) {
    const n = parseInt(v)
    if (isNaN(n)) return root.fontPercent
    return Math.max(root.fontPercentMin, Math.min(root.fontPercentMax, n))
  }
  function setFontPercent(v) {
    const n = (v === 0 || v === "0") ? 0 : root.clampFontPercent(v)
    if (n === root.fontPercent) return
    root.fontPercent = n
    root.savePrefs()
  }
  readonly property real barScale:    geometryScales[barLevel]
  readonly property real windowScale: geometryScales[windowLevel]


  function fs(px) { return Math.max(6, Math.round(px * root.fontScale)) }


  function bs(px)  { return Math.round(px * root.barScale) }
  function bfs(px) { return Math.max(6, Math.round(px * root.fontScale * root.barScale)) }

  // ─── Medidas compartidas ───────────────────────────────────────


  readonly property int barHeight: Math.round(32 * barScale)
  // ─── Posición y modo de la barra (Ajustes → Interfaz) ──────────


  property string barPosition: "top"
  property bool barFloatingPref: false
  readonly property bool barVertical: barPosition === "left" || barPosition === "right"
  readonly property bool barAtBottom: barPosition === "bottom"
  readonly property bool barAtRight: barPosition === "right"


  property bool barHiddenPref: false
  property bool barHiddenFramePref: true
  readonly property bool barHidden: barHiddenPref && !pillMode
  property string barRevealMode: "hover"
  property bool barPeek: false
  property var barHoldMap: ({})
  readonly property bool barHeld: Object.keys(root.barHoldMap).length > 0
  readonly property bool barDrawn: !barHidden || barPeek
  readonly property string frameBarSide: barDrawn ? barPosition : ""
  readonly property string frameBarSideLayout: barHidden ? "" : barPosition

  readonly property bool barFloating: barFloatingPref && !barHidden


  readonly property int verticalBarWidth: Math.round(44 * barScale)


  readonly property int barThickness: !barDrawn
    ? (frameBorderActive ? Math.round(frameThicknessVis) : 0)
    : (barVertical ? verticalBarWidth : barHeight)

  readonly property int floatGap: Math.round(3 * barScale)
  // ─── Modo Islas (Ajustes → General → Barra) ───────────────────


  property bool islandsPref: false

  // ─── Estilo FusedIslands (Ajustes → Barra → Islas) ────────────
  property bool fusedIslandsPref: false
  property bool fusedOutlinePref: true
  readonly property bool fusedIslands: fusedIslandsPref && islandsMode && !barVertical && !barModular && !cozy
  property bool fusedBarPref: false
  readonly property bool fusedBar: fusedBarPref && !islandsMode && !barFloating && !barHidden && !barVertical && !barModular && !cozy && !pillMode
  readonly property bool fusedOutline: (fusedIslands || fusedBar) && fusedOutlinePref
  readonly property int fusedFlare: root.rad(Math.round(14 * barScale))
  readonly property int fusedMargin: fusedFlare + 8
  readonly property int fusedRadius: islandRadius
  readonly property real fusedStroke: 1.5

  // ─── Modos Modular y Mixed (Ajustes → Barra) ───────────────────
  property bool barModularPref: false
  readonly property bool barModular: barModularPref && !pillMode
  property bool barMixedPref: false
  property bool barTonalPref: false
  property string barMixedStyle: "islands"
  readonly property var barMixedStyles: ["islands", "modules", "gradient", "lines"]
  readonly property bool barTonal: barTonalPref && !glassMode && !pillMode
  readonly property bool barMixed: (barMixedPref || barTonalPref) && !glassMode && !pillMode
  readonly property bool barPillBack: barModular || (barMixed && barMixedStyle === "modules")
  readonly property bool barIslandTint: barMixed && !barModular && !fusedIslands && !fusedBar && (barMixedStyle === "islands" || barMixedStyle === "gradient")
  readonly property bool barFusedTint: barMixed && (fusedIslands || fusedBar) && (barMixedStyle === "islands" || barMixedStyle === "gradient")
  readonly property color modularBase: glassMode ? glassBg : surface
  property bool barModularTranslucentPref: false
  property bool barModularOutlinePref: false
  property bool trayAdaptPref: true
  readonly property bool barModularOutline: barPillBack && barModularOutlinePref
  readonly property color modularFill: glassMode ? glassBg
    : (root.barModularTranslucentPref ? root.withAlpha(root.mix(root.bg, root.surface, 0.6), 0.72) : root.panelBg)

  readonly property bool barMixedFilled: barMixed && barMixedStyle !== "lines"
  readonly property real mixedStrength: bgIsDark ? 0.52 : 0.44
  readonly property real mixedHoverStrength: bgIsDark ? 0.80 : 0.70
  property int barTonalIntensity: 70
  readonly property real tonalStrength: Math.max(0.1, Math.min(1, root.barTonalIntensity / 100))
  readonly property real tonalHoverStrength: Math.min(1, root.tonalStrength + 0.2)
  readonly property var barStyleOptions: root.barTonalPref ? ["islands", "modules", "lines"] : root.barMixedStyles

  property color secondaryRaw: "transparent"
  readonly property color secondaryContainer: root.secondaryRaw.a > 0 ? root.secondaryRaw : root.derivedSecondary()

  function derivedSecondary() {
    const c = root.primary
    const h = (c.hslHue < 0 ? 0 : c.hslHue) + 0.08
    return Qt.hsla(h % 1, Math.min(0.42, c.hslSaturation * 0.65), root.bgIsDark ? 0.30 : 0.86, 1)
  }

  function mixedAccent(pos) {
    if (root.barTonalPref) return root.secondaryContainer
    const c = root.primary
    const h = (c.hslHue < 0 ? 0 : c.hslHue) + 0.7 * Math.max(0, Math.min(1, pos))
    return Qt.hsla(h % 1, Math.max(0.55, Math.min(0.85, c.hslSaturation)), root.bgIsDark ? 0.56 : 0.52, 1)
  }
  function mixedFill(pos) {
    return root.mix(root.modularBase, root.mixedAccent(pos), root.barTonalPref ? root.tonalStrength : root.mixedStrength)
  }
  function islandPos(side) { return side === "left" ? 0 : (side === "center" || side === "bar" ? 0.5 : 1) }
  function mixedPos(side, k, total) {
    if (root.barMixedStyle === "islands") return root.islandPos(side)
    if (root.barMixedStyle === "gradient") return total > 1 ? k / (total - 1) : 0
    return (k % 6) / 5
  }
  function pillColor(side, k, total) {
    if (!root.barMixed || root.barMixedStyle === "lines") return root.modularFill
    return root.mixedFill(root.mixedPos(side, k, total))
  }
  function barHover(side, k, total) {
    if (!root.barMixed) return root.surface
    return root.mix(root.modularBase, root.mixedAccent(root.mixedPos(side, k, total)), root.barTonalPref ? root.tonalHoverStrength : root.mixedHoverStrength)
  }
  function setBarModular(on) {
    if (!!on === root.barModularPref) return
    root.barModularPref = !!on
    root.savePrefs()
  }
  function setBarModularTranslucent(on) {
    if (!!on === root.barModularTranslucentPref) return
    root.barModularTranslucentPref = !!on
    root.savePrefs()
  }
  function setBarModularOutline(on) {
    if (!!on === root.barModularOutlinePref) return
    root.barModularOutlinePref = !!on
    root.savePrefs()
  }
  function setTrayAdapt(on) {
    if (!!on === root.trayAdaptPref) return
    root.trayAdaptPref = !!on
    root.savePrefs()
  }
  function setBarMixed(on) {
    if (!!on === root.barMixedPref) return
    root.barMixedPref = !!on
    if (root.barMixedPref) root.barTonalPref = false
    root.savePrefs()
  }
  function setBarTonal(on) {
    if (!!on === root.barTonalPref) return
    root.barTonalPref = !!on
    if (root.barTonalPref) {
      root.barMixedPref = false
      if (root.barMixedStyle === "gradient") root.barMixedStyle = "islands"
    }
    root.savePrefs()
  }
  function setBarTonalIntensity(v) {
    const n = Math.max(10, Math.min(100, Math.round(Number(v) || 70)))
    if (n === root.barTonalIntensity) return
    root.barTonalIntensity = n
    root.savePrefs()
  }
  function setBarMixedStyle(style) {
    const next = root.barStyleOptions.indexOf(style) >= 0 ? style : "islands"
    if (next === root.barMixedStyle) return
    root.barMixedStyle = next
    root.savePrefs()
  }
  readonly property bool islandsMode: islandsPref && !barHidden


  property string barBackend: "ooze"


  readonly property bool usingWaybar: barBackend === "waybar" && !pillMode && !barVertical

  readonly property int waybarFace: 36
  readonly property int barFace: root.usingWaybar ? root.waybarFace : root.barOffset
  function setBarBackend(v) {
    const next = v === "waybar" ? "waybar" : "ooze"
    if (next === root.barBackend) return
    root.barBackend = next
    root.savePrefs()
  }

  // ─── Modo Píldora (Ajustes → Interfaz → Barra) ──────────────────


  property bool pillModePref: false
  readonly property bool pillMode: pillModePref && !barVertical


  property bool pillAutoHidePref: false
  property bool pillTraySyncPref: false


  readonly property bool barSeparated: barFloating || islandsMode || fusedBar || (barModular && !barHidden)
  readonly property int barPillFace: barVertical ? 40 : 30

  readonly property int barEdge: (barSeparated && !fusedIslands && !fusedBar) ? floatGap : 0


  readonly property int barOffset: barThickness + barEdge

  readonly property int barRadius: root.rad(barFloating ? (root.cozy ? 4 : 14) : 0)


  readonly property int flare: root.rad(root.cozy ? 12 : 16)


  readonly property int screenCorner: root.rad(16)

  // ─── Estilo del "marco" de pantalla (Ajustes → Avanzado → Interfaz) ──


  property string frameStyle: "corners"
  readonly property bool frameCurved: frameStyle === "curved"

  property int frameCurveRadius: 28

  property int frameThickness: 3


  property real frameThicknessVis: frameThickness
  property bool frameAnimReady: false
  Timer {
    interval: 1500; running: true; repeat: false
    onTriggered: root.frameAnimReady = true
  }
  Behavior on frameThicknessVis {
    enabled: root.frameAnimReady
    NumberAnimation { duration: root.animDuration(180); easing.type: Easing.OutCubic }
  }


  readonly property bool frameThicknessSettling: Math.abs(frameThicknessVis - frameThickness) > 0.01


  readonly property int frameCornerRadius: root.rad(frameCurved ? frameCurveRadius : screenCorner)

  function clampFrameCurveRadius(v) {
    const n = parseInt(v)
    if (isNaN(n)) return root.frameCurveRadius
    return Math.max(10, Math.min(60, n))
  }
  function clampFrameThickness(v) {
    const n = parseInt(v)
    if (isNaN(n)) return root.frameThickness


    return Math.max(0, Math.min(150, n))
  }


  property bool screenCorners: false


  readonly property bool frameOn: screenCorners && !cozy && !(barHidden && !barHiddenFramePref)
  readonly property bool frameGlass: frameOn && glassMode


  readonly property bool frameArmsActive: frameOn && frameCurved


  readonly property bool frameBorderActive:
    frameOn && frameCurved && !barSeparated && !pillMode


  readonly property bool dockUsable: dockEnabled && !frameBorderActive

  readonly property real frameSideArm: (frameArmsActive && frameThicknessVis > 0.01) ? frameThicknessVis : 0

  function setFrameStyle(style) {
    const next = (style === "curved") ? "curved" : "corners"
    if (next === root.frameStyle) return
    root.frameStyle = next
    root.savePrefs()
  }
  function setFrameCurveRadius(v) {
    const n = root.clampFrameCurveRadius(v)
    if (n === root.frameCurveRadius) return
    root.frameCurveRadius = n
    root.savePrefs()
  }
  function setFrameThickness(v) {
    const n = root.clampFrameThickness(v)
    if (n === root.frameThickness) return
    root.frameThickness = n
    root.savePrefs()
  }


  readonly property int animMs: 300

  // ─── Tooltips (FusedTip) ───────────────────────────────────────


  readonly property int tipFlare: root.rad(root.cozy ? 8 : 10)
  readonly property int tipRadius: root.rad(root.cozy ? 8 : 14)
  readonly property int tipMs: 200

  // ─── Estilo visual (Ajustes → Apariencia → Automático) ─────────


  property string uiStyle: "soft"
  readonly property bool cozy: uiStyle === "cozy"

  // ─── Modo cuadrado (Ajustes → Apariencia → Forma): quita toda esquina redondeada, con cualquier estilo ───
  property bool squaredPref: false
  readonly property bool squared: squaredPref

  function rad(v) {
    if (!root.squared) return v
    return 0
  }

  function setSquared(on) {
    if (!!on === root.squaredPref) return
    root.squaredPref = !!on
    root.savePrefs()
  }

  function setUiStyle(style) {
    const next = style === "cozy" ? "cozy" : "soft"
    if (next === root.uiStyle) return

    if (root.glassModePref) root.rebuildBar()
    root.uiStyle = next
    root.savePrefs()
  }


  onUiStyleChanged: {
    if (root.paletteMode) root.applyManualPalette(root.manualPaletteIndex)
    else if (root.lastRaw !== "") root.applyPalette(root.lastRaw)
  }

  // ─── Tipografía ─────────────────────────────────────────────────


  property var systemFonts: Qt.fontFamilies()
  function normFont(s) { return String(s ?? "").toLowerCase().replace(/[^a-z0-9]/g, "") }
  readonly property var fontIndex: {
    const m = ({})
    const have = root.systemFonts
    for (let i = 0; i < have.length; i++) {
      const k = root.normFont(have[i])
      if (k !== "" && m[k] === undefined) m[k] = have[i]
    }
    return m
  }

  function resolveFont(name) {
    const k = root.normFont(name)
    return k === "" ? "" : (root.fontIndex[k] ?? "")
  }
  function hasFont(name) { return root.resolveFont(name) !== "" }
  function pickInstalled(list, fallback) {
    for (let i = 0; i < list.length; i++) {
      const r = root.resolveFont(list[i])
      if (r !== "") return r
    }
    return fallback
  }
  function refreshFonts() {
    root.systemFonts = Qt.fontFamilies()
    root.fontRescueRun()
  }

  readonly property string monoFamily: root.pickInstalled(
    [ "JetBrainsMono Nerd Font", "JetBrainsMono NF", "JetBrainsMono Nerd Font Mono",
      "Symbols Nerd Font Mono", "Symbols Nerd Font" ], "JetBrainsMono Nerd Font")
  readonly property string iconFamily: root.monoFamily


  readonly property var pixelCandidates: [
    "Pixelify Sans", "Jersey 10", "Jersey 15", "Silkscreen", "VT323",
    "Tiny5", "Micro 5", "DotGothic16", "Press Start 2P", "Departure Mono",
    "Monocraft", "Cozette", "ProggyClean Nerd Font"
  ]
  property string pixelFontPref: ""

  FontLoader { id: pixelBundled; source: Qt.resolvedUrl("../Assets/fonts/PixelFont.ttf") }
  FontLoader { id: cozyFont; source: Qt.resolvedUrl("../Assets/fonts/VarelaRound-Regular.ttf") }
  readonly property string softRoundFamily:
    cozyFont.status === FontLoader.Ready ? cozyFont.name : root.monoFamily

  readonly property string pixelFamily: {
    if (root.pixelFontPref !== "" && root.hasFont(root.pixelFontPref))
      return root.resolveFont(root.pixelFontPref)
    if (pixelBundled.status === FontLoader.Ready) return pixelBundled.name
    return root.pickInstalled(root.pixelCandidates, root.softRoundFamily)
  }

  readonly property bool pixelFontFound:
    root.pixelFamily !== root.softRoundFamily && root.pixelFamily !== root.monoFamily

  readonly property string cozyFamily: root.pixelFamily

  // ─── Fuente de texto de OozeSoft ───────────────────────────────


  readonly property var softCandidates: [
    "Nunito", "Outfit", "Lexend", "Plus Jakarta Sans", "Manrope",
    "DM Sans", "Quicksand", "Figtree", "Inter"
  ]
  property string softFontPref: ""
  FontLoader { id: softBundled; source: Qt.resolvedUrl("../Assets/fonts/SoftFont.ttf") }

  readonly property string softFamily: {
    if (root.softFontPref === "mono") return root.monoFamily
    if (root.softFontPref !== "" && root.hasFont(root.softFontPref))
      return root.resolveFont(root.softFontPref)
    if (softBundled.status === FontLoader.Ready) return softBundled.name
    return root.pickInstalled(root.softCandidates, root.softRoundFamily)
  }

  // ─── Fuente elegida ─────────────────────────────────────────────


  readonly property string fontFamily: root.cozy ? root.pixelFamily : root.softFamily


  readonly property string titleFamily: root.fontFamily

  readonly property string fontPref: root.cozy ? root.pixelFontPref : root.softFontPref
  function setFontPref(name) {
    if (root.cozy) root.setPixelFont(name)
    else root.setSoftFont(name)
  }


  readonly property var fontSuggestions: [
    "Nunito", "Nunito Sans", "M PLUS Rounded 1c", "Zen Maru Gothic", "Quicksand",
    "Fredoka", "Kosugi Maru", "Outfit", "Lexend", "Plus Jakarta Sans", "Manrope",
    "DM Sans", "Figtree", "Inter", "Varela Round"
  ]


  readonly property var fontChoices: {
    const out = [], seen = ({})
    const have = root.systemFonts
    for (let i = 0; i < have.length; i++) {
      const f = String(have[i])
      const k = root.normFont(f)
      if (k === "" || seen[k] || f.charAt(0) === ".") continue
      if (/symbols|emoji|dingbat|icons?$|awesome|webdings|wingdings/i.test(f)) continue
      seen[k] = true
      out.push(f)
    }
    out.sort((a, b) => a.localeCompare(b))
    return out
  }

  // ─── Rescate de fuentes (fc-list → FontLoader) ─────────────────────


  readonly property var fontWanted: [].concat(
    root.fontSuggestions, root.softCandidates, root.pixelCandidates)
  property var rescuedFiles: ({})
  property int rescuedCount: 0
  property string fontReport: ""

  function fontRescueRun() {

    if (root.nativeFonts) {
      try {
        const n = root.nativeFonts.rescan(root.fontWanted)
        root.rescuedCount += n
        console.log("[theme] fuentes (nativo):", root.nativeFonts.lastReport)
        if (n > 0) root.systemFonts = Qt.fontFamilies()
      } catch (e) { console.log("[theme] FontProbe falló:", e) }
    }

    if (!fontRescueProc.running) { fontRescueProc.buffer = ""; fontRescueProc.running = true }
  }
  function fontRescueApply(text) {
    const want = ({})
    for (const n of root.fontWanted) want[root.normFont(n)] = n
    const lines = text.split("\n")
    let loaded = 0, seen = 0
    for (const ln of lines) {
      const tab = ln.indexOf("\t")
      if (tab < 0) continue
      const fams = ln.slice(0, tab).split(",")
      const file = ln.slice(tab + 1).trim()
      if (file === "" || root.rescuedFiles[file]) continue
      let hit = ""
      for (const fm of fams) if (want[root.normFont(fm)] !== undefined) { hit = fm.trim(); break }
      if (hit === "") continue
      seen++
      if (root.hasFont(hit)) continue
      try {
        Qt.createQmlObject('import QtQuick\nFontLoader { source: "' +
          encodeURI("file://" + file).replace(/"/g, "%22") + '" }', root, "OozeFontRescue")
        root.rescuedFiles[file] = true
        loaded++
      } catch (e) { console.log("[theme] no pude cargar la fuente", file, e) }
    }
    root.rescuedCount += loaded
    if (loaded > 0) {

      fontRefreshTimer.restart()
    }
    root.fontReport = seen + " fuentes del tema vistas por fontconfig, " + loaded + " rescatadas"
    console.log("[theme] fuentes:", root.fontReport)
  }

  Process {
    id: fontRescueProc
    property string buffer: ""
    command: ["sh", "-c",
      "FC=$(command -v fc-list || ls /run/current-system/sw/bin/fc-list /etc/profiles/per-user/$USER/bin/fc-list $HOME/.nix-profile/bin/fc-list 2>/dev/null | head -n1); " +
      "[ -n \"$FC\" ] && \"$FC\" -f '%{family}\\t%{file}\\n' 2>/dev/null || true"]
    stdout: SplitParser { onRead: line => fontRescueProc.buffer += line + "\n" }
    onRunningChanged: {
      if (running) return
      const t = fontRescueProc.buffer
      fontRescueProc.buffer = ""
      if (t !== "") root.fontRescueApply(t)
    }
  }
  Timer {
    id: fontRefreshTimer
    interval: 250
    repeat: false
    onTriggered: root.systemFonts = Qt.fontFamilies()
  }
  function setSoftFont(name) {
    const v = String(name ?? "").trim()
    if (v === root.softFontPref) return
    root.softFontPref = v
    root.savePrefs()
  }

  function setPixelFont(name) {
    const v = String(name ?? "").trim()
    if (v === root.pixelFontPref) return
    root.pixelFontPref = v
    root.savePrefs()
  }


  readonly property int cardRadius:  root.rad(root.cozy ? 4 : 12)
  readonly property int panelRadius: root.rad(root.cozy ? 12 : 20)
  readonly property int islandRadius: root.rad(root.cozy ? 8 : 13)


  readonly property int inkWidth:  root.cozy ? 2 : 0
  readonly property int bw1: root.cozy ? 2 : 1

  readonly property int shadowY: root.cozy ? 3 : 0


  readonly property bool bgIsDark: root.bg.hslLightness < 0.5
  property color ink: root.bgIsDark ? Qt.darker(root.bg, 2.4)
                                    : Qt.tint(root.bg, Qt.rgba(root.text.r, root.text.g, root.text.b, 0.82))

  readonly property color edge: root.cozy ? root.ink : root.divider

  readonly property color shadowInk: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.bgIsDark ? 0.55 : 0.35)

  readonly property color paperShine: Qt.rgba(1, 1, 1, root.bgIsDark ? 0.07 : 0.35)
  Behavior on ink { enabled: root.colorAnim; ColorAnimation { duration: 300 } }


  function mix(a, b, t) {
    const x = (typeof a === "string") ? Qt.color(a) : a
    const y = (typeof b === "string") ? Qt.color(b) : b
    return Qt.rgba(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t, 1)
  }


  function cozyAccent(c, dark) {
    const q = (typeof c === "string") ? Qt.color(c) : c
    const s = Math.min(1, q.hslSaturation * 1.08 + 0.04)
    const l = dark ? Math.max(0.62, Math.min(0.74, q.hslLightness))
                   : Math.max(0.38, Math.min(0.50, q.hslLightness))
    return Qt.hsla(q.hslHue, s, l, 1)
  }


  function hueLerp(a, b, t) {
    const d = ((b - a + 1.5) % 1) - 0.5
    return ((a + d * t) % 1 + 1) % 1
  }


  function cozify(p, dark) { return root.cozyTune(p, dark) }

  // ─── Paleta (defaults = tu paleta actual) ──────────────────────
  property color bg:          "#0d0e11"


  property color surfaceBase:     "#1e2030"
  property color surfaceHighBase: "#292b3d"
  readonly property color surface:     root.glassCtl ? root.withAlpha(root.surfaceBase, root.glassCtlAlpha)
                                                     : root.surfaceBase
  readonly property color surfaceHigh: root.glassCtl ? root.withAlpha(root.surfaceHighBase, root.glassCtlHiAlpha)
                                                     : root.surfaceHighBase
  property color primary:     "#4a90d9"
  property color textOnPrimary:   "#ffffff"
  property color text:        "#e1e2e8"
  property color subtext:     "#8e9ab0"
  property color error:       "#e05a5a"
  property color textOnError:     "#ffffff"


  property color primaryContainer:   "#1f3a5f"
  property color textOnPrimaryContainer: "#d6e6ff"
  property color outline:            "#8e9ab0"


  function tint(a) { return Qt.rgba(root.text.r, root.text.g, root.text.b, a) }


  readonly property color divider: root.tint(root.colorfulMode ? 0.17 : 0.10)

  // ─── Modo claro / oscuro ────────────────────────────────────────


  property string themeMode: "dark"
  readonly property bool lightMode: root.themeMode === "light"
  readonly property bool colorfulMode: root.themeMode === "colorful"


  property real lightSoftness: 0.92

  function soften(c) {
    const q = (typeof c === "string") ? Qt.color(c) : c
    const k = root.lightSoftness
    return Qt.rgba(q.r * k, q.g * k, q.b * k, 1)
  }

  readonly property string schemeMode: root.themeMode

  function setThemeMode(m) {
    const v = ["dark", "light", "colorful"].indexOf(m) >= 0 ? m : "dark"
    if (v === root.themeMode) return
    root.themeMode = v
    root.savePrefs()
  }

  function setLightMode(on) { root.setThemeMode(on === true ? "light" : "dark") }

  // ─── Modo Colorido ──────────────────────────────────────────────


  property int colorfulDepth: 50
  function setColorfulDepth(v) {
    const n = Math.max(0, Math.min(100, parseInt(v) || 0))
    if (n === root.colorfulDepth) return
    root.colorfulDepth = n
    if (root.colorfulMode && !root.paletteMode && root.lastRaw !== "") root.applyPalette(root.lastRaw)
    root.savePrefs()
  }


  function relLum(c) {
    const f = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
    return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b)
  }
  function contrastOf(a, b) {
    const la = root.relLum(a), lb = root.relLum(b)
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05)
  }


  function colorForLum(h, s, target) {
    let lo = 0, hi = 1
    for (let i = 0; i < 14; i++) {
      const mid = (lo + hi) / 2
      if (root.relLum(Qt.hsla(h, s, mid, 1)) < target) lo = mid
      else hi = mid
    }
    return Qt.hsla(h, s, (lo + hi) / 2, 1)
  }

  function ensureContrast(fg, bgs, want) {
    let c = fg
    for (let i = 0; i < 10; i++) {
      if (bgs.every(b => root.contrastOf(c, b) >= want)) return c
      c = root.mix(c, "#ffffff", 0.12)
    }
    return c
  }

  function readableOn(bg, preferred) {
    if (preferred && root.contrastOf(preferred, bg) >= 4.5) return preferred
    const light = Qt.color("#f5f5f7"), dark = Qt.color("#101114")
    return root.contrastOf(light, bg) >= root.contrastOf(dark, bg) ? light : dark
  }


  function colorfulPalette(c) {
    const V = (k, m) => { const v = c[k]?.[m]?.color; return v ? Qt.color(v) : null }
    const pcD = V("primary_container", "dark") ?? root.primaryContainer
    const prD = V("primary", "dark") ?? root.primary
    let h = pcD.hslHue
    let grey = false
    if (pcD.hslSaturation < 0.04) {
      h = prD.hslHue
      if (prD.hslSaturation < 0.04) grey = true
    }
    if (h < 0) { h = 0; grey = true }
    const s = grey ? 0 : Math.max(0.35, Math.min(0.60, pcD.hslSaturation * 1.1))


    const lb = 0.020 + 0.030 * (root.colorfulDepth / 100)
    const lumS = (lb + 0.05) * 1.45 - 0.05
    const lumH = (lumS + 0.05) * 1.31 - 0.05


    const sS = grey ? 0 : Math.min(0.70, s * 1.04)
    const sH = grey ? 0 : Math.min(0.72, s * 1.08)
    const bg   = root.colorForLum(h, s,  lb)
    const surf = root.colorForLum(h, sS, lumS)
    const high = root.colorForLum(h, sH, lumH)
    const text = Qt.hsla(h, grey ? 0 : 0.30, 0.97, 1)


    const pcand = ["dark", "light"].map(m => V("primary", m)).filter(x => x)
    let primary = pcand.length > 0
      ? pcand.reduce((best, x) => Math.min(root.contrastOf(x, bg), root.contrastOf(x, high))
                                > Math.min(root.contrastOf(best, bg), root.contrastOf(best, high)) ? x : best)
      : root.primary
    primary = root.ensureContrast(primary, [bg, surf, high], 4.0)
    const errc = root.ensureContrast(V("error", "dark") ?? root.error, [bg, surf, high], 3.4)

    return {
      bg: bg, surface: surf, surfaceHigh: high,
      primary: primary,
      textOnPrimary: root.readableOn(primary, V("on_primary", "dark")),
      text: text,

      subtext: root.ensureContrast(root.mix(text, bg, 0.30), [surf, high], 4.2),
      error: errc,
      textOnError: root.readableOn(errc, V("on_error", "dark")),
      primaryContainer: root.colorForLum(h, Math.min(0.72, s * 1.1), (lumH + 0.05) * 1.12 - 0.05),
      textOnPrimaryContainer: text,
      outline: root.mix(text, bg, 0.50)
    }
  }


  onThemeModeChanged: { if (!root.paletteMode && root.lastRaw !== "") root.applyPalette(root.lastRaw) }

  property bool colorAnim: false
  Timer { interval: 1500; running: true; onTriggered: root.colorAnim = true }

  Behavior on bg          { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on surfaceBase     { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on surfaceHighBase { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on primary     { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on textOnPrimary   { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on text        { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on subtext     { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on error       { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on primaryContainer   { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on textOnPrimaryContainer { enabled: root.colorAnim; ColorAnimation { duration: 300 } }
  Behavior on outline            { enabled: root.colorAnim; ColorAnimation { duration: 300 } }


  function repaintPalette() {
    if (root.paletteMode) root.applyManualPalette(root.manualPaletteIndex)
    else if (root.lastRaw !== "") root.applyPalette(root.lastRaw)
  }

  // ─── CoOzey: intensidad de sus tonos en Automático ─────────────


  property int cozyWarm: 30
  function setCozyWarm(v) {
    const n = Math.max(0, Math.min(100, parseInt(v)))
    if (isNaN(n) || n === root.cozyWarm) return
    root.cozyWarm = n
    root.savePrefs()
  }
  onCozyWarmChanged: { if (root.cozy && !root.paletteMode) root.repaintPalette() }

  function cozyTune(p, dark) {
    const k = root.cozyWarm / 100
    if (k <= 0) return p
    const T = dark
      ? { bg: "#231A14", surface: "#2F241C", high: "#3B2E24", primary: "#F0B070",
          text: "#F6E9D6", sub: "#C7B199", pc: "#5C3D22", outline: "#8A7058" }
      : { bg: "#FBF3E4", surface: "#F3E7D0", high: "#E9D8B9", primary: "#A94B33",
          text: "#45301F", sub: "#6B5240", pc: "#F2CDB4", outline: "#B79C76" }
    const m = (a, b, t) => root.mix(a, b, Math.min(1, t))
    const bg   = m(p.bg, T.bg, 0.8 * k)
    const surf = m(p.surface, T.surface, 0.8 * k)
    const high = m(p.surfaceHigh, T.high, 0.8 * k)

    let primary = m(p.primary, T.primary, Math.max(0, k - 0.5))
    if (dark) primary = root.ensureContrast(primary, [bg], 3.0)
    else if (root.contrastOf(primary, bg) < 3.0) primary = m(primary, T.primary, 0.85)
    const text = m(p.text, T.text, 0.4 * k)
    const errc = root.ensureContrast(p.error, [bg, surf, high], 3.4)
    return {
      bg: bg, surface: surf, surfaceHigh: high,
      primary: primary,
      textOnPrimary: root.readableOn(primary, p.textOnPrimary),
      text: root.contrastOf(text, high) >= 4.5 ? text : p.text,
      subtext: m(p.subtext, T.sub, 0.4 * k),
      error: errc,
      textOnError: root.readableOn(errc, p.textOnError),
      primaryContainer: m(p.primaryContainer, T.pc, 0.6 * k),
      textOnPrimaryContainer: p.textOnPrimaryContainer,
      outline: m(p.outline, T.outline, 0.5 * k)
    }
  }


  readonly property var paletteGroupOrder: ["classic", "pastel", "pink", "nature", "cozy"]
  function paletteIsDark(p) {
    const c = String(p.bg).replace("#", "")
    const r = parseInt(c.substr(0, 2), 16) / 255, g = parseInt(c.substr(2, 2), 16) / 255, b = parseInt(c.substr(4, 2), 16) / 255
    return (0.2126 * r + 0.7152 * g + 0.0722 * b) < 0.5
  }
  readonly property var paletteOrder: {
    const buckets = {}
    for (const gid of root.paletteGroupOrder) buckets[gid] = []
    for (let i = 0; i < root.manualPalettes.length; i++) {
      const fam = root.manualPalettes[i].family ?? "classic"
      if (fam === "cozy" && !root.cozy && i !== root.manualPaletteIndex) continue
      if (!buckets[fam]) buckets[fam] = []
      buckets[fam].push(i)
    }
    const out = []
    const groups = root.cozy ? ["cozy"].concat(root.paletteGroupOrder.filter(g => g !== "cozy")) : root.paletteGroupOrder
    for (const gid of groups) {
      const idxs = buckets[gid] || []
      if (gid === "classic") { for (const i of idxs) out.push(i); continue }
      for (const i of idxs) if (!root.paletteIsDark(root.manualPalettes[i])) out.push(i)
      for (const i of idxs) if (root.paletteIsDark(root.manualPalettes[i])) out.push(i)
    }
    return out
  }
  function paletteIndexByName(name) {
    for (let i = 0; i < root.manualPalettes.length; i++)
      if (root.manualPalettes[i].name === name) return i
    return -1
  }

  function enableCozy(dark) {
    const d = (dark === null || dark === undefined) ? root.bgIsDark : !!dark
    root.setUiStyle("cozy")
    const idx = root.paletteIndexByName(d ? "cocoa-night" : "parchment-day")
    if (idx >= 0) root.setManualPaletteIndex(idx)
    root.setPaletteMode(true)
  }

  function setPaletteByName(name) {
    const idx = root.paletteIndexByName(String(name))
    if (idx < 0) return false
    root.setManualPaletteIndex(idx)
    root.setPaletteMode(true)
    return true
  }

  // ─── Módulos plegables de la barra ─────────────────────────────


  property bool mprisCompact: false

  readonly property var mprisBarStyles: ["classic", "controls", "progress"]
  readonly property var mprisBarVStyles: ["cover", "controls", "ring"]
  readonly property var mprisDashStyles: ["default", "glass"]
  property string mprisBarStyle: "classic"
  property string mprisBarVStyle: "cover"
  property string mprisDashStyle: "default"
  readonly property var mprisPopupStyles: ["default", "glass", "card", "circle"]
  property string mprisPopupStyle: "default"
  readonly property string mprisActiveBarStyle: root.barVertical ? root.mprisBarVStyle : root.mprisBarStyle
  property bool taskbarCompact: false

  readonly property var barClockStyles: ["classic", "seconds", "date", "datesoft", "cards"]
  property string barClockStyle: "classic"
  property bool barClock24h: true

  readonly property var workspaceCustomStyles: ["activity", "progress", "path", "tabs", "tag", "ring"]
  readonly property var workspaceStyles: ["dots", "bubbles", "lines", "numbers", "kanji", "roman"].concat(root.workspaceCustomStyles)
  property string workspaceStyle: "dots"
  property bool workspaceShowName: true
  property bool workspaceNameAfter: false
  function setWorkspaceStyle(v) {
    const next = root.workspaceStyles.indexOf(v) >= 0 ? v : "dots"
    if (next === root.workspaceStyle) return
    root.workspaceStyle = next
    root.savePrefs()
  }
  function setWorkspaceNameAfter(on) {
    if (!!on === root.workspaceNameAfter) return
    root.workspaceNameAfter = !!on
    root.savePrefs()
  }
  function setWorkspaceShowName(on) {
    if (!!on === root.workspaceShowName) return
    root.workspaceShowName = !!on
    root.savePrefs()
  }

  function clockStyleUsable(style) {
    if (root.pillMode) return true
    if (root.barVertical) return style === "classic" || style === "cards"
    return true
  }
  readonly property string barClockStyleEffective:
    root.clockStyleUsable(root.barClockStyle) ? root.barClockStyle : "classic"

  function setBarClock24h(on) {
    if (!!on === root.barClock24h) return
    root.barClock24h = !!on
    root.savePrefs()
  }

  function setBarClockStyle(v) {
    const next = root.barClockStyles.indexOf(v) >= 0 ? v : "classic"
    if (next === root.barClockStyle) return
    root.barClockStyle = next
    root.savePrefs()
  }

  function setMprisStyle(kind, value) {
    const lists = { bar: root.mprisBarStyles, barV: root.mprisBarVStyles, dash: root.mprisDashStyles, popup: root.mprisPopupStyles }
    const props = { bar: "mprisBarStyle", barV: "mprisBarVStyle", dash: "mprisDashStyle", popup: "mprisPopupStyle" }
    if (!lists[kind] || lists[kind].indexOf(value) < 0 || root[props[kind]] === value) return
    root[props[kind]] = value
    root.savePrefs()
  }

  function setMprisCompact(on) {
    if (!!on === root.mprisCompact) return
    root.mprisCompact = !!on
    root.savePrefs()
  }

  function setTaskbarCompact(on) {
    if (!!on === root.taskbarCompact) return
    root.taskbarCompact = !!on
    root.savePrefs()
  }

  // ─── Dock (Ajustes → Interfaz) ──────────────────────────────────


  property bool dockEnabled: false

  function setDockEnabled(on) {
    if (!!on === root.dockEnabled) return
    root.dockEnabled = !!on
    root.savePrefs()
  }


  property string dockPosition: "bottom"


  property bool dockAutoHide: false

  // ─── Tamaño PROPIO de Píldora y Dock (Ajustes → Interfaz) ───────


  readonly property int ownScaleMin: 50
  readonly property int ownScaleMax: 150
  readonly property int pillScaleDefault: 100
  readonly property int dockScaleDefault: 80
  property int pillScalePercent: 100
  property int dockScalePercent: 80
  readonly property real pillScale: root.pillScalePercent / 100

  // ─── Tamaño del Dashboard (barra y píldora) ────────────────────────


  property int dashboardLevel: 0
  readonly property var dashScales: [1.0, 1.15, 1.3, 1.45, 1.6]
  readonly property real dashScale: root.dashScales[root.dashboardLevel] ?? 1.0
  readonly property real dashFontFollow: 0.75
  readonly property real dashGeomScale: root.dashScale * (1 + (root.fontScale - 1) * root.dashFontFollow)
  function ds(px)  { return Math.round(px * root.dashGeomScale) }
  function dfs(px) { return Math.max(6, Math.round(px * root.dashScale * root.fontScale)) }
  function setDashboardLevel(v) {
    const n = Math.max(0, Math.min(4, parseInt(v) || 0))
    if (n === root.dashboardLevel) return
    root.dashboardLevel = n
    root.savePrefs()
  }

  property bool dashHomeEnabled: true
  property string dashHomeStyle: "profile"
  readonly property var dashHomeStyles: ["profile", "compact", "gallery"]
  property bool dashBarHomeEnabled: true
  property string dashBarHomeStyle: "control"
  readonly property var dashBarHomeStyles: ["control", "profile", "compact", "gallery"]
  property bool dashHomeLabels: true
  property string dashHomeButtonsPref: "shutdown,reboot,lock,audio,calendar,quickaccess"
  readonly property var dashHomeButtonChoices: ["shutdown", "reboot", "lock", "suspend", "logout", "mpris", "performance", "audio", "focus", "calendar", "quickaccess"]
  readonly property var dashHomeButtons: root.dashHomeButtonsPref === ""
    ? [] : root.dashHomeButtonsPref.split(",").filter(id => root.dashHomeButtonChoices.indexOf(id) >= 0)
  property bool dashBarHomeLabels: true
  property string dashBarHomeButtonsPref: "shutdown,reboot,lock,audio,calendar,quickaccess"
  readonly property var dashBarHomeButtonChoices: root.dashHomeButtonChoices.filter(id => id !== "mpris")
  readonly property var dashBarHomeButtons: root.dashBarHomeButtonsPref === ""
    ? [] : root.dashBarHomeButtonsPref.split(",").filter(id => root.dashBarHomeButtonChoices.indexOf(id) >= 0)
  function setDashHomeEnabled(on) {
    if (!!on === root.dashHomeEnabled) return
    if (!on && root.dashPillSections.every(id => root.dashPillHidden.indexOf(id) >= 0)) return
    root.dashHomeEnabled = !!on
    root.savePrefs()
  }
  function setDashHomeStyle(v) {
    const s = root.dashHomeStyles.indexOf(v) >= 0 ? v : "profile"
    if (s === root.dashHomeStyle) return
    root.dashHomeStyle = s
    root.savePrefs()
  }
  function setDashBarHomeEnabled(on) {
    if (!!on === root.dashBarHomeEnabled) return
    if (!on && root.dashBarSections.every(id => root.dashBarHidden.indexOf(id) >= 0)) return
    root.dashBarHomeEnabled = !!on
    root.savePrefs()
  }
  function setDashBarHomeStyle(v) {
    const s = root.dashBarHomeStyles.indexOf(v) >= 0 ? v : "control"
    if (s === root.dashBarHomeStyle) return
    root.dashBarHomeStyle = s
    root.savePrefs()
  }
  function setDashHomeLabels(on) {
    if (!!on === root.dashHomeLabels) return
    root.dashHomeLabels = !!on
    root.savePrefs()
  }
  function toggleDashHomeButton(id) {
    if (root.dashHomeButtonChoices.indexOf(id) < 0) return
    const cur = root.dashHomeButtons.slice()
    const i = cur.indexOf(id)
    if (i >= 0) cur.splice(i, 1)
    else cur.push(id)
    root.dashHomeButtonsPref = root.dashHomeButtonChoices.filter(c => cur.indexOf(c) >= 0).join(",")
    root.savePrefs()
  }
  function resetDashHomeButtons() {
    root.dashHomeButtonsPref = "shutdown,reboot,lock,audio,calendar,quickaccess"
    root.savePrefs()
  }
  function setDashBarHomeLabels(on) {
    if (!!on === root.dashBarHomeLabels) return
    root.dashBarHomeLabels = !!on
    root.savePrefs()
  }
  function toggleDashBarHomeButton(id) {
    if (root.dashBarHomeButtonChoices.indexOf(id) < 0) return
    const cur = root.dashBarHomeButtons.slice()
    const i = cur.indexOf(id)
    if (i >= 0) cur.splice(i, 1)
    else cur.push(id)
    root.dashBarHomeButtonsPref = root.dashBarHomeButtonChoices.filter(c => cur.indexOf(c) >= 0).join(",")
    root.savePrefs()
  }
  function resetDashBarHomeButtons() {
    root.dashBarHomeButtonsPref = "shutdown,reboot,lock,audio,calendar,quickaccess"
    root.savePrefs()
  }

  // ─── Secciones del Dashboard activables ────────────────────────────

  readonly property var dashPillSections: ["power", "mpris", "performance", "audio", "focus", "calendar", "quickaccess"]
  readonly property var dashBarSections: ["performance", "audio", "notifs", "focus", "calendar", "quickaccess"]
  readonly property var dashPillToggleable: root.dashPillSections
  readonly property var dashBarToggleable: ["mpris"].concat(root.dashBarSections)
  property string dashPillHiddenPref: ""
  property string dashBarHiddenPref: ""
  readonly property var dashPillHidden: root.dashPillHiddenPref === ""
    ? [] : root.dashPillHiddenPref.split(",").filter(id => root.dashPillToggleable.indexOf(id) >= 0)
  readonly property var dashBarHidden: root.dashBarHiddenPref === ""
    ? [] : root.dashBarHiddenPref.split(",").filter(id => root.dashBarToggleable.indexOf(id) >= 0)
  function dashSectionHiddenIn(pill, id) {
    return (pill ? root.dashPillHidden : root.dashBarHidden).indexOf(id) >= 0
  }
  function dashSectionHidden(id) {
    return root.dashSectionHiddenIn(root.pillMode, id)
  }
  function canHideDashSection(pill, id) {
    const hidden = pill ? root.dashPillHidden : root.dashBarHidden
    const sections = pill ? root.dashPillSections : root.dashBarSections
    const home = pill ? root.dashHomeEnabled : root.dashBarHomeEnabled
    const left = sections.filter(s => s !== id && hidden.indexOf(s) < 0).length
    return left > 0 || home
  }
  function toggleDashSection(pill, id) {
    const choices = pill ? root.dashPillToggleable : root.dashBarToggleable
    if (choices.indexOf(id) < 0) return
    const cur = (pill ? root.dashPillHidden : root.dashBarHidden).slice()
    const i = cur.indexOf(id)
    if (i >= 0) cur.splice(i, 1)
    else if (root.canHideDashSection(pill, id)) cur.push(id)
    else return
    const pref = choices.filter(c => cur.indexOf(c) >= 0).join(",")
    if (pill) root.dashPillHiddenPref = pref
    else root.dashBarHiddenPref = pref
    root.savePrefs()
  }
  // ─── Duplicados de Inicio en la cabecera ───────────────────────────

  property string dashPillCoveredShownPref: ""
  property string dashBarCoveredShownPref: ""
  function dashHomeOn(pill) {
    return pill ? root.dashHomeEnabled : root.dashBarHomeEnabled
  }
  function dashHomeStyleFor(pill) {
    return pill ? root.dashHomeStyle : root.dashBarHomeStyle
  }
  function dashCoveredIds(pill) {
    if (!root.dashHomeOn(pill)) return []
    if (root.dashHomeStyleFor(pill) === "control") return ["performance", "notifs"]
    return pill ? ["power", "mpris", "performance"] : ["performance"]
  }
  function dashCoveredShown(pill) {
    const pref = pill ? root.dashPillCoveredShownPref : root.dashBarCoveredShownPref
    if (pref === "") return []
    const style = root.dashHomeStyleFor(pill)
    const covered = root.dashCoveredIds(pill)
    return pref.split(",").filter(t => t.indexOf(style + ":") === 0)
               .map(t => t.substring(style.length + 1)).filter(id => covered.indexOf(id) >= 0)
  }
  function dashCoveredShownIn(pill, id) {
    return root.dashCoveredShown(pill).indexOf(id) >= 0
  }
  function toggleDashCovered(pill, id) {
    if (root.dashCoveredIds(pill).indexOf(id) < 0) return
    const style = root.dashHomeStyleFor(pill)
    const pref = pill ? root.dashPillCoveredShownPref : root.dashBarCoveredShownPref
    const others = pref === "" ? [] : pref.split(",").filter(t => t !== "" && t.indexOf(style + ":") !== 0)
    const cur = root.dashCoveredShown(pill).slice()
    const i = cur.indexOf(id)
    if (i >= 0) cur.splice(i, 1)
    else cur.push(id)
    const next = others.concat(cur.map(c => style + ":" + c)).join(",")
    if (pill) root.dashPillCoveredShownPref = next
    else root.dashBarCoveredShownPref = next
    root.savePrefs()
  }
  function resetDashCovered(pill) {
    if (pill) root.dashPillCoveredShownPref = ""
    else root.dashBarCoveredShownPref = ""
    root.savePrefs()
  }
  readonly property var dashToneShifts: [0, 0.12, -0.12, 0.3, -0.3, 0.5]
  function dashTone(slot) {
    const d = root.dashToneShifts[((slot % 6) + 6) % 6]
    if (d === 0) return root.primary
    const c = root.primary
    const h = c.hslHue < 0 ? 0 : c.hslHue
    return Qt.hsla((h + d + 1) % 1, Math.max(0.35, c.hslSaturation),
                   Math.max(0.5, Math.min(0.72, c.hslLightness)), 1)
  }
  function resetDashSections(pill) {
    if (pill) root.dashPillHiddenPref = ""
    else root.dashBarHiddenPref = ""
    root.savePrefs()
  }
  readonly property real dockScale: root.dockScalePercent / 100


  readonly property int pillEdgeGap: 4
  readonly property int dockEdgeGap: 4

  readonly property int pillHeight: Math.round(38 * root.pillScale)

  function clampOwnScale(v, fallback) {
    const n = parseInt(v)
    if (isNaN(n)) return fallback
    return Math.max(root.ownScaleMin, Math.min(root.ownScaleMax, n))
  }
  function setPillScalePercent(v) {
    const n = root.clampOwnScale(v, root.pillScalePercent)
    if (n === root.pillScalePercent) return
    root.pillScalePercent = n
    root.savePrefs()
  }
  function setDockScalePercent(v) {
    const n = root.clampOwnScale(v, root.dockScalePercent)
    if (n === root.dockScalePercent) return
    root.dockScalePercent = n
    root.savePrefs()
  }

  // ─── Ventana de Ajustes avanzados (4 tamaños fijos) ─────────────
  readonly property var settingsSizes: [
    { id: "min",     w: 900,  h: 600, content: 650,  text: 0.85 },
    { id: "compact", w: 1040, h: 690, content: 730,  text: 0.92 },
    { id: "normal",  w: 1190, h: 792, content: 920,  text: 1.0 },
    { id: "large",   w: 1380, h: 924, content: 1070, text: 1.15 }
  ]
  readonly property int settingsSizeDefault: 2
  property int settingsSize: 2
  readonly property var settingsSizeSpec: root.settingsSizes[root.settingsSize] ?? root.settingsSizes[root.settingsSizeDefault]
  readonly property real settingsTextScale: root.settingsSizeSpec.text
  function sfs(px) { return Math.max(6, Math.round(px * root.fontScale * root.settingsTextScale)) }
  function clampSettingsSize(v, fallback) {
    const n = parseInt(v)
    if (isNaN(n)) return fallback
    return Math.max(0, Math.min(root.settingsSizes.length - 1, n))
  }
  function setSettingsSize(v) {
    const n = root.clampSettingsSize(v, root.settingsSize)
    if (n === root.settingsSize) return
    root.settingsSize = n
    root.savePrefs()
  }
  function resetSettingsWin() {
    root.settingsSize = root.settingsSizeDefault
    root.savePrefs()
  }

  property bool settingsSideMode: false
  property string settingsSide: "right"
  readonly property string settingsDockMode: root.settingsSideMode ? root.settingsSide : "window"
  function setSettingsSideMode(on) {
    const n = on === true
    if (n === root.settingsSideMode) return
    root.settingsSideMode = n
    root.savePrefs()
  }
  function setSettingsSide(side) {
    const n = side === "left" ? "left" : "right"
    if (n === root.settingsSide) return
    root.settingsSide = n
    root.savePrefs()
  }
  function toggleSettingsSide() { root.setSettingsSide(root.settingsSide === "left" ? "right" : "left") }
  function setSettingsDockMode(mode) {
    if (mode === "left" || mode === "right") {
      root.settingsSide = mode
      root.settingsSideMode = true
    } else {
      root.settingsSideMode = false
    }
    root.savePrefs()
  }

  readonly property string dockEffectivePosition:
    root.barVertical ? root.dockPosition : (root.barPosition === "bottom" ? "top" : "bottom")

  function setDockPosition(pos) {
    const valid = ["top", "bottom"]
    const next = valid.indexOf(pos) >= 0 ? pos : "bottom"
    if (next === root.dockPosition) return
    root.rebuildBar()
    root.dockPosition = next
    root.savePrefs()
  }

  function setDockAutoHide(on) {
    if (!!on === root.dockAutoHide) return
    root.dockAutoHide = !!on
    root.savePrefs()
  }

  // ─── Indicador de batería (Ajustes → General → Barra) ──────────

  property bool batteryEnabled: true

  readonly property var batteryStyles: ["classic", "compact", "glyph", "ring", "bar"]
  property string batteryStyle: "compact"
  property bool batteryPercent: true
  function setBatteryStyle(v) {
    const next = root.batteryStyles.indexOf(v) >= 0 ? v : "compact"
    if (next === root.batteryStyle) return
    root.batteryStyle = next
    root.savePrefs()
  }
  function setBatteryPercent(on) {
    if (!!on === root.batteryPercent) return
    root.batteryPercent = !!on
    root.savePrefs()
  }

  function setBatteryEnabled(on) {
    if (!!on === root.batteryEnabled) return
    root.batteryEnabled = !!on
    root.savePrefs()
  }

  // ─── Audio (Ajustes Avanzado → Audio) ──────────────────────────


  property bool audioMonitorsCardEnabled: true

  function setAudioMonitorsCardEnabled(on) {
    if (!!on === root.audioMonitorsCardEnabled) return
    root.audioMonitorsCardEnabled = !!on
    root.savePrefs()
  }

  // ─── Launcher y terminal (Ajustes → General) ───────────────────


  property bool effectsOn: true

  readonly property bool effectsActive: effectsOn && !shellPerf

  property bool launcherAttached: true


  property string launcherBackend: "quickshell"
  property string powermenuBackend: "quickshell"
  function setLauncherBackend(v) {
    const next = v === "rofi" ? "rofi" : "quickshell"
    if (next === root.launcherBackend) return
    root.launcherBackend = next
    root.savePrefs()
  }
  function setPowermenuBackend(v) {
    const next = v === "rofi" ? "rofi" : "quickshell"
    if (next === root.powermenuBackend) return
    root.powermenuBackend = next
    root.savePrefs()
  }


  property bool launcherShowImage: true

  property int launcherSize: 1


  property bool launcherParticlesEnabled: true


  property bool launcherWallpaperLiveEnabled: true


  property bool launcherCommandMode: true

  property string launcherLayout: "split"

  property bool launcherRecents: true

  property bool launcherDoubleClick: false

  property bool launcherFloating: false

  property bool launcherCapsule: true

  property bool launcherImageGlow: false

  property string launcherImageSource: "wallpaper"

  property string launcherImagePath: ""

  property string launcherImageFit: "crop"

  property int launcherImageX: 50

  property int launcherImageY: 50

  property int launcherImageZoom: 100

  property string launcherParticleStyle: "dust"

  property int launcherParticleDensity: 1

  property string launcherParticlePattern: "even"

  property string launcherEnterAnim: "slide"

  property bool launcherGlowEnabled: true

  property int launcherBlur: 100

  // ─── Pantalla de bloqueo (Modules/Lock/LockScreen.qml) ─────────────────


  property string lockWallpaperMode: "auto"
  property string lockWallpaperPath: ""

  // ─── Icono del botón de menú (Modules/Bar/modules/MenuModule.qml) ─────────

  property string menuIconMode: "distro"
  property string menuIconPath: ""
  property string menuIconDarkPath: ""
  property string menuIconLightPath: ""

  // ─── Carpetas del selector de wallpapers (Services/Walls/Walls.qml) ──────


  property string wallpaperDir: ""
  property string liveWallpaperDir: ""

  // ─── Wallpapers en línea y en vivo (Ajustes → Wallpapers) ───────


  property string onlineSource: "wallhaven"
  property string onlineQuery: ""
  property string onlineSorting: "toplist"
  property string onlineCategories: "110"
  property string onlineMinRes: "1920x1080"
  property string onlineApiKey: ""
  property string onlinePurity: "100"
  property string onlineSaveDir: ""
  property string onlineLiveSaveDir: ""
  property int wallsDownloadsRev: 0
  property string onlineKind: "image"
  property string onlineLiveSource: "moewalls"
  property string onlineLiveRes: "4k"
  property bool liveOptimize: true
  property bool liveOptSwap: true
  property int liveOptMaxHeight: 1080
  property int liveOptMaxFps: 30
  property bool liveStopWhenHidden: true
  property bool wallsHqPreview: false
  property int liveRamLimitMB: 900
  property string liveLayer: "bottom"
  property string liveHwdec: "auto-safe"
  property string liveFit: "fill"


  property string wallFit: "crop"
  property string wallStaticBackend: "awww"
  property string liveBackend: "mpvpaper"
  property string wallFillColor: "000000"
  property string wallTransition: "slime"
  property int wallTransitionMs: 1800
  property string wallOutput: "*"
  property int wallSlideZoom: 130
  property string wallSlideDirection: "auto"
  property int wallSlideMs: 500
  property string wallSlideEasing: "ease-out"
  property bool wallSlideReverse: false
  property int wallSlideWorkspaces: 5
  property int wallSlideRev: 0
  property bool wallSlideSupported: true
  readonly property var wallSlideDirections: ["auto", "horizontal", "vertical"]
  readonly property var wallSlideEasings: ["linear", "ease-in", "ease-out", "ease-in-out", "ease-out-expo"]
  readonly property bool wallSlideActive: wallFit === "slide" && wallStaticBackend === "oozewalls" && wallSlideSupported
  readonly property var wallTransitionKinds: [
    "wave-left", "wave-right", "wave-up", "wave-down", "slime", "blob", "rings",
    "bars-left", "bars-right", "diagonal-left", "diagonal-right",
    "fade", "slide-left", "slide-right", "slide-up", "slide-down", "zoom",
    "wipe-left", "wipe-right", "wipe-up", "wipe-down", "circle", "blinds",
    "none", "random"
  ]
  readonly property var wallTransitionGroups: [
    { id: "classic", kinds: ["fade", "zoom", "circle", "blinds"] },
    { id: "slide",   kinds: ["slide-left", "slide-right", "slide-up", "slide-down"] },
    { id: "wipe",    kinds: ["wipe-left", "wipe-right", "wipe-up", "wipe-down"] },
    { id: "waves",   kinds: ["wave-left", "wave-right", "wave-up", "wave-down", "slime", "blob", "rings"] },
    { id: "stripes", kinds: ["bars-left", "bars-right", "diagonal-left", "diagonal-right"] },
    { id: "special", kinds: ["none", "random"] }
  ]
  readonly property var wallTransitionVideoKinds: ["fade", "slide-left", "slide-right", "slide-up", "slide-down", "zoom", "none", "random"]
  readonly property var wallTransitionShapeKinds: [
    "wave-left", "wave-right", "wave-up", "wave-down", "slime", "blob", "rings",
    "bars-left", "bars-right", "diagonal-left", "diagonal-right"
  ]
  property string wallsLayout: "normal"
  property int wallsScaleNormal: 100
  property int wallsScaleCompact: 100
  property int wallsScaleFullview: 100
  property int wallsScaleRail: 100
  property int wallsScaleList: 100
  property string wallsRailSide: "right"
  readonly property int wallsScale: wallsLayout === "compact-top" ? wallsScaleCompact
                                  : (wallsLayout === "fullview" ? wallsScaleFullview
                                  : (wallsLayout === "rail" ? wallsScaleRail
                                  : (wallsLayout === "list" ? wallsScaleList : wallsScaleNormal)))
  function wallsScaleKey(layout) {
    switch (layout) {
      case "compact-top": return "wallsScaleCompact"
      case "fullview":    return "wallsScaleFullview"
      case "rail":        return "wallsScaleRail"
      case "list":        return "wallsScaleList"
    }
    return "wallsScaleNormal"
  }


  property int wallSourceIndex: 0
  property int wallRev: 0

  property int liveOptRev: 0
  property int liveRunRev: 0


  readonly property var terminals: [
    { id: "foot",           name: "foot",           exec: ["foot", "-e"] },
    { id: "kitty",          name: "kitty",          exec: ["kitty"] },
    { id: "alacritty",      name: "Alacritty",      exec: ["alacritty", "-e"] },
    { id: "wezterm",        name: "WezTerm",        exec: ["wezterm", "start", "--"] },
    { id: "ghostty",        name: "Ghostty",        exec: ["ghostty", "-e"] },
    { id: "konsole",        name: "Konsole",        exec: ["konsole", "-e"] },
    { id: "gnome-terminal", name: "GNOME Terminal", exec: ["gnome-terminal", "--"] },
    { id: "xfce4-terminal", name: "Xfce Terminal",  exec: ["xfce4-terminal", "-x"] },
    { id: "xterm",          name: "xterm",          exec: ["xterm", "-e"] }
  ]
  property string terminalId: "foot"


  readonly property var terminalCmd: {
    const t = root.terminals.find(x => x.id === root.terminalId)
    return t ? t.exec : [root.terminalId, "-e"]
  }


  property var installedTerminals: []

  Process {
    id: detectTermProc
    property string buffer: ""
    command: ["sh", "-c",
      'for t in "$@"; do command -v "$t" >/dev/null 2>&1 && echo "$t"; done',
      "sh"].concat(root.terminals.map(t => t.exec[0]))
    running: true
    stdout: SplitParser { onRead: line => detectTermProc.buffer += line + "\n" }
    onRunningChanged: {
      if (running) return
      const bins = detectTermProc.buffer.split("\n").filter(l => l !== "")
      detectTermProc.buffer = ""

      root.installedTerminals = root.terminals
        .filter(t => bins.indexOf(t.exec[0]) >= 0)
        .map(t => t.id)
    }
  }

  function setPerformanceMode(on) {
    if (!!on === root.performanceMode) return
    root.performanceMode = !!on
    root.savePrefs()
    root.performanceToggled(root.performanceMode)
  }

  function setLazyPanels(on) {
    if (!!on === root.lazyPanels) return
    root.lazyPanels = !!on
    root.savePrefs()
  }

  function setPerformanceScope(scope) {
    const next = ["both", "shell", "compositor"].indexOf(scope) >= 0 ? scope : "both"
    if (next === root.performanceScope) return
    root.performanceScope = next
    root.savePrefs()
  }

  function setEffects(on) {
    if (!!on === root.effectsOn) return
    root.effectsOn = !!on
    root.savePrefs()
  }

  function setLauncherAttached(on) {
    if (!!on === root.launcherAttached) return
    root.launcherAttached = !!on
    root.savePrefs()
  }

  function setLauncherShowImage(on) {
    if (!!on === root.launcherShowImage) return
    root.launcherShowImage = !!on
    root.savePrefs()
  }

  function setLauncherImageSource(v) {
    const n = v === "custom" ? "custom" : "wallpaper"
    if (n === root.launcherImageSource) return
    root.launcherImageSource = n
    root.savePrefs()
  }

  function setLauncherImagePath(p) {
    const n = String(p ?? "").trim()
    if (n === root.launcherImagePath) return
    root.launcherImagePath = n
    if (n !== "") root.launcherImageSource = "custom"
    root.savePrefs()
  }

  function setLauncherImageFit(v) {
    const n = ["crop", "fit", "stretch"].indexOf(v) >= 0 ? v : "crop"
    if (n === root.launcherImageFit) return
    root.launcherImageFit = n
    root.savePrefs()
  }

  function setLauncherImagePos(x, y) {
    const nx = Math.max(0, Math.min(100, Math.round(Number(x))))
    const ny = Math.max(0, Math.min(100, Math.round(Number(y))))
    if (isNaN(nx) || isNaN(ny) || (nx === root.launcherImageX && ny === root.launcherImageY)) return
    root.launcherImageX = nx
    root.launcherImageY = ny
    root.savePrefs()
  }

  function setLauncherImageZoom(v) {
    const n = Math.max(100, Math.min(300, Math.round(Number(v))))
    if (isNaN(n) || n === root.launcherImageZoom) return
    root.launcherImageZoom = n
    root.savePrefs()
  }

  function resetLauncherImageView() {
    root.launcherImageFit = "crop"
    root.launcherImageX = 50
    root.launcherImageY = 50
    root.launcherImageZoom = 100
    root.savePrefs()
  }

  function setLauncherSize(n) {
    const v = Math.max(0, Math.min(2, parseInt(n)))
    if (isNaN(v) || v === root.launcherSize) return
    root.launcherSize = v
    root.savePrefs()
  }

  function setLauncherParticlesEnabled(on) {
    if (!!on === root.launcherParticlesEnabled) return
    root.launcherParticlesEnabled = !!on
    root.savePrefs()
  }

  function setLauncherWallpaperLiveEnabled(on) {
    if (!!on === root.launcherWallpaperLiveEnabled) return
    root.launcherWallpaperLiveEnabled = !!on
    root.savePrefs()
  }

  function setLauncherLayout(v) {
    const next = ["split", "frosted", "detail", "grid", "deck", "orbit"].indexOf(v) >= 0 ? v : "split"
    if (next === root.launcherLayout) return
    root.launcherLayout = next
    root.savePrefs()
  }

  function setLauncherParticleStyle(v) {
    const next = ["dust", "stars", "snow", "fireflies"].indexOf(v) >= 0 ? v : "dust"
    if (next === root.launcherParticleStyle) return
    root.launcherParticleStyle = next
    root.savePrefs()
  }

  function setLauncherParticlePattern(v) {
    const next = ["even", "random", "cascade"].indexOf(v) >= 0 ? v : "even"
    if (next === root.launcherParticlePattern) return
    root.launcherParticlePattern = next
    root.savePrefs()
  }

  function setLauncherParticleDensity(n) {
    const v = Math.max(0, Math.min(2, parseInt(n)))
    if (isNaN(v) || v === root.launcherParticleDensity) return
    root.launcherParticleDensity = v
    root.savePrefs()
  }

  function setLauncherEnterAnim(v) {
    const next = ["slide", "fade", "zoom", "none"].indexOf(v) >= 0 ? v : "slide"
    if (next === root.launcherEnterAnim) return
    root.launcherEnterAnim = next
    root.savePrefs()
  }

  function setLauncherBlur(v) {
    const n = Math.max(0, Math.min(100, Math.round(Number(v))))
    if (isNaN(n) || n === root.launcherBlur) return
    root.launcherBlur = n
    root.savePrefs()
  }

  function setLauncherGlowEnabled(on) {
    if (!!on === root.launcherGlowEnabled) return
    root.launcherGlowEnabled = !!on
    root.savePrefs()
  }

  function setLauncherRecents(on) {
    if (!!on === root.launcherRecents) return
    root.launcherRecents = !!on
    root.savePrefs()
  }

  function setLauncherImageGlow(on) {
    if (!!on === root.launcherImageGlow) return
    root.launcherImageGlow = !!on
    root.savePrefs()
  }

  function setLauncherCapsule(on) {
    if (!!on === root.launcherCapsule) return
    root.launcherCapsule = !!on
    root.savePrefs()
  }

  function setLauncherFloating(on) {
    if (!!on === root.launcherFloating) return
    root.launcherFloating = !!on
    root.savePrefs()
  }

  function setLauncherDoubleClick(on) {
    if (!!on === root.launcherDoubleClick) return
    root.launcherDoubleClick = !!on
    root.savePrefs()
  }

  function setLauncherCommandMode(on) {
    if (!!on === root.launcherCommandMode) return
    root.launcherCommandMode = !!on
    root.savePrefs()
  }

  function setLockWallpaperMode(mode) {
    const m = mode === "custom" ? "custom" : "auto"
    if (m === root.lockWallpaperMode) return
    root.lockWallpaperMode = m
    root.savePrefs()
  }

  function setMenuIconMode(mode) {
    const m = ["distro", "single", "pair"].indexOf(mode) >= 0 ? mode : "distro"
    if (m === root.menuIconMode) return
    root.menuIconMode = m
    root.savePrefs()
  }

  function setMenuIconPath(which, path) {
    const v = root.cleanDirPref(path)
    if (which === "dark") {
      if (v === root.menuIconDarkPath) return
      root.menuIconDarkPath = v
    } else if (which === "light") {
      if (v === root.menuIconLightPath) return
      root.menuIconLightPath = v
    } else {
      if (v === root.menuIconPath) return
      root.menuIconPath = v
    }
    root.savePrefs()
  }

  function menuIconFile(path) {
    let v = String(path ?? "").trim()
    if (v === "") return ""
    if (v === "~") v = Quickshell.env("HOME")
    else if (v.indexOf("~/") === 0) v = Quickshell.env("HOME") + v.slice(1)
    return v.charAt(0) === "/" ? "file://" + v : v
  }

  function setLockWallpaperPath(path) {
    const v = String(path ?? "").trim()
    if (v === root.lockWallpaperPath) return
    root.lockWallpaperPath = v
    root.savePrefs()
  }


  function cleanDirPref(path) {
    let v = String(path ?? "").trim()
    if (v.indexOf("file://") === 0) { try { v = decodeURIComponent(v.slice(7)) } catch (e) { v = v.slice(7) } }
    while (v.length > 1 && v.charAt(v.length - 1) === "/") v = v.slice(0, -1)
    return v
  }

  function setWallpaperDir(path) {
    const v = root.cleanDirPref(path)
    if (v === root.wallpaperDir) return
    root.wallpaperDir = v
    root.savePrefs()
  }

  function setLiveWallpaperDir(path) {
    const v = root.cleanDirPref(path)
    if (v === root.liveWallpaperDir) return
    root.liveWallpaperDir = v
    root.savePrefs()
  }

  function wallsPrefs() {
    return {
      onlineSource: root.onlineSource, onlineQuery: root.onlineQuery,
      onlineSorting: root.onlineSorting, onlineCategories: root.onlineCategories,
      onlineMinRes: root.onlineMinRes, onlineApiKey: root.onlineApiKey, onlinePurity: root.onlinePurity,
      onlineSaveDir: root.onlineSaveDir, onlineLiveSaveDir: root.onlineLiveSaveDir,
      onlineKind: root.onlineKind, onlineLiveSource: root.onlineLiveSource, onlineLiveRes: root.onlineLiveRes,
      liveOptimize: root.liveOptimize, liveOptSwap: root.liveOptSwap,
      liveOptMaxHeight: root.liveOptMaxHeight, liveOptMaxFps: root.liveOptMaxFps,
      liveStopWhenHidden: root.liveStopWhenHidden, liveRamLimitMB: root.liveRamLimitMB,
      liveLayer: root.liveLayer, liveHwdec: root.liveHwdec, liveFit: root.liveFit,
      wallFit: root.wallFit, wallFillColor: root.wallFillColor,
      wallTransition: root.wallTransition, wallTransitionMs: root.wallTransitionMs,
      wallOutput: root.wallOutput,
      wallSlideZoom: root.wallSlideZoom, wallSlideDirection: root.wallSlideDirection,
      wallSlideMs: root.wallSlideMs, wallSlideEasing: root.wallSlideEasing,
      wallSlideReverse: root.wallSlideReverse, wallSlideWorkspaces: root.wallSlideWorkspaces,
      wallStaticBackend: root.wallStaticBackend, liveBackend: root.liveBackend,
      wallsLayout: root.wallsLayout, wallsHqPreview: root.wallsHqPreview,
      wallsScaleNormal: root.wallsScaleNormal, wallsScaleCompact: root.wallsScaleCompact,
      wallsScaleFullview: root.wallsScaleFullview,
      wallsScaleRail: root.wallsScaleRail, wallsScaleList: root.wallsScaleList,
      wallsRailSide: root.wallsRailSide,
      wallSourceIndex: root.wallSourceIndex
    }
  }


  function cleanWallsOpt(name, value) {
    const ni = (x, d, lo, hi) => { const n = parseInt(x); return isNaN(n) ? d : Math.max(lo, Math.min(hi, n)) }
    const oneOf = (list) => list.indexOf(value) >= 0 ? value : undefined
    switch (name) {
      case "onlineSource":     return oneOf(["wallhaven", "bing"])
      case "onlineQuery":      return String(value ?? "").trim().slice(0, 80)
      case "onlineSorting":    return oneOf(["toplist", "hot", "random", "date_added", "views", "relevance"])
      case "onlineCategories": return (/^[01]{3}$/.test(String(value)) && String(value) !== "000") ? String(value) : undefined
      case "onlineMinRes":     return (String(value) === "any" || /^\d{3,5}x\d{3,5}$/.test(String(value))) ? String(value) : undefined
      case "onlinePurity":     return (/^[01]{3}$/.test(String(value)) && String(value) !== "000") ? String(value) : undefined
      case "onlineApiKey":     return String(value ?? "").replace(/[^A-Za-z0-9]/g, "").slice(0, 64)
      case "onlineSaveDir":    return root.cleanDirPref(value)
      case "onlineLiveSaveDir": return root.cleanDirPref(value)
      case "onlineKind":       return oneOf(["image", "live"])
      case "onlineLiveSource": return oneOf(["moewalls", "wallpaperwaifu", "desktophut"])
      case "onlineLiveRes":    return oneOf(["4k", "any"])
      case "wallsHqPreview":
      case "liveOptimize":
      case "liveOptSwap":
      case "liveStopWhenHidden": return !!value
      case "liveOptMaxHeight": return ni(value, 1080, 360, 2160)
      case "liveOptMaxFps":    return ni(value, 30, 10, 60)
      case "liveRamLimitMB":   return ni(value, 900, 0, 8192)
      case "liveLayer":        return oneOf(["bottom", "background"])
      case "liveHwdec":        return oneOf(["auto-safe", "vaapi", "nvdec", "no"])
      case "liveFit":          return oneOf(["fill", "fit"])
      case "wallFit":          return oneOf(["crop", "fit", "stretch", "no", "slide"])
      case "wallSlideZoom":       return ni(value, 130, 100, 200)
      case "wallSlideDirection":  return oneOf(root.wallSlideDirections)
      case "wallSlideMs":         return ni(value, 500, 100, 3000)
      case "wallSlideEasing":     return oneOf(root.wallSlideEasings)
      case "wallSlideReverse":    return !!value
      case "wallSlideWorkspaces": return ni(value, 5, 2, 32)
      case "wallTransition":   return oneOf(root.wallTransitionKinds)
      case "wallTransitionMs": return ni(value, 1800, 100, 3000)
      case "wallOutput":       return /^(\*|focused|[A-Za-z0-9._:-]{1,40})$/.test(String(value)) ? String(value) : undefined
      case "wallStaticBackend": return oneOf(["awww", "oozewalls"])
      case "liveBackend":      return oneOf(["mpvpaper", "oozewalls"])
      case "wallsLayout":      return oneOf(["normal", "compact-top", "fullview", "rail", "list"])
      case "wallsRailSide":    return oneOf(["left", "right"])
      case "wallsScaleNormal":
      case "wallsScaleCompact":
      case "wallsScaleFullview":
      case "wallsScaleRail":
      case "wallsScaleList": return ni(value, 100, 50, 150)
      case "wallSourceIndex":  return ni(value, 0, 0, 9)
      case "wallFillColor": {
        const c = String(value ?? "").trim().replace(/^#/, "").toUpperCase()
        return /^[0-9A-F]{6}$/.test(c) ? c : undefined
      }
    }
    return undefined
  }

  signal wallsPrefsLoaded()

  function loadWallsPrefs(w) {
    if (!w || typeof w !== "object") return
    const names = ["onlineSource", "onlineQuery", "onlineSorting", "onlineCategories", "onlineMinRes",
                   "onlineApiKey", "onlinePurity", "onlineSaveDir", "onlineLiveSaveDir", "onlineKind", "onlineLiveSource", "onlineLiveRes", "liveOptimize", "liveOptSwap", "liveOptMaxHeight",
                   "liveOptMaxFps", "wallsHqPreview", "liveStopWhenHidden", "liveRamLimitMB", "liveLayer", "liveHwdec", "liveFit", "wallFit", "wallFillColor", "wallsLayout", "wallsScaleNormal", "wallsScaleCompact", "wallsScaleFullview", "wallsScaleRail", "wallsScaleList", "wallsRailSide", "wallSourceIndex", "wallStaticBackend", "liveBackend", "wallTransition", "wallTransitionMs", "wallOutput",
                   "wallSlideZoom", "wallSlideDirection", "wallSlideMs", "wallSlideEasing", "wallSlideReverse", "wallSlideWorkspaces"]
    for (const n of names) {
      if (!(n in w)) continue
      const v = root.cleanWallsOpt(n, w[n])
      if (v !== undefined) root[n] = v
    }
  }

  function setWallsOpt(name, value) {
    const v = root.cleanWallsOpt(name, value)
    if (v === undefined || root[name] === v) return
    root[name] = v
    if (name === "liveOptimize" || name === "liveOptMaxHeight" || name === "liveOptMaxFps") root.liveOptRev++
    else if (name.indexOf("live") === 0) root.liveRunRev++
    else if (name === "wallFit" || name === "wallFillColor" || name === "wallStaticBackend") root.wallRev++
    else if (name.indexOf("wallSlide") === 0) root.wallSlideRev++
    root.savePrefs()
  }

  function setTerminal(id) {
    if (typeof id !== "string" || id === "" || id === root.terminalId) return
    root.terminalId = id
    root.savePrefs()
  }

  // ─── Paleta de matugen preferida (Ajustes → Configuración avanzada) ──


  readonly property var schemes: [
    { name: "vibrant",     label: "vibrant"  },
    { name: "tonal-spot",  label: "tonal"    },
    { name: "neutral",     label: "neutral"  },
    { name: "fruit-salad", label: "fruit"    },
    { name: "rainbow",     label: "rainbow"  },
    { name: "fidelity",    label: "fidelity" },
    { name: "content",     label: "content"  },
    { name: "monochrome",  label: "mono"     }
  ]
  readonly property var schemeOrder: [0, 1, 3, 4, 5, 6, 2, 7]
  readonly property int schemeColumns: 4
  property int defaultSchemeIndex: 0

  function setDefaultSchemeIndex(idx) {
    const n = Math.max(0, Math.min(root.schemes.length - 1, parseInt(idx) || 0))
    if (n === root.defaultSchemeIndex) return
    root.defaultSchemeIndex = n
    root.savePrefs()
  }

  // ─── Modo Paletas (Ajustes → Configuración avanzada → Apariencia) ────


  readonly property var manualPalettes: [
    { name: "nord", label: "Nord",
      bg: "#2e3440", surface: "#3b4252", surfaceHigh: "#434c5e",
      primary: "#88c0d0", textOnPrimary: "#2e3440",
      text: "#eceff4", subtext: "#d8dee9",
      error: "#bf616a", textOnError: "#2e3440",
      primaryContainer: "#4c566a", textOnPrimaryContainer: "#eceff4",
      outline: "#81a1c1",
      tertiary: "#a3be8c" },
    { name: "dracula", label: "Dracula",
      bg: "#282a36", surface: "#343746", surfaceHigh: "#44475a",
      primary: "#bd93f9", textOnPrimary: "#282a36",
      text: "#f8f8f2", subtext: "#6272a4",
      error: "#ff5555", textOnError: "#282a36",
      primaryContainer: "#6272a4", textOnPrimaryContainer: "#f8f8f2",
      outline: "#ff79c6",
      tertiary: "#50fa7b" },
    { name: "gruvbox", label: "Gruvbox",
      bg: "#282828", surface: "#3c3836", surfaceHigh: "#504945",
      primary: "#d79921", textOnPrimary: "#282828",
      text: "#ebdbb2", subtext: "#a89984",
      error: "#cc241d", textOnError: "#ebdbb2",
      primaryContainer: "#7c6f64", textOnPrimaryContainer: "#ebdbb2",
      outline: "#b8bb26",
      tertiary: "#83a598" },
    { name: "catppuccin", label: "Catppuccin",
      bg: "#1e1e2e", surface: "#313244", surfaceHigh: "#45475a",
      primary: "#cba6f7", textOnPrimary: "#1e1e2e",
      text: "#cdd6f4", subtext: "#a6adc8",
      error: "#f38ba8", textOnError: "#1e1e2e",
      primaryContainer: "#585b70", textOnPrimaryContainer: "#cdd6f4",
      outline: "#89b4fa",
      tertiary: "#a6e3a1" },
    { name: "solarized", label: "Solarized",
      bg: "#002b36", surface: "#073642", surfaceHigh: "#0a4552",
      primary: "#268bd2", textOnPrimary: "#002b36",
      text: "#eee8d5", subtext: "#93a1a1",
      error: "#dc322f", textOnError: "#eee8d5",
      primaryContainer: "#2aa198", textOnPrimaryContainer: "#002b36",
      outline: "#586e75",
      tertiary: "#859900" },
    { name: "tokyo-night", label: "Tokyo Night",
      bg: "#1a1b26", surface: "#24283b", surfaceHigh: "#2f3549",
      primary: "#7aa2f7", textOnPrimary: "#1a1b26",
      text: "#c0caf5", subtext: "#565f89",
      error: "#f7768e", textOnError: "#1a1b26",
      primaryContainer: "#3d59a1", textOnPrimaryContainer: "#c0caf5",
      outline: "#bb9af7",
      tertiary: "#9ece6a" },
    { name: "rose-pine", label: "Rosé Pine",
      bg: "#191724", surface: "#1f1d2e", surfaceHigh: "#26233a",
      primary: "#c4a7e7", textOnPrimary: "#191724",
      text: "#e0def4", subtext: "#908caa",
      error: "#eb6f92", textOnError: "#191724",
      primaryContainer: "#31748f", textOnPrimaryContainer: "#e0def4",
      outline: "#9ccfd8",
      tertiary: "#f6c177" },
    { name: "gruvbox-material", label: "Gruvbox Material",
      bg: "#282828", surface: "#32302f", surfaceHigh: "#3c3836",
      primary: "#d8a657", textOnPrimary: "#1d2021",
      text: "#d4be98", subtext: "#928374",
      error: "#ea6962", textOnError: "#1d2021",
      primaryContainer: "#504945", textOnPrimaryContainer: "#d4be98",
      outline: "#a9b665",
      tertiary: "#7daea3" },
    { name: "neon-punk", label: "Neon Punk",
      bg: "#050209", surface: "#120a1f", surfaceHigh: "#1e1233",
      primary: "#ff007f", textOnPrimary: "#ffffff",
      text: "#ffffff", subtext: "#a78bca",
      error: "#ff003c", textOnError: "#ffffff",
      primaryContainer: "#3a0f5c", textOnPrimaryContainer: "#e9c7ff",
      outline: "#00fcfc",
      tertiary: "#fcee0a" },
    { name: "pastel-dream", label: "Pastel Dream",
      bg: "#2e2a3d", surface: "#3b354d", surfaceHigh: "#463f5a",
      primary: "#ffb3c6", textOnPrimary: "#2e2a3d",
      text: "#ffffff", subtext: "#c9c2dd",
      error: "#ff5c8a", textOnError: "#2e2a3d",
      primaryContainer: "#5d5280", textOnPrimaryContainer: "#ffffff",
      outline: "#94e2d5",
      tertiary: "#94e2d5" },
    { name: "retro-terminal", label: "Retro Terminal",
      bg: "#0a0f0a", surface: "#111a11", surfaceHigh: "#1a2a1a",
      primary: "#33ff33", textOnPrimary: "#0a0f0a",
      text: "#a0e8a0", subtext: "#009900",
      error: "#ff3333", textOnError: "#0a0f0a",
      primaryContainer: "#009900", textOnPrimaryContainer: "#0a0f0a",
      outline: "#00cc00",
      tertiary: "#ffb000" },
    { name: "scarlett", label: "Scarlett",
      bg: "#0d0305", surface: "#1e0a0d", surfaceHigh: "#2a0f13",
      primary: "#cc1a2a", textOnPrimary: "#ffffff",
      text: "#e8c4c4", subtext: "#a87878",
      error: "#ff6b35", textOnError: "#0d0305",
      primaryContainer: "#8b0015", textOnPrimaryContainer: "#e8c4c4",
      outline: "#ff2d3f",
      tertiary: "#d4a373" },
    { name: "void-minimal", label: "Void Minimal",
      bg: "#050505", surface: "#111111", surfaceHigh: "#1c1c1c",
      primary: "#ffffff", textOnPrimary: "#050505",
      text: "#e6e6e6", subtext: "#888888",
      error: "#cf6a4c", textOnError: "#050505",
      primaryContainer: "#333333", textOnPrimaryContainer: "#ffffff",
      outline: "#7587a6",
      tertiary: "#8fa6c7" },
    { name: "manga", label: "Manga",
      bg: "#f0ece4", surface: "#e8e3d8", surfaceHigh: "#d4cfc4",
      primary: "#1a1714", textOnPrimary: "#f0ece4",
      text: "#1a1714", subtext: "#6e6860",
      error: "#cc2222", textOnError: "#f0ece4",
      primaryContainer: "#2d2926", textOnPrimaryContainer: "#f0ece4",
      outline: "#4a4540",
      tertiary: "#8a8478" },

    // ─── Paletas pastel (family: "pastel"; antes Mewberry Dreamscape) ─────


    { name: "strawberry-milk", label: "Strawberry Milk", family: "pastel",
      bg: "#FFF7FB", surface: "#F9EAF2", surfaceHigh: "#F3D9E6",
      primary: "#C23A82", textOnPrimary: "#FFF7FB",
      text: "#493342", subtext: "#725668",
      error: "#C62F3F", textOnError: "#FFF7FB",
      primaryContainer: "#F4C9DD", textOnPrimaryContainer: "#5E1740",
      outline: "#C79BB4",
      tertiary: "#A995E8" },
    { name: "berry-night", label: "Berry Night", family: "pastel",
      bg: "#211722", surface: "#302032", surfaceHigh: "#3B283D",
      primary: "#F2A4CE", textOnPrimary: "#3A1730",
      text: "#FFF0F7", subtext: "#CDB8C9",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#5A2F52", textOnPrimaryContainer: "#FFD9EC",
      outline: "#8A6485",
      tertiary: "#C9B7FF" },
    { name: "sakura-soda", label: "Sakura Soda", family: "pastel",
      bg: "#F4FAFE", surface: "#E6F1FA", surfaceHigh: "#D5E8F6",
      primary: "#C8447F", textOnPrimary: "#FFFFFF",
      text: "#33415C", subtext: "#52617D",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#F8CBE0", textOnPrimaryContainer: "#5E1740",
      outline: "#8FB5D6",
      tertiary: "#7DBFE8" },
    { name: "black-cherry-ribbon", label: "Black Cherry Ribbon", family: "pastel",
      bg: "#1A0E15", surface: "#2A1621", surfaceHigh: "#3A1E2D",
      primary: "#FF6AA8", textOnPrimary: "#2A0A18",
      text: "#FFE6EF", subtext: "#D2A6BA",
      error: "#FF8A5C", textOnError: "#2A0F0A",
      primaryContainer: "#7A1F4A", textOnPrimaryContainer: "#FFD6E7",
      outline: "#8A405F",
      tertiary: "#C9A7FF" },
    { name: "matcha-macaron", label: "Matcha Macaron", family: "pastel",
      bg: "#F3FCF7", surface: "#E3F4EB", surfaceHigh: "#D0EBDD",
      primary: "#C23A82", textOnPrimary: "#FFF7FB",
      text: "#2E4A3F", subtext: "#4A675A",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#F6C9DE", textOnPrimaryContainer: "#5E1740",
      outline: "#8DBBA3",
      tertiary: "#7CCBA9" },

    // ─── CoOzey (family: "cozy") ─────────────────────────────────────────


    { name: "parchment-day", label: "Parchment Day", family: "cozy",
      bg: "#FBF3E4", surface: "#F3E7D0", surfaceHigh: "#E9D8B9",
      primary: "#A94B33", textOnPrimary: "#FFF8EC",
      text: "#45301F", subtext: "#6B5240",
      error: "#B3302F", textOnError: "#FFF8EC",
      primaryContainer: "#F2CDB4", textOnPrimaryContainer: "#55200F",
      outline: "#B79C76",
      tertiary: "#6F8F4E" },
    { name: "meadow-morning", label: "Meadow Morning", family: "cozy",
      bg: "#F4F7E8", surface: "#E9EFD4", surfaceHigh: "#DAE4BC",
      primary: "#46712F", textOnPrimary: "#F7FBEA",
      text: "#2C3822", subtext: "#4F5F3F",
      error: "#B3302F", textOnError: "#FFF8EC",
      primaryContainer: "#CFE3B0", textOnPrimaryContainer: "#203512",
      outline: "#9DB07E",
      tertiary: "#B9803F" },
    { name: "cocoa-night", label: "Cocoa Night", family: "cozy",
      bg: "#231A14", surface: "#2F241C", surfaceHigh: "#3B2E24",
      primary: "#F0B070", textOnPrimary: "#3A2108",
      text: "#F6E9D6", subtext: "#C7B199",
      error: "#FF8A7A", textOnError: "#3A0E08",
      primaryContainer: "#5C3D22", textOnPrimaryContainer: "#FFDDB8",
      outline: "#8A7058",
      tertiary: "#A8C98B" },
    { name: "moss-lantern", label: "Moss & Lantern", family: "cozy",
      bg: "#1B221A", surface: "#252E22", surfaceHigh: "#2F3A2B",
      primary: "#E8C56A", textOnPrimary: "#33270A",
      text: "#EDF1DD", subtext: "#B5C1A0",
      error: "#FF8F7E", textOnError: "#3A0E08",
      primaryContainer: "#4D4220", textOnPrimaryContainer: "#FBE6A6",
      outline: "#6F8260",
      tertiary: "#9CC9A8" },
    { name: "pumpkin-dusk", label: "Pumpkin Dusk", family: "cozy",
      bg: "#2A1C18", surface: "#382620", surfaceHigh: "#45302A",
      primary: "#FF9B54", textOnPrimary: "#351400",
      text: "#FBE8DA", subtext: "#D1B4A3",
      error: "#FF8C86", textOnError: "#3A0E08",
      primaryContainer: "#6B3318", textOnPrimaryContainer: "#FFD9BF",
      outline: "#94705F",
      tertiary: "#E7B96A" },

    // ─── Paletas rosa (family: "pink") ─────────────────────────────────────────

    { name: "bubblegum", label: "Bubblegum", family: "pink",
      bg: "#FFF1F7", surface: "#FFE0EE", surfaceHigh: "#FFCDE3",
      primary: "#D81B7A", textOnPrimary: "#FFFFFF",
      text: "#4A1630", subtext: "#7A3B5C",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#FFB8D8", textOnPrimaryContainer: "#5A0B33",
      outline: "#E58FB9",
      tertiary: "#8E6BE0" },
    { name: "rose-quartz", label: "Rose Quartz", family: "pink",
      bg: "#FBEFF1", surface: "#F4DDE1", surfaceHigh: "#EBC9D0",
      primary: "#B5495F", textOnPrimary: "#FFFFFF",
      text: "#40222A", subtext: "#6E4A53",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#F0BFC9", textOnPrimaryContainer: "#521726",
      outline: "#C9929E",
      tertiary: "#9C7BA8" },
    { name: "flamingo", label: "Flamingo", family: "pink",
      bg: "#FFF2EE", surface: "#FFE1D9", surfaceHigh: "#FFCFC3",
      primary: "#E8506E", textOnPrimary: "#14101A",
      text: "#4A2128", subtext: "#7B4A4F",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#FFC2CB", textOnPrimaryContainer: "#5E0F22",
      outline: "#EAA0A6",
      tertiary: "#F09A4E" },
    { name: "peony-blush", label: "Peony Blush", family: "pink",
      bg: "#FFF5F8", surface: "#FBE4EC", surfaceHigh: "#F5D0DE",
      primary: "#C0407A", textOnPrimary: "#FFFFFF",
      text: "#3F2433", subtext: "#6B4A5B",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#F3BDD3", textOnPrimaryContainer: "#58113A",
      outline: "#D69AB5",
      tertiary: "#7FB89E" },
    { name: "cherry-blossom-night", label: "Cherry Blossom Night", family: "pink",
      bg: "#1E1419", surface: "#2C1D25", surfaceHigh: "#3A2631",
      primary: "#F4A9C4", textOnPrimary: "#14101A",
      text: "#FFEFF5", subtext: "#CDB0BD",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#5C3347", textOnPrimaryContainer: "#FFD8E6",
      outline: "#8C5B73",
      tertiary: "#B9A3F0" },
    { name: "hot-pink-noir", label: "Hot Pink Noir", family: "pink",
      bg: "#0F070C", surface: "#1D0F18", surfaceHigh: "#2B1624",
      primary: "#FF3D9A", textOnPrimary: "#14101A",
      text: "#FFE9F3", subtext: "#C79AB3",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#6E1243", textOnPrimaryContainer: "#FFD3E8",
      outline: "#B02D74",
      tertiary: "#35E0D0" },
    { name: "magenta-haze", label: "Magenta Haze", family: "pink",
      bg: "#1A0F20", surface: "#281733", surfaceHigh: "#351F44",
      primary: "#E56BE0", textOnPrimary: "#14101A",
      text: "#FBEAFF", subtext: "#C6A9CF",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#5B2A69", textOnPrimaryContainer: "#F6CFFB",
      outline: "#8F5C9E",
      tertiary: "#FFB86B" },
    { name: "rosewood", label: "Rosewood", family: "pink",
      bg: "#1F1012", surface: "#2E181B", surfaceHigh: "#3D2024",
      primary: "#E5788C", textOnPrimary: "#14101A",
      text: "#FBE9EC", subtext: "#C9A2A8",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#6A2B35", textOnPrimaryContainer: "#FFD5DB",
      outline: "#8F4E58",
      tertiary: "#E8B87A" },

    // ─── Paletas pastel adicionales (family: "pastel") ─────────────────────────────────────────

    { name: "lavender-cloud", label: "Lavender Cloud", family: "pastel",
      bg: "#F7F4FF", surface: "#ECE6FB", surfaceHigh: "#DFD6F6",
      primary: "#7A56D6", textOnPrimary: "#FFFFFF",
      text: "#2F2650", subtext: "#5E5486",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#D6C8FA", textOnPrimaryContainer: "#2E1A6B",
      outline: "#AFA0DD",
      tertiary: "#E57FB0" },
    { name: "mint-cream", label: "Mint Cream", family: "pastel",
      bg: "#F2FBF7", surface: "#DFF4EA", surfaceHigh: "#CBEBDB",
      primary: "#168A64", textOnPrimary: "#14101A",
      text: "#1F3D33", subtext: "#476A5C",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#BDEBD6", textOnPrimaryContainer: "#0B4030",
      outline: "#8CC7AF",
      tertiary: "#E58FA8" },
    { name: "peach-fizz", label: "Peach Fizz", family: "pastel",
      bg: "#FFF6EF", surface: "#FFE8D8", surfaceHigh: "#FFD8C0",
      primary: "#D45A2B", textOnPrimary: "#14101A",
      text: "#4A2A1C", subtext: "#7C5646",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#FFCDB0", textOnPrimaryContainer: "#5C2108",
      outline: "#E5A98A",
      tertiary: "#6FA8D6" },
    { name: "sky-candy", label: "Sky Candy", family: "pastel",
      bg: "#F2F8FF", surface: "#DEEBFB", surfaceHigh: "#CADDF6",
      primary: "#2F7DD6", textOnPrimary: "#14101A",
      text: "#1F3552", subtext: "#4A6485",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#BCD7F7", textOnPrimaryContainer: "#0B3262",
      outline: "#8FB3DD",
      tertiary: "#F29AB8" },
    { name: "lemon-chiffon", label: "Lemon Chiffon", family: "pastel",
      bg: "#FFFCEB", surface: "#FBF3C9", surfaceHigh: "#F4E8A8",
      primary: "#9E7208", textOnPrimary: "#14101A",
      text: "#443A14", subtext: "#74673A",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#F6E58E", textOnPrimaryContainer: "#4E3A00",
      outline: "#D2C070",
      tertiary: "#7E9BE0" },
    { name: "lilac-night", label: "Lilac Night", family: "pastel",
      bg: "#1C1826", surface: "#2A2438", surfaceHigh: "#352E49",
      primary: "#C9B2FF", textOnPrimary: "#14101A",
      text: "#F3EEFF", subtext: "#BDB3D6",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#4D3F7A", textOnPrimaryContainer: "#E6DCFF",
      outline: "#7B6BA8",
      tertiary: "#FFB3D1" },
    { name: "mint-night", label: "Mint Night", family: "pastel",
      bg: "#121D1A", surface: "#1B2B27", surfaceHigh: "#243832",
      primary: "#8EE6C4", textOnPrimary: "#14101A",
      text: "#E9FBF4", subtext: "#A9CBBF",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#2E5A4B", textOnPrimaryContainer: "#C9F5E5",
      outline: "#4F8A75",
      tertiary: "#FFB8CB" },
    { name: "blueberry-milk", label: "Blueberry Milk", family: "pastel",
      bg: "#141B2B", surface: "#1E283D", surfaceHigh: "#283550",
      primary: "#9CC3FF", textOnPrimary: "#14101A",
      text: "#EAF1FF", subtext: "#AFBDD9",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#33497A", textOnPrimaryContainer: "#D3E3FF",
      outline: "#5A74A6",
      tertiary: "#F5B8E0" },

    // ─── Paletas naturaleza (family: "nature") ─────────────────────────────────────────

    { name: "deep-forest", label: "Deep Forest", family: "nature",
      bg: "#0F1A12", surface: "#182619", surfaceHigh: "#213325",
      primary: "#6FCF7F", textOnPrimary: "#14101A",
      text: "#E6F4E4", subtext: "#A3BDA5",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#2B5A33", textOnPrimaryContainer: "#C7F0CB",
      outline: "#4F7A55",
      tertiary: "#E3C26B" },
    { name: "ocean-abyss", label: "Ocean Abyss", family: "nature",
      bg: "#07131F", surface: "#0E2236", surfaceHigh: "#153048",
      primary: "#35B6E8", textOnPrimary: "#14101A",
      text: "#E3F4FC", subtext: "#9DBDD0",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#12506F", textOnPrimaryContainer: "#C2EBFB",
      outline: "#3F7E9F",
      tertiary: "#FF9E7A" },
    { name: "desert-dune", label: "Desert Dune", family: "nature",
      bg: "#F6EBD8", surface: "#EBDCC0", surfaceHigh: "#DDC8A2",
      primary: "#B5602B", textOnPrimary: "#FFFFFF",
      text: "#3E2B18", subtext: "#6E5A40",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#EFC9A0", textOnPrimaryContainer: "#522408",
      outline: "#C0A57C",
      tertiary: "#5E8A78" },
    { name: "aurora-borealis", label: "Aurora Borealis", family: "nature",
      bg: "#0B1420", surface: "#132235", surfaceHigh: "#1B3049",
      primary: "#4DF0B0", textOnPrimary: "#14101A",
      text: "#E5FBF3", subtext: "#9BBFB3",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#1B5C57", textOnPrimaryContainer: "#C2F8E7",
      outline: "#3B7F83",
      tertiary: "#B58CFF" },
    { name: "glacier", label: "Glacier", family: "nature",
      bg: "#F1F8FB", surface: "#DDEEF4", surfaceHigh: "#C7E2EC",
      primary: "#1B8AA6", textOnPrimary: "#14101A",
      text: "#183843", subtext: "#476673",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#B5E1EE", textOnPrimaryContainer: "#06394A",
      outline: "#87B8C8",
      tertiary: "#E08B6E" },
    { name: "autumn-maple", label: "Autumn Maple", family: "nature",
      bg: "#2A1510", surface: "#3A1F17", surfaceHigh: "#4A291E",
      primary: "#F07C3A", textOnPrimary: "#14101A",
      text: "#FCE9DC", subtext: "#D1A892",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#7A2E12", textOnPrimaryContainer: "#FFD7BD",
      outline: "#A05C40",
      tertiary: "#E8C15A" },
    { name: "volcano", label: "Volcano", family: "nature",
      bg: "#140A08", surface: "#241210", surfaceHigh: "#341A16",
      primary: "#FF5A2E", textOnPrimary: "#14101A",
      text: "#FFE8E0", subtext: "#C9A092",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#7A1E0C", textOnPrimaryContainer: "#FFD2C4",
      outline: "#A33A22",
      tertiary: "#FFC247" },
    { name: "sequoia", label: "Sequoia", family: "nature",
      bg: "#1D140F", surface: "#2B1E16", surfaceHigh: "#39281D",
      primary: "#C9884E", textOnPrimary: "#14101A",
      text: "#F4E6D8", subtext: "#BFA48C",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#5B3A20", textOnPrimaryContainer: "#F7D9BC",
      outline: "#85644A",
      tertiary: "#8BB07A" },
    { name: "misty-pine", label: "Misty Pine", family: "nature",
      bg: "#EEF3EF", surface: "#DCE6DE", surfaceHigh: "#C9D8CC",
      primary: "#2F6B4F", textOnPrimary: "#FFFFFF",
      text: "#1E2F26", subtext: "#4D6556",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#B7D8C3", textOnPrimaryContainer: "#0C3322",
      outline: "#8FAE9B",
      tertiary: "#B07A5A" },
    { name: "coral-reef", label: "Coral Reef", family: "nature",
      bg: "#0A1B22", surface: "#112A33", surfaceHigh: "#19393F",
      primary: "#FF7F6B", textOnPrimary: "#14101A",
      text: "#FFEDE8", subtext: "#A8C5C7",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#7A2F26", textOnPrimaryContainer: "#FFD5CC",
      outline: "#3F7F82",
      tertiary: "#4FD6C8" },
    { name: "lavender-field", label: "Lavender Field", family: "nature",
      bg: "#F3EFF8", surface: "#E6DEF0", surfaceHigh: "#D6CAE6",
      primary: "#6B4BA8", textOnPrimary: "#FFFFFF",
      text: "#2B2140", subtext: "#5D5078",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#D5C5EE", textOnPrimaryContainer: "#2A1757",
      outline: "#A394C4",
      tertiary: "#9AAE4F" },
    { name: "midnight-lake", label: "Midnight Lake", family: "nature",
      bg: "#0C1022", surface: "#151B35", surfaceHigh: "#1E2748",
      primary: "#7C9CFF", textOnPrimary: "#14101A",
      text: "#E8EDFF", subtext: "#A1ACD0",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#2C3A7A", textOnPrimaryContainer: "#CDD8FF",
      outline: "#4C5F9E",
      tertiary: "#E9C46A" },
    { name: "moonlit-fern", label: "Moonlit Fern", family: "nature",
      bg: "#101A18", surface: "#192825", surfaceHigh: "#223632",
      primary: "#A7D9A0", textOnPrimary: "#14101A",
      text: "#EAF5E8", subtext: "#A8C2A6",
      error: "#FF7B7B", textOnError: "#2A0F12",
      primaryContainer: "#34574A", textOnPrimaryContainer: "#D3F0CE",
      outline: "#587D6D",
      tertiary: "#8FC1E3" },
    { name: "sandstone", label: "Sandstone", family: "nature",
      bg: "#F5EFE6", surface: "#E9E0D1", surfaceHigh: "#DACEBA",
      primary: "#8C6A3F", textOnPrimary: "#FFFFFF",
      text: "#38301F", subtext: "#6B6048",
      error: "#C62F3F", textOnError: "#FFFFFF",
      primaryContainer: "#E4D1B0", textOnPrimaryContainer: "#463211",
      outline: "#B8A98B",
      tertiary: "#6E8F9C" }

  ]


  property bool paletteMode: false
  property int manualPaletteIndex: 0


  property bool paletteSystemSync: true


  function applyManualPalette(idx) {
    const n = Math.max(0, Math.min(root.manualPalettes.length - 1, parseInt(idx) || 0))
    const p = root.manualPalettes[n]
    root.bg                     = p.bg
    root.surfaceBase            = p.surface
    root.surfaceHighBase        = p.surfaceHigh
    root.primary                = p.primary
    root.textOnPrimary          = p.textOnPrimary
    root.text                   = p.text
    root.subtext                = p.subtext
    root.error                  = p.error
    root.textOnError            = p.textOnError
    root.primaryContainer       = p.primaryContainer
    root.secondaryRaw           = "transparent"
    root.textOnPrimaryContainer = p.textOnPrimaryContainer
    root.outline                = p.outline
    root.queuePaletteSync()
  }

  function setManualPaletteIndex(idx) {
    const n = Math.max(0, Math.min(root.manualPalettes.length - 1, parseInt(idx) || 0))
    if (n === root.manualPaletteIndex) return
    root.manualPaletteIndex = n
    if (root.paletteMode) root.applyManualPalette(n)
    root.savePrefs()
  }


  property bool paletteBrowse: false

  function chooseColorSource(manual) {
    if (manual) {
      if (!root.paletteMode) root.paletteBrowse = true
      return
    }
    root.paletteBrowse = false
    root.setPaletteMode(false)
  }

  function setPaletteMode(on) {
    const v = !!on
    root.paletteBrowse = false
    if (v === root.paletteMode) return
    root.paletteMode = v
    if (v) root.applyManualPalette(root.manualPaletteIndex)
    else if (root.lastRaw !== "") root.applyPalette(root.lastRaw)
    root.savePrefs()
  }

  // ─── Paleta fija → resto del sistema (Tools/palette-apply.py) ────────
  readonly property string paletteApplyScript:
    decodeURIComponent(Qt.resolvedUrl("../Tools/palette-apply.py").toString().replace("file://", ""))
  property bool paletteSyncAgain: false

  function setPaletteSystemSync(on) {
    const v = !!on
    if (v === root.paletteSystemSync) return
    root.paletteSystemSync = v
    if (v) root.queuePaletteSync()
    root.savePrefs()
  }


  function queuePaletteSync() {
    if (!root.paletteMode || !root.paletteSystemSync) return
    paletteSyncTimer.restart()
  }

  function runPaletteSync() {
    if (!root.paletteMode || !root.paletteSystemSync) return
    if (paletteSyncProc.running) { root.paletteSyncAgain = true; return }
    const n = Math.max(0, Math.min(root.manualPalettes.length - 1, root.manualPaletteIndex))
    paletteSyncProc.command = ["python3", root.paletteApplyScript,
                               JSON.stringify(root.manualPalettes[n])]
    paletteSyncProc.running = true
  }

  Timer {
    id: paletteSyncTimer
    interval: 400; repeat: false; running: false
    onTriggered: root.runPaletteSync()
  }

  Process {
    id: paletteSyncProc
    running: false
    stdout: SplitParser { onRead: line => console.log(line) }
    stderr: SplitParser { onRead: line => console.log("[palette]", line) }
    onRunningChanged: {
      if (running || !root.paletteSyncAgain) return
      root.paletteSyncAgain = false
      Qt.callLater(() => root.runPaletteSync())
    }
  }

  // ─── Apariencia del Dock (Ajustes → Configuración avanzada → Interfaz) ──


  readonly property int dockOpacityDefault: 100
  readonly property int dockBlurDefault: 0
  readonly property int dockFloatGap: 3
  readonly property int dockHeightMin: 85
  readonly property int dockHeightMax: 160
  readonly property int dockHeightDefault: 100
  property int dockHeightPercent: 100
  readonly property real dockHeightFactor: root.dockHeightPercent / 100
  property string dockMode: "panel"
  property int dockOpacity: 100
  property int dockBlur: 0
  property bool dockOutline: false
  readonly property bool dockFloating: root.dockMode === "pill"

  // ─── Forma del Dock (subestilos por modo) ───────────────────────
  readonly property var dockShapes: ["rounded", "squared"]
  property string dockPillShape: "rounded"
  property string dockPanelShape: "squared"
  readonly property string dockShape: root.dockFloating ? root.dockPillShape : root.dockPanelShape
  readonly property bool dockRounded: root.dockShape === "rounded"

  // ─── Animación de los iconos del Dock ───────────────────────────
  readonly property var dockAnimStyles: ["base", "magnify", "bounce", "wobble"]
  property string dockAnimPref: "base"
  readonly property string dockAnimStyle: root.cozy ? "base" : root.dockAnimPref

  function setDockAnimStyle(v) {
    const n = root.dockAnimStyles.indexOf(v) >= 0 ? v : root.dockAnimPref
    if (n === root.dockAnimPref) return
    root.dockAnimPref = n
    root.savePrefs()
  }

  function normDockShape(v, fallback) {
    return root.dockShapes.indexOf(v) >= 0 ? v : fallback
  }
  function setDockPillShape(v) {
    const n = root.normDockShape(v, root.dockPillShape)
    if (n === root.dockPillShape) return
    root.dockPillShape = n
    root.savePrefs()
  }
  function setDockPanelShape(v) {
    const n = root.normDockShape(v, root.dockPanelShape)
    if (n === root.dockPanelShape) return
    root.dockPanelShape = n
    root.savePrefs()
  }

  readonly property color dockBg: Qt.rgba(root.bg.r, root.bg.g, root.bg.b, root.dockOpacity / 100)

  function clampPercent(v, fallback) {
    const n = parseInt(v)
    if (isNaN(n)) return fallback
    return Math.max(0, Math.min(100, n))
  }
  function clampDockHeight(v, fallback) {
    const n = parseInt(v)
    if (isNaN(n)) return fallback
    return Math.max(root.dockHeightMin, Math.min(root.dockHeightMax, n))
  }
  function setDockHeightPercent(v) {
    const n = root.clampDockHeight(v, root.dockHeightPercent)
    if (n === root.dockHeightPercent) return
    root.dockHeightPercent = n
    root.savePrefs()
  }
  function setDockMode(m) {
    const v = (m === "pill") ? "pill" : "panel"
    if (v === root.dockMode) return
    root.dockMode = v
    root.savePrefs()
  }
  function setDockOpacity(v) {
    const n = root.clampPercent(v, root.dockOpacity)
    if (n === root.dockOpacity) return
    root.dockOpacity = n
    root.savePrefs()
  }
  function setDockOutline(on) {
    if (!!on === root.dockOutline) return
    root.dockOutline = !!on
    root.savePrefs()
  }
  function setDockBlur(v) {
    const n = root.clampPercent(v, root.dockBlur)
    if (n === root.dockBlur) return
    root.dockBlur = n
    root.savePrefs()
  }

  // ─── Modo Cristal (Ajustes → Barra) ─────────────────────────────


  readonly property int glassOpacityDefault: 70
  property bool glassModePref: false
  property int glassOpacity: 70
  property bool glassBlurPref: true


  readonly property int glassSeamDefault: 8
  property int glassSeamInset: 8


  readonly property bool glassAllowed: root.uiStyle === "soft" && !root.pillMode
  readonly property bool glassMode: root.glassModePref && root.glassAllowed
  readonly property bool glassBlurOn: root.glassMode && root.glassBlurPref && !root.shellPerf
  readonly property color glassBg: Qt.rgba(root.bg.r, root.bg.g, root.bg.b, root.glassOpacity / 100)
  // ── Controles "iOS" ──────────────────────────────────────────────


  // ── Popups flotantes en Modo Cristal ─────────────────────────────


  readonly property bool glassCtl: root.glassMode
  readonly property real glassCtlAlpha:   root.glassOpacity / 100 + (1 - root.glassOpacity / 100) * 0.45
  readonly property real glassCtlHiAlpha: root.glassOpacity / 100 + (1 - root.glassOpacity / 100) * 0.65

  readonly property color glassCtlBg: root.glassCtl ? root.withAlpha(root.bg, root.glassCtlAlpha) : root.bg

  readonly property color glassEdge:  Qt.rgba(1, 1, 1, root.bgIsDark ? 0.16 : 0.55)
  function withAlpha(c, a) {
    const x = (typeof c === "string") ? Qt.color(c) : c
    return Qt.rgba(x.r, x.g, x.b, Math.max(0, Math.min(1, a)))
  }

  readonly property color panelBg: root.glassMode ? root.glassBg : root.bg


  readonly property color islandBg: !root.glassMode ? root.bg
                                   : (root.islandsMode ? root.glassBg : "transparent")

  // ─── Ventanas flotantes y animaciones (Ajustes → Barra) ─────────


  property bool floatWindowsPref: false
  readonly property bool perfFloatsWindows: root.shellPerf && !root.floatWindowsPref && !root.glassMode
  readonly property bool sideIslands: root.islandsMode && root.barVertical
  readonly property bool floatWindows: (root.glassMode || root.floatWindowsPref || root.shellPerf || root.barModular || root.fusedIslands || root.fusedBar || root.sideIslands) && !root.pillMode && (!root.islandsMode || root.glassMode || root.barModular || root.fusedIslands || root.sideIslands)
  readonly property int windowGap: 6

  readonly property var windowAnimStyles: ["spring", "smooth", "zoom", "pop", "slide", "fade"]
  readonly property string windowAnimDefault: "spring"
  property string windowAnimStyle: "spring"

  function setFloatWindows(on) {
    if (!!on === root.floatWindowsPref) return
    root.floatWindowsPref = !!on
    root.savePrefs()
  }
  function setWindowAnimStyle(style) {
    const next = root.windowAnimStyles.indexOf(style) >= 0 ? style : root.windowAnimDefault
    if (next === root.windowAnimStyle) return
    root.windowAnimStyle = next
    root.savePrefs()
  }

  function setGlassMode(on) {
    if (!!on === root.glassModePref) return

    root.rebuildBar()
    root.glassModePref = !!on
    root.savePrefs()
  }
  function setGlassOpacity(v) {
    const n = Math.max(10, root.clampPercent(v, root.glassOpacity))
    if (n === root.glassOpacity) return
    root.glassOpacity = n
    root.savePrefs()
  }
  function setGlassSeamInset(v) {
    const n = Math.max(0, Math.min(24, parseInt(v)))
    if (isNaN(n) || n === root.glassSeamInset) return
    root.glassSeamInset = n
    root.savePrefs()
  }
  function setGlassBlur(on) {
    if (!!on === root.glassBlurPref) return
    root.glassBlurPref = !!on
    root.savePrefs()
  }

  // ─── Distribución de módulos de la barra (Ajustes → Barra → Módulos) ──
  readonly property var barModuleIds: ["power", "lang", "mpris", "notifications", "workspaces", "clock", "audio", "battery", "privacy", "taskbar", "tray", "menu"]
  readonly property var barSides: ["left", "center", "right"]

  readonly property var barLayoutDefault: ({
    left:   ["power", "lang", "mpris"],
    center: ["notifications", "workspaces", "clock"],
    right:  ["audio", "battery", "privacy", "taskbar", "tray", "menu"]
  })

  readonly property var barModeKeys: ["bar", "floating", "islands", "vertical"]
  readonly property string barModeKey: root.islandsMode ? "islands"
    : (root.barVertical ? "vertical" : (root.barFloating ? "floating" : "bar"))

  property var barLayoutsPref: root.cleanBarLayouts(null, null)
  readonly property var barLayoutPref: root.barLayoutsPref[root.barModeKey] ?? root.cleanBarLayout(null)

  function cleanBarLayouts(raw, legacy) {
    const out = {}
    for (let i = 0; i < root.barModeKeys.length; i++) {
      const k = root.barModeKeys[i]
      const src = (raw && typeof raw === "object" && raw[k] !== undefined) ? raw[k] : legacy
      out[k] = root.cleanBarLayout(src)
    }
    return out
  }

  function cleanBarLayout(raw) {
    const out = { left: [], center: [], right: [] }
    const src = (raw && typeof raw === "object") ? raw : root.barLayoutDefault
    const seen = {}
    for (let s = 0; s < root.barSides.length; s++) {
      const side = root.barSides[s]
      const list = Array.isArray(src[side]) ? src[side] : []
      for (let i = 0; i < list.length; i++) {
        const id = list[i]
        if (root.barModuleIds.indexOf(id) < 0 || seen[id] === true) continue
        seen[id] = true
        out[side].push(id)
      }
    }
    return out
  }

  function barModulesOf(side) {
    const list = root.barLayoutPref[side]
    return Array.isArray(list) ? list : []
  }

  function barSideOf(id) {
    for (let s = 0; s < root.barSides.length; s++)
      if (root.barModulesOf(root.barSides[s]).indexOf(id) >= 0) return root.barSides[s]
    return ""
  }

  readonly property bool barModulesEmpty:
    root.barModulesOf("left").length + root.barModulesOf("center").length + root.barModulesOf("right").length === 0

  function popupHostSide() {
    if (root.barModulesOf("center").length > 0) return "center"
    if (root.barModulesOf("left").length > 0) return "left"
    if (root.barModulesOf("right").length > 0) return "right"
    return ""
  }

  function popupAlign(id, fallback) {
    if (root.pillMode) return fallback
    let side = root.barSideOf(id)
    if (side === "") side = root.popupHostSide()
    if (side === "left") return "start"
    if (side === "right") return "end"
    return "center"
  }

  function popupIsland(id, fallback) {
    if (root.pillMode) return fallback
    const side = root.barSideOf(id)
    if (side !== "") return side
    const host = root.popupHostSide()
    return host !== "" ? host : fallback
  }

  function popupFloatsMid(id) {
    return !root.pillMode && id !== "" && root.barModulesEmpty
  }

  // ─── Plantillas de barra ───────────────────────────────────────
  property var barTemplatesPref: ({})

  readonly property var barTemplatesBuiltin: ({
    standard: { layout: root.barLayoutDefault },
    minimal: { layout: { left: [], center: ["workspaces", "clock"], right: ["audio", "tray", "menu"] } },
    clean:   { layout: { left: ["power"], center: ["workspaces"], right: ["clock", "audio", "battery", "tray", "menu"] } }
  })

  readonly property var barTemplateNames: Object.keys(root.barTemplatesPref)
  readonly property var barBuiltinNames: Object.keys(root.barTemplatesBuiltin)

  function cleanTemplateName(name) {
    return String(name ?? "").replace(/[\n\r\t]/g, " ").trim().slice(0, 32)
  }

  readonly property bool barTemplatesAvailable: root.islandsMode

  function barTemplateSnapshot() {
    return { layout: root.cleanBarLayout(root.barLayoutPref) }
  }

  function saveBarTemplate(name) {
    const n = root.cleanTemplateName(name)
    if (!root.barTemplatesAvailable || n === "" || root.barBuiltinNames.indexOf(n) >= 0) return false
    const next = Object.assign({}, root.barTemplatesPref)
    next[n] = root.barTemplateSnapshot()
    root.barTemplatesPref = next
    root.savePrefs()
    return true
  }

  function deleteBarTemplate(name) {
    if (!(name in root.barTemplatesPref)) return false
    const next = Object.assign({}, root.barTemplatesPref)
    delete next[name]
    root.barTemplatesPref = next
    root.savePrefs()
    return true
  }

  function loadBarTemplate(name) {
    if (!root.barTemplatesAvailable) return false
    const t = root.barTemplatesPref[name] ?? root.barTemplatesBuiltin[name]
    if (!t || t.layout === undefined) return false
    root.setBarLayout(t.layout)
    return true
  }

  function cleanBarTemplates(raw) {
    const out = {}
    if (!raw || typeof raw !== "object") return out
    const keys = Object.keys(raw)
    for (let i = 0; i < keys.length; i++) {
      const n = root.cleanTemplateName(keys[i])
      const t = raw[keys[i]]
      if (n === "" || !t || typeof t !== "object") continue
      out[n] = { layout: root.cleanBarLayout(t.layout) }
    }
    return out
  }

  function setBarLayout(next) {
    const n = Object.assign({}, root.barLayoutsPref)
    n[root.barModeKey] = root.cleanBarLayout(next)
    root.barLayoutsPref = n
    root.savePrefs()
  }

  function placeBarModule(id, side, index) {
    if (root.barModuleIds.indexOf(id) < 0) return
    const cur = root.cleanBarLayout(root.barLayoutPref)
    for (let s = 0; s < root.barSides.length; s++) {
      const k = cur[root.barSides[s]].indexOf(id)
      if (k >= 0) cur[root.barSides[s]].splice(k, 1)
    }
    if (root.barSides.indexOf(side) >= 0) {
      const list = cur[side]
      const at = (index === undefined || index < 0 || index > list.length) ? list.length : index
      list.splice(at, 0, id)
    }
    root.setBarLayout(cur)
  }

  function nudgeBarModule(id, delta) {
    const side = root.barSideOf(id)
    if (side === "") return
    const list = root.barModulesOf(side)
    const from = list.indexOf(id)
    const to = from + delta
    if (to < 0 || to >= list.length) return
    root.placeBarModule(id, side, to)
  }

  function resetBarLayout() { root.setBarLayout(null) }

  // ─── Persistencia de los niveles de UI ─────────────────────────
  readonly property string prefsDir: Quickshell.env("HOME") + "/.config/oozeshell"
  readonly property string prefsFile: prefsDir + "/ui.toml"
  readonly property string prefsLegacyFile: prefsDir + "/ui.json"

  function clampLevel(v) {
    const n = parseInt(v)
    return isNaN(n) ? 2 : Math.max(0, Math.min(4, n))
  }

  function savePrefs() {
    savePrefsProc.text = Toml.stringify({
      fontLevel: root.fontLevel, fontPercent: root.fontPercent, barLevel: root.barLevel, windowLevel: root.windowLevel,
      uiAnimationMode: root.uiAnimationMode,
      performance: root.performanceMode,
      performanceScope: root.performanceScope,
      lazyPanels: root.lazyPanels,
      barPosition: root.barPosition, barFloating: root.barFloatingPref,
      islands: root.islandsPref, fusedIslands: root.fusedIslandsPref, fusedBar: root.fusedBarPref, fusedOutline: root.fusedOutlinePref,
      barModular: root.barModularPref, barModularTranslucent: root.barModularTranslucentPref, barModularOutline: root.barModularOutlinePref, trayAdapt: root.trayAdaptPref, barMixed: root.barMixedPref, barTonal: root.barTonalPref, barTonalIntensity: root.barTonalIntensity, barMixedStyle: root.barMixedStyle,
      barHidden: root.barHiddenPref, barHiddenFrame: root.barHiddenFramePref, barRevealMode: root.barRevealMode,
      barBackend: root.barBackend,
      pillMode: root.pillModePref, pillAutoHide: root.pillAutoHidePref,
      pillTraySync: root.pillTraySyncPref,
      lightMode: root.lightMode, themeMode: root.themeMode, colorfulDepth: root.colorfulDepth, uiStyle: root.uiStyle, squared: root.squaredPref, pixelFont: root.pixelFontPref, softFont: root.softFontPref,
      cozyWarm: root.cozyWarm,
      launcherAttached: root.launcherAttached, terminal: root.terminalId,
      launcherBackend: root.launcherBackend, powermenuBackend: root.powermenuBackend,
      launcherImage: root.launcherShowImage, launcherSize: root.launcherSize,
      launcherParticles: root.launcherParticlesEnabled,
      launcherWallpaperLive: root.launcherWallpaperLiveEnabled,
      launcherCommandMode: root.launcherCommandMode,
      launcherLayout: root.launcherLayout, launcherRecents: root.launcherRecents, launcherDoubleClick: root.launcherDoubleClick, launcherFloating: root.launcherFloating, launcherCapsule: root.launcherCapsule, launcherImageGlow: root.launcherImageGlow,
      launcherImageSource: root.launcherImageSource, launcherImagePath: root.launcherImagePath, launcherImageFit: root.launcherImageFit, launcherImageX: root.launcherImageX, launcherImageY: root.launcherImageY, launcherImageZoom: root.launcherImageZoom,
      launcherParticleStyle: root.launcherParticleStyle, launcherParticleDensity: root.launcherParticleDensity,
      launcherParticlePattern: root.launcherParticlePattern,
      launcherEnterAnim: root.launcherEnterAnim, launcherGlowEnabled: root.launcherGlowEnabled, launcherBlur: root.launcherBlur,
      lockWallpaper: root.lockWallpaperMode, lockWallpaperPath: root.lockWallpaperPath,
      menuIconMode: root.menuIconMode, menuIconPath: root.menuIconPath,
      menuIconDarkPath: root.menuIconDarkPath, menuIconLightPath: root.menuIconLightPath,
      wallpaperDir: root.wallpaperDir, liveWallpaperDir: root.liveWallpaperDir,
      walls: root.wallsPrefs(),
      effects: root.effectsOn,
      mprisCompact: root.mprisCompact, taskbarCompact: root.taskbarCompact,
      mprisBarStyle: root.mprisBarStyle, mprisBarVStyle: root.mprisBarVStyle, mprisDashStyle: root.mprisDashStyle, mprisPopupStyle: root.mprisPopupStyle,
      barClockStyle: root.barClockStyle,
      workspaceStyle: root.workspaceStyle, workspaceShowName: root.workspaceShowName, workspaceNameAfter: root.workspaceNameAfter,
      barClock24h: root.barClock24h,
      barLayouts: root.barLayoutsPref,
      barTemplates: root.barTemplatesPref,
      dockEnabled: root.dockEnabled, batteryEnabled: root.batteryEnabled, batteryStyle: root.batteryStyle, batteryPercent: root.batteryPercent,
      dockPosition: root.dockPosition, dockAutoHide: root.dockAutoHide,
      pillScale: root.pillScalePercent, dockScale: root.dockScalePercent,
      settingsSize: root.settingsSize,
      settingsSideMode: root.settingsSideMode, settingsSide: root.settingsSide,
      dashboardLevel: root.dashboardLevel,
      dashHomeEnabled: root.dashHomeEnabled, dashHomeStyle: root.dashHomeStyle,
      dashBarHomeEnabled: root.dashBarHomeEnabled, dashBarHomeStyle: root.dashBarHomeStyle,
      dashHomeLabels: root.dashHomeLabels, dashHomeButtons: root.dashHomeButtonsPref, dashBarHomeLabels: root.dashBarHomeLabels, dashBarHomeButtons: root.dashBarHomeButtonsPref,
      dashPillHidden: root.dashPillHiddenPref, dashBarHidden: root.dashBarHiddenPref,
      dashPillCoveredShown: root.dashPillCoveredShownPref, dashBarCoveredShown: root.dashBarCoveredShownPref,
      defaultSchemeIndex: root.defaultSchemeIndex,
      dockMode: root.dockMode, dockOpacity: root.dockOpacity, dockBlur: root.dockBlur,
      dockOutline: root.dockOutline,
      dockPillShape: root.dockPillShape, dockPanelShape: root.dockPanelShape,
      dockAnim: root.dockAnimPref,
      dockHeight: root.dockHeightPercent,
      glassMode: root.glassModePref, glassOpacity: root.glassOpacity, glassBlur: root.glassBlurPref,
      glassSeam: root.glassSeamInset,
      floatWindows: root.floatWindowsPref, windowAnimStyle: root.windowAnimStyle,
      audioMonitorsCardEnabled: root.audioMonitorsCardEnabled,
      paletteMode: root.paletteMode, manualPaletteIndex: root.manualPaletteIndex,
      paletteSystemSync: root.paletteSystemSync,
      frameStyle: root.frameStyle, frameCurveRadius: root.frameCurveRadius,
      frameThickness: root.frameThickness
    })


    if (savePrefsProc.running) root.saveAgain = true
    else savePrefsProc.running = true
  }
  property bool saveAgain: false


  function setLevel(kind, v) {
    const n = root.clampLevel(v)
    if (kind === "font") { root.fontLevel = n; root.fontPercent = 0 }
    else if (kind === "bar") root.barLevel = n
    else if (kind === "window") root.windowLevel = n
    else return
    root.savePrefs()
  }


  function setInterfaceLevel(v) {
    const n = root.clampLevel(v)
    root.barLevel = n
    root.windowLevel = n
    root.savePrefs()
  }


  property bool barRebuilding: false

  Timer {
    id: rebuildTimer
    interval: 180
    repeat: false
    onTriggered: {
      root.barRebuilding = false


      Qt.callLater(function() { IslandState.refreshRequested() })
    }
  }

  function rebuildBar() {
    root.barRebuilding = true
    rebuildTimer.restart()
  }


  property bool wallpaperChanging: false

  function setBarPosition(pos) {
    const valid = ["top", "bottom", "left", "right"]
    const next = valid.indexOf(pos) >= 0 ? pos : "top"
    if (next === root.barPosition) return
    root.rebuildBar()
    root.barPosition = next
    root.savePrefs()
  }

  function setIslandsEnabled(on) {
    if (!!on === root.islandsPref) return
    root.rebuildBar()
    root.islandsPref = !!on

    if (on) root.fusedBarPref = false
    if (on && root.pillModePref) root.pillModePref = false
    root.savePrefs()
  }

  function setFusedIslands(on) {
    if (!!on === root.fusedIslandsPref) return
    if (on && !root.islandsPref) root.setIslandsEnabled(true)
    else root.rebuildBar()
    root.fusedIslandsPref = !!on
    root.savePrefs()
  }

  function setFusedBar(on) {
    if (!!on === root.fusedBarPref) return
    root.rebuildBar()
    root.fusedBarPref = !!on
    if (on) {
      root.islandsPref = false
      root.barFloatingPref = false
    }
    root.savePrefs()
  }

  function setFusedOutline(on) {
    if (!!on === root.fusedOutlinePref) return
    root.fusedOutlinePref = !!on
    root.savePrefs()
  }

  function setPillModeEnabled(on) {
    if (!!on === root.pillModePref) return
    root.rebuildBar()
    root.pillModePref = !!on

    if (on && root.islandsPref) root.islandsPref = false
    if (!on) AppState.closeDashboard()
    root.savePrefs()
  }

  function setPillAutoHide(on) {
    if (!!on === root.pillAutoHidePref) return
    root.pillAutoHidePref = !!on
    AppState.pillAutoHide = root.pillAutoHidePref
    root.savePrefs()
  }

  function setPillTraySync(on) {
    if (!!on === root.pillTraySyncPref) return
    root.pillTraySyncPref = !!on
    AppState.pillTraySync = root.pillTraySyncPref
    root.savePrefs()
  }

  function setBarHidden(on) {
    if (!!on === root.barHiddenPref) return
    console.log("Theme: barHidden ->", !!on)
    root.rebuildBar()
    root.barHiddenPref = !!on
    root.savePrefs()
  }

  function setBarHiddenFrame(on) {
    if (!!on === root.barHiddenFramePref) return
    root.barHiddenFramePref = !!on
    root.savePrefs()
  }

  // ─── Mostrar barra oculta (hide-show) ───────────────────────────
  function setBarRevealMode(mode) {
    const next = mode === "click" ? "click" : "hover"
    if (next === root.barRevealMode) return
    root.barRevealMode = next
    peekDwellTimer.stop()
    root.savePrefs()
  }

  function requestBarPeek(kind) {
    if (!root.barHidden || root.barPeek) return
    if (kind === "hover" && root.barRevealMode !== "hover") return
    root.barPeek = true
  }

  function edgeHover(on) {
    if (on && root.barRevealMode === "hover") peekDwellTimer.restart()
    else peekDwellTimer.stop()
  }

  function setBarHold(key, on) {
    if (!!root.barHoldMap[key] === !!on) return
    const m = Object.assign({}, root.barHoldMap)
    if (on) m[key] = true
    else delete m[key]
    root.barHoldMap = m
  }

  function peekCheck() {
    if (root.barPeek && !root.barHeld) root.barPeek = false
  }

  Timer { id: peekDwellTimer; interval: 140; repeat: false; onTriggered: root.requestBarPeek("hover") }
  Timer { id: peekGraceTimer; interval: 1400; repeat: false; onTriggered: root.peekCheck() }
  Timer { id: peekLeaveTimer; interval: 650; repeat: false; onTriggered: root.peekCheck() }

  onBarPeekChanged: {
    if (root.barPeek) {
      if (!root.barHeld) peekGraceTimer.restart()
    } else {
      peekGraceTimer.stop()
      peekLeaveTimer.stop()
      root.barHoldMap = ({})
    }
  }
  onBarHeldChanged: {
    if (!root.barPeek) return
    if (root.barHeld) { peekGraceTimer.stop(); peekLeaveTimer.stop() }
    else peekLeaveTimer.restart()
  }
  onBarHiddenChanged: { if (!root.barHidden) root.barPeek = false }

  function setBarFloating(on) {
    if (!!on === root.barFloatingPref) return
    root.rebuildBar()
    root.barFloatingPref = !!on
    if (on) root.fusedBarPref = false
    root.savePrefs()
  }

  function resetLevels() {
    root.fontPercent = 0
    root.fontLevel = 2
    root.barLevel = 2
    root.windowLevel = 2
    root.savePrefs()
  }

  Process {
    id: loadPrefsProc
    command: ["bash", "-c", "cat '" + root.prefsFile + "' 2>/dev/null || cat '" + root.prefsLegacyFile + "' 2>/dev/null"]
    running: true
    property string buffer: ""
    stdout: SplitParser { onRead: line => loadPrefsProc.buffer += line + "\n" }
    onRunningChanged: {
      if (running) return
      const raw = loadPrefsProc.buffer.trim()
      loadPrefsProc.buffer = ""
      if (raw === "") return
      try {
        const j = Toml.parseAny(raw)
        root.fontLevel   = root.clampLevel(j.fontLevel ?? 2)
        root.fontPercent = (j.fontPercent ?? 0) > 0 ? root.clampFontPercent(j.fontPercent) : 0
        root.barLevel    = root.clampLevel(j.barLevel ?? 2)
        root.windowLevel = root.clampLevel(j.windowLevel ?? 2)
        root.uiAnimationMode = ["normal", "minimal", "off"].indexOf(j.uiAnimationMode) >= 0 ? j.uiAnimationMode : "normal"
        root.performanceMode = j.performance === true
        root.lazyPanels = j.lazyPanels === true
        root.performanceScope = ["both", "shell", "compositor"].indexOf(j.performanceScope) >= 0 ? j.performanceScope : "both"
        root.barPosition = ["top", "bottom", "left", "right"].indexOf(j.barPosition) >= 0
                           ? j.barPosition : "top"
        root.barFloatingPref = j.barFloating === true
        root.islandsPref = j.islands === true
        root.fusedIslandsPref = j.fusedIslands === true
        root.fusedBarPref = j.fusedBar === true && j.islands !== true && j.barFloating !== true
        root.fusedOutlinePref = j.fusedOutline !== false
        root.barModularPref = j.barModular === true
        root.barModularTranslucentPref = j.barModularTranslucent === true
        root.barModularOutlinePref = j.barModularOutline === true
        root.trayAdaptPref = j.trayAdapt !== false
        root.barTonalPref = j.barTonal === true
        root.barMixedPref = j.barMixed === true && !root.barTonalPref
        root.barMixedStyle = ["islands", "modules", "gradient", "lines"].indexOf(j.barMixedStyle) >= 0 ? j.barMixedStyle : "islands"
        if (root.barTonalPref && root.barMixedStyle === "gradient") root.barMixedStyle = "islands"
        root.barTonalIntensity = Math.max(10, Math.min(100, Math.round(Number(j.barTonalIntensity)) || 70))
        root.barHiddenPref = j.barHidden === true
        root.barHiddenFramePref = j.barHiddenFrame !== false
        root.barRevealMode = j.barRevealMode === "click" ? "click" : "hover"
        root.barBackend = j.barBackend === "waybar" ? "waybar" : "ooze"
        root.pillModePref = j.pillMode === true
        root.pillAutoHidePref = j.pillAutoHide === true
        root.pillTraySyncPref = j.pillTraySync === true
        AppState.pillAutoHide = root.pillAutoHidePref
        AppState.pillTraySync = root.pillTraySyncPref

        root.uiStyle = j.uiStyle === "cozy" ? "cozy" : "soft"
        root.squaredPref = j.squared === true
        root.cozyWarm = Math.max(0, Math.min(100, parseInt(j.cozyWarm ?? 30) || 0))
        root.pixelFontPref = typeof j.pixelFont === "string" ? j.pixelFont : ""
        root.softFontPref = typeof j.softFont === "string" ? j.softFont : ""
        root.themeMode = ["dark", "light", "colorful"].indexOf(j.themeMode) >= 0
          ? j.themeMode : (j.lightMode === true ? "light" : "dark")
        root.colorfulDepth = Math.max(0, Math.min(100, parseInt(j.colorfulDepth ?? 50) || 0))
        root.launcherAttached = j.launcherAttached !== false
        root.launcherBackend = j.launcherBackend === "rofi" ? "rofi" : "quickshell"
        root.powermenuBackend = j.powermenuBackend === "rofi" ? "rofi" : "quickshell"
        root.effectsOn = j.effects !== false
        root.mprisCompact = j.mprisCompact === true
        root.mprisBarStyle = root.mprisBarStyles.indexOf(j.mprisBarStyle) >= 0 ? j.mprisBarStyle : "classic"
        root.mprisBarVStyle = root.mprisBarVStyles.indexOf(j.mprisBarVStyle) >= 0 ? j.mprisBarVStyle : "cover"
        root.mprisDashStyle = root.mprisDashStyles.indexOf(j.mprisDashStyle) >= 0 ? j.mprisDashStyle : "default"
        root.mprisPopupStyle = root.mprisPopupStyles.indexOf(j.mprisPopupStyle) >= 0 ? j.mprisPopupStyle : "default"
        root.taskbarCompact = j.taskbarCompact === true
        root.barClockStyle = root.barClockStyles.indexOf(j.barClockStyle) >= 0 ? j.barClockStyle : "classic"
        root.workspaceStyle = root.workspaceStyles.indexOf(j.workspaceStyle) >= 0 ? j.workspaceStyle : "dots"
        root.workspaceShowName = j.workspaceShowName !== false
        root.workspaceNameAfter = j.workspaceNameAfter === true
        root.barClock24h = typeof j.barClock24h === "boolean" ? j.barClock24h : j.barClockStyle !== "ampm"
        root.barLayoutsPref = root.cleanBarLayouts(j.barLayouts, j.barLayout)
        root.barTemplatesPref = root.cleanBarTemplates(j.barTemplates)
        root.launcherShowImage = j.launcherImage !== false
        root.launcherSize = Math.max(0, Math.min(2, parseInt(j.launcherSize ?? 1) || 0))
        root.launcherParticlesEnabled = j.launcherParticles !== false
        root.launcherWallpaperLiveEnabled = j.launcherWallpaperLive !== false
        root.launcherCommandMode = j.launcherCommandMode !== false
        root.launcherLayout = ["split", "frosted", "detail", "grid", "deck", "orbit"].indexOf(j.launcherLayout) >= 0 ? j.launcherLayout : "split"
        root.launcherRecents = j.launcherRecents !== false
        root.launcherDoubleClick = j.launcherDoubleClick === true
        root.launcherFloating = j.launcherFloating === true
        root.launcherCapsule = j.launcherCapsule !== false
        root.launcherImageGlow = j.launcherImageGlow === true
        root.launcherImageSource = j.launcherImageSource === "custom" ? "custom" : "wallpaper"
        root.launcherImagePath = typeof j.launcherImagePath === "string" ? j.launcherImagePath : ""
        root.launcherImageFit = ["crop", "fit", "stretch"].indexOf(j.launcherImageFit) >= 0 ? j.launcherImageFit : "crop"
        root.launcherImageX = Math.max(0, Math.min(100, parseInt(j.launcherImageX ?? 50)))
        root.launcherImageY = Math.max(0, Math.min(100, parseInt(j.launcherImageY ?? 50)))
        root.launcherImageZoom = Math.max(100, Math.min(300, parseInt(j.launcherImageZoom ?? 100)))
        root.launcherParticleStyle = ["dust", "stars", "snow", "fireflies"].indexOf(j.launcherParticleStyle) >= 0 ? j.launcherParticleStyle : "dust"
        root.launcherParticleDensity = Math.max(0, Math.min(2, parseInt(j.launcherParticleDensity ?? 1) || 0))
        root.launcherParticlePattern = ["even", "random", "cascade"].indexOf(j.launcherParticlePattern) >= 0 ? j.launcherParticlePattern : "even"
        root.launcherEnterAnim = ["slide", "fade", "zoom", "none"].indexOf(j.launcherEnterAnim) >= 0 ? j.launcherEnterAnim : "slide"
        root.launcherGlowEnabled = j.launcherGlowEnabled !== false
        root.launcherBlur = Math.max(0, Math.min(100, parseInt(j.launcherBlur ?? 100) || 0))
        root.lockWallpaperMode = j.lockWallpaper === "custom" ? "custom" : "auto"
        root.lockWallpaperPath = typeof j.lockWallpaperPath === "string" ? j.lockWallpaperPath : ""
        root.menuIconMode = ["distro", "single", "pair"].indexOf(j.menuIconMode) >= 0 ? j.menuIconMode : "distro"
        root.menuIconPath = typeof j.menuIconPath === "string" ? root.cleanDirPref(j.menuIconPath) : ""
        root.menuIconDarkPath = typeof j.menuIconDarkPath === "string" ? root.cleanDirPref(j.menuIconDarkPath) : ""
        root.menuIconLightPath = typeof j.menuIconLightPath === "string" ? root.cleanDirPref(j.menuIconLightPath) : ""
        root.wallpaperDir = typeof j.wallpaperDir === "string" ? root.cleanDirPref(j.wallpaperDir) : ""
        root.liveWallpaperDir = typeof j.liveWallpaperDir === "string" ? root.cleanDirPref(j.liveWallpaperDir) : ""
        root.loadWallsPrefs(j.walls)
        root.wallsPrefsLoaded()
        root.terminalId = (typeof j.terminal === "string" && j.terminal !== "") ? j.terminal : "foot"
        root.dockEnabled = j.dockEnabled === true
        root.batteryEnabled = j.batteryEnabled !== false
        root.batteryStyle = root.batteryStyles.indexOf(j.batteryStyle) >= 0 ? j.batteryStyle : "compact"
        root.batteryPercent = j.batteryPercent !== false
        root.dockPosition = ["top", "bottom"].indexOf(j.dockPosition) >= 0 ? j.dockPosition : "bottom"
        root.dockAutoHide = j.dockAutoHide === true
        root.pillScalePercent = root.clampOwnScale(j.pillScale ?? root.pillScaleDefault, root.pillScaleDefault)
        root.dockScalePercent = root.clampOwnScale(j.dockScale ?? root.dockScaleDefault, root.dockScaleDefault)
        root.settingsSize = root.clampSettingsSize(j.settingsSize ?? root.settingsSizeDefault, root.settingsSizeDefault)
        root.settingsSideMode = j.settingsSideMode === true
        root.settingsSide = j.settingsSide === "left" ? "left" : "right"
        root.dashboardLevel = Math.max(0, Math.min(4, parseInt(j.dashboardLevel ?? 0) || 0))
        root.dashHomeEnabled = j.dashHomeEnabled !== false
        root.dashHomeStyle = root.dashHomeStyles.indexOf(j.dashHomeStyle) >= 0 ? j.dashHomeStyle : "profile"
        root.dashBarHomeEnabled = j.dashBarHomeEnabled !== false
        root.dashBarHomeStyle = root.dashBarHomeStyles.indexOf(j.dashBarHomeStyle) >= 0 ? j.dashBarHomeStyle : "control"
        root.dashHomeLabels = j.dashHomeLabels !== false
        if (typeof j.dashHomeButtons === "string") root.dashHomeButtonsPref = j.dashHomeButtons
        root.dashBarHomeLabels = j.dashBarHomeLabels !== undefined ? j.dashBarHomeLabels !== false : j.dashHomeLabels !== false
        if (typeof j.dashBarHomeButtons === "string") root.dashBarHomeButtonsPref = j.dashBarHomeButtons
        else if (typeof j.dashHomeButtons === "string") root.dashBarHomeButtonsPref = j.dashHomeButtons
        if (typeof j.dashPillHidden === "string") root.dashPillHiddenPref = j.dashPillHidden
        if (typeof j.dashBarHidden === "string") root.dashBarHiddenPref = j.dashBarHidden
        if (typeof j.dashPillCoveredShown === "string") root.dashPillCoveredShownPref = j.dashPillCoveredShown
        if (typeof j.dashBarCoveredShown === "string") root.dashBarCoveredShownPref = j.dashBarCoveredShown
        root.defaultSchemeIndex = Math.max(0, Math.min(root.schemes.length - 1,
          parseInt(j.defaultSchemeIndex ?? 0) || 0))
        root.audioMonitorsCardEnabled = j.audioMonitorsCardEnabled !== false
        root.manualPaletteIndex = Math.max(0, Math.min(root.manualPalettes.length - 1,
          parseInt(j.manualPaletteIndex ?? 0) || 0))
        root.paletteSystemSync = j.paletteSystemSync !== false
        root.paletteMode = j.paletteMode === true
        root.frameStyle = (j.frameStyle === "curved") ? "curved" : "corners"
        root.frameCurveRadius = root.clampFrameCurveRadius(j.frameCurveRadius ?? 28)
        root.frameThickness = root.clampFrameThickness(j.frameThickness ?? 3)


        if (root.paletteMode) root.applyManualPalette(root.manualPaletteIndex)
        root.dockMode    = j.dockMode === "pill" ? "pill" : "panel"
        root.dockOpacity = root.clampPercent(j.dockOpacity ?? root.dockOpacityDefault, root.dockOpacityDefault)
        root.dockBlur    = root.clampPercent(j.dockBlur    ?? root.dockBlurDefault,    root.dockBlurDefault)
        root.dockOutline = j.dockOutline === true
        root.dockPillShape  = root.normDockShape(j.dockPillShape,  "rounded")
        root.dockPanelShape = root.normDockShape(j.dockPanelShape, "squared")
        root.dockAnimPref   = root.dockAnimStyles.indexOf(j.dockAnim) >= 0 ? j.dockAnim : "base"
        root.dockHeightPercent = root.clampDockHeight(j.dockHeight ?? root.dockHeightDefault, root.dockHeightDefault)
        root.glassModePref = j.glassMode === true
        root.glassOpacity  = Math.max(10, root.clampPercent(j.glassOpacity ?? root.glassOpacityDefault, root.glassOpacityDefault))
        root.glassBlurPref = j.glassBlur !== false
        { const sv = parseInt(j.glassSeam); root.glassSeamInset = isNaN(sv) ? root.glassSeamDefault : Math.max(0, Math.min(24, sv)) }
        root.floatWindowsPref = j.floatWindows === true
        root.windowAnimStyle = root.windowAnimStyles.indexOf(j.windowAnimStyle) >= 0 ? j.windowAnimStyle : root.windowAnimDefault
        if (Toml.isJson(raw)) root.savePrefs()
      } catch (e) {
        console.log("Theme: error leyendo ui.toml:", e)
      }
    }
  }

  Process {
    id: savePrefsProc
    property string text: ""


    command: ["bash", "-c",
      "mkdir -p '" + root.prefsDir + "' && cat > '" + root.prefsFile + ".tmp' << 'OOZE_EOF'\n" + text + "OOZE_EOF\n" +
      "mv -f '" + root.prefsFile + ".tmp' '" + root.prefsFile + "' && { [ -f '" + root.prefsLegacyFile + "' ] && mv -f '" + root.prefsLegacyFile + "' '" + root.prefsLegacyFile + ".bak'; true; }"]
    running: false
    onRunningChanged: {
      if (running || !root.saveAgain) return
      root.saveAgain = false
      Qt.callLater(() => { savePrefsProc.running = true })
    }
  }

  // ─── Caché de colores (la paleta de matugen) ───────────────────


  readonly property string colorsFile: Quickshell.env("HOME") + "/.cache/oozeshell/colors.json"
  property string lastRaw: ""


  signal colorsLoaded()


  function reload() { colorsView.reload() }

  FileView {
    id: colorsView
    path: root.colorsFile

    watchChanges: true
    onFileChanged: colorsView.reload()
    onLoaded: root.readColors(colorsView.text())
    onLoadFailed: root.colorsLoaded()
  }

  function readColors(text) {
    const raw = (text || "").trim()


    if (raw !== "" && raw !== root.lastRaw) {
      if (root.paletteMode) root.lastRaw = raw
      else root.applyPalette(raw)
    }
    root.colorsLoaded()
  }


  function applyPalette(raw) {
    try {
      const c = JSON.parse(raw).colors


      const isLight = root.themeMode === "light"
      const isColorful = root.themeMode === "colorful"
      const m = isLight ? "light" : "dark"
      const p = k => c[k]?.[m]?.color
      const sf = col => isLight ? root.soften(col) : col
      const pal = isColorful ? root.colorfulPalette(c) : {
        bg:          sf(p("surface") ?? p("background") ?? root.bg),
        surface:     sf(p("surface_container") ?? root.surfaceBase),
        surfaceHigh: sf(p("surface_container_high") ?? root.surfaceHighBase),
        primary:     p("primary") ?? root.primary,
        textOnPrimary: p("on_primary") ?? root.textOnPrimary,
        text:        p("on_surface") ?? p("on_background") ?? root.text,
        subtext:     p("secondary") ?? root.subtext,
        error:       p("error") ?? root.error,
        textOnError: p("on_error") ?? root.textOnError,
        primaryContainer:       p("primary_container") ?? root.primaryContainer,
        textOnPrimaryContainer: p("on_primary_container") ?? root.textOnPrimaryContainer,
        outline:     p("outline") ?? root.outline
      }

      const f = root.cozy ? root.cozify(pal, !isLight) : pal
      root.bg                     = f.bg
      root.surfaceBase            = f.surface
      root.surfaceHighBase        = f.surfaceHigh
      root.primary                = f.primary
      root.textOnPrimary          = f.textOnPrimary
      root.text                   = f.text
      root.subtext                = f.subtext
      root.error                  = f.error
      root.textOnError            = f.textOnError
      root.primaryContainer       = f.primaryContainer
      root.secondaryRaw           = !isColorful && p("secondary_container") ? Qt.color(sf(p("secondary_container"))) : "transparent"
      root.textOnPrimaryContainer = f.textOnPrimaryContainer
      root.outline                = f.outline
      root.lastRaw = raw
    } catch (e) {
      console.log("Theme: error leyendo matugen:", e)
    }
  }

}
