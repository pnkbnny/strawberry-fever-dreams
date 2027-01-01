import QtQuick

// What opens behind a gauge: cores, graphics card or memory on the left, and who is using it on the right.
Cartao {
  id: root
  property string page          // cpu, gpu, mem, disk or apps
  property int core: -1         // only what last ran on this core
  readonly property var d: p.d
  readonly property bool wide: page === "apps"
  title: p.t(wide ? "apps" : page)
  titleX: 20; titleWidth: 570
  onPageChanged: core = -1

  function rows() {
    if (wide) return p.appRows
    var by = page === "gpu" ? function(r) { return r.gpu * 1e12 + r.vram } : page === "mem" ? function(r) { return r.mem } : page === "disk" ? function(r) { return (r.read || 0) + (r.write || 0) } : function(r) { return r.cpu }
    return p.procs.filter(function(r) { return page === "gpu" ? r.vram > 0 || r.gpu > 0 : page === "disk" ? by(r) > 0 : core < 0 || r.core === core })
      .sort(function(a, b) { return by(b) - by(a) }).slice(0, 60)
      .map(function(r) {
        return Object.assign({}, r, page === "gpu" ? { a: p.num(r.gpu, 0) + "%", b: p.size(r.vram) } : page === "disk" ? { a: p.rate(r.read), b: p.rate(r.write) }
          : page === "mem" ? { a: p.num(r.cpu, 1) + "%", b: p.size(r.mem) } : { a: p.num(core < 0 ? r.cpu : Math.min(100, r.cpu * cores.count), 1) + "%", b: "#" + p.num(r.core + 1, 0) })
      })
  }
  // The busiest process that last ran on each core.
  readonly property var busiest: {
    var out = {}
    if (page === "cpu") p.procs.forEach(function(r) { if (r.cpu > 0.05 && (!out[r.core] || out[r.core].cpu < r.cpu)) out[r.core] = r })
    return out
  }

  Botao { p: root.p; objectName: "voltar"; anchors { right: parent.right; rightMargin: 20 } y: 2; text: "‹ " + p.t("back"); onClicked: p.page = "" }

  // left
  Item {
    visible: !root.wide
    x: 20; y: 56; width: 560; height: 620
    Morango { id: fruit; p: root.p; width: 128; extra: root.page; use: p.useOf(root.page) }
    Txt { p: root.p; x: 142; y: 4; width: 150; text: p.num(fruit.use, 0) + "%"; font { family: p.titleFont; pixelSize: 72 } color: fruit.heavy ? p.bad : p.ink }
    Grafico { p: root.p; x: 300; y: 14; width: 260; height: 96; values: p.history[root.page] || [] ; tint: fruit.heavy ? p.bad : p.accent }
    Txt { p: root.p; x: 300; y: 112; text: p.t("history"); font.pixelSize: 16; color: p.soft }

    Grid {
      id: cores
      visible: root.page === "cpu"
      readonly property int count: root.d && root.d.cpu.cores ? root.d.cpu.cores.length : 0
      readonly property int rowsNeeded: Math.ceil(count / columns)
      y: 142; columns: count > 20 ? 8 : 4; spacing: 8
      Repeater {
        model: cores.count
        Rectangle {
          id: tile
          required property int index
          readonly property var p: root.p
          readonly property real use: root.d && root.d.cpu.cores ? root.d.cpu.cores[index] || 0 : 0
          readonly property bool chosen: root.core === index
          objectName: "core:" + index
          width: (560 - (cores.columns - 1) * 8) / cores.columns; height: (470 - (cores.rowsNeeded - 1) * 8) / cores.rowsNeeded
          color: Qt.alpha(p.paper, 0.6)
          Hachura { p: root.p; anchors.fill: parent; level: tile.use / 100; tint: Qt.darker(tile.use >= 85 ? p.bad : p.accent, 2) }
          Rectangle { anchors.fill: parent; color: "transparent"; border { width: tile.chosen ? 4 : 1; color: tile.chosen || pick.containsMouse ? p.ink : Qt.alpha(p.accent, 0.5) } }
          Txt { p: root.p; x: 10; y: 6; text: "#" + p.num(tile.index + 1, 0); font.pixelSize: 16; color: p.soft }
          Txt { p: root.p; anchors { right: parent.right; rightMargin: 10 } y: 4; text: p.num(tile.use, 0) + "%"; font { family: p.titleFont; pixelSize: cores.columns > 4 ? 18 : 28 } }
          Txt { p: root.p; visible: tile.height > 60; x: 10; anchors { bottom: parent.bottom; bottomMargin: 8 } width: parent.width - 20; text: root.busiest[tile.index] ? root.busiest[tile.index].name : ""; font.pixelSize: 16 }
          MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.core = tile.chosen ? -1 : tile.index }
        }
      }
    }

    Column {
      visible: root.page === "gpu" || root.page === "mem" || root.page === "disk"
      y: 156; spacing: 20
      Repeater {
        model: {
          if (!root.d) return []
          var g = root.d.gpu, m = root.d.mem, out = []
          function bar(key, value, total, text) { if (value !== null && value !== undefined && total) out.push({ name: p.t(key), part: value / total, text: text }) }
          if (root.page === "gpu" && g) {
            bar("gpu.vram", g.used, g.total, p.t("mem.of").arg(p.num(g.used / 1024, 1)).arg(p.num(g.total / 1024, 1)))
            bar("gpu.temp", g.temp, 100, p.num(g.temp, 0) + "°")
            bar("gpu.fan", g.fan, 100, p.num(g.fan || 0, 0) + "%")
            bar("gpu.power", g.power, 200, p.num(g.power || 0, 0) + " W")
            bar("gpu.clock", g.clock, 3000, p.num(g.clock || 0, 0) + " MHz")
          } else if (root.page === "mem") {
            bar("mem.used", m.used, m.total, p.t("mem.of").arg(p.gib(m.used)).arg(p.gib(m.total)))
            bar("mem.cache", m.cache, m.total, p.size(m.cache))
            bar("mem.free", m.free, m.total, p.size(m.free))
            bar("mem.swap", m.swap, m.swapTotal, p.t("mem.of").arg(p.gib(m.swap || 0)).arg(p.gib(m.swapTotal || 0)))
          }
          if (root.page === "disk") (root.d.disk ? root.d.disk.drives : []).forEach(function(r) {
            out.push({ name: r.names.map(function(n) { return n || p.t("disk.system") }).join(", "), part: r.use / 100, text: p.num(r.use, 0) + "%", note: p.t("disk.flow").arg(p.rate(r.read)).arg(p.rate(r.write)) })
          })
          return out
        }
        Item {
          id: meter
          required property var modelData
          width: 560; height: meter.modelData.note ? 86 : 62
          Txt { p: root.p; visible: !!meter.modelData.note; y: 60; width: 560; text: meter.modelData.note || ""; color: p.soft; font.pixelSize: 16 }
          Txt { p: root.p; width: 340; text: meter.modelData.name; font.pixelSize: 19 }
          Txt { p: root.p; x: 340; width: 220; horizontalAlignment: Text.AlignRight; text: meter.modelData.text; font { pixelSize: 19; bold: true } }
          Rectangle {
            y: 30; width: 560; height: 26; color: root.p.paper; border { width: 1; color: root.p.accent }
            Hachura { p: root.p; anchors { fill: parent; margins: 4 } across: true; level: meter.modelData.part; tint: meter.modelData.part >= 0.9 ? root.p.bad : root.p.accent }
          }
        }
      }
    }
  }

  // every program: what the whole computer is doing
  Column {
    visible: root.wide
    x: 20; y: 70; spacing: 12
    Repeater {
      model: ["cpu", "mem", "disk"]
      Item {
        id: whole
        required property string modelData
        width: 560; height: 190
        Morango { id: one; p: root.p; width: 150; extra: whole.modelData; use: p.useOf(whole.modelData) }
        Txt { p: root.p; x: 170; text: p.t(whole.modelData); font { family: p.titleFont; pixelSize: 26 } color: p.accent }
        Txt { p: root.p; x: 170; y: 30; text: p.num(one.use, 0) + "%"; font { family: p.titleFont; pixelSize: 72 } color: one.heavy ? p.bad : p.ink }
        Grafico { p: root.p; x: 310; y: 20; width: 250; height: 110; values: p.history[whole.modelData] || [] }
        Txt { p: root.p; x: 310; y: 134; text: p.t("history"); font.pixelSize: 16; color: p.soft }
      }
    }
  }

  // right
  Item {
    x: 658; y: 50; width: root.width - x - 20; height: root.height - y - 14
    Txt { p: root.p; width: parent.width - 150; height: 36; verticalAlignment: Text.AlignVCenter; text: root.wide ? p.t("apps.all") : root.core >= 0 ? p.t("procs.core").arg(p.num(root.core + 1, 0)) : p.t("procs." + root.page); font { family: p.titleFont; pixelSize: 23 } color: p.accent }
    Txt { p: root.p; x: list.width - 44 - list.colA - list.colB; y: 44; width: list.colA; horizontalAlignment: Text.AlignRight; text: root.page === "gpu" ? p.t("gpu") : p.t(root.page === "disk" ? "disk.read" : "apps.cpu"); font.pixelSize: 16; color: p.soft }
    Txt { p: root.p; x: list.width - 44 - list.colB; y: 44; width: list.colB; horizontalAlignment: Text.AlignRight; text: p.t(root.page === "cpu" ? "core" : root.page === "disk" ? "disk.write" : "apps.mem"); font.pixelSize: 16; color: p.soft }
    Lista { id: list; p: root.p; objectName: "lista"; y: 66; width: parent.width; height: parent.height - y; rowHeight: 42; colA: 108; colB: 108; source: root.page ? root.rows() : [] }
    Txt { p: root.p; visible: !list.shown.length; y: 90; text: p.t("procs.none"); color: p.soft }
  }
}
