import QtQuick

// Programs or processes, each with a button that closes it after asking.
// Rows are { key, name, icon, a, b, lock, order }; they hold still under the pointer,
// so a list that re-sorts itself cannot swap the row about to be clicked.
Flickable {
  id: root
  property var p
  property var source: []
  property var shown: []
  property int rowHeight: 38
  property int colA: 70
  property int colB: 90
  property int size: 18
  readonly property bool hold: hover.hovered || source.some(function(r) { return r.key === p.confirming })
  contentHeight: column.height
  clip: true
  boundsBehavior: Flickable.StopAtBounds
  interactive: contentHeight > height
  onSourceChanged: refresh()
  onHoldChanged: if (!hold) refresh()

  function refresh() {
    if (!hold || !shown.length) { shown = source; return }
    var now = {}
    source.forEach(function(r) { now[r.key] = r })
    shown = shown.map(function(r) { return now[r.key] || Object.assign({}, r, { gone: true }) })
  }

  HoverHandler { id: hover }

  Column {
    id: column
    width: root.width
    Repeater {
      model: root.shown.length
      Item {
        id: row
        required property int index
        readonly property var r: root.shown[index] || ({ key: "", name: "", a: "", b: "", lock: true })
        readonly property bool asking: !r.gone && p.confirming === r.key
        readonly property real since: p.closing[r.key] ? p.beat - p.closing[r.key] : -1
        readonly property bool stuck: !r.gone && since >= 6000
        readonly property var p: root.p
        width: root.width; height: root.rowHeight
        opacity: r.gone ? 0.35 : 1
        Rectangle { anchors { fill: parent; margins: 1 } color: row.asking || row.stuck ? Qt.alpha(p.bad, 0.25) : Qt.alpha(p.accent, near.hovered ? 0.16 : 0) }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.alpha(p.accent, 0.4) }
        HoverHandler { id: near }
        Image { id: icon; x: 8; width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter; source: row.r.icon || ""; sourceSize: Qt.size(56, 56); visible: status === Image.Ready }
        Adesivo { p: root.p; x: 6; width: 32; anchors.verticalCenter: parent.verticalCenter; name: "caveira-3"; visible: !icon.visible && p.kit }
        Txt {
          p: root.p
          x: 46; anchors.verticalCenter: parent.verticalCenter
          width: (buttons.visible ? buttons.x : row.width - 44 - root.colA - root.colB) - x - 8
          font.pixelSize: root.size
          text: row.asking ? p.t("close.ask").arg(row.r.name) : row.stuck ? p.t("close.stuck").arg(row.r.name) : row.r.name
        }
        Txt { p: root.p; visible: !buttons.visible; anchors.verticalCenter: parent.verticalCenter; x: row.width - 44 - root.colA - root.colB; width: root.colA; horizontalAlignment: Text.AlignRight; font.pixelSize: root.size; text: row.r.a }
        Txt { p: root.p; visible: !buttons.visible; anchors.verticalCenter: parent.verticalCenter; x: row.width - 44 - root.colB; width: root.colB; horizontalAlignment: Text.AlignRight; font.pixelSize: root.size; text: row.r.b }
        Botao {
          p: root.p
          objectName: "x:" + row.r.key
          visible: !row.r.lock && !row.r.gone && !buttons.visible && row.since < 0
          anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
          width: 32; height: 30; size: 15
          text: "✕"
          onClicked: p.ask(row.r.key)
        }
        Txt { p: root.p; visible: row.since >= 0 && !row.stuck && !row.r.gone; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } text: "…" }
        Row {
          id: buttons
          visible: row.asking || row.stuck
          anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
          spacing: 6
          Botao { p: root.p; objectName: "sim:" + row.r.key; height: 30; size: 15; danger: true; on: true; text: p.t(row.stuck ? "close.force" : "close.yes"); onClicked: p.close(row.r, row.stuck) }
          Botao { p: root.p; objectName: "nao:" + row.r.key; height: 30; size: 15; text: p.t("close.no"); onClicked: p.forget(row.r.key) }
        }
      }
    }
  }
}
