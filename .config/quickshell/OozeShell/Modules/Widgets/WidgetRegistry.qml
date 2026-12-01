// WidgetRegistry — EL ANEXADOR. Único lugar donde se da de alta un tipo de widget.

pragma Singleton
import Quickshell
import QtQuick

Singleton {
  id: root

  readonly property var appearanceKeys: ["background", "card", "bgOpacity", "blur", "darkText", "textShadow", "fontFamily", "border", "radius", "colorBg", "colorAccent", "colorText", "colorBorder"]

  readonly property var colorTypes: ["clock", "sysinfo", "audiovisualizer", "mpris", "weather", "pomodoro"]
  readonly property var colorDefaults: ({ colorBg: "", colorAccent: "", colorText: "", colorBorder: "" })
  readonly property var colorPickers: ({ colorBg: "color", colorAccent: "color", colorText: "color", colorBorder: "color" })

  readonly property var types: root.raw.map(t => root.colorTypes.indexOf(t.id) < 0 ? t : Object.assign({}, t, {
    defaults: Object.assign({}, t.defaults, root.colorDefaults),
    pickers: Object.assign({}, t.pickers ?? {}, root.colorPickers)
  }))

  readonly property var raw: [
    {
      id: "clock", title: "Reloj",
      source: "clock/ClockWidget.qml",
      styles: ["digital", "minimal", "analog", "hybrid", "vertical", "weather", "weathermini", "serif", "serifday", "serifstack", "serifcal", "serifshadow", "pixel", "floral", "stack", "stacked", "stackcard", "stackorbit", "stackpills", "thinstack", "orbit", "ghost", "drip", "tilt", "flip", "flipdigits", "thin", "gradient", "island", "pixeldigits", "cloud", "wavecard"],
      size: [260, 120],
      styleSizes: { minimal: [240, 100], analog: [200, 200], hybrid: [380, 170], vertical: [130, 240],
                    weather: [380, 150], weathermini: [250, 84],
                    serif: [480, 200], serifday: [440, 250], serifstack: [200, 225], serifcal: [450, 200], serifshadow: [470, 225],
                    pixel: [470, 210], floral: [470, 210],
                    stack: [430, 380], stacked: [430, 380], stackcard: [360, 300], stackorbit: [380, 300], stackpills: [340, 260], thinstack: [260, 200], orbit: [380, 170], ghost: [400, 300], drip: [400, 190],
                    tilt: [400, 170], flip: [320, 170], flipdigits: [340, 160], thin: [380, 150], gradient: [340, 130],
                    island: [300, 100], pixeldigits: [360, 130], cloud: [330, 170], wavecard: [300, 140] },
      styleDefaults: { serif: { background: false }, serifday: { background: false },
                       serifstack: { background: false }, serifcal: { background: false }, serifshadow: { background: false },
                       pixel: { background: true, bgOpacity: 88 }, floral: { background: true, bgOpacity: 88 },
                       stackorbit: { background: false }, stackpills: { background: false } },
      defaults: { seconds: false, hour24: true, date: true, city: "", fahrenheit: false, refreshMin: 20,
                  background: true, bgOpacity: 60, blur: 40, border: false, textShadow: true, darkText: false, fontFamily: "" },
      ranges: { refreshMin: [10, 180, 5], bgOpacity: [0, 100, 5], blur: [0, 100, 5] },
      styleOptions: { city: ["weather", "weathermini"], fahrenheit: ["weather", "weathermini"],
                      refreshMin: ["weather", "weathermini"],
                      seconds: ["digital", "minimal", "hybrid", "vertical", "weather", "weathermini", "serif", "serifday", "serifstack", "serifcal", "serifshadow", "pixel", "floral", "orbit", "ghost", "thin", "island"],
                      date: ["digital", "analog", "hybrid", "vertical", "weather", "serifday", "serifstack", "serifcal", "serifshadow", "pixel", "floral", "stack", "stacked", "stackcard", "stackorbit", "stackpills", "thinstack", "orbit", "ghost", "drip", "tilt", "flip", "flipdigits", "thin", "gradient", "island", "pixeldigits", "cloud", "wavecard"],
                      textShadow: ["serif", "serifday", "serifstack", "serifcal"],
                      darkText: ["serif", "serifday", "serifstack", "serifcal", "serifshadow"],
                      fontFamily: ["serif", "serifday", "serifstack", "serifcal", "serifshadow", "pixel", "floral", "stacked", "stackcard", "stackorbit", "stackpills"] },
      pickers: { fontFamily: "font" },
      needsNative: false
    },
    {
      id: "sysinfo", title: "Sistema (CPU · RAM · GPU)",
      source: "sysinfo/SysInfoWidget.qml",
      styles: ["bars", "rings", "graph", "compact", "minimal", "cat", "checker", "tech", "drip", "ringlist"],
      size: [260, 150],
      styleSizes: { rings: [360, 170], graph: [320, 180], compact: [340, 76], minimal: [240, 54],
                    cat: [420, 180], checker: [480, 130], tech: [480, 120], drip: [480, 160], ringlist: [420, 170] },
      defaults: { intervalMs: 1000, card: true, bgOpacity: 72, blur: 40, border: false },
      ranges: { intervalMs: [250, 10000, 250], bgOpacity: [0, 100, 5], blur: [0, 100, 5] },
      needsNative: false
    },
    {
      id: "audiovisualizer", title: "Visualizador de audio",
      source: "audiovisualizer/AudioVisualizerWidget.qml",
      styles: ["bars", "mirror", "wave", "circular", "dots", "ribbon", "pulse", "player", "glass", "tech", "drip", "cat"],
      size: [320, 120],
      styleSizes: { circular: [220, 220], wave: [320, 110], dots: [300, 120], ribbon: [340, 120],
                    pulse: [220, 220], player: [380, 132],
                    glass: [380, 110], tech: [400, 120], drip: [400, 140], cat: [380, 130] },
      styleDefaults: { glass: { cover: true, title: true }, tech: { cover: true, title: true },
                       drip: { cover: true, title: true }, cat: { cover: true, title: true } },
      defaults: { cover: false, title: false, onlyWhenPlaying: true, background: false, bgOpacity: 50, blur: 40,
                  border: false },
      ranges: { bgOpacity: [0, 100, 5], blur: [0, 100, 5] },
      styleOptions: { cover: ["bars", "mirror", "wave", "circular", "dots", "ribbon", "pulse", "glass", "tech", "drip", "cat"],
                      title: ["bars", "mirror", "wave", "circular", "dots", "ribbon", "pulse", "glass", "tech", "drip", "cat"],
                      background: ["bars", "mirror", "wave", "circular", "dots", "ribbon", "pulse"] },
      needsNative: false
    },
    {
      id: "mpris", title: "Reproductor (MPRIS)",
      source: "mpris/MprisWidget.qml",
      styles: ["drip", "circle", "tech", "heart", "bigtime", "spectrum", "ring", "chip"],
      size: [440, 130],
      styleSizes: { drip: [460, 150], circle: [440, 120], tech: [460, 130], heart: [440, 120],
                    bigtime: [460, 120], spectrum: [460, 120], ring: [440, 120], chip: [440, 120] },
      defaults: { bgOpacity: 72, blur: 40, border: false },
      ranges: { bgOpacity: [0, 100, 5], blur: [0, 100, 5] },
      needsNative: false
    },
    {
      id: "imageframe", title: "Marco de imagen",
      source: "imageframe/ImageFrameWidget.qml",
      styles: ["fit", "fill", "blur", "circle", "polaroid", "gallery", "strip"],
      size: [300, 220],
      styleSizes: { circle: [220, 220], polaroid: [260, 300], gallery: [320, 220], strip: [340, 220] },
      defaults: { source: "", intervalSec: 60, shuffle: true, radius: 14, caption: false, counter: true,
                  border: false },
      ranges: { intervalSec: [0, 3600, 5], radius: [0, 80, 2] },
      styleOptions: { caption: ["polaroid", "gallery"], counter: ["gallery"],
                      radius: ["fit", "fill", "blur", "gallery", "strip"] },
      pickers: { source: "image" },
      needsNative: false
    },
    {
      id: "weather", title: "Clima",
      source: "weather/WeatherWidget.qml",
      styles: ["compact", "card", "forecast", "minimal"],
      size: [260, 150],
      styleSizes: { compact: [200, 90], forecast: [460, 230], minimal: [150, 60] },
      defaults: { city: "", fahrenheit: false, refreshMin: 20, background: true, bgOpacity: 60, blur: 40,
                  border: false },
      ranges: { refreshMin: [10, 180, 5], bgOpacity: [0, 100, 5], blur: [0, 100, 5] },
      needsNative: false
    },
    {
      id: "pomodoro", title: "Pomodoro",
      source: "pomodoro/PomodoroWidget.qml",
      styles: ["ring", "minimal", "bar", "dots", "tomato", "capsule"],
      size: [240, 240],
      styleSizes: { minimal: [250, 110], bar: [320, 130], dots: [270, 170], tomato: [220, 270], capsule: [360, 100] },
      defaults: { focusMin: 25, shortMin: 5, longMin: 15, rounds: 4, autoNext: false,
                  notify: true, sound: true, volume: 100, soundFile: "", background: true, bgOpacity: 60, blur: 40, border: false },
      ranges: { focusMin: [1, 180, 1], shortMin: [1, 60, 1], longMin: [1, 120, 1], rounds: [1, 12, 1],
                volume: [0, 100, 5], bgOpacity: [0, 100, 5], blur: [0, 100, 5] },
      needsNative: false
    }
  ]

  function get(type) { return root.types.find(t => t.id === type) ?? null }
  function has(type) { return root.get(type) !== null }

  function sizeFor(type, style) {
    const t = root.get(type)
    if (!t) return [200, 120]
    return (t.styleSizes && t.styleSizes[style]) ? t.styleSizes[style] : t.size
  }

  function optionsFor(type, style) {
    const t = root.get(type)
    if (!t) return ({})
    const sd = (t.styleDefaults && t.styleDefaults[style]) ? t.styleDefaults[style] : ({})
    return Object.assign({}, t.defaults, sd)
  }

  function styleDefaultKeys(type) {
    const t = root.get(type)
    const keys = []
    if (!t || !t.styleDefaults) return keys
    for (const st in t.styleDefaults)
      for (const k in t.styleDefaults[st]) if (keys.indexOf(k) < 0) keys.push(k)
    return keys
  }

  function optionVisible(type, style, key) {
    const t = root.get(type)
    if (!t || !t.styleOptions || !t.styleOptions[key]) return true
    return t.styleOptions[key].indexOf(style) >= 0
  }
}
