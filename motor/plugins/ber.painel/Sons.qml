import QtQuick

// How the alarms sound: loudness and the user's own audio on the left, the sounds to choose from on the right.
Cartao {
  id: root
  signal back()
  property int volume: p.alarms.volume
  readonly property var all: p.sounds.map(function(id) { return { id: id, own: false } }).concat(p.ownSounds.map(function(s) { return { id: s.id, own: true } }))
  title: p.t("sound.title")
  titleX: 20; titleWidth: 570
  function choose(id) { p.save(Object.assign({}, p.alarms, { sound: id })); p.taste(id, root.volume) }
  function add() { if (link.text.trim() && !p.soundBusy) { p.addSound(link.text); link.text = "" } }
  Component.onDestruction: p.confirming = ""

  Botao { p: root.p; objectName: "voltar:som"; anchors { right: parent.right; rightMargin: 20 } y: 2; text: "‹ " + p.t("back"); onClicked: root.back() }

  Item {
    x: 20; y: 62; width: 570; height: 620
    Txt { p: root.p; text: p.t("sound.volume"); font { family: p.titleFont; pixelSize: 26 } color: p.accent }
    Txt { p: root.p; objectName: "quanto"; anchors.right: parent.right; y: -14; text: p.num(root.volume, 0) + "%"; font { family: p.titleFont; pixelSize: 52 } }
    Item {
      id: slider
      objectName: "volume"
      y: 52; width: 570; height: 60
      // never below 5%: an alarm nobody can hear is no alarm
      function at(x) { root.volume = Math.max(5, Math.min(100, Math.round((x - 20) / (width - 40) * 100))) }
      function done() { p.save(Object.assign({}, p.alarms, { volume: root.volume })); root.volume = Qt.binding(function() { return p.alarms.volume }); p.taste(p.alarms.sound, p.alarms.volume) }
      Accessible.role: Accessible.Slider
      Accessible.name: p.t("sound.volume")
      Rectangle {
        x: 20; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 40; height: 22; color: p.paper; border { width: 2; color: p.ink }
        Hachura { p: root.p; anchors { fill: parent; margins: 4 } across: true; level: root.volume / 100 }
      }
      Adesivo { id: knob; p: root.p; width: 58; x: 20 + (parent.width - 40) * root.volume / 100 - width / 2; anchors.verticalCenter: parent.verticalCenter; name: "caveira-3" }
      Rectangle { visible: !p.kit; x: knob.x + 18; width: 22; height: 44; anchors.verticalCenter: parent.verticalCenter; color: p.accent; border { width: 2; color: p.ink } }
      MouseArea {
        anchors.fill: parent; cursorShape: Qt.PointingHandCursor; preventStealing: true
        onPressed: function(e) { slider.at(e.x) }
        onPositionChanged: function(e) { if (pressed) slider.at(e.x) }
        onReleased: slider.done()
        onWheel: function(e) { root.volume = Math.max(5, Math.min(100, root.volume + (e.angleDelta.y > 0 ? 5 : -5))); settle.restart() }
      }
      Timer { id: settle; interval: 400; onTriggered: slider.done() }
    }
    Txt { p: root.p; y: 126; width: 570; wrapMode: Text.WordWrap; lineHeight: 1.25; text: p.t("sound.note"); color: p.soft }

    Txt { p: root.p; y: 246; text: p.t("sound.own"); font { family: p.titleFont; pixelSize: 26 } color: p.accent }
    Rectangle {
      y: 290; width: 570; height: 42
      color: Qt.alpha(p.accent, 0.08); border { width: 2; color: link.activeFocus ? p.ink : p.accent }
      TextInput {
        id: link
        objectName: "link"
        anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
        verticalAlignment: TextInput.AlignVCenter
        color: p.ink; selectionColor: p.accent; selectedTextColor: p.paper
        font { family: p.font; pixelSize: 17 }
        maximumLength: 2000; clip: true; selectByMouse: true
        onAccepted: root.add()
      }
      Txt { p: root.p; visible: !link.text && !link.activeFocus; x: 14; anchors.verticalCenter: parent.verticalCenter; text: p.t("sound.link"); color: p.soft }
    }
    Row {
      y: 344; spacing: 10; opacity: p.soundBusy ? 0.4 : 1; enabled: !p.soundBusy
      Botao { p: root.p; objectName: "somar"; height: 42; on: true; text: p.t("sound.add"); onClicked: root.add() }
      Botao { p: root.p; objectName: "procurar"; height: 42; text: p.t("sound.pick"); onClicked: p.pickSound(p.t("sound.pick")) }
    }
    Txt { p: root.p; objectName: "aviso"; y: 400; width: 570; wrapMode: Text.WordWrap; lineHeight: 1.25; color: p.soundError && !p.soundBusy ? p.bad : p.soft; text: p.soundBusy ? p.t("sound.busy") : p.soundError ? p.t("sound.error." + p.soundError) : "" }
  }

  Flickable {
    x: 658; y: 56; width: 570; height: root.height - y - 20
    contentHeight: list.height; clip: true; boundsBehavior: Flickable.StopAtBounds
    Column {
      id: list
      width: parent.width
      Repeater {
        model: root.all
        Item {
          id: row
          required property var modelData
          readonly property bool chosen: p.alarms.sound === modelData.id
          readonly property bool asking: p.confirming === modelData.id
          readonly property var p: root.p
          objectName: "som:" + modelData.id
          width: 570; height: 54
          Rectangle { anchors { fill: parent; margins: 1 } color: Qt.alpha(p.accent, row.chosen ? 0.22 : touch.containsMouse ? 0.12 : 0) }
          Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.alpha(p.accent, 0.4) }
          MouseArea { id: touch; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.choose(row.modelData.id) }
          Adesivo { p: root.p; visible: row.chosen && p.kit; x: 6; width: 42; anchors.verticalCenter: parent.verticalCenter; name: "caveira-1" }
          Rectangle { visible: !row.chosen || !p.kit; x: 20; width: 14; height: 14; rotation: 45; anchors.verticalCenter: parent.verticalCenter; color: row.chosen ? p.accent : "transparent"; border { width: 2; color: p.accent } }
          Txt { p: root.p; x: 60; width: buttons.x - x - 8; anchors.verticalCenter: parent.verticalCenter; text: row.asking ? p.t("sound.drop.ask").arg(p.soundName(row.modelData.id)) : p.soundName(row.modelData.id); font { pixelSize: 20; bold: row.chosen } }
          Row {
            id: buttons
            anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 6
            Botao { p: root.p; objectName: "ouvir:" + row.modelData.id; visible: !row.asking; width: 44; text: "▶"; onClicked: p.taste(row.modelData.id, root.volume) }
            Botao { p: root.p; objectName: "tirar:" + row.modelData.id; visible: row.modelData.own; danger: true; on: row.asking; text: row.asking ? p.t("sound.drop") : "✕"
              onClicked: if (row.asking) { p.confirming = ""; p.dropSound(row.modelData.id) } else p.ask(row.modelData.id) }
            Botao { p: root.p; visible: row.asking; text: p.t("close.no"); onClicked: p.confirming = "" }
          }
        }
      }
    }
  }
}
