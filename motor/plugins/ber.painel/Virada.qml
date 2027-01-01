import QtQuick

// Turns pages over `source`: `turn(change, forward)` photographs it, makes the change, and lets the pages pass.
// A notebook passes a few leaves around its spiral; a pad (`pad: true`) flips one over its top wire.
Item {
  id: root
  property var p
  property Item source
  property bool pad: false
  property int duration: 750
  property int leaves: 3
  property bool ahead: true
  property var pending: null
  property int photos: 0
  property real at: 1            // how far along, 0 to 1
  readonly property bool turning: at < 1
  readonly property real half: width / 2

  function turn(change, forward) {
    settle()
    if (duration <= 0 || !visible) { change(); return }
    ahead = forward; pending = change; photos = 0
    oldLeft.scheduleUpdate(); oldRight.scheduleUpdate()
    late.restart()
  }
  // Whoever is in a hurry goes straight to the end.
  function settle() { motion.stop(); at = 1; go(false) }
  function go(animated) {
    late.stop()
    if (!pending) return
    var change = pending
    pending = null
    if (animated) at = 0
    change()
    if (animated) motion.restart()
  }
  function taken() { if (++photos === 2 && pending) go(true) }
  Timer { id: late; interval: 150; onTriggered: root.go(false) }   // nothing is being drawn: skip the show
  NumberAnimation { id: motion; target: root; property: "at"; from: 0; to: 1; duration: root.duration; easing.type: Easing.InOutSine }

  // Half of the notebook, or the whole sheet of a pad, as it was or as it is now.
  component Photo: ShaderEffectSource {
    property int from: 0
    sourceItem: root.source
    width: root.pad ? root.width : root.half; height: root.height
    sourceRect: Qt.rect(from, 0, width, height)
  }
  // shown while the picture is taken too: what is hidden is never drawn, so never photographed
  Photo { id: oldLeft; live: false; visible: root.pending !== null || root.turning && (root.pad ? !root.ahead : root.ahead); onScheduledUpdateCompleted: root.taken() }
  Photo { id: oldRight; x: root.pad ? 0 : root.half; from: x; live: false; visible: root.pending !== null || root.turning && !root.pad && !root.ahead; onScheduledUpdateCompleted: root.taken() }
  Photo { id: newLeft; live: root.turning; visible: false }
  Photo { id: newRight; from: root.pad ? 0 : root.half; live: root.turning; visible: false }

  // An unwritten page, for the leaves in between.
  Component {
    id: blank
    Rectangle {
      readonly property bool pink: parent && parent.pink
      readonly property color pen: pink ? root.p.paper : root.p.accent
      color: pink ? root.p.accent : root.p.paper; border { width: 1; color: Qt.alpha(pen, 0.6) }
      Column { y: 23; spacing: 23; Repeater { model: Math.floor(root.height / 24) - 1; Rectangle { width: root.half; height: 1; color: Qt.alpha(pen, 0.25) } } }
      Adesivo { p: root.p; anchors.centerIn: parent; width: 200; name: parent.pink ? "caveira-1-g" : "caveira-2-g"; opacity: 0.8 }
    }
  }
  Repeater {
    model: root.turning ? root.pad ? 1 : root.leaves : 0
    Item {
      id: leaf
      required property int index
      readonly property bool last: index === root.leaves - 1
      // each leaf leaves a little after the one before; 0 flat where it was, 1 flat on the other side
      readonly property real part: root.pad ? (root.ahead ? root.at : 1 - root.at) / 2 : Math.max(0, Math.min(1, root.at * (1 + 0.28 * (root.leaves - 1)) - index * 0.28))
      readonly property bool over: part > 0.5
      // which half it lies on right now, and whether what shows is the side that was up at the start
      readonly property bool onRight: !root.pad && root.ahead !== over
      x: onRight ? root.half : 0
      z: over ? index + 1 : root.leaves - index
      width: root.pad ? root.width : root.half; height: root.height
      transform: Rotation {
        origin { x: root.pad ? leaf.width / 2 : leaf.onRight ? 0 : leaf.width; y: root.pad ? 0 : leaf.height / 2 }
        axis { x: root.pad ? 1 : 0; y: root.pad ? 0 : 1; z: 0 }
        angle: (root.pad || !leaf.onRight ? 1 : -1) * 180 * (leaf.over ? 1 - leaf.part : leaf.part)
      }
      Loader {
        anchors.fill: parent
        readonly property bool pink: leaf.index % 2 === 1
        readonly property Item photo: root.pad ? (root.ahead ? oldLeft : newLeft)
          : !leaf.over && leaf.index === 0 ? (root.ahead ? oldRight : oldLeft)
          : leaf.over && leaf.last ? (root.ahead ? newLeft : newRight) : null
        sourceComponent: photo ? picture : blank
        Component { id: picture; ShaderEffect { property variant source: photo } }
      }
      Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.4 * Math.sin(Math.PI * leaf.part) }
    }
  }
  Espiral { p: root.p; visible: root.turning && !root.pad; z: 20; x: root.half - width / 2; height: root.height }
  MouseArea { anchors.fill: parent; z: 21; enabled: root.turning; onPressed: function(e) { root.settle(); e.accepted = false } }
}
