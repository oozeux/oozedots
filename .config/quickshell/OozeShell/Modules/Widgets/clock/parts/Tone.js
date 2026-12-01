.pragma library

// Conversión HSL
function clamp(v, a, b) { return Math.max(a, Math.min(b, v)) }

function toHsl(c) {
  const mx = Math.max(c.r, c.g, c.b)
  const mn = Math.min(c.r, c.g, c.b)
  const l = (mx + mn) / 2
  const d = mx - mn
  if (d < 0.0001) return { h: 0, s: 0, l: l }
  const s = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn)
  let h
  if (mx === c.r) h = ((c.g - c.b) / d + (c.g < c.b ? 6 : 0)) / 6
  else if (mx === c.g) h = ((c.b - c.r) / d + 2) / 6
  else h = ((c.r - c.g) / d + 4) / 6
  return { h: h, s: s, l: l }
}

function hue(p, q, t) {
  if (t < 0) t += 1
  if (t > 1) t -= 1
  if (t < 1 / 6) return p + (q - p) * 6 * t
  if (t < 1 / 2) return q
  if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6
  return p
}

function fromHsl(h, s, l, a) {
  const hh = ((h % 1) + 1) % 1
  if (s < 0.0001) return Qt.rgba(l, l, l, a === undefined ? 1 : a)
  const q = l < 0.5 ? l * (1 + s) : l + s - l * s
  const p = 2 * l - q
  return Qt.rgba(hue(p, q, hh + 1 / 3), hue(p, q, hh), hue(p, q, hh - 1 / 3), a === undefined ? 1 : a)
}

function css(c, a) {
  return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + (a === undefined ? 1 : a) + ")"
}

// Paleta de capas a partir de un solo color: las luminosidades son fijas, así el volumen se conserva con cualquier tono
function palette(c) {
  const t = toHsl(c)
  const s = t.s < 0.08 ? t.s : clamp(t.s, 0.4, 0.7)
  return {
    deep: fromHsl(t.h - 0.015, s, 0.24),
    shadow: fromHsl(t.h - 0.01, s, 0.40),
    mid: fromHsl(t.h, s * 0.88, 0.66),
    light: fromHsl(t.h + 0.008, s * 0.85, 0.82),
    glow: fromHsl(t.h, s * 0.9, 0.74),
    spec: fromHsl(t.h, s * 0.35, 0.96),
    leaf: fromHsl(t.h + 0.03, s * 0.8, 0.52)
  }
}
