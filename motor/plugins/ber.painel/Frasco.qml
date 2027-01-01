import QtQuick

// A skull bottle that fills from the jaw up.
Item {
  id: root
  property var p
  property real level: 0
  property int kind: 1         // which of the theme's skulls is the liquid
  readonly property bool full: level >= 0.9
  height: width * 1.3
  Adesivo { p: root.p; width: parent.width; name: "gargalo" }
  Adesivo { p: root.p; width: parent.width; anchors.bottom: parent.bottom; name: "caveira-2-g"; opacity: 0.6 }
  Item {
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: root.width * (0.06 + 0.84 * Math.min(1, root.level))
    clip: true
    Adesivo { p: root.p; width: root.width; anchors.bottom: parent.bottom; name: "caveira-" + root.kind + "-g" }
  }
  Tubo { p: root.p; visible: !p.kit; anchors { fill: parent; margins: 14; topMargin: 34 } level: root.level; full: root.full }
}
