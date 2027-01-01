import QtQuick

// What shows while an alarm or a timer rings.
Folha {
  id: root
  property var ring: null       // { kind, label, at }
  signal stop()
  signal snooze()
  width: 520; height: 262
  sheet: p.paper
  edge: p.accent
  bound: true
  Adesivo { p: root.p; width: 96; x: 20; y: 46; name: "caveira-3" }
  Adesivo { p: root.p; width: 96; x: parent.width - 116; y: 46; name: "caveira-3" }
  Txt { p: root.p; anchors.horizontalCenter: parent.horizontalCenter; y: 24; text: root.ring ? p.t(root.ring.kind === "timer" ? "ring.timer" : "ring.alarm") : ""; font { family: p.titleFont; pixelSize: 28 } color: p.accent }
  Txt { p: root.p; anchors.horizontalCenter: parent.horizontalCenter; y: 50; text: root.ring ? p.time(new Date(root.ring.at)) : ""; font { family: p.titleFont; pixelSize: 84 } }
  Txt { p: root.p; anchors.horizontalCenter: parent.horizontalCenter; y: 148; width: Math.min(implicitWidth, 480); text: root.ring ? root.ring.label : ""; font.pixelSize: 20 }
  Row {
    anchors.horizontalCenter: parent.horizontalCenter
    y: 186; spacing: 14
    Botao { p: root.p; objectName: "soneca"; width: 200; height: 48; size: 18; text: p.t("ring.snooze"); onClicked: root.snooze() }
    Botao { p: root.p; objectName: "parar"; width: 200; height: 48; size: 18; on: true; text: p.t("ring.stop"); onClicked: root.stop() }
  }
}
