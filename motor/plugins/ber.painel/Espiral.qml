import QtQuick

// The wire that holds the notebook together.
Canvas {
  id: root
  property var p
  width: 52
  onHeightChanged: requestPaint()
  property color tint: p.soft
  onTintChanged: requestPaint()
  onPaint: {
    var c = getContext("2d"), n = Math.floor((height - 50) / 48)
    c.reset(); c.lineCap = "round"
    for (var i = 0; i < n; i++) {
      var y = (height - (n - 1) * 48) / 2 + i * 48
      c.fillStyle = "#000000"; c.strokeStyle = Qt.alpha(p.accent, 0.6); c.lineWidth = 1.5
      for (var k = 0; k < 2; k++) { c.beginPath(); c.arc(k ? 46 : 6, y, 4.5, 0, 7); c.fill(); c.stroke() }
      for (k = 0; k < 2; k++) {
        for (var pass = 0; pass < 3; pass++) {
          c.beginPath(); c.moveTo(6, y - 3 + k * 6); c.bezierCurveTo(12, y - 15 + k * 6, 40, y - 15 + k * 6, 46, y - 3 + k * 6)
          c.strokeStyle = pass === 0 ? p.paper : pass === 1 ? tint : p.ink; c.lineWidth = [7, 4, 1.2][pass]; c.stroke()
        }
      }
    }
  }
}
