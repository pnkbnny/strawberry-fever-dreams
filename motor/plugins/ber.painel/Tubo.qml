import QtQuick

// A plain vial, for themes without stickers.
Rectangle {
  id: root
  property var p
  property real level: 0
  property bool full: false
  radius: 4; color: "transparent"; border { width: 2; color: p.ink }
  Hachura { p: root.p; anchors { fill: parent; margins: 5 } level: root.level; tint: root.full ? p.bad : p.accent }
}
