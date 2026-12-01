// Petal

import QtQuick
import "Tone.js" as Tone

Canvas {
  id: pt

  // ─── Entradas ───
  property color tone: "#ff9ccb"
  property real size: 10
  property real rot: 0
  property real alpha: 0.85

  readonly property var pal: Tone.palette(pt.tone)

  width: pt.size * 1.4
  height: pt.size * 1.4

  onPalChanged: pt.requestPaint()
  onWidthChanged: pt.requestPaint()
  onRotChanged: pt.requestPaint()
  onAlphaChanged: pt.requestPaint()

  // ─── Dibujo ───
  onPaint: {
    const c = pt.getContext("2d")
    c.reset()
    const r = pt.size / 2
    c.translate(pt.width / 2, pt.height / 2)
    c.rotate(pt.rot * Math.PI / 180)
    c.translate(-r * 0.45, 0)
    c.globalAlpha = pt.alpha
    const g = c.createLinearGradient(0, 0, r * 2, 0)
    g.addColorStop(0, Tone.css(pt.pal.shadow))
    g.addColorStop(0.5, Tone.css(pt.pal.mid))
    g.addColorStop(1, Tone.css(pt.pal.light))
    c.fillStyle = g
    c.beginPath()
    c.moveTo(0, 0)
    c.bezierCurveTo(r * 0.3, -r * 0.7, r * 1.4, -r * 0.8, r * 2, -r * 0.2)
    c.quadraticCurveTo(r * 1.8, -r * 0.02, r * 1.7, 0)
    c.quadraticCurveTo(r * 1.8, r * 0.02, r * 2, r * 0.2)
    c.bezierCurveTo(r * 1.4, r * 0.8, r * 0.3, r * 0.7, 0, 0)
    c.closePath()
    c.fill()
    c.strokeStyle = Tone.css(pt.pal.deep, 0.35)
    c.lineWidth = 0.7
    c.beginPath()
    c.moveTo(r * 0.1, 0)
    c.lineTo(r * 1.5, 0)
    c.stroke()
  }
}
