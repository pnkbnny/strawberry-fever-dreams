import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// On portrait screens, shows <theme>/vertical/<name> over the background
// <theme>/backgrounds/<name>. Without a vertical version nothing is drawn, and
// the usual background shows.
Item {
  id: root
  property var shell: null
  readonly property string current: Quickshell.env("HOME") + "/.local/state/omarchy/current"
  property string image: ""

  Process {
    id: resolve
    running: true
    command: ["bash", "-c", 'f=$(readlink -f "$1/background"); v=${f%/backgrounds/*}/vertical/${f##*/}; [[ -f $v ]] && echo "$v"; true', "_", root.current]
    stdout: StdioCollector { onStreamFinished: root.image = text.trim() }
  }

  // The background is a link that gets replaced, which a file watch misses.
  Process {
    running: true
    command: ["inotifywait", "-mq", "-e", "create,moved_to", root.current]
    stdout: SplitParser { onRead: settle.restart() }
  }
  Timer { id: settle; interval: 300; onTriggered: resolve.running = true }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      required property var modelData
      screen: modelData
      visible: root.image !== "" && modelData.height > modelData.width
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "vertical-background"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      // Clicks go through to the desktop's own background.
      mask: Region {}

      Image {
        anchors.fill: parent
        source: root.image ? "file://" + encodeURI(root.image) : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.height: Math.ceil(height * modelData.devicePixelRatio)
        asynchronous: true
        mipmap: true
      }
    }
  }
}
