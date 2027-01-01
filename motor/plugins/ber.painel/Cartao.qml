import QtQuick

// A piece of the page: a heading with its thorned rule, and a marker stroke under the pointer when it opens something.
Item {
  id: root
  property var p
  property string title
  property int titleWidth: width     // how far the rule runs
  property int titleX: 0
  property bool clickable: false
  default property alias content: inside.data
  signal clicked()
  Rectangle { visible: root.clickable && area.containsMouse; anchors { fill: parent; margins: -4 } radius: 3; color: Qt.alpha(p.accent, 0.1) }
  MouseArea { id: area; anchors.fill: parent; enabled: root.clickable; hoverEnabled: enabled; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: root.clicked() }
  Txt { id: heading; p: root.p; text: root.title; x: root.titleX; width: Math.min(implicitWidth, root.titleWidth); font { family: p.titleFont; pixelSize: 28 } color: p.accent }
  Sigilo { p: root.p; visible: root.title !== "" && width > 60; x: heading.x + heading.width + 12; y: 10; width: root.titleX + root.titleWidth - x; height: 20 }
  Item { id: inside; anchors.fill: parent }
}
