// GlassFrame

import QtQuick
import "Tone.js" as Tone

Canvas {
  id: gf

  // ─── Entradas ───
  property color tone: "#ff9ccb"
  property real radius: 40
  property real pad: 10

  readonly property var pal: Tone.palette(gf.tone)

  onPalChanged: gf.requestPaint()
  onWidthChanged: gf.requestPaint()
  onHeightChanged: gf.requestPaint()
  onRadiusChanged: gf.requestPaint()

  // ─── Dibujo ───
  onPaint: {
    const c = gf.getContext("2d")
    c.reset()
    const col = Tone.css
    const x = gf.pad
    const y = gf.pad
    const w = gf.width - 2 * gf.pad
    const h = gf.height - 2 * gf.pad
    const r = Math.max(0, Math.min(gf.radius, h / 2, w / 2))

    const rr = (ix, iy, iw, ih, ir) => {
      c.beginPath()
      c.moveTo(ix + ir, iy)
      c.lineTo(ix + iw - ir, iy)
      c.arcTo(ix + iw, iy, ix + iw, iy + ir, ir)
      c.lineTo(ix + iw, iy + ih - ir)
      c.arcTo(ix + iw, iy + ih, ix + iw - ir, iy + ih, ir)
      c.lineTo(ix + ir, iy + ih)
      c.arcTo(ix, iy + ih, ix, iy + ih - ir, ir)
      c.lineTo(ix, iy + ir)
      c.arcTo(ix, iy, ix + ir, iy, ir)
      c.closePath()
    }

    const passes = [[9, 0.05], [6, 0.08], [3.5, 0.14]]
    for (let i = 0; i < passes.length; i++) {
      rr(x, y, w, h, r)
      c.strokeStyle = col(gf.pal.glow, passes[i][1])
      c.lineWidth = passes[i][0]
      c.stroke()
    }

    const g = c.createLinearGradient(x, y, x + w, y + h)
    g.addColorStop(0, col(gf.pal.spec, 0.95))
    g.addColorStop(0.3, col(gf.pal.mid, 0.75))
    g.addColorStop(0.7, col(gf.pal.mid, 0.55))
    g.addColorStop(1, col(gf.pal.spec, 0.9))
    rr(x, y, w, h, r)
    c.strokeStyle = g
    c.lineWidth = 2
    c.stroke()

    rr(x + 5, y + 5, w - 10, h - 10, Math.max(0, r - 5))
    c.strokeStyle = col(gf.pal.light, 0.2)
    c.lineWidth = 1
    c.stroke()

    const hl = c.createLinearGradient(x + r, 0, x + w * 0.5, 0)
    hl.addColorStop(0, col(gf.pal.spec, 0.75))
    hl.addColorStop(1, col(gf.pal.spec, 0))
    c.strokeStyle = hl
    c.lineWidth = 1.6
    c.lineCap = "round"
    c.beginPath()
    c.moveTo(x + r, y + 1.5)
    c.lineTo(x + w * 0.5, y + 1.5)
    c.stroke()
  }
}
