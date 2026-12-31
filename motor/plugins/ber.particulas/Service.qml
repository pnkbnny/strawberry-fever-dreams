import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons

Item {
  id: root
  property var shell: null

  // Figures, and which ones go where, come from the current theme's kit/. Without a kit nothing runs.
  readonly property string dir: "file://" + Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/kit/icones/"
  readonly property var kit: { try { return JSON.parse(kitFile.text()) } catch (e) { return null } }
  FileView { id: kitFile; path: root.dir.slice(7) + "../kit.json"; blockLoading: true; printErrors: false }
  readonly property var eyes: kit ? kit.destaque : []
  readonly property var sweet: kit ? kit.doces : []
  readonly property var grim: kit ? kit.sombrios : []

  readonly property bool enabledNow: kit !== null && Style.duration(100) > 0
  property var windows: ({})
  property var monitors: ({})
  property var opened: []
  property var lastMove: ({})
  property real sizeStep: 0
  property bool primed: false
  // Within a layer the newest window is on top, so the drifting ones come back
  // whenever the vertical background (ber.vertical-background) shows up.
  property bool driftReady: false
  Timer { id: driftDelay; interval: 1500; running: true; onTriggered: root.driftReady = true }

  // Where the mouse is, sent by ~/.config/hypr/particulas.lua only while some eye is on screen.
  property point cursor: Qt.point(0, 0)
  Behavior on cursor { PropertyAnimation { duration: 140 } }
  readonly property bool watching: (descanso.item !== null && descanso.item.ativo) || enabledNow && ((efeitos.item && (efeitos.item.menuEm !== "" || efeitos.item.espiaEm !== "")) || Object.values(monitors).some(function(m) { return m.empty }))
  function tellWatching() { Quickshell.execDetached(["hyprctl", "eval", "ber_olhos = " + watching]) }
  onWatchingChanged: tellWatching()
  // Which way an eye at x, y on that monitor looks, each axis -1..1.
  function look(monitor, x, y, c) {
    var m = monitors[monitor]
    if (!m) return Qt.point(0, 0)
    var dx = c.x - m.x - x, dy = c.y - m.y - y, d = Math.hypot(dx, dy) + 60
    return Qt.point(dx / d, dy / d)
  }

  Loader { id: efeitos; active: root.kit !== null; sourceComponent: Component { Efeitos { motor: root } } }
  Loader { id: descanso; active: root.kit !== null; sourceComponent: Component { Descanso { dir: root.dir; kit: root.kit } } }

  // Strawberry rain, once per login.
  Process {
    running: root.enabledNow
    command: ["bash", "-c", '[[ -e $XDG_RUNTIME_DIR/ber-chuva ]] || { touch "$XDG_RUNTIME_DIR/ber-chuva"; echo sim; }']
    stdout: SplitParser { onRead: rain.start() }
  }
  Timer {
    id: rain
    property int waves: 0
    interval: 700; repeat: true
    onTriggered: {
      for (var name in root.monitors) root.pour(root.monitors[name])
      if (++waves === 6) stop()
    }
  }
  function pour(m) {
    var out = []
    for (var i = 0; i < 18; i++) out.push(piece(sweet, rand(0, m.w), rand(-160, -20), rand(-40, 40), m.h * 0.6, m.h * 0.7))
    burst(m.name, out)
  }

  // Pieces in the air per monitor name; a new list for each burst.
  signal burst(string monitor, var pieces)

  function rand(a, b) { return a + Math.random() * (b - a) }
  function pick(list) { return list[Math.floor(Math.random() * list.length)] }
  function piece(icons, x, y, vx, vy, g) {
    // Golden-ratio steps spread evenly over 0..1, so every burst gets the same
    // mix of sizes; cubed, that mix is mostly small with a few big ones.
    sizeStep = (sizeStep + 0.618034) % 1
    return {
      icon: Math.random() < 0.4 ? pick(eyes) : pick(icons),
      x: x, y: y, vx: vx, vy: vy, g: g,
      size: 20 + Math.pow(sizeStep, 3) * 64, rot: rand(-30, 30), spin: rand(-140, 140), life: rand(750, 1250)
    }
  }

  // A random point on the window's edge, and the way out from it.
  function edge(w) {
    var d = Math.random() * 2 * (w.w + w.h)
    if (d < w.w) return { x: w.x + d, y: w.y, nx: 0, ny: -1 }
    if (d < w.w + w.h) return { x: w.x + w.w, y: w.y + d - w.w, nx: 1, ny: 0 }
    if (d < 2 * w.w + w.h) return { x: w.x + d - w.w - w.h, y: w.y + w.h, nx: 0, ny: 1 }
    return { x: w.x, y: w.y + d - 2 * w.w - w.h, nx: -1, ny: 0 }
  }

  // Shaken loose from the edges: a handful for a single jump, a few at a time
  // while the window keeps moving under the mouse.
  function moved(address, w) {
    var now = Date.now(), count = now - (lastMove[address] || 0) < 300 ? 3 : 9, out = []
    lastMove[address] = now
    for (var i = 0; i < count; i++) {
      var e = edge(w)
      out.push(piece(i % 3 ? sweet : grim, e.x, e.y, rand(-90, 90), rand(-120, 40), 800))
    }
    burst(w.monitor, out)
  }

  // The whole window goes up in pieces: sweet ones as it opens, grim as it closes.
  function explode(w, icons) {
    var out = [], cx = w.x + w.w / 2, cy = w.y + w.h / 2
    for (var i = 0; i < 24; i++) {
      var x = w.x + rand(0.1, 0.9) * w.w, y = w.y + rand(0.1, 0.8) * w.h
      out.push(piece(icons, x, y, (x - cx) * 0.9 + rand(-90, 90), (y - cy) * 0.6 - rand(120, 340), 1100))
    }
    burst(w.monitor, out)
  }

  function sweep(m, direction) {
    var out = [], speed = m.w * 1.25
    for (var i = 0; i < 16; i++) {
      var p = piece(sweet, direction > 0 ? -rand(20, m.w * 0.35) : m.w + rand(20, m.w * 0.35), rand(0.05, 0.95) * m.h,
                    direction * speed * rand(0.9, 1.2), rand(-60, 60), 0)
      p.life = rand(900, 1200)
      out.push(p)
    }
    burst(m.name, out)
  }

  function update(raw) {
    var data
    try { data = JSON.parse(raw) } catch (e) { return }
    var byId = {}, mons = {}, wins = {}
    data.m.forEach(function(m) {
      var turned = m.transform % 2 === 1
      var mon = { name: m.name, x: m.x, y: m.y, w: (turned ? m.height : m.width) / m.scale, h: (turned ? m.width : m.height) / m.scale,
                  ws: m.activeWorkspace.id, special: m.specialWorkspace.id || 0, empty: true, full: false }
      mons[m.name] = byId[m.id] = mon
    })
    data.c.forEach(function(c) {
      var m = byId[c.monitor]
      if (!m || !c.mapped || c.hidden) return
      var shown = c.workspace.id === m.ws || (m.special !== 0 && c.workspace.id === m.special)
      if (shown) { m.empty = false; if (c.fullscreen > 1) m.full = true }
      wins[c.address] = { x: c.at[0] - m.x, y: c.at[1] - m.y, w: c.size[0], h: c.size[1], monitor: m.name, shown: shown }
    })
    var before = monitors
    windows = wins
    monitors = mons
    if (primed && enabledNow) {
      for (var name in mons) {
        var old = before[name], now = mons[name]
        // Going to the next workspace slides the windows left, and these too.
        if (old && old.ws !== now.ws && !now.full) sweep(now, now.ws > old.ws ? -1 : 1)
      }
      opened.forEach(function(address) {
        var w = wins[address]
        if (w && w.shown && !mons[w.monitor].full) explode(w, sweet)
      })
    }
    opened = []
    primed = true
  }

  Process {
    id: read
    running: true
    command: ["bash", "-c", 'printf \'{"m":%s,"c":%s}\' "$(hyprctl monitors -j)" "$(hyprctl clients -j)"']
    stdout: StdioCollector { onStreamFinished: root.update(text) }
  }
  // Waits for the layout to settle, and folds a run of events into one read.
  Timer {
    id: settle
    interval: 60
    onTriggered: read.running ? restart() : read.running = true
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      switch (event.name) {
      case "openlayer":
        if (event.data !== "vertical-background") return
        root.driftReady = false
        driftDelay.restart()
        return
      case "openwindow":
        root.opened = root.opened.concat(["0x" + event.data.split(",")[0]])
        break
      case "custom":
        // From ~/.config/hypr/particulas.lua: address, monitor, x, y, w, h.
        var f = event.data.split(" "), on = root.monitors[f[2]]
        if (f[0] === "ber-olhos") { root.cursor = Qt.point(+f[1], +f[2]); return }
        if (f[0] !== "ber-moveu" || !on) return
        var place = { x: f[3] - on.x, y: f[4] - on.y, w: +f[5], h: +f[6], monitor: on.name, shown: true }
        root.windows[f[1]] = place
        if (root.enabledNow && !on.full) root.moved(f[1], place)
        return
      case "closewindow":
        delete root.lastMove["0x" + event.data.trim()]
        // Gone from Hyprland by now, so its last known place is used.
        var w = root.windows["0x" + event.data.trim()]
        var m = w ? root.monitors[w.monitor] : null
        if (w && w.shown && m && !m.full && root.enabledNow) root.explode(w, root.grim)
        break
      case "workspacev2": case "focusedmonv2": case "movewindowv2": case "activewindowv2": case "fullscreen":
      case "changefloatingmode": case "activespecialv2": case "monitoraddedv2": case "monitorremovedv2":
        break
      case "configreloaded":
        root.tellWatching()   // a reload clears the Lua side
        break
      default:
        return
      }
      settle.restart()
    }
  }

  Variants {
    model: Quickshell.screens

    // Over everything, there only while pieces are in the air.
    PanelWindow {
      id: air
      required property var modelData
      property var bursts: []
      screen: modelData
      visible: bursts.length > 0
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "ber-particulas"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      Connections {
        target: root
        function onBurst(monitor, pieces) {
          if (monitor !== air.modelData.name) return
          // The oldest go first when there would be too many at once.
          var kept = air.bursts.concat([pieces]), total = 0
          kept.forEach(function(b) { total += b.length })
          while (total > 72 && kept.length > 1) total -= kept.shift().length
          air.bursts = kept
          clear.restart()
        }
      }
      Timer { id: clear; interval: 1400; onTriggered: air.bursts = [] }

      Repeater {
        model: ScriptModel { values: air.bursts }
        Item {
          id: group
          required property var modelData
          Repeater { model: group.modelData; Piece { dir: root.dir } }
        }
      }
    }
  }

  Variants {
    model: Quickshell.screens

    // Strawberries adrift on an empty desktop. Hidden, and so free, as soon as
    // a window covers it.
    PanelWindow {
      id: drift
      required property var modelData
      readonly property var mon: root.monitors[modelData.name] || null
      screen: modelData
      visible: root.driftReady && root.enabledNow && mon !== null && mon.empty
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "ber-particulas"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}

      // They move slowly, so 20 frames a second look the same as 60 and cost a third.
      property real clock: 0
      onVisibleChanged: clock = 0
      Timer { interval: 50; repeat: true; running: drift.visible; onTriggered: drift.clock += 0.05 }

      Repeater {
        model: drift.visible ? 7 : 0
        Vivo {
          id: floater
          required property int index
          readonly property real across: root.rand(0.05, 0.95)
          readonly property real phase: root.rand(0, 6.28)
          readonly property real start: Math.random()
          readonly property real u: (drift.clock / (46 + index * 5) + start) % 1
          readonly property point para: root.look(drift.modelData.name, x + width / 2, y + width / 2, root.cursor)
          dir: root.dir; kit: root.kit; cor: Math.floor(Math.random() * root.kit.vivos)
          olharX: para.x; olharY: para.y
          // Same idea: a fixed ladder, mostly small, one big.
          width: 28 + Math.pow(index / 6, 3) * 112
          x: across * drift.width + Math.sin(u * 9 + phase) * 46 - width / 2
          y: drift.height + height - u * (drift.height + 3 * height)
          rotation: Math.sin(u * 12 + phase) * 16
          opacity: 0.9 * Math.min(1, drift.clock)
        }
      }
    }
  }
}
