// PixelEdge

import QtQuick
import "Tone.js" as Tone

Canvas {
  id: px

  // ─── Entradas ───
  property bool mirror: false
  property int cell: 5
  property int seed: 7
  property color tone: "#ff9ccb"
  property real bodyTop: 0
  property real bodyH: 100
  property real big: 30
  property real small: 15

  readonly property var pal: Tone.palette(px.tone)
  readonly property int ext: Math.ceil(px.big / px.cell)

  onPalChanged: px.requestPaint()
  onWidthChanged: px.requestPaint()
  onHeightChanged: px.requestPaint()
  onCellChanged: px.requestPaint()
  onBodyTopChanged: px.requestPaint()
  onBodyHChanged: px.requestPaint()
  onBigChanged: px.requestPaint()

  // ─── Dibujo ───
  onPaint: {
    const c = px.getContext("2d")
    c.reset()
    const col = Tone.css
    const total = Math.floor(px.width / px.cell)
    const ext = px.ext
    const cols = total - ext
    const rows = Math.floor(px.height / px.cell)
    const top = px.mirror ? px.small : px.big
    const bottom = px.mirror ? px.big : px.small

    const hash = (a, b) => Math.abs(((a + 1) * 73856093) ^ ((b + 1) * 19349663) ^ (px.seed * 83492791)) % 1000 / 1000

    const edgeOffset = ty => {
      if (ty < top) return top - ty
      if (ty > px.bodyH - bottom) return bottom - (px.bodyH - ty)
      return 0
    }

    for (let y = 0; y < rows; y++) {
      const t0 = y * px.cell - px.bodyTop
      const t1 = (y + 1) * px.cell - px.bodyTop
      if (t1 < 0 || t0 > px.bodyH) continue
      const off = Math.floor(Math.min(edgeOffset(Math.max(0, t0)), edgeOffset(Math.min(px.bodyH, t1))) / px.cell)
      const taper = Math.max(0.3, Math.pow(Math.sin(Math.PI * (y + 0.5) / rows), 0.5))
      const reach = (0.3 + 0.7 * hash(-3, Math.floor(y / 2))) * cols

      for (let x = 0; x < total; x++) {
        const d = px.mirror ? x - (ext - off) : (cols + off - 1) - x
        if (d < 0) continue
        const t = d / reach
        if (t >= 1) continue
        const fall = 1 - t
        const p = 0.92 * Math.pow(fall, 1.5) * taper
        const hsh = hash(d, y)
        if (hsh >= p) continue

        const kind = (hsh * 13) % 1
        const tint = kind < 0.45 ? px.pal.mid : (kind < 0.78 ? px.pal.light : px.pal.spec)
        const alpha = 0.35 + 0.65 * (1 - hsh / Math.max(p, 0.001)) * fall
        const small = (hsh * 29) % 1 < 0.3 && d > 0
        const s = small ? px.cell * 0.6 : px.cell - 1
        const o = (px.cell - s) / 2

        if (fall > 0.55 && kind < 0.5) {
          c.shadowColor = col(px.pal.glow, 0.9)
          c.shadowBlur = px.cell * 1.6
        } else {
          c.shadowColor = "transparent"
          c.shadowBlur = 0
        }

        if (kind > 0.93) {
          c.strokeStyle = col(tint, Math.min(1, alpha + 0.2))
          c.lineWidth = 1
          c.strokeRect(x * px.cell + o + 0.5, y * px.cell + o + 0.5, s - 1, s - 1)
        } else {
          c.fillStyle = col(tint, alpha)
          c.fillRect(x * px.cell + o, y * px.cell + o, s, s)
        }
      }
    }
  }
}
