import QtQuick

// The last readings as a filled line, newest on the right.
Canvas {
  id: root
  property var p
  property var values: []
  property real peak: 100      // 0: as high as the highest value
  property int span: 60
  property color tint: p.accent
  onValuesChanged: requestPaint()
  onTintChanged: requestPaint()
  onPaint: {
    var c = getContext("2d"), w = width, h = height - 3, step = w / (span - 1)
    c.reset()
    c.strokeStyle = Qt.alpha(p.ink, 0.12); c.lineWidth = 1
    for (var g = 1; g < 4; g++) { c.beginPath(); c.moveTo(0, h * g / 4); c.lineTo(w, h * g / 4); c.stroke() }
    if (values.length < 2) return
    var high = peak || Math.max(1, Math.max.apply(null, values) * 1.15), x0 = w - (values.length - 1) * step
    c.beginPath()
    values.forEach(function(v, i) { c.lineTo(x0 + i * step, 3 + (h - 3) * (1 - Math.min(1, v / high))) })
    c.strokeStyle = tint; c.lineWidth = 3; c.lineJoin = "round"; c.stroke()
    c.lineTo(w, height); c.lineTo(x0, height); c.closePath()
    c.fillStyle = Qt.alpha(tint, 0.14); c.fill()
    c.clip(); c.strokeStyle = Qt.alpha(tint, 0.6); c.lineWidth = 1.5
    for (g = -height; g < w; g += 7) { c.beginPath(); c.moveTo(g, height); c.lineTo(g + height, 0); c.stroke() }
  }
}
