import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons as Commons
import "Alarmes.js" as Alarmes
import "Telas.js" as Telas

Item {
  id: root
  property var shell: null
  readonly property string kitPath: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/kit/"
  property var kit: null
  property var reading: null
  property var apps: []
  property var procs: []
  property var alarms: Alarmes.empty()
  property var rings: []          // ringing now, oldest first
  property real tick: Date.now()
  property var known: ({})        // app id -> name and icon

  SystemClock { id: clock; precision: SystemClock.Minutes }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FileView {
    path: root.kitPath + "kit.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { try { root.kit = JSON.parse(text()) } catch (e) { root.kit = null } }
    onLoadFailed: root.kit = null
  }

  // ---- readings

  Connections { target: DesktopEntries.applications; function onValuesChanged() { root.known = {} } }

  function lookup(id, isApp) {
    if (known[id]) return known[id]
    var entry = isApp ? DesktopEntries.heuristicLookup(id) : null
    return known[id] = { found: !!entry, name: entry ? entry.name : strings.t("app." + id, id), icon: Quickshell.iconPath(entry ? entry.icon : id, true) }
  }

  // Names and icons come from the app launcher, and two ids of one app become one row.
  function named(list, total) {
    var rows = {}
    list.forEach(function(a) {
      var who = root.lookup(a.id, a.app), key = who.icon || who.name
      var row = rows[key] || (rows[key] = { key: key, name: who.name, icon: who.icon, lock: true, order: { apps: [] }, cpu: 0, mem: 0 })
      row.cpu += a.cpu
      row.mem += a.mem
      if (who.found) row.name = who.name
      if (!a.lock) { row.lock = false; row.order.apps.push(a.id) }
    })
    return Object.values(rows).sort(function(a, b) { return b.cpu + b.mem / total * 100 - a.cpu - a.mem / total * 100 })
  }

  Process {
    id: reader
    running: true
    stdinEnabled: true
    command: ["python3", Qt.resolvedUrl("coleta.py").toString().replace("file://", "")]
    stdout: SplitParser {
      onRead: function(line) {
        var next
        try { next = JSON.parse(line) } catch (e) { return }
        root.apps = root.named(next.apps, next.mem.total)
        root.procs = next.procs.map(function(r) {
          return { key: r.pid + ":" + r.start, name: r.kind ? r.name + " · " + r.kind : r.name, icon: root.lookup(r.app || r.name, r.app !== "").icon,
            lock: r.lock, order: { pid: r.pid, start: r.start }, cpu: r.cpu, mem: r.mem, core: r.core, gpu: r.gpu, vram: r.vram, read: r.read, write: r.write }
        })
        root.reading = next
      }
    }
    onExited: again.start()
  }
  Timer { id: again; interval: 10000; onTriggered: reader.running = true }

  // ---- alarms

  FileView {
    id: file
    path: Quickshell.env("HOME") + "/.local/state/ber-painel/alarmes.json"
    printErrors: false
    atomicWrites: true
    onLoaded: { root.alarms = Alarmes.parse(text()); root.shelf(["list"]); root.look(); settle.restart() }
    onLoadFailed: { root.shelf(["list"]); settle.restart() }
  }
  Process { running: true; command: ["mkdir", "-p", Quickshell.env("HOME") + "/.local/state/ber-painel"] }

  function keep(state) { alarms = state; tick = Date.now(); file.setText(JSON.stringify(state)) }

  function look() {
    tick = Date.now()
    var due = Alarmes.check(alarms, tick)
    if (!due) return
    keep(due.state)
    rings = rings.concat(due.rings)
    due.rings.forEach(function(r) { root.tell(strings.t(r.kind === "timer" ? "ring.timer" : "ring.alarm"), r) })
    due.missed.forEach(function(r) { root.tell(strings.t("ring.missed").arg(strings.t(r.kind === "timer" ? "timer" : "ring.alarm")), r) })
    if (due.rings.length) { giveUp.restart(); Quickshell.execDetached(["omarchy-system-wake"]) }  // the screens, if they went dark
  }
  function tell(headline, r) {
    Quickshell.execDetached(["omarchy-notification-send", "-u", "critical", "-t", "10000", headline,
      new Date(r.at).toLocaleTimeString(Qt.locale(Commons.I18n.formatLocale), "HH:mm") + (r.label ? " · " + r.label.replace(/[<>&]/g, " ") : "")])
  }

  Timer {
    interval: 1000; repeat: true
    running: root.alarms.timers.length > 0 || root.alarms.alarms.some(function(a) { return a.on })
    onTriggered: root.look()
  }
  // Nobody came: stop after five minutes.
  Timer { id: giveUp; interval: 300000; onTriggered: root.rings = [] }
  // ---- sound

  readonly property string voice: Qt.resolvedUrl("som.py").toString().replace("file://", "")
  property var ownSounds: []
  property string soundError: ""
  property var wanted: null       // what to play next, once the last one has put the volume back

  onRingsChanged: {
    if (!rings.length) { wanted = null; sound.running = false }
    else if (!sound.loops) play(["play", alarms.sound, String(alarms.volume)])
  }
  function play(args) {
    wanted = args
    if (sound.running) sound.running = false
    else if (!breath.running) sing()
  }
  function sing() {
    if (!wanted) return
    sound.command = ["python3", voice].concat(wanted)
    sound.loops = wanted[0] === "play"
    wanted = null
    sound.running = true
  }
  Process {
    id: sound
    property bool loops: false
    onExited: function(code) {
      loops = false
      if (code === 3) { root.rings = []; return }   // silenced with the mute key
      // an alarm that stops by itself is an alarm that failed: again, in a moment
      if (!root.wanted && root.rings.length) root.wanted = ["play", root.alarms.sound, String(root.alarms.volume)]
      breath.restart()
    }
  }
  Timer { id: breath; interval: 200; onTriggered: root.sing() }

  // The user's own sounds: every order answers with the whole list.
  function shelf(args) { if (keeper.running) return; soundError = ""; keeper.command = ["python3", voice].concat(args); keeper.running = true }
  Process {
    id: keeper
    stdout: StdioCollector {
      onStreamFinished: {
        var r
        try { r = JSON.parse(text) } catch (e) { root.soundError = "audio"; return }
        root.ownSounds = r.own
        root.soundError = r.error || ""
        var gone = root.alarms.sound.indexOf("own:") === 0 && !r.own.some(function(s) { return s.id === root.alarms.sound })
        if (r.added || gone) root.keep(Object.assign({}, root.alarms, { sound: r.added || "sininhos" }))
      }
    }
  }

  // ---- waking the computer up, shortly before the next ring

  readonly property real wakeAt: Alarmes.wake(alarms)
  onWakeAtChanged: settle.restart()
  Timer { id: settle; interval: 1000; onTriggered: if (waker.running) restart(); else waker.running = true }
  Process {
    id: waker
    command: ["sh", "-c", `systemctl --user stop ber-painel-despertar.timer 2>/dev/null
      [ -z "$1" ] || exec systemd-run --user --quiet --collect --unit=ber-painel-despertar --timer-property=WakeSystem=true --timer-property=AccuracySec=1s --on-calendar="$1" true`,
      "sh", root.wakeAt - 20000 > Date.now() ? new Date(root.wakeAt - 20000).toISOString().slice(0, 19).replace("T", " ") + " UTC" : ""]
  }

  // ---- windows

  component Look: QtObject {
    property var t: function(key) { return strings.t(key) }
    property var num: function(v, dec) { return Commons.I18n.formatNumber(v, dec || 0) }
  }
  Look { id: look }

  Variants {
    model: Telas.smallest(Quickshell.screens)
    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      WlrLayershell.namespace: "ber-painel"
      WlrLayershell.layer: WlrLayer.Bottom
      // Only the page with a text field ever takes the keyboard, and only when clicked.
      WlrLayershell.keyboardFocus: panel.page === "clock" ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
      Painel {
        id: panel
        anchors.fill: parent
        d: root.reading
        apps: root.apps
        procs: root.procs
        alarms: root.alarms
        tick: root.tick
        now: clock.date
        loc: Qt.locale(Commons.I18n.formatLocale)
        t: look.t
        num: look.num
        kit: root.kit ? "file://" + root.kitPath : ""
        font: Commons.Style.font.family
        titleFont: root.kit && root.kit.fonte_titulo || Commons.Style.font.family
        ink: Commons.Color.foreground
        accent: Commons.Color.accent
        bad: Commons.Color.urgent
        paper: Commons.Color.background
        soft: Qt.tint(Commons.Color.background, Qt.alpha(Commons.Color.foreground, 0.7))
        anim: Commons.Style.duration(600)
        onOrder: function(what) { reader.write(JSON.stringify(what) + "\n") }
        onSave: function(state) { root.keep(state) }
        ownSounds: root.ownSounds
        soundBusy: keeper.running
        soundError: root.soundError
        onTaste: function(sound, volume) { if (!root.rings.length) root.play(["taste", sound, String(volume)]) }
        onAddSound: function(what) { root.shelf(["add", what]) }
        onPickSound: function(title) { root.shelf(["pick", title]) }
        onDropSound: function(sound) { root.shelf(["drop", sound]) }
        onOpen: function(path) { Quickshell.execDetached(["xdg-open", path]) }
      }
    }
  }

  // The ringing card, above everything on every monitor.
  Variants {
    model: root.rings.length ? Quickshell.screens : []
    PanelWindow {
      required property var modelData
      screen: modelData
      anchors.top: true
      margins.top: 60
      implicitWidth: 560; implicitHeight: 290
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "ber-painel-toque"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      QtObject {
        id: style
        property var t: look.t
        property var num: look.num
        property var loc: Qt.locale(Commons.I18n.formatLocale)
        property string kit: root.kit ? "file://" + root.kitPath : ""
        property string font: Commons.Style.font.family
        property string titleFont: root.kit && root.kit.fonte_titulo || Commons.Style.font.family
        property color ink: Commons.Color.foreground
        property color accent: Commons.Color.accent
        property color bad: Commons.Color.urgent
        property color paper: Commons.Color.background
        property color soft: Commons.Color.muted
        function time(date) { return date.toLocaleTimeString(loc, "HH:mm") }
      }
      Toque {
        anchors.centerIn: parent
        p: style
        ring: root.rings[0] || null
        onStop: root.rings = root.rings.slice(1)
        onSnooze: {
          root.keep(Alarmes.addTimer(root.alarms, 300000, root.rings[0].label || strings.t("ring.alarm"), Date.now()))
          root.rings = root.rings.slice(1)
        }
      }
    }
  }
}
