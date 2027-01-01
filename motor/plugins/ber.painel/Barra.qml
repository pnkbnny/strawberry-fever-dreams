import QtQuick
import Quickshell
import "file:///usr/share/omarchy/shell/plugins/bar" as Omarchy
import "Telas.js" as Telas

// Omarchy's own bar, minus the monitor that holds the panel. With one monitor it stays.
Omarchy.Bar {
  id: bar
  readonly property var screens: {
    var all = Array.from(Quickshell.screens), panel = Telas.smallest(all)
    return all.length > 1 ? all.filter(function(s) { return s !== panel[0] }) : all
  }
  Component.onCompleted: {
    // Every window of the bar comes from a Variants over the screens.
    for (var i = 0; i < bar.resources.length; i++)
      if (bar.resources[i] instanceof Variants) bar.resources[i].model = Qt.binding(function() { return bar.screens })
  }
}
