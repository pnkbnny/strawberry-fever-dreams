import QtQuick

// Sharp ink strokes: a thorned rule under a heading, a wing beside the clock, or a page corner.
Canvas {
  id: root
  property var p
  property string shape: "rule"    // rule, wing or corner
  property color tint: p.accent
  onTintChanged: requestPaint()
  onWidthChanged: requestPaint()
  onPaint: {
    var c = getContext("2d"), w = width, h = height, m = h / 2
    c.reset(); c.fillStyle = tint
    // a blade: thin at both ends, `fat` in the middle
    function blade(x0, y0, cx, cy, x1, y1, fat) {
      var dx = x1 - x0, dy = y1 - y0, l = Math.sqrt(dx * dx + dy * dy) || 1, nx = -dy / l * fat, ny = dx / l * fat
      c.beginPath(); c.moveTo(x0, y0); c.quadraticCurveTo(cx + nx, cy + ny, x1, y1); c.quadraticCurveTo(cx - nx, cy - ny, x0, y0); c.closePath(); c.fill()
    }
    function spark(x, y, r) {
      blade(x - r, y, x, y, x + r, y, r * 0.3); blade(x, y - r, x, y, x, y + r, r * 0.3)
    }
    if (shape === "rule") {
      blade(0, m, w * 0.35, m - 2, w, m, 3)
      blade(2, m, 20, m - 2, 40, 0, 3); blade(2, m, 20, m + 2, 40, h, 3)
      blade(30, m, 60, m, 78, m - h * 0.4, 2.5)
      for (var x = w * 0.45, up = 1; x < w - 40; x += w * 0.17, up = -up) blade(x, m, x + 14, m, x + 26, m - up * h * 0.42, 2.5)
      spark(w - 12, m, h * 0.5)
    } else if (shape === "wing") {      // points left; mirror it for the other side
      blade(w, m, w * 0.5, m * 0.7, 0, m * 0.15, 9)
      blade(w, m, w * 0.55, m, w * 0.08, m * 0.75, 7)
      blade(w, m, w * 0.5, m * 1.3, 0, m * 1.85, 9)
      blade(w, m, w * 0.55, m, w * 0.08, m * 1.25, 7)
      blade(w * 0.62, m * 0.68, w * 0.5, m * 0.3, w * 0.55, 0, 5)
      blade(w * 0.62, m * 1.32, w * 0.5, m * 1.7, w * 0.55, h, 5)
      blade(w * 0.36, m * 0.46, w * 0.25, m * 0.3, w * 0.28, m * 0.02, 4)
      blade(w * 0.36, m * 1.54, w * 0.25, m * 1.7, w * 0.28, m * 1.98, 4)
      spark(w * 0.3, m, 9)
    } else {                            // the top left corner; rotate it for the others
      blade(4, 4, w * 0.4, 6, w, 10, 5); blade(4, 4, 6, h * 0.4, 10, h, 5)
      blade(4, 4, w * 0.2, h * 0.24, w * 0.44, h * 0.44, 5)
      blade(w * 0.34, 7, w * 0.44, h * 0.1, w * 0.48, h * 0.26, 4); blade(7, h * 0.34, w * 0.1, h * 0.44, w * 0.26, h * 0.48, 4)
      blade(w * 0.62, 8, w * 0.7, h * 0.06, w * 0.74, h * 0.16, 3); blade(8, h * 0.62, w * 0.06, h * 0.7, w * 0.16, h * 0.74, 3)
    }
  }
}
