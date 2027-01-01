import QtQuick

// A strawberry that fills from the bottom; a plain vial when the theme has no stickers.
Item {
  id: root
  property var p
  property real use: 0
  property string extra        // what it wears: cpu, gpu or mem
  property real level: Math.max(0, Math.min(100, use)) / 100
  readonly property bool heavy: use >= 85
  height: width
  Behavior on level { NumberAnimation { duration: p.anim; easing.type: Easing.OutCubic } }
  Adesivo { p: root.p; anchors.fill: parent; name: "olho-2-g"; opacity: 0.6 }
  Item {
    // The drawing itself sits between 9% and 93% of the image.
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: parent.height * (0.09 + 0.84 * root.level)
    clip: true
    Adesivo { p: root.p; width: root.width; anchors.bottom: parent.bottom; name: root.heavy ? "olho-1-g" : "olho-0-g" }
  }
  Tubo { p: root.p; visible: !p.kit; anchors { fill: parent; margins: 8 } level: root.level; full: root.heavy }
  Adesivo { p: root.p; anchors.fill: parent; name: root.extra ? "acessorio-" + root.extra : "" }
}
