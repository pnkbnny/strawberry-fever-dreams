import QtQuick

// A number with + above and − below; holding repeats, and the wheel works too.
Column {
  id: root
  property var p
  property int value: 0
  property int limit: 60       // wraps around here
  property int step: 1
  property string label
  signal changed(int value)
  spacing: 4
  function move(by) { changed((value + by + limit) % limit) }

  component Key: Botao {
    id: key
    property int by: 1
    p: root.p
    width: 84; height: 34; size: 20
    text: by > 0 ? "+" : "−"
    property bool repeated: false
    onHeldChanged: if (held) repeated = false
    onClicked: if (!repeated) root.move(by)
    Timer { running: key.held; repeat: true; interval: key.repeated ? 90 : 400; onTriggered: { key.repeated = true; root.move(key.by) } }
  }
  Key { objectName: root.objectName + "+"; by: root.step }
  Txt {
    p: root.p; width: 84; horizontalAlignment: Text.AlignHCenter
    text: (root.value < 10 ? p.num(0, 0) : "") + p.num(root.value, 0)
    font { family: p.titleFont; pixelSize: 50 }
    WheelHandler { onWheel: function(e) { root.move(e.angleDelta.y > 0 ? 1 : -1) } }
  }
  Key { objectName: root.objectName + "-"; by: -root.step }
  Txt { p: root.p; visible: text !== ""; width: 84; horizontalAlignment: Text.AlignHCenter; text: root.label; font.pixelSize: 14; color: p.soft }
}
