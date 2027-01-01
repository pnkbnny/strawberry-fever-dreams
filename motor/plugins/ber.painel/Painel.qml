import QtQuick
import "Alarmes.js" as Alarmes

// The whole drawing, with everything it shows handed in, so it also renders outside the shell.
Item {
  id: root
  property var d: null            // one line of coleta.py
  property var apps: []           // { key, name, icon, lock, order, cpu, mem }, heaviest first
  property var procs: []          // the same plus core, gpu and vram
  property var alarms: Alarmes.empty()
  property real tick: Date.now()  // moves every second while a timer runs
  property var t: function(key) { return key }
  property var num: function(v, dec) { return v.toFixed(dec || 0) }
  property string kit: ""         // theme's kit folder as a URL, "" when it has none
  property string font: "monospace"
  property string titleFont: font
  property color ink: "#f4e6ec"
  property color accent: "#f2afce"
  property color bad: "#e5394f"
  property color paper: "#0c0a0b"
  property color soft: "#ac9ea4"
  property int anim: 600
  property date now: new Date()
  property var loc: Qt.locale()
  signal order(var what)          // for coleta.py: close this
  signal save(var state)          // new alarms and timers
  signal open(string path)
  signal taste(string sound, int volume)
  signal addSound(string what)    // a path or a YouTube link
  signal pickSound(string title)
  signal dropSound(string sound)

  readonly property var sounds: ["sininhos", "caixinha", "despertador", "fliperama", "nuvem"]
  property var ownSounds: []      // { id: "own:name", name }
  property bool soundBusy: false
  property string soundError: ""
  function soundName(id) { return id.indexOf("own:") === 0 ? id.slice(4) : t("sound." + id) }

  property string page: ""        // "", cpu, gpu, mem, disk, apps or clock
  property string shown: ""       // the page on view: follows `page` once it has turned
  property string confirming: ""  // the row asking whether to close
  property var closing: ({})      // row key -> when it was told to close
  property real beat: 0
  property var history: ({})

  readonly property var skies: ({ clear: "sol-3", night: "planeta-0", partly: "nuvem-0", cloudy: "nuvem-5", fog: "nuvem-5", rain: "gota-1", snow: "estrela-3", storm: "raio-1" })
  readonly property string mood: !d ? "calm"
    : Math.max(d.cpu.temp || 0, d.gpu ? d.gpu.temp : 0) >= 85 ? "busy.temp"
    : d.cpu.use >= 85 ? "busy.cpu" : d.gpu && d.gpu.use >= 90 ? "busy.gpu"
    : useOf("mem") >= 90 ? "busy.mem" : d.io >= 40 ? "busy.disk" : "calm"
  readonly property var appRows: apps.map(function(a) { return Object.assign({}, a, { a: num(a.cpu, 0) + "%", b: size(a.mem) }) })
  readonly property var timer: Alarmes.nextTimer(alarms, tick)
  readonly property var alarm: Alarmes.soonest(alarms)

  onDChanged: {
    if (!d) return
    beat = Date.now()
    var h = {}
    function keep(key, v) { h[key] = (history[key] || []).concat([v]).slice(-60) }
    keep("cpu", d.cpu.use); keep("gpu", d.gpu ? d.gpu.use : 0); keep("mem", useOf("mem")); keep("disk", useOf("disk")); keep("down", d.net ? d.net.down : 0); keep("up", d.net ? d.net.up : 0)
    history = h
    // Gone means closed: opened again later, it starts clean.
    var alive = {}, still = {}
    apps.concat(procs).forEach(function(r) { alive[r.key] = true })
    for (var k in closing) if (alive[k]) still[k] = closing[k]
    closing = still
  }
  onConfirmingChanged: if (confirming) doubt.restart()
  onPageChanged: { confirming = ""; turn(function() { root.shown = root.page; calendar.ahead = 0 }, page !== "") }
  function turn(change, ahead) { leaf.turn(change, ahead) }
  Timer { id: doubt; interval: 8000; onTriggered: root.confirming = "" }

  function useOf(page) { return !d ? 0 : page === "cpu" ? d.cpu.use : page === "gpu" ? (d.gpu ? d.gpu.use : 0) : page === "mem" ? d.mem.used / d.mem.total * 100 : page === "disk" && d.disk ? d.disk.use : 0 }
  function rate(v) { return v >= 1e6 ? num(v / 1e6, 1) + " MB/s" : num(v / 1e3, 0) + " kB/s" }
  function ask(key) { confirming = key }
  function forget(key) { var c = Object.assign({}, closing); delete c[key]; closing = c; confirming = "" }
  function close(row, force) {
    var c = Object.assign({}, closing)
    c[row.key] = Date.now(); closing = c; confirming = ""
    order(force ? Object.assign({ force: true }, row.order) : row.order)
  }
  function gb(bytes) { return num(bytes / 1e9, bytes < 1e10 ? 1 : 0) }
  function gib(bytes) { return num(bytes / 1073741824, 1) }
  function size(bytes) { return bytes >= 1e9 ? gib(bytes) + " GB" : num(bytes / 1048576, 0) + " MB" }
  function time(date) { return date.toLocaleTimeString(loc, "HH:mm") }
  function capital(s) { return s.charAt(0).toUpperCase() + s.slice(1) }
  // The 42 cells of a month: each day's number, 0 outside it.
  function month(year, m, firstDay) {
    var skip = (new Date(year, m, 1).getDay() - firstDay + 7) % 7, last = new Date(year, m + 1, 0).getDate()
    return Array.from({ length: 42 }, function(_, i) { var n = i - skip + 1; return n >= 1 && n <= last ? n : 0 })
  }

  component Medidor: Cartao {
    id: gauge
    property string key
    property var temp: null
    property string note: ""
    readonly property real use: root.useOf(key)
    readonly property string heat: temp === null ? "" : temp >= 85 ? "temp.hot" : temp >= 70 ? "temp.warm" : "temp.ok"
    p: root
    objectName: "medidor:" + key
    clickable: true
    onClicked: root.page = key
    width: 134; height: 164
    Txt { p: root; width: parent.width; text: root.t(gauge.key) + " ›"; font { family: root.titleFont; pixelSize: 22 } color: root.accent }
    Morango { p: root; x: -6; y: 36; width: 78; use: gauge.use; extra: gauge.key }
    Txt { p: root; x: 64; y: 56; width: parent.width - x + 8; text: root.num(gauge.use, 0) + "%"; font { family: root.titleFont; pixelSize: 32 } color: gauge.use >= 85 ? root.bad : root.ink }
    Txt { p: root; y: 126; width: parent.width; font.pixelSize: 15; text: gauge.temp === null ? gauge.note : root.num(gauge.temp, 0) + "° " + root.t(gauge.heat); color: gauge.heat === "temp.hot" ? root.bad : root.ink }
  }

  Item {
    width: 1280; height: 720
    anchors.centerIn: parent
    scale: Math.min(root.width / width, root.height / height)

    Virada { id: leaf; p: root; z: 1; source: book; x: 8; y: 8; width: 1264; height: 704; duration: root.anim * 1.4 }
    Item {
    id: book
    x: 8; y: 8; width: 1264; height: 704
    Item {
    x: -8; y: -8; width: 1280; height: 720
    Caderno { p: root; anchors { fill: parent; margins: 8 } }

    Loader {
      x: 16; y: 24; width: 1248; height: 682
      active: root.shown !== ""
      sourceComponent: root.shown === "clock" ? clockPage : detailPage
      Component { id: clockPage; Despertador { p: root; date: root.picked } }
      Component { id: detailPage; Detalhe { p: root; page: root.shown === "clock" ? "" : root.shown } }
    }

    Item {
      anchors.fill: parent
      visible: root.shown === ""

      // ---- left page

      Cartao {
        id: clockCard
        p: root; objectName: "relogio"
        x: 36; y: 24; width: 570; height: 236
        clickable: true
        onClicked: { root.picked = ""; root.page = "clock" }
        readonly property bool timing: root.timer !== null
        Sigilo { visible: !clockCard.timing; p: root; shape: "wing"; x: 2; y: 22; width: 104; height: 130; tint: Qt.darker(root.accent, 1.35) }
        Sigilo { visible: !clockCard.timing; p: root; shape: "wing"; x: 464; y: 22; width: 104; height: 130; tint: Qt.darker(root.accent, 1.35); transform: Scale { origin.x: 52; xScale: -1 } }
        Txt {
          p: root
          x: clockCard.timing ? 0 : (parent.width - width) / 2
          y: clockCard.timing ? 20 : -6
          text: root.time(root.now)
          font { family: root.titleFont; pixelSize: clockCard.timing ? 126 : 158 }
        }
        Column {
          visible: clockCard.timing
          x: 316; y: 26; width: 250; spacing: 2
          Txt { p: root; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.timer ? root.timer.label || root.t("timer") : ""; font.pixelSize: 18; color: root.accent }
          Txt { p: root; objectName: "contagem"; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: root.timer ? Alarmes.clock(Alarmes.left(root.timer, root.tick)) : ""; font { family: root.titleFont; pixelSize: text.length > 5 ? 56 : 74 } opacity: root.timer && root.timer.end ? 1 : 0.5 }
          Hachura { p: root; width: parent.width; height: 14; across: true; level: root.timer ? Alarmes.left(root.timer, root.tick) / root.timer.total : 0 }
        }
        Txt {
          p: root
          anchors.horizontalCenter: parent.horizontalCenter
          y: 154; width: Math.min(implicitWidth, 560)
          text: root.capital(root.now.toLocaleDateString(root.loc, root.t("date")))
          font { family: root.titleFont; pixelSize: 29 } color: root.accent
        }
        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          y: 190; height: 46; spacing: 10
          Adesivo { p: root; width: 46; name: root.mood === "calm" ? "caveira-3" : "caveira-1" }
          Txt { p: root; height: 46; verticalAlignment: Text.AlignVCenter; text: root.t(root.mood); font.pixelSize: 20; color: root.mood === "calm" ? root.ink : root.bad }
          Txt {
            p: root
            height: 46; verticalAlignment: Text.AlignVCenter; color: root.soft; font.pixelSize: 16
            text: !root.d ? "" : "· " + (root.alarm ? root.t("clock.next").arg(root.time(new Date(root.alarm.at)))
              : root.t("uptime").arg(root.num(Math.floor(root.d.uptime / 3600), 0)).arg(root.num(Math.floor(root.d.uptime / 60) % 60, 0)))
          }
        }
      }

      Row {
        x: 36; y: 282; spacing: 11
        visible: root.d !== null
        Medidor { key: "cpu"; temp: root.d && root.d.cpu.temp ? root.d.cpu.temp : null }
        Medidor { key: "gpu"; visible: !!(root.d && root.d.gpu); temp: root.d && root.d.gpu ? root.d.gpu.temp : null }
        Medidor { key: "mem"; note: root.d ? root.t("mem.of").arg(root.gib(root.d.mem.used)).arg(root.gib(root.d.mem.total)) : "" }
        Medidor { key: "disk"; note: root.d && root.d.disk ? root.rate(root.d.disk.read + root.d.disk.write) : "" }
      }

      Cartao {
        p: root; objectName: "programas"
        title: root.t("apps") + " ›"; titleWidth: 400
        visible: root.d !== null
        x: 36; y: 456; width: 570; height: 236
        clickable: true
        onClicked: root.page = "apps"
        Txt { p: root; x: 396; y: 16; width: 50; horizontalAlignment: Text.AlignRight; text: root.t("apps.cpu"); font.pixelSize: 15; color: root.soft }
        Txt { p: root; x: 446; y: 16; width: 80; horizontalAlignment: Text.AlignRight; text: root.t("apps.mem"); font.pixelSize: 15; color: root.soft }
        Lista { p: root; y: 40; width: 570; height: 190; colA: 56; colB: 84; source: root.appRows.slice(0, 5) }
      }

      // ---- right page

      Folha {
        id: calendar
        property int ahead: 0       // months from this one
        readonly property date shown: new Date(root.now.getFullYear(), root.now.getMonth() + ahead, 1)
        readonly property int first: root.loc.firstDayOfWeek % 7
        readonly property color pen: Qt.darker(root.accent, 2.3)
        function iso(n) { return shown.getFullYear() + "-" + ("0" + (shown.getMonth() + 1)).slice(-2) + "-" + ("0" + n).slice(-2) }
        function go(by) { flip.turn(function() { calendar.ahead += by }, by > 0) }
        p: root; bound: true
        x: 676; y: 22; width: 308; height: 276
        Txt { p: root; objectName: "mes"; anchors.horizontalCenter: parent.horizontalCenter; y: 22; text: root.capital(root.loc.standaloneMonthName(calendar.shown.getMonth(), Locale.LongFormat)) + " " + calendar.shown.getFullYear(); font { family: root.titleFont; pixelSize: 25 } color: root.paper
          TapHandler { onTapped: if (calendar.ahead) calendar.go(-calendar.ahead) } }
        component Arrow: Txt {
          property int by
          p: root; y: 18; width: 44; height: 38; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
          font { pixelSize: 30; bold: true } color: root.paper
          MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: calendar.go(parent.by) }
        }
        Arrow { objectName: "mes-"; x: 16; by: -1; text: "‹" }
        Arrow { objectName: "mes+"; x: parent.width - 60; by: 1; text: "›" }
        Grid {
          x: 14; y: 58; columns: 7
          Repeater {
            model: 7
            Txt {
              required property int index
              readonly property int day: (index + calendar.first) % 7
              p: root; width: 40; height: 24
              horizontalAlignment: Text.AlignHCenter
              text: root.loc.standaloneDayName(day, Locale.NarrowFormat).toUpperCase()
              color: day % 6 ? root.paper : calendar.pen; font { pixelSize: 16; bold: true }
            }
          }
          Repeater {
            model: root.month(calendar.shown.getFullYear(), calendar.shown.getMonth(), calendar.first)
            Item {
              id: day
              required property int modelData
              required property int index
              readonly property date at: new Date(calendar.shown.getFullYear(), calendar.shown.getMonth(), modelData)
              readonly property date start: new Date(root.now.getFullYear(), root.now.getMonth(), root.now.getDate())
              readonly property bool today: modelData > 0 && at.getTime() === start.getTime()
              readonly property bool past: at < start
              readonly property bool weekend: (index + calendar.first) % 7 % 6 === 0
              readonly property bool rings: modelData > 0 && root.alarms.alarms.some(function(a) { return a.on && a.at && new Date(a.at).toDateString() === day.at.toDateString() })
              objectName: "dia" + modelData
              width: 40; height: 30
              // not `visible`: a Grid closes the gap an invisible cell leaves
              opacity: modelData > 0 ? 1 : 0
              enabled: modelData > 0
              Rectangle { visible: !day.today && point.containsMouse; anchors.centerIn: parent; width: 34; height: 28; color: Qt.alpha(root.paper, 0.18) }
              Canvas {      // today in a black heart, the days gone by struck out
                visible: day.today || day.past; anchors.centerIn: parent; width: 44; height: 40
                property color tint: day.today ? root.paper : Qt.alpha(calendar.pen, 0.55)
                onTintChanged: requestPaint()
                onPaint: {
                  var c = getContext("2d"); c.reset(); c.fillStyle = tint; c.beginPath()
                  if (day.today) { c.moveTo(22, 38); c.bezierCurveTo(-9, 18, 3, -7, 22, 7); c.bezierCurveTo(41, -7, 53, 18, 22, 38) }
                  else { c.moveTo(9, 29); c.quadraticCurveTo(21, 18, 35, 12); c.quadraticCurveTo(23, 21, 9, 29) }
                  c.closePath(); c.fill()
                }
              }
              Txt { p: root; anchors.centerIn: parent; text: root.num(day.modelData, 0); font { pixelSize: 18; bold: day.today || day.weekend } color: day.today ? root.accent : day.weekend || day.past ? calendar.pen : root.paper }
              Rectangle { visible: day.rings; width: 9; height: 9; rotation: 45; x: 30; y: 2; color: root.bad; border { width: 1; color: root.paper } }
              MouseArea { id: point; anchors.fill: parent; enabled: !day.past; hoverEnabled: true; cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: { root.picked = calendar.iso(day.modelData); root.page = "clock" } }
            }
          }
        }
      }

      Virada { id: flip; p: root; pad: true; source: calendar; x: calendar.x; y: calendar.y; width: calendar.width; height: calendar.height; duration: root.anim * 0.7 }

      Cartao {
        id: sky
        titleWidth: 200
        readonly property var w: root.d ? root.d.weather : null
        p: root; title: root.t("weather")
        x: 1006; y: 24; width: 238; height: 270
        Txt { p: root; visible: !sky.w; y: 60; width: parent.width; wrapMode: Text.WordWrap; text: root.t("weather.off"); color: root.soft }
        Item {
          visible: !!sky.w
          anchors.fill: parent
          Adesivo { p: root; x: -6; y: 42; width: 100; name: sky.w ? root.skies[sky.w.night && sky.w.sky === "clear" ? "night" : sky.w.sky] : "" }
          Txt { p: root; x: 102; y: 42; width: 136; text: sky.w ? root.num(sky.w.temp, 0) + "°" : ""; font { family: root.titleFont; pixelSize: 62 } }
          Txt { p: root; x: 102; y: 114; width: 136; text: sky.w ? root.t("sky." + sky.w.sky) : ""; font.pixelSize: 18 }
          Row {
            y: 156
            Repeater {
              model: sky.w ? sky.w.days : []
              Column {
                id: next
                required property var modelData
                width: 79
                Txt { p: root; width: parent.width; horizontalAlignment: Text.AlignHCenter; color: root.soft; font.pixelSize: 15; text: new Date(next.modelData.date + "T12:00").toLocaleDateString(root.loc, "ddd") }
                Adesivo { p: root; width: 50; anchors.horizontalCenter: parent.horizontalCenter; name: root.skies[next.modelData.sky] }
                Txt { p: root; visible: !root.kit; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; text: root.t("sky." + next.modelData.sky) }
                Txt { p: root; width: parent.width; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 16; text: root.num(next.modelData.max, 0) + "° " + root.num(next.modelData.min, 0) + "°" }
              }
            }
          }
        }
      }

      Cartao {
        p: root; title: root.t("disks.space")
        visible: root.d !== null
        x: 676; y: 310; width: 568; height: 212
        Row {
          y: 42
          Repeater {
            model: root.d ? root.d.disks.length : 0
            Item {
              id: disk
              required property int index
              readonly property var r: root.d.disks[index] || ({ free: 0, total: 1, name: "", path: "" })
              readonly property real used: 1 - r.free / r.total
              objectName: "disco:" + index
              width: 568 / Math.max(1, root.d.disks.length); height: 172
              Rectangle { anchors.fill: parent; color: Qt.alpha(root.accent, touch.containsMouse ? 0.14 : 0) }
              Frasco { p: root; x: (parent.width - width) / 2 - 12; width: 94; level: disk.used; kind: [1, 3, 5][disk.index % 3] }
              Txt { p: root; x: parent.width / 2 + 12; y: 2; text: root.num(disk.used * 100, 0) + "%"; font { family: root.titleFont; pixelSize: 26 } color: disk.used >= 0.9 ? root.bad : root.ink }
              Txt { p: root; y: 124; width: parent.width - 6; x: 3; horizontalAlignment: Text.AlignHCenter; text: disk.r.name || root.t("disk.system"); font.bold: true }
              Txt { p: root; y: 147; width: parent.width - 6; x: 3; horizontalAlignment: Text.AlignHCenter; text: root.t("disk.free").arg(root.gb(disk.r.free)); color: disk.used >= 0.9 ? root.bad : root.ink; font.pixelSize: 15 }
              MouseArea { id: touch; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.open(disk.r.path) }
            }
          }
        }
      }

      Cartao {
        id: net
        readonly property bool up: !!(root.d && root.d.net)
        p: root; title: root.t("net")
        visible: root.d !== null
        x: 676; y: 534; width: 568; height: 158
        component Flow_: Item {
          id: flow
          property string key
          property string figure
          readonly property real speed: net.up ? root.d.net[key] : 0
          width: 220; height: 58
          Adesivo {
            id: fig
            p: root; name: flow.figure; width: 58; y: 0
            // hops once per reading while something is moving
            SequentialAnimation {
              id: hop
              NumberAnimation { target: fig; property: "y"; to: flow.key === "up" ? -7 : 7; duration: root.anim / 2; easing.type: Easing.OutCubic }
              NumberAnimation { target: fig; property: "y"; to: 0; duration: root.anim / 2; easing.type: Easing.OutCubic }
            }
          }
          onSpeedChanged: if (speed > 50000 && root.anim > 0 && root.shown === "") hop.restart()
          Txt { p: root; x: 66; width: 150; text: root.t("net." + flow.key); color: flow.key === "up" ? root.soft : root.accent; font.pixelSize: 15 }
          Row {
            x: 66; y: 15; spacing: 6
            Txt { id: amount; p: root; text: flow.speed >= 1e6 ? root.num(flow.speed / 1e6, 1) : root.num(flow.speed / 1e3, 0); font { family: root.titleFont; pixelSize: 34 } }
            Txt { p: root; anchors.baseline: amount.baseline; text: flow.speed >= 1e6 ? "MB/s" : "kB/s"; font.pixelSize: 16 }
          }
        }
        Flow_ { visible: net.up; y: 40; key: "down"; figure: "gota-1" }
        Flow_ { visible: net.up; y: 99; key: "up"; figure: "asa-0" }
        Item {
          id: traffic
          // never less than 1 MB/s, or idle chatter would look like a busy line
          readonly property real peak: Math.max(1e6, Math.max.apply(null, (root.history.down || [0]).concat(root.history.up || [0])))
          visible: net.up
          x: 240; y: 64; width: 328; height: 88
          Grafico { p: root; anchors.fill: parent; peak: traffic.peak; values: root.history.down || [] }
          Grafico { p: root; anchors.fill: parent; peak: traffic.peak; values: root.history.up || []; tint: root.soft }
          Txt { p: root; anchors.right: parent.right; y: -20; text: root.num(traffic.peak / 1e6, 0) + " MB/s"; font.pixelSize: 14; color: root.soft }
        }
        Row {
          visible: !net.up
          y: 52; spacing: 16
          Adesivo { p: root; width: 84; name: "caveira-5" }
          Txt { p: root; height: 84; verticalAlignment: Text.AlignVCenter; text: root.t("net.off"); color: root.bad; font.pixelSize: 22 }
        }
      }
    }
    }
    }
  }
  property string picked: ""      // a day chosen on the calendar, YYYY-MM-DD
}
