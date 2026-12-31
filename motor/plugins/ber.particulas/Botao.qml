import QtQuick
import Quickshell
import qs.Ui

// Takes the place of omarchy.menu on the bar: same clicks, with the theme's figure, which winks.
BarWidget {
  id: root
  moduleName: "ber.particulas"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: figura.status === Image.Ready ? " " : "\ue900"
    fontFamily: "omarchy"
    onPressed: function(b) {
      if (!root.bar) return
      if (b === Qt.RightButton) root.bar.run("xdg-terminal-exec")
      else root.bar.run("omarchy-shell shell toggle omarchy.menu '{\"menu\":\"root\"}'")
    }
  }
  Image {
    id: figura
    readonly property string dir: "file://" + Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/kit/icones/"
    anchors.centerIn: parent
    width: 27; height: 27; mipmap: true
    source: dir + "olho-1.png"
    SequentialAnimation on rotation {
      loops: Animation.Infinite
      PauseAnimation { duration: 14000 }
      NumberAnimation { to: 14; duration: 110 }
      NumberAnimation { to: -14; duration: 160 }
      NumberAnimation { to: 0; duration: 180; easing.type: Easing.OutBack }
    }
  }
}
