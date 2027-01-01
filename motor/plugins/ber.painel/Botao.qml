import QtQuick

Item {
  id: root
  property var p
  property string text
  property bool on: false      // filled: the chosen one, or the main action
  property bool danger: false
  property int size: 17
  property alias held: area.pressed
  signal clicked()
  readonly property color tint: danger ? p.bad : p.accent
  implicitWidth: Math.max(height, label.implicitWidth + 24)
  implicitHeight: 36
  Canvas {       // two corners cut off
    anchors.fill: parent
    property color fill: root.on ? root.tint : Qt.alpha(root.tint, area.containsMouse ? 0.35 : 0.12)
    property color edge: area.containsMouse ? p.ink : root.tint
    onFillChanged: requestPaint()
    onEdgeChanged: requestPaint()
    onPaint: {
      var c = getContext("2d"), w = width - 1, h = height - 1, k = 9
      c.reset(); c.beginPath(); c.moveTo(k, 1); c.lineTo(w, 1); c.lineTo(w, h - k); c.lineTo(w - k, h); c.lineTo(1, h); c.lineTo(1, k); c.closePath()
      c.fillStyle = fill; c.fill(); c.strokeStyle = edge; c.lineWidth = 2; c.stroke()
    }
  }
  scale: area.pressed ? 0.95 : 1
  Accessible.role: Accessible.Button
  Accessible.name: text
  Txt { id: label; p: root.p; anchors.centerIn: parent; text: root.text; font { pixelSize: root.size; bold: true } color: root.on ? p.paper : p.ink }
  MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
