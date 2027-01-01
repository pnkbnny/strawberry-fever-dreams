import QtQuick

// Ink hatching that rises (or runs right) up to `level`.
Item {
  id: root
  property var p
  property real level: 1       // 0 to 1
  property bool across: false
  property color tint: p.accent
  Item {
    clip: true
    anchors { left: parent.left; bottom: parent.bottom }
    width: root.across ? Math.max(3, root.width * Math.min(1, root.level)) : root.width
    height: root.across ? root.height : root.height * Math.min(1, root.level)
    Rectangle { anchors.fill: parent; color: Qt.alpha(root.tint, 0.28) }
    Canvas {
      width: root.width; height: root.height
      anchors { left: parent.left; bottom: parent.bottom }
      property color tint: root.tint
      onTintChanged: requestPaint()
      onPaint: {
        var c = getContext("2d"); c.reset(); c.strokeStyle = tint; c.lineWidth = 2.5
        for (var x = -height; x < width; x += 7) { c.beginPath(); c.moveTo(x, height); c.lineTo(x + height, 0); c.stroke() }
      }
    }
    Rectangle { color: root.tint; width: root.across ? 3 : parent.width; height: root.across ? parent.height : 3; anchors.right: parent.right; visible: root.level > 0.005 }
  }
}
