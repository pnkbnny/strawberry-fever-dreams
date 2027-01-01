import QtQuick

// A sheet: taped on, or the top one of a pad on a wire.
Item {
  id: root
  property var p
  property color sheet: p.accent
  property color edge: p.paper
  property int seed: 3
  property bool bound: false
  Canvas {
    anchors.fill: parent
    property color sheet: root.sheet
    onSheetChanged: requestPaint()
    onPaint: {
      var c = getContext("2d"), w = width, h = height, n = root.seed * 7919 + 13, x
      function random() { n = (n * 1103515245 + 12345) % 2147483648; return n / 2147483648 }
      c.reset(); c.lineJoin = "round"
      c.beginPath(); c.moveTo(3, 8); c.lineTo(w - 3, 8)
      for (x = w - 3; x > 3; x -= 5 + random() * 9) c.lineTo(x, h - 3 - random() * 9)
      c.lineTo(3, h - 6); c.closePath()
      c.fillStyle = sheet; c.fill(); c.strokeStyle = root.edge; c.lineWidth = 3; c.stroke()
      c.save(); c.clip(); c.strokeStyle = Qt.alpha(root.edge, 0.12); c.lineWidth = 1
      for (x = 60; x < h; x += 30) { c.beginPath(); c.moveTo(0, x + 0.5); c.lineTo(w, x + 0.5); c.stroke() }
      c.restore()
    }
  }
  Repeater {
    model: root.bound ? Math.floor((root.width - 24) / 26) : 0
    Item {
      required property int index
      x: (root.width - Math.floor((root.width - 24) / 26) * 26) / 2 + index * 26 + 7; y: -4
      Rectangle { y: 15; width: 12; height: 9; radius: 4; color: root.edge === p.paper ? p.paper : "#000000"; border { width: 1; color: p.soft } }
      Rectangle { x: 2; width: 8; height: 22; radius: 4; color: "transparent"; border { width: 4.5; color: p.paper } }
      Rectangle { x: 3; y: 1; width: 6; height: 20; radius: 3; color: "transparent"; border { width: 2.5; color: p.soft } }
    }
  }
  Repeater {
    model: root.bound ? 0 : 2
    Rectangle {
      required property int index
      width: 62; height: 20; y: 0; x: index ? root.width - 50 : -12; rotation: index ? 24 : -24
      color: p.paper; border { width: 1.5; color: p.soft }
      Row { anchors.centerIn: parent; spacing: 5; Repeater { model: 4; Rectangle { width: 7; height: 7; rotation: 45; color: p.soft } } }
    }
  }
}
