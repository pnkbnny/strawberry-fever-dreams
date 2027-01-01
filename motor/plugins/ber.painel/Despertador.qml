import QtQuick
import "Alarmes.js" as Alarmes

// Behind the clock: timers on the left, alarms on the right, and the sound they make on a page over them.
Item {
  id: root
  property var p
  property int hour: 7
  property int minute: 0
  property var days: []
  property string date: ""      // set by clicking a day on the calendar
  property string editing: ""   // the saved alarm being changed
  property int th: 0
  property int tm: 10
  property int ts: 0
  readonly property int first: p.loc.firstDayOfWeek % 7
  property bool choosing: false

  Component.onCompleted: if (date && Alarmes.next(root, p.now.getTime()) === null) hour = Math.min(23, p.now.getHours() + 1)
  function edit(a) { editing = a.id; hour = a.hour; minute = a.minute; days = a.days; date = a.date; label.text = a.label }
  function clear() { editing = ""; days = []; date = ""; label.text = "" }
  function say(ms) { return Alarmes.clock(ms) }
  function start(ms) { if (ms > 0) { p.save(Alarmes.addTimer(p.alarms, ms, editing ? "" : label.text.trim(), Date.now())); if (!editing) label.text = "" } }
  function when(a) {
    if (a.date) return new Date(a.date + "T12:00").toLocaleDateString(p.loc, p.t("date.short"))
    if (!a.days.length) return p.t("repeat.once")
    if (a.days.length === 7) return p.t("repeat.daily")
    return a.days.slice().sort(function(x, y) { return (x - first + 7) % 7 - (y - first + 7) % 7 }).map(function(d) { return p.loc.standaloneDayName(d, Locale.ShortFormat) }).join(" ")
  }

  Cartao {
  anchors.fill: parent
  p: root.p; title: p.t("clock.title"); titleX: 20; titleWidth: 570
  visible: !root.choosing

  Botao { p: root.p; objectName: "voltar"; anchors { right: parent.right; rightMargin: 20 } y: 2; text: "‹ " + p.t("back"); onClicked: p.page = "" }

  // a name for whichever is made next
  Rectangle {
    x: 658; y: 50; width: 570; height: 36
    color: Qt.alpha(p.accent, 0.08); border { width: 2; color: label.activeFocus ? p.ink : p.accent }
    TextInput {
      id: label
      objectName: "nome"
      anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
      verticalAlignment: TextInput.AlignVCenter
      color: p.ink; selectionColor: p.accent; selectedTextColor: p.paper
      font { family: p.font; pixelSize: 17 }
      maximumLength: 40; clip: true; selectByMouse: true
      onAccepted: focus = false
    }
    Txt { p: root.p; visible: !label.text && !label.activeFocus; x: 14; anchors.verticalCenter: parent.verticalCenter; text: p.t("clock.name"); color: p.soft }
  }

  // timers
  Item {
    x: 20; y: 50; width: 570; height: root.height - 76
    Txt { p: root.p; text: p.t("timer"); font { family: p.titleFont; pixelSize: 28 } color: p.accent }
    Botao { p: root.p; objectName: "som"; anchors.right: parent.right; width: Math.min(implicitWidth, 420); text: "♪ " + p.t("sound.button").arg(p.soundName(p.alarms.sound)).arg(p.num(p.alarms.volume, 0) + "%"); size: 15; onClicked: p.turn(function() { root.choosing = true }, true) }
    Flow {
      y: 46; width: 570; spacing: 8
      Repeater {
        model: [1, 3, 5, 10, 15, 25, 45, 60]
        Botao { required property int modelData; p: root.p; objectName: "timer:" + modelData; width: 64; text: p.num(modelData, 0) + " min"; size: 15; onClicked: root.start(modelData * 60000) }
      }
    }
    Row {
      y: 98; spacing: 12
      Passo { p: root.p; objectName: "th"; limit: 24; value: root.th; label: p.t("unit.h"); onChanged: function(v) { root.th = v } }
      Passo { p: root.p; objectName: "tm"; value: root.tm; label: p.t("unit.min"); onChanged: function(v) { root.tm = v } }
      Passo { p: root.p; objectName: "ts"; step: 5; value: root.ts; label: p.t("unit.s"); onChanged: function(v) { root.ts = v } }
      Botao { p: root.p; objectName: "comecar"; y: 46; width: 170; height: 52; size: 20; on: true; text: p.t("timer.start"); onClicked: root.start((root.th * 3600 + root.tm * 60 + root.ts) * 1000) }
    }
    Flickable {
      y: 282; width: 570; height: parent.height - y; clip: true
      contentHeight: running.height; boundsBehavior: Flickable.StopAtBounds
      Column {
        id: running
        width: 570; spacing: 8
        Repeater {
          model: p.alarms.timers
          Rectangle {
            id: timer
            required property var modelData
            readonly property real rest: Alarmes.left(modelData, root.p.tick)
            readonly property var p: root.p
            width: 570; height: 76
            color: "transparent"
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.alpha(p.accent, 0.4) }
            Hachura { p: root.p; x: 4; anchors { bottom: parent.bottom; bottomMargin: 4 } width: parent.width - 8; height: 10; across: true; level: timer.rest / timer.modelData.total }
            Txt { p: root.p; x: 16; y: 2; width: 180; text: root.say(timer.rest); font { family: p.titleFont; pixelSize: 44 } opacity: timer.modelData.end ? 1 : 0.5 }
            Txt { p: root.p; x: 196; width: controls.x - x - 8; y: 22; text: timer.modelData.label; font.pixelSize: 18 }
            Row {
              id: controls
              anchors { right: parent.right; rightMargin: 10 } y: 16; spacing: 6
              Botao { p: root.p; text: "+1"; size: 15; onClicked: p.save(Alarmes.extendTimer(p.alarms, timer.modelData.id, 60000)) }
              Botao { p: root.p; objectName: "pausar"; size: 15; text: p.t(timer.modelData.end ? "timer.pause" : "timer.resume"); onClicked: p.save(Alarmes.pauseTimer(p.alarms, timer.modelData.id, Date.now())) }
              Botao { p: root.p; objectName: "cancelar"; size: 15; danger: true; on: p.confirming === timer.modelData.id; text: on ? p.t("sound.drop") : "✕"; onClicked: if (on) { p.confirming = ""; p.save(Alarmes.removeTimer(p.alarms, timer.modelData.id)) } else p.ask(timer.modelData.id) }
            }
          }
        }
      }
    }
    Txt { p: root.p; visible: !p.alarms.timers.length; y: 300; text: p.t("timer.none"); color: p.soft }
  }

  // alarms
  Item {
    x: 658; y: 100; width: root.width - x - 20; height: root.height - y - 14
    Row {
      spacing: 6
      Passo { p: root.p; objectName: "ah"; limit: 24; value: root.hour; onChanged: function(v) { root.hour = v } }
      Txt { p: root.p; y: 30; text: ":"; font { family: p.titleFont; pixelSize: 50 } }
      Passo { p: root.p; objectName: "am"; value: root.minute; onChanged: function(v) { root.minute = v } }
    }
    Column {
      x: 210; width: parent.width - x; spacing: 8
      Row {
        spacing: 5
        Repeater {
          model: 7
          Botao {
            required property int index
            readonly property int day: (index + root.first) % 7
            p: root.p; objectName: "dia:" + day
            width: 46; size: 14
            on: root.days.indexOf(day) >= 0
            text: p.loc.standaloneDayName(day, Locale.ShortFormat).replace(".", "")
            onClicked: { root.date = ""; root.days = on ? root.days.filter(function(d) { return d !== day }) : root.days.concat([day]) }
          }
        }
      }
      Row {
        spacing: 8
        Txt { p: root.p; objectName: "quando"; height: 36; verticalAlignment: Text.AlignVCenter; text: root.when(root) + (create.past ? " · " + p.t("alarm.past") : ""); color: create.past ? p.bad : p.soft; width: Math.min(implicitWidth, 320) }
        Botao { p: root.p; visible: root.date !== ""; text: "✕"; size: 14; onClicked: root.date = "" }
      }
      Row {
       spacing: 8
       Botao {
        id: create
        p: root.p; objectName: "salvar"; width: 200; height: 44; size: 19; on: true; text: p.t(root.editing ? "alarm.save" : "alarm.add")
        readonly property bool past: root.date !== "" && Alarmes.next(root, p.now.getTime()) === null
        opacity: past ? 0.4 : 1; enabled: !past
        onClicked: {
          var made = { hour: root.hour, minute: root.minute, days: root.days, date: root.date, label: label.text.trim() }
          if (root.editing) made.id = root.editing
          p.save(Alarmes.addAlarm(Alarmes.removeAlarm(p.alarms, root.editing), made, Date.now()))
          root.clear()
        }
       }
       Botao { p: root.p; visible: root.editing !== ""; height: 44; text: p.t("close.no"); onClicked: root.clear() }
      }
    }
    Flickable {
      y: 152; width: parent.width; height: parent.height - y; clip: true
      contentHeight: saved.height; boundsBehavior: Flickable.StopAtBounds
      Column {
        id: saved
        width: parent.width; spacing: 8
        Repeater {
          model: p.alarms.alarms
          Rectangle {
            id: alarm
            required property var modelData
            readonly property var p: root.p
            objectName: "alarme"
            width: saved.width; height: 64
            color: Qt.alpha(p.accent, root.editing === modelData.id ? 0.26 : touch.containsMouse ? 0.14 : 0)
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.alpha(p.accent, 0.4) }
            MouseArea { id: touch; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.edit(alarm.modelData) }
            Txt { p: root.p; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 120; opacity: alarm.modelData.on ? 1 : 0.5; font { family: p.titleFont; pixelSize: 38 } text: p.time(new Date(2000, 0, 1, alarm.modelData.hour, alarm.modelData.minute)) }
            Txt { p: root.p; x: 140; y: alarm.modelData.label ? 10 : 20; width: 220; text: alarm.modelData.label || root.when(alarm.modelData); font.pixelSize: 18 }
            Txt { p: root.p; visible: alarm.modelData.label !== ""; x: 140; y: 34; width: 220; text: root.when(alarm.modelData); font.pixelSize: 16; color: p.soft }
            Row {
              anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } spacing: 6
              Botao { p: root.p; objectName: "ligar"; width: 96; size: 15; on: alarm.modelData.on; text: p.t(alarm.modelData.on ? "alarm.on" : "alarm.off"); onClicked: p.save(Alarmes.toggleAlarm(p.alarms, alarm.modelData.id, Date.now())) }
              Botao { p: root.p; objectName: "apagar"; size: 15; danger: true; on: p.confirming === alarm.modelData.id; text: on ? p.t("sound.drop") : "✕"
                onClicked: if (on) { p.confirming = ""; if (root.editing === alarm.modelData.id) root.clear(); p.save(Alarmes.removeAlarm(p.alarms, alarm.modelData.id)) } else p.ask(alarm.modelData.id) }
            }
          }
        }
      }
    }
    Txt { p: root.p; visible: !p.alarms.alarms.length; y: 170; text: p.t("alarm.none"); color: p.soft }
  }
  }

  Loader { anchors.fill: parent; active: root.choosing; sourceComponent: Component { Sons { p: root.p; onBack: p.turn(function() { root.choosing = false }, false) } } }
}
