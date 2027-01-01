import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons as Commons

// Changing workspace turns the screen like the page of a notebook: virada.lua announces the change,
// the monitor is photographed, and once the other workspace is there the photo turns away over it.
Item {
  id: root
  property var shell: null
  readonly property string kitPath: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/kit/"
  property bool hasKit: false
  readonly property bool on: hasKit && Commons.Style.duration(100) > 0
  onOnChanged: tell()
  function tell() { Quickshell.execDetached(["hyprctl", "eval", "ber_virada = " + on]) }
  Timer { interval: 1500; running: true; onTriggered: root.tell() }   // on a reload the copy going away says "off" last
  Component.onDestruction: Quickshell.execDetached(["hyprctl", "eval", "ber_virada = false"])

  FileView {
    path: root.kitPath + "kit.json"
    watchChanges: true; printErrors: false
    onFileChanged: reload()
    onLoaded: root.hasKit = true
    onLoadFailed: root.hasKit = false
  }

  signal photograph(string monitor)
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "configreloaded") root.tell()   // a reload clears the Lua side
      else if (event.name === "custom" && event.data.indexOf("ber-virar ") === 0) root.photograph(event.data.slice(10).trim())
    }
  }

  QtObject {
    id: look
    property string kit: "file://" + root.kitPath
    property color ink: Commons.Color.foreground
    property color accent: Commons.Color.accent
    property color paper: Commons.Color.background
    property color soft: Qt.tint(Commons.Color.background, Qt.alpha(Commons.Color.foreground, 0.7))
  }

  Variants {
    model: Quickshell.screens
    Scope {
      id: desk
      required property var modelData
      property bool up: false
      property int from: 0
      property bool ahead: true
      property real at: 0
      readonly property int here: { var m = Hyprland.monitorFor(modelData); return m && m.activeWorkspace ? m.activeWorkspace.id : 0 }

      function end() { motion.stop(); giveUp.stop(); up = false; at = 0 }
      Connections {
        target: root
        function onPhotograph(monitor) {
          desk.end()
          if (monitor !== desk.modelData.name) return
          desk.from = desk.here
          desk.up = true
          giveUp.interval = 400; giveUp.restart()
        }
      }
      onHereChanged: {
        if (!up || motion.running) return
        if (!window.ready) return end()    // no photo in time: the change shows as it always did
        ahead = here > from
        giveUp.stop(); motion.restart()
      }
      Timer { id: giveUp; interval: 400; onTriggered: desk.end() }   // the workspace did not change after all
      NumberAnimation { id: motion; target: desk; property: "at"; from: 0; to: 1; duration: Commons.Style.duration(620); easing.type: Easing.InOutSine; onFinished: desk.end() }

      LazyLoader {
        id: window
        readonly property bool ready: !!item && item.ready
        active: desk.up
        PanelWindow {
          property bool ready: false
          // a frame later the photo is really on screen, and the workspace may change under it
          Timer { interval: 20; running: photo.hasContent; onTriggered: { ready = true; giveUp.interval = 100; giveUp.restart(); Quickshell.execDetached(["hyprctl", "eval", "ber_virou()"]) } }
          screen: desk.modelData
          anchors { top: true; bottom: true; left: true; right: true }
          color: "transparent"
          exclusionMode: ExclusionMode.Ignore
          mask: Region {}                 // clicks go to what is underneath
          WlrLayershell.namespace: "ber-virada"
          WlrLayershell.layer: WlrLayer.Overlay
          WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
          Repeater {
            id: leaves
            model: 2                      // unwritten pages under the photo
            Leaf { order: index + 1
              required property int index
              Rectangle {
                anchors.fill: parent
                color: parent.order === 1 ? Qt.tint(look.paper, Qt.alpha(look.accent, 0.45)) : look.paper
                border { width: 2; color: Qt.alpha(look.accent, 0.7) }
                Repeater { model: Math.floor(parent.height / 32); Rectangle { required property int index; y: 32 * index + 31; width: desk.modelData.width; height: 1; color: Qt.alpha(look.accent, 0.25) } }
                Adesivo { p: look; anchors.centerIn: parent; width: Math.min(parent.width, parent.height) * 0.35; name: parent.parent.order === 1 ? "caveira-1-g" : "caveira-2-g" }
              }
            }
          }
          Leaf {
            order: 0
            ScreencopyView { id: photo; anchors.fill: parent; captureSource: desk.modelData; live: false; paintCursor: false }
          }
          Espiral { p: look; z: 4; opacity: motion.running ? 1 : 0; x: desk.ahead ? -12 : parent.width - 40; height: desk.modelData.height }
          component Leaf: Item {
            id: leaf
            property int order
            // each page leaves a little after the one before, hinged on the spiral
            readonly property real part: Math.max(0, Math.min(1, desk.at * 1.5 - order * 0.25))
            visible: order === 0 || motion.running
            z: 3 - order
            width: desk.modelData.width; height: desk.modelData.height
            transform: Rotation { distanceToPlane: leaf.width * 3; origin { x: desk.ahead ? 0 : leaf.width; y: leaf.height / 2 } axis { x: 0; y: 1; z: 0 } angle: (desk.ahead ? -90 : 90) * leaf.part }
            Rectangle { z: 1; anchors.fill: parent; color: "#000000"; opacity: 0.45 * leaf.part }
          }
        }
      }
    }
  }
}
