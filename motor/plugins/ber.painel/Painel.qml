import QtQuick

// The whole drawing, with everything it shows handed in, so it also renders outside the shell.
Item {
  id: root
  property var d: null            // one line of coleta.py
  property var apps: []           // { name, icon, cpu, mem }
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
  readonly property var skies: ({ clear: "sol-3", night: "planeta-0", partly: "nuvem-0", cloudy: "nuvem-5", fog: "nuvem-5", rain: "gota-1", snow: "estrela-3", storm: "raio-1" })

  readonly property real ramUse: d ? d.mem.used / d.mem.total * 100 : 0
  readonly property string mood: !d ? "calm"
    : Math.max(d.cpu.temp || 0, d.gpu ? d.gpu.temp : 0) >= 85 ? "busy.temp"
    : d.cpu.use >= 85 ? "busy.cpu" : d.gpu && d.gpu.use >= 90 ? "busy.gpu"
    : ramUse >= 90 ? "busy.mem" : d.io >= 40 ? "busy.disk" : "calm"

  function gb(bytes) { return num(bytes / 1e9, bytes < 1e10 ? 1 : 0) }
  function gib(bytes) { return num(bytes / 1073741824, 1) }
  function speed(b) { return b >= 1e6 ? num(b / 1e6, 1) + " MB/s" : num(b / 1e3, 0) + " kB/s" }

  function capital(s) { return s.charAt(0).toUpperCase() + s.slice(1) }
  // The 42 cells of a month: each day's number, 0 outside it.
  function month(year, m, firstDay) {
    var skip = (new Date(year, m, 1).getDay() - firstDay + 7) % 7, last = new Date(year, m + 1, 0).getDate()
    return Array.from({ length: 42 }, function(_, i) { var n = i - skip + 1; return n >= 1 && n <= last ? n : 0 })
  }

  component Txt: Text {
    textFormat: Text.PlainText
    color: root.ink
    font.family: root.font
    font.pixelSize: 17
    elide: Text.ElideRight
  }
  component Title: Txt { font.family: root.titleFont; font.pixelSize: 25; color: root.accent }
  component Sticker: Image {
    property string name
    source: root.kit && name ? root.kit + "icones/" + name + ".png" : ""
    visible: source != ""
    height: width
    mipmap: true
    smooth: true
  }
  component Card: Rectangle {
    color: Qt.alpha(root.paper, 0.93)
    radius: 14
    border { width: 2; color: root.accent }
    Item {
      anchors { fill: parent; margins: 2 }
      clip: true
      Image { source: root.kit ? root.kit + "papel-interface.png" : ""; width: 1920; height: 1440 }
    }
  }

  // A strawberry that fills from the bottom; a plain jar when the theme has no stickers.
  component Berry: Item {
    id: berry
    property real use: 0
    property real level: Math.max(0, Math.min(100, use)) / 100
    readonly property bool heavy: use >= 85
    height: width
    Behavior on level { NumberAnimation { duration: root.anim; easing.type: Easing.OutCubic } }
    Sticker { anchors.fill: parent; name: "olho-5-g"; opacity: 0.3 }
    Item {
      // The drawing itself sits between 9% and 93% of the image.
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
      height: parent.height * (0.09 + 0.84 * berry.level)
      clip: true
      Sticker { width: berry.width; anchors.bottom: parent.bottom; name: berry.heavy ? "olho-1-g" : "olho-0-g" }
    }
    Jar { visible: !root.kit; anchors { fill: parent; margins: 20 } level: berry.level; full: berry.heavy }
    Sticker { visible: berry.heavy && root.kit; width: parent.width * 0.42; anchors { right: parent.right; bottom: parent.bottom } name: "caveira-3" }
  }
  component Jar: Rectangle {
    property real level: 0
    property bool full: false
    color: Qt.alpha(root.accent, 0.12)
    radius: 12
    border { width: 3; color: root.ink }
    Rectangle {
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 6 }
      height: Math.max(4, (parent.height - 12) * parent.level)
      radius: 7
      color: parent.full ? root.bad : root.accent
    }
  }

  component Gauge: Card {
    id: gauge
    property string title
    property real use: 0
    property var temp: null
    property string note: ""
    readonly property string heat: temp === null ? "" : temp >= 85 ? "temp.hot" : temp >= 70 ? "temp.warm" : "temp.ok"
    width: 406; height: 158
    Berry { id: fruit; x: 16; anchors.verticalCenter: parent.verticalCenter; width: 150; use: gauge.use }
    Column {
      anchors { left: fruit.right; leftMargin: 14; right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
      Title { width: parent.width; text: gauge.title }
      Txt {
        width: parent.width
        text: root.num(gauge.use, 0) + "%"
        font { family: root.titleFont; pixelSize: 56 }
        color: gauge.use >= 85 ? root.bad : root.ink
      }
      Txt {
        width: parent.width
        text: gauge.temp === null ? gauge.note : root.num(gauge.temp, 0) + "° " + root.t(gauge.heat)
        font.pixelSize: 18
        color: gauge.heat === "temp.hot" ? root.bad : root.ink
      }
    }
  }

  Item {
    width: 1280; height: 720
    anchors.centerIn: parent
    scale: Math.min(root.width / width, root.height / height)

    Row {
      x: 16; y: 14
      spacing: 15

      Card {
        width: 560; height: 262
        Txt {
          id: clock
          anchors.horizontalCenter: parent.horizontalCenter
          y: -8
          text: root.now.toLocaleTimeString(root.loc, "HH:mm")
          font { family: root.titleFont; pixelSize: 168 }
        }
        Title {
          anchors.horizontalCenter: parent.horizontalCenter
          y: 164; width: Math.min(implicitWidth, 530)
          text: root.capital(root.now.toLocaleDateString(root.loc, root.t("date")))
          font.pixelSize: 28
        }
        Row {
          anchors.horizontalCenter: parent.horizontalCenter
          y: 206; height: 46; spacing: 10
          Sticker { width: 46; name: root.mood === "calm" ? "coracao-2" : "caveira-1" }
          Txt { height: 46; verticalAlignment: Text.AlignVCenter; text: root.t(root.mood); font.pixelSize: 20; color: root.mood === "calm" ? root.ink : root.bad }
          Txt {
            height: 46; verticalAlignment: Text.AlignVCenter; color: root.soft; font.pixelSize: 16
            text: root.d ? "· " + root.t("uptime").arg(root.num(Math.floor(root.d.uptime / 3600), 0)).arg(root.num(Math.floor(root.d.uptime / 60) % 60, 0)) : ""
          }
        }
      }

      Card {
        id: calendar
        readonly property int first: root.loc.firstDayOfWeek % 7
        readonly property real cell: 42
        width: 334; height: 262
        Title { x: 20; y: 8; width: 294; text: root.capital(root.loc.standaloneMonthName(root.now.getMonth(), Locale.LongFormat)) + " " + root.now.getFullYear() }
        Grid {
          x: 20; y: 46; columns: 7
          Repeater {
            model: 7
            Txt {
              required property int index
              width: calendar.cell; height: 24
              horizontalAlignment: Text.AlignHCenter
              text: root.loc.standaloneDayName((index + calendar.first) % 7, Locale.NarrowFormat).toUpperCase()
              color: root.soft; font.pixelSize: 15
            }
          }
          Repeater {
            model: root.month(root.now.getFullYear(), root.now.getMonth(), calendar.first)
            Item {
              id: day
              required property int modelData
              readonly property bool today: modelData === root.now.getDate()
              width: calendar.cell; height: 30
              Rectangle { visible: day.today; anchors.centerIn: parent; width: 36; height: 28; radius: 10; color: root.accent }
              Txt { visible: day.modelData > 0; anchors.centerIn: parent; text: root.num(day.modelData, 0); font.bold: day.today; color: day.today ? root.paper : root.ink }
            }
          }
        }
      }

      Card {
        id: sky
        readonly property var w: root.d ? root.d.weather : null
        width: 324; height: 262
        Title { x: 20; y: 8; width: 284; text: root.t("weather") }
        Txt { visible: !sky.w; x: 20; y: 110; width: 284; text: root.t("weather.off"); color: root.soft }
        Item {
          visible: !!sky.w
          anchors.fill: parent
          Sticker { x: 18; y: 46; width: 96; name: sky.w ? root.skies[sky.w.night && sky.w.sky === "clear" ? "night" : sky.w.sky] : "" }
          Txt { x: 126; y: 40; width: 190; text: sky.w ? root.num(sky.w.temp, 0) + "°" : ""; font { family: root.titleFont; pixelSize: 62 } }
          Txt { x: 126; y: 116; width: 190; text: sky.w ? root.t("sky." + sky.w.sky) : ""; font.pixelSize: 19 }
          Row {
            x: 12; y: 154
            Repeater {
              model: sky.w ? sky.w.days : []
              Column {
                id: ahead
                required property var modelData
                width: 100
                Txt { width: 100; horizontalAlignment: Text.AlignHCenter; color: root.soft; font.pixelSize: 15; text: new Date(ahead.modelData.date + "T12:00").toLocaleDateString(root.loc, "ddd") }
                Sticker { width: 46; anchors.horizontalCenter: parent.horizontalCenter; name: root.skies[ahead.modelData.sky] }
                Txt { visible: !root.kit; width: 100; horizontalAlignment: Text.AlignHCenter; font.pixelSize: 14; text: root.t("sky." + ahead.modelData.sky) }
                Txt { width: 100; horizontalAlignment: Text.AlignHCenter; text: root.num(ahead.modelData.max, 0) + "° " + root.num(ahead.modelData.min, 0) + "°" }
              }
            }
          }
        }
      }
    }

    Row {
      x: 16; y: 289
      spacing: 15
      visible: root.d !== null
      Gauge { title: root.t("cpu"); use: root.d ? root.d.cpu.use : 0; temp: root.d && root.d.cpu.temp ? root.d.cpu.temp : null }
      Gauge { visible: !!(root.d && root.d.gpu); title: root.t("gpu"); use: root.d && root.d.gpu ? root.d.gpu.use : 0; temp: root.d && root.d.gpu ? root.d.gpu.temp : null }
      Gauge { title: root.t("mem"); use: root.ramUse; note: root.d ? root.t("mem.of").arg(root.gib(root.d.mem.used)).arg(root.gib(root.d.mem.total)) : "" }
    }

    Row {
      x: 16; y: 460
      spacing: 15
      visible: root.d !== null

      Card {
        width: 500; height: 246
        Title { x: 20; y: 8; width: 290; text: root.t("apps") }
        Txt { x: 310; y: 17; width: 70; horizontalAlignment: Text.AlignRight; text: root.t("apps.cpu"); color: root.soft; font.pixelSize: 15 }
        Txt { x: 390; y: 17; width: 90; horizontalAlignment: Text.AlignRight; text: root.t("apps.mem"); color: root.soft; font.pixelSize: 15 }
        Column {
          x: 20; y: 46
          Repeater {
            model: root.apps
            Item {
              required property var modelData
              width: 460; height: 38
              Image { id: icon; width: 30; height: 30; anchors.verticalCenter: parent.verticalCenter; source: modelData.icon; sourceSize: Qt.size(68, 68); visible: status === Image.Ready }
              Sticker { width: 34; x: -2; anchors.verticalCenter: parent.verticalCenter; name: "estrela-0"; visible: !icon.visible && root.kit }
              Txt { x: 48; width: 244; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; font.pixelSize: 20 }
              Txt { x: 290; width: 70; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: root.num(modelData.cpu, 0) + "%"; font.pixelSize: 20 }
              Txt { x: 365; width: 95; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignRight; text: root.gib(modelData.mem) + " GB"; font.pixelSize: 20 }
            }
          }
        }
      }

      Card {
        width: 500; height: 246
        Title { x: 20; y: 8; width: 460; text: root.t("disks") }
        Row {
          x: 12; y: 46
          Repeater {
            model: root.d ? root.d.disks : []
            Item {
              id: disk
              required property var modelData
              readonly property real used: 1 - modelData.free / modelData.total
              width: 476 / Math.max(1, root.d.disks.length); height: 194
              Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 66; height: 14; radius: 5; color: root.ink }
              Jar { anchors.horizontalCenter: parent.horizontalCenter; y: 11; width: 86; height: 124; level: disk.used; full: disk.used >= 0.9 }
              Txt { y: 142; width: parent.width - 6; x: 3; horizontalAlignment: Text.AlignHCenter; text: disk.modelData.name || root.t("disk.system"); font.bold: true }
              Txt { y: 167; width: parent.width - 6; x: 3; horizontalAlignment: Text.AlignHCenter; text: root.t("disk.free").arg(root.gb(disk.modelData.free)); color: disk.used >= 0.9 ? root.bad : root.ink; font.pixelSize: 16 }
            }
          }
        }
      }

      Card {
        width: 218; height: 246
        Title { x: 20; y: 8; width: 180; text: root.t("net") }
        Txt { visible: !!(root.d && !root.d.net); x: 20; y: 130; width: 180; text: root.t("net.off"); color: root.bad; font.pixelSize: 20 }
        Column {
          visible: !!(root.d && root.d.net)
          x: 20; y: 48; width: 184
          Txt { text: "↓ " + root.t("net.down"); color: root.soft }
          Txt { width: parent.width; text: root.d && root.d.net ? root.speed(root.d.net.down) : ""; font { family: root.titleFont; pixelSize: 34 } }
          Item { width: 1; height: 16 }
          Txt { text: "↑ " + root.t("net.up"); color: root.soft }
          Txt { width: parent.width; text: root.d && root.d.net ? root.speed(root.d.net.up) : ""; font { family: root.titleFont; pixelSize: 34 } }
        }
      }
    }
  }
}
