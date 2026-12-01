// Sakura

import QtQuick
import "Tone.js" as Tone

Item {
  id: sk

  // ─── Entradas ───
  property color tone: "#ff9ccb"
  property real size: 36
  property real rot: 0
  property real glow: 1
  property bool sway: false
  property int swayMs: 4200

  // ─── Capas coloreables (por defecto salen de `tone`) ───
  readonly property var pal: Tone.palette(sk.tone)
  property color deepColor: sk.pal.deep
  property color backColor: sk.pal.shadow
  property color backTip: sk.pal.mid
  property color midColor: sk.pal.mid
  property color tipColor: sk.pal.light
  property color veinColor: sk.pal.deep
  property color specColor: sk.pal.spec
  property color coreColor: sk.pal.deep
  property color stamenColor: sk.pal.spec
  property color glowColor: sk.pal.glow

  readonly property string signature: [sk.size, sk.rot, sk.glow, sk.deepColor, sk.backColor, sk.backTip, sk.midColor,
    sk.tipColor, sk.veinColor, sk.specColor, sk.coreColor, sk.stamenColor, sk.glowColor].join("|")
  onSignatureChanged: cv.requestPaint()

  width: sk.size
  height: sk.size
  transformOrigin: Item.Center

  // ─── Vaivén ───
  SequentialAnimation on rotation {
    running: sk.sway
    loops: Animation.Infinite
    NumberAnimation { to: 3; duration: sk.swayMs; easing.type: Easing.InOutSine }
    NumberAnimation { to: -3; duration: sk.swayMs; easing.type: Easing.InOutSine }
  }

  // ─── Dibujo ───
  Canvas {
    id: cv
    anchors.centerIn: parent
    width: sk.size * 1.5
    height: sk.size * 1.5

    onWidthChanged: cv.requestPaint()

    onPaint: {
      const c = cv.getContext("2d")
      c.reset()
      const R = sk.size / 2
      const col = Tone.css
      const TAU = Math.PI * 2
      c.translate(cv.width / 2, cv.height / 2)
      c.rotate(sk.rot * Math.PI / 180)

      const petal = r => {
        c.beginPath()
        c.moveTo(0, 0)
        c.bezierCurveTo(r * 0.18, -r * 0.34, r * 0.58, -r * 0.62, r * 0.9, -r * 0.4)
        c.quadraticCurveTo(r * 1.02, -r * 0.26, r * 0.95, -r * 0.1)
        c.quadraticCurveTo(r * 0.9, -r * 0.04, r * 0.82, 0)
        c.quadraticCurveTo(r * 0.9, r * 0.04, r * 0.95, r * 0.1)
        c.quadraticCurveTo(r * 1.02, r * 0.26, r * 0.9, r * 0.4)
        c.bezierCurveTo(r * 0.58, r * 0.62, r * 0.18, r * 0.34, 0, 0)
        c.closePath()
      }

      const halo = c.createRadialGradient(0, 0, R * 0.3, 0, 0, R * 1.3)
      halo.addColorStop(0, col(sk.glowColor, 0.28 * sk.glow))
      halo.addColorStop(1, col(sk.glowColor, 0))
      c.fillStyle = halo
      c.beginPath()
      c.arc(0, 0, R * 1.3, 0, TAU)
      c.fill()

      for (let i = 0; i < 5; i++) {
        c.save()
        c.rotate(i * TAU / 5 + Math.PI / 5)
        c.shadowColor = "rgba(0,0,0,0.38)"
        c.shadowBlur = R * 0.22
        c.shadowOffsetY = R * 0.07
        const g = c.createLinearGradient(0, 0, R, 0)
        g.addColorStop(0, col(sk.deepColor))
        g.addColorStop(0.5, col(sk.backColor))
        g.addColorStop(1, col(sk.backTip))
        c.fillStyle = g
        petal(R * 0.94)
        c.fill()
        c.restore()
      }

      for (let i = 0; i < 5; i++) {
        c.save()
        c.rotate(i * TAU / 5 - Math.PI / 2)
        petal(R)
        c.save()
        c.clip()

        const g = c.createLinearGradient(0, 0, R, 0)
        g.addColorStop(0, col(sk.deepColor))
        g.addColorStop(0.2, col(sk.backColor))
        g.addColorStop(0.55, col(sk.midColor))
        g.addColorStop(0.88, col(sk.tipColor))
        g.addColorStop(1, col(sk.specColor))
        c.fillStyle = g
        c.fillRect(-R * 0.1, -R * 0.75, R * 1.2, R * 1.5)

        const v = c.createLinearGradient(0, -R * 0.5, 0, R * 0.5)
        v.addColorStop(0, col(sk.deepColor, 0.38))
        v.addColorStop(0.35, col(sk.deepColor, 0))
        v.addColorStop(0.65, col(sk.deepColor, 0))
        v.addColorStop(1, col(sk.deepColor, 0.38))
        c.fillStyle = v
        c.fillRect(-R * 0.1, -R * 0.75, R * 1.2, R * 1.5)

        c.strokeStyle = col(sk.veinColor, 0.42)
        c.lineWidth = Math.max(0.5, R * 0.016)
        c.lineCap = "round"
        c.beginPath()
        c.moveTo(R * 0.12, 0)
        c.quadraticCurveTo(R * 0.45, R * 0.02, R * 0.78, 0)
        c.moveTo(R * 0.34, 0)
        c.quadraticCurveTo(R * 0.5, -R * 0.08, R * 0.68, -R * 0.2)
        c.moveTo(R * 0.34, 0)
        c.quadraticCurveTo(R * 0.5, R * 0.08, R * 0.68, R * 0.2)
        c.stroke()

        c.save()
        c.translate(R * 0.62, -R * 0.2)
        c.rotate(-0.5)
        c.scale(1, 0.4)
        const h = c.createRadialGradient(0, 0, 0, 0, 0, R * 0.24)
        h.addColorStop(0, col(sk.specColor, 0.55))
        h.addColorStop(1, col(sk.specColor, 0))
        c.fillStyle = h
        c.beginPath()
        c.arc(0, 0, R * 0.24, 0, TAU)
        c.fill()
        c.restore()

        c.restore()
        petal(R)
        c.strokeStyle = col(sk.deepColor, 0.4)
        c.lineWidth = Math.max(0.5, R * 0.014)
        c.stroke()
        c.restore()
      }

      const cg = c.createRadialGradient(0, 0, 0, 0, 0, R * 0.3)
      cg.addColorStop(0, col(sk.coreColor))
      cg.addColorStop(0.55, col(sk.coreColor, 0.85))
      cg.addColorStop(1, col(sk.coreColor, 0))
      c.fillStyle = cg
      c.beginPath()
      c.arc(0, 0, R * 0.3, 0, TAU)
      c.fill()

      c.strokeStyle = col(sk.stamenColor, 0.85)
      c.lineWidth = Math.max(0.5, R * 0.02)
      c.fillStyle = col(sk.stamenColor)
      for (let j = 0; j < 8; j++) {
        const a = j * Math.PI / 4 + 0.2
        const len = R * (0.26 + 0.06 * (j % 2))
        c.beginPath()
        c.moveTo(Math.cos(a) * R * 0.08, Math.sin(a) * R * 0.08)
        c.lineTo(Math.cos(a) * len, Math.sin(a) * len)
        c.stroke()
        c.beginPath()
        c.arc(Math.cos(a) * len, Math.sin(a) * len, R * 0.034, 0, TAU)
        c.fill()
      }

      c.fillStyle = col(sk.coreColor)
      c.beginPath()
      c.arc(0, 0, R * 0.06, 0, TAU)
      c.fill()
      c.fillStyle = col(sk.specColor, 0.7)
      c.beginPath()
      c.arc(-R * 0.02, -R * 0.02, R * 0.022, 0, TAU)
      c.fill()
    }
  }
}
