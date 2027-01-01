import QtQuick

// The open notebook everything is written on: two squared black pages on a wire spiral.
Item {
  id: root
  property var p
  readonly property int middle: width / 2
  Rectangle { anchors.fill: parent; radius: 10; color: Qt.darker(p.accent, 2.1); border { width: 2; color: p.paper } }
  Repeater {       // the pages underneath
    model: 3
    Rectangle { required property int index; x: 5 + index * 2; y: 6; width: root.width - 2 * x; height: root.height - 9 - index * 2; radius: 5; color: p.paper; border { width: 1; color: Qt.alpha(p.accent, 0.55) } }
  }
  Item {
    x: 11; y: 6; width: root.width - 22; height: root.height - 15
    clip: true
    Rectangle { anchors.fill: parent; radius: 5; color: p.paper }
    Image { source: p.kit ? p.kit + "papel-interface.png" : ""; width: 1920; height: 1440 }
    Canvas {
      anchors.fill: parent
      property color tint: p.accent
      onTintChanged: requestPaint()
      onPaint: {
        var c = getContext("2d"), i
        c.reset(); c.strokeStyle = Qt.alpha(tint, 0.1); c.lineWidth = 1
        for (i = 24; i < width; i += 24) { c.beginPath(); c.moveTo(i + 0.5, 0); c.lineTo(i + 0.5, height); c.stroke() }
        for (i = 24; i < height; i += 24) { c.beginPath(); c.moveTo(0, i + 0.5); c.lineTo(width, i + 0.5); c.stroke() }
        var fold = c.createLinearGradient(width / 2 - 46, 0, width / 2 + 46, 0)
        fold.addColorStop(0, "rgba(0,0,0,0)"); fold.addColorStop(0.5, "rgba(0,0,0,0.95)"); fold.addColorStop(1, "rgba(0,0,0,0)")
        c.fillStyle = fold; c.fillRect(width / 2 - 46, 0, 92, height)
      }
    }
    Repeater {
      model: 4
      Sigilo { required property int index; p: root.p; shape: "corner"; width: 62; height: 62; visible: !p.shown; opacity: 0.8; x: index % 3 ? parent.width - width : 0; y: index > 1 ? parent.height - height : 0; rotation: index * 90 }
    }
  }
  Espiral { p: root.p; x: root.middle - width / 2; height: root.height }
}
