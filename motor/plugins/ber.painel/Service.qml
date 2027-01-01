import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons as Commons
import "Telas.js" as Telas

Item {
  id: root
  property var shell: null
  readonly property string kitPath: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/kit/"
  property var kit: null
  property var reading: null
  property var apps: []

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

  // Names and icons come from the app launcher, and two ids of one app become one row.
  function named(list) {
    var rows = {}
    list.forEach(function(a) {
      var entry = a.app ? DesktopEntries.heuristicLookup(a.id) : null
      var name = entry ? entry.name : strings.t("app." + a.id, a.id)
      var icon = Quickshell.iconPath(entry ? entry.icon : a.id, true)
      var key = icon || name
      var row = rows[key] || (rows[key] = { name: name, icon: icon, cpu: 0, mem: 0 })
      if (entry) row.name = name
      row.cpu += a.cpu
      row.mem += a.mem
    })
    var total = root.reading.mem.total
    return Object.values(rows).sort(function(a, b) { return b.cpu + b.mem / total * 100 - a.cpu - a.mem / total * 100 }).slice(0, 5)
  }

  Process {
    id: reader
    running: true
    command: ["python3", Qt.resolvedUrl("coleta.py").toString().replace("file://", "")]
    stdout: SplitParser {
      onRead: function(line) {
        try { root.reading = JSON.parse(line) } catch (e) { return }
        root.apps = root.named(root.reading.apps)
      }
    }
    onExited: again.start()
  }
  Timer { id: again; interval: 10000; onTriggered: reader.running = true }

  Variants {
    model: Telas.smallest(Quickshell.screens)
    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      WlrLayershell.namespace: "ber-painel"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      mask: Region {}
      Painel {
        anchors.fill: parent
        d: root.reading
        now: clock.date
        loc: Qt.locale(Commons.I18n.formatLocale)
        apps: root.apps
        t: function(key) { return strings.t(key) }
        num: function(v, dec) { return Commons.I18n.formatNumber(v, dec || 0) }
        kit: root.kit ? "file://" + root.kitPath : ""
        font: Commons.Style.font.family
        titleFont: root.kit && root.kit.fonte_titulo || Commons.Style.font.family
        ink: Commons.Color.foreground
        accent: Commons.Color.accent
        bad: Commons.Color.urgent
        paper: Commons.Color.background
        anim: Commons.Style.duration(600)
      }
    }
  }
}
