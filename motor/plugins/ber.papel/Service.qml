import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

Item {
  id: root
  property var shell: null
  // The paper comes with the theme: without a kit there is no image, and nothing shows.
  readonly property string kit: "file://" + Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/kit/"
  // Per monitor name, the pieces of bar and windows to cover: [x, y, w, h, originX, originY].
  property var sheets: ({})

  // ~/.config/hypr/papel.lua only speaks up on a change, so ask for the first one.
  Process { running: true; command: ["hyprctl", "eval", "if papel_again then papel_again() end"] }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name !== "custom" || !event.data.startsWith("ber-papel ")) return
      var parts = event.data.split(" "), next = Object.assign({}, root.sheets)
      next[parts[1]] = parts.slice(2).map(function(p) { return p.split(",").map(Number) })
      root.sheets = next
    }
  }

  component Grain: Image {
    width: 1920
    height: 1440
  }

  component Sheet: PanelWindow {
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "ber-papel"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
  }

  Variants {
    model: Quickshell.screens
    Sheet {
      id: wall
      required property var modelData
      screen: modelData
      WlrLayershell.layer: WlrLayer.Bottom
      Grain { source: root.kit + "papel.png" }
    }
  }

  Variants {
    model: Quickshell.screens
    Sheet {
      id: top
      required property var modelData
      readonly property var pieces: root.sheets[modelData.name] || []
      screen: modelData
      visible: pieces.length > 0
      WlrLayershell.layer: WlrLayer.Top
      Repeater {
        model: top.pieces
        Item {
          id: cut
          required property var modelData
          x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]
          clip: true
          // Starts at the window's own corner, so the paper belongs to the window.
          Grain { source: root.kit + "papel-interface.png"; x: cut.modelData[4] - cut.x; y: cut.modelData[5] - cut.y }
        }
      }
    }
  }
}
