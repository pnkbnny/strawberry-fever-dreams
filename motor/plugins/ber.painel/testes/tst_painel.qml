import QtQuick
import QtTest
import ".."
import "../Alarmes.js" as A

// Clicks on the real panel, with made-up readings.
Item {
  width: 1280; height: 720
  readonly property var reading: ({
    cpu: { use: 20, temp: 50, cores: [90, 10, 5, 0] }, gpu: { use: 30, temp: 40, used: 1000, total: 6000, power: 20, clock: 300, fan: null },
    mem: { used: 8e9, total: 16e9, cache: 5e9, free: 1e9, swap: 1e9, swapTotal: 8e9 }, io: 0, disk: { use: 40, read: 2e6, write: 5e5, drives: [{ names: ["", "X"], use: 40, read: 2e6, write: 5e5 }] }, weather: null, net: null, uptime: 5000,
    disks: [{ name: "", path: "/", free: 1e11, total: 5e11 }] })
  function row(key, more) { return Object.assign({ key: key, name: key, icon: "", lock: false, order: { apps: [key] }, cpu: 5, mem: 1e9, core: 0, gpu: 0, vram: 0 }, more) }
  Painel {
    id: panel
    anchors.fill: parent
    anim: 0
    onSave: function(s) { alarms = s }
    ownSounds: [{ id: "own:Minha", name: "Minha" }]
  }
  SignalSpy { id: orders; target: panel; signalName: "order" }
  SignalSpy { id: tasted; target: panel; signalName: "taste" }
  SignalSpy { id: added; target: panel; signalName: "addSound" }
  SignalSpy { id: dropped; target: panel; signalName: "dropSound" }
  SignalSpy { id: opened; target: panel; signalName: "open" }

  TestCase {
    name: "Painel"
    when: windowShown
    function click(name) {
      var it = findChild(panel, name)
      verify(it, "no " + name); verify(it.visible, name + " hidden")
      mouseClick(it, it.width / 2, it.height / 2)
    }
    function init() {
      panel.page = ""; panel.closing = {}; panel.confirming = ""; panel.alarms = A.empty(); orders.clear(); opened.clear()
      panel.apps = [row("Um"), row("Dois", { cpu: 1 }), row("Fixo", { lock: true })]
      panel.procs = [row("11:1", { name: "gasta", order: { pid: "11", start: "1" } }), row("12:1", { name: "outro", core: 2, vram: 5e8 })]
      panel.d = reading
      mouseMove(panel, 1, 1); wait(20)
    }
    function test_pages() {
      ["cpu", "gpu", "mem", "disk"].forEach(function(k) { click("medidor:" + k); compare(panel.page, k); wait(20); click("voltar"); compare(panel.page, "") })
    }
    function test_disk_page_lists_who_uses_it() {
      panel.procs = [row("1:1", { name: "parado" }), row("2:1", { name: "copia", read: 2e6, write: 1000 })]
      click("medidor:disk"); wait(20)
      compare(findChild(panel, "lista").source.map(function(r) { return [r.name, r.a, r.b].join() }), ["copia,2.0 MB/s,1 kB/s"])
    }
    function test_core_filter() {
      click("medidor:cpu"); wait(20)
      compare(findChild(panel, "lista").source.length, 2)
      click("core:2"); compare(findChild(panel, "lista").source.map(function(r) { return r.name }), ["outro"])
      click("core:2"); compare(findChild(panel, "lista").source.length, 2)
    }
    function test_close_asks_first() {
      click("x:Um"); compare(orders.count, 0); compare(panel.page, "", "the card behind is not clicked")
      click("nao:Um"); compare(orders.count, 0)
      click("x:Um"); click("sim:Um")
      compare(JSON.stringify(orders.signalArguments[0][0]), '{"apps":["Um"]}')
    }
    function test_force_when_it_stays() {
      panel.closing = { Um: Date.now() - 7000 }
      panel.d = Object.assign({}, reading); wait(20)
      click("sim:Um")
      compare(orders.signalArguments[0][0].force, true)
    }
    function test_locked_has_no_button() { verify(!findChild(panel, "x:Fixo").visible) }
    function test_rows_hold_under_pointer() {
      var b = findChild(panel, "x:Um")
      mouseMove(b, 5, 5); wait(20)
      panel.apps = [row("Novo", { cpu: 50 }), row("Um"), row("Dois")]; wait(20)
      verify(!findChild(panel, "x:Novo"), "nothing jumped under the pointer")
      mouseMove(panel, 1, 1); wait(20)
      verify(findChild(panel, "x:Novo"))
    }
    function test_timer() {
      click("relogio"); compare(panel.page, "clock"); wait(20)
      click("timer:5"); compare(panel.alarms.timers[0].total, 300000)
      click("tm+"); click("comecar"); compare(panel.alarms.timers[1].total, 660000)
      wait(20); click("pausar"); compare(panel.alarms.timers[0].end, 0)
      panel.page = ""; wait(20); verify(findChild(panel, "contagem").visible)
    }
    function test_alarm() {
      click("relogio"); wait(20)
      click("ah+"); click("dia:1"); click("nome"); keyClick("o"); keyClick("i"); click("salvar")
      var a = panel.alarms.alarms[0]
      compare([a.hour, a.days[0], a.label, a.on], [8, 1, "oi", true])
      wait(20); click("ligar"); compare(panel.alarms.alarms[0].on, false)
      wait(20); click("apagar"); compare(panel.alarms.alarms.length, 1, "asks first"); wait(20); click("apagar"); compare(panel.alarms.alarms.length, 0)
    }
    function test_calendar() {
      var m = findChild(panel, "mes").text
      click("mes+"); wait(20); verify(findChild(panel, "mes").text !== m)
      click("dia15"); compare(panel.page, "clock"); verify(/-15$/.test(panel.picked)); wait(20)
      click("salvar"); verify(panel.alarms.alarms[0].on); compare(panel.alarms.alarms[0].date, panel.picked)
    }
    function test_days_sit_under_their_weekday() {
      panel.now = new Date(2026, 11, 31, 12, 0); panel.loc = Qt.locale("en_US"); wait(20)
      compare(findChild(panel, "dia1").x, 2 * 40, "1 December 2026 is a Tuesday")
      compare(findChild(panel, "dia31").x, 4 * 40)
      panel.loc = Qt.locale("de_DE"); wait(20)
      compare(findChild(panel, "dia1").x, 40, "weeks that start on Monday")
      panel.now = new Date()
    }
    function test_closed_and_reopened_starts_clean() {
      panel.closing = { Um: Date.now() - 7000 }
      var all = panel.apps
      panel.apps = [row("Dois")]; panel.d = Object.assign({}, reading)
      panel.apps = all; panel.d = Object.assign({}, reading); wait(20)
      verify(!findChild(panel, "sim:Um").visible)
    }
    function test_holding_repeats() {
      click("relogio"); wait(20)
      var b = findChild(panel, "tm+")
      mousePress(b, 20, 15); wait(900); mouseRelease(b, 20, 15)
      click("comecar"); verify(panel.alarms.timers[0].total >= 14 * 60000, panel.alarms.timers[0].total)
    }
    function test_edit_alarm() {
      panel.alarms = A.addAlarm(A.empty(), { hour: 7, minute: 30, days: [1, 2], label: "x" }, Date.now())
      var id = panel.alarms.alarms[0].id
      click("relogio"); wait(20); mouseClick(findChild(panel, "alarme"), 30, 30); click("am+"); click("timer:5"); wait(20); click("salvar")
      compare(panel.alarms.timers[0].label, "", "a timer started meanwhile leaves the name alone")
      var a = panel.alarms.alarms
      compare([a.length, a[0].id, a[0].minute, a[0].days.length, a[0].label], [1, id, 31, 2, "x"])
    }
    function test_past_alarm_is_refused() {
      panel.now = new Date(2026, 11, 31, 21, 32); panel.tick = new Date(2026, 11, 31, 6, 0).getTime()
      panel.picked = "2026-12-31"; panel.page = "clock"; wait(20)
      verify(findChild(panel, "salvar").enabled, "starts at the next hour")
      for (var i = 0; i < 3; i++) click("ah-")
      verify(!findChild(panel, "salvar").enabled); verify(/alarm.past/.test(findChild(panel, "quando").text))
      panel.now = new Date()
    }
    function test_sound() {
      tasted.clear(); added.clear(); dropped.clear()
      click("relogio"); wait(20); click("ah+"); click("som"); wait(20)
      click("som:nuvem"); compare(panel.alarms.sound, "nuvem"); compare(tasted.signalArguments[0][0], "nuvem")
      var v = findChild(panel, "volume")
      mouseDrag(v, 300, 30, 200, 0); verify(panel.alarms.volume > 85 && panel.alarms.volume <= 100, panel.alarms.volume)
      compare(tasted.count, 2, "once, when let go"); compare(tasted.signalArguments[1][1], panel.alarms.volume)
      mouseClick(v, 1, 30); compare(panel.alarms.volume, 5, "never silent")
      findChild(panel, "link").text = " https://youtu.be/abc "; click("somar"); compare(added.count, 1)
      click("tirar:own:Minha"); compare(dropped.count, 0); wait(30); click("tirar:own:Minha"); compare(dropped.signalArguments[0][0], "own:Minha")
      click("voltar:som"); wait(20); click("salvar")
      compare([panel.alarms.alarms[0].hour, panel.alarms.sound, panel.alarms.volume], [8, "nuvem", 5], "the half-made alarm was kept")
    }
    function test_disk() { click("disco:0"); compare(opened.signalArguments[0][0], "/") }
  }
}
