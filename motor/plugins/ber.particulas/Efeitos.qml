import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons

// Syrup dripping from the bar, stickers around an open menu, and a strawberry that peeks in.
Item {
  id: root
  required property var motor   // Service.qml
  property string menuEm: ""
  property string espiaEm: ""
  readonly property bool barraEmCima: !motor.shell || !motor.shell.shellConfig || !motor.shell.shellConfig.bar || (motor.shell.shellConfig.bar.position || "top") === "top"

  Connections {
    target: Hyprland
    function onRawEvent(e) {
      if (e.data !== "omarchy-menu") return
      if (e.name === "openlayer") root.menuEm = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
      else if (e.name === "closelayer") root.menuEm = ""
    }
  }

  component Camada: PanelWindow {
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "ber-particulas"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}
  }

  // Behind the windows: it shows in the gap above them, and whole on an empty desktop.
  Variants {
    model: Quickshell.screens
    Camada {
      id: calda
      required property var modelData
      readonly property var mon: root.motor.monitors[modelData.name] || null
      screen: modelData
      visible: root.motor.driftReady && root.barraEmCima
      anchors { top: true; left: true; right: true }
      margins.top: Style.bar.sizeHorizontal - 3
      implicitHeight: 460
      WlrLayershell.layer: WlrLayer.Bottom
      Image {
        source: root.motor.dir + "../barra.png"
        width: parent.width * 2; height: 192; scale: 0.5; transformOrigin: Item.TopLeft
        fillMode: Image.TileHorizontally; horizontalAlignment: Image.AlignLeft; verticalAlignment: Image.AlignTop
      }
      Image {
        id: gota
        source: root.motor.dir + root.motor.kit.gota + ".png"
        width: 26; height: 26; opacity: 0; mipmap: true
        SequentialAnimation {
          id: cai
          PropertyAction { target: gota; property: "x"; value: root.motor.rand(0.03, 0.97) * calda.width }
          PropertyAction { target: gota; property: "y"; value: 8 }
          ParallelAnimation {
            NumberAnimation { target: gota; property: "opacity"; from: 0; to: 1; duration: 500 }
            NumberAnimation { target: gota; property: "scale"; from: 0.2; to: 1; duration: 1400; easing.type: Easing.OutQuad }
            NumberAnimation { target: gota; property: "y"; to: 56; duration: 1400; easing.type: Easing.InQuad }
          }
          NumberAnimation { target: gota; property: "y"; to: 430; duration: 620; easing.type: Easing.InQuad }
          NumberAnimation { target: gota; property: "opacity"; to: 0; duration: 90 }
        }
      }
      Timer {
        interval: 5000; repeat: true
        running: calda.visible && root.motor.enabledNow && calda.mon !== null && calda.mon.empty
        onTriggered: { interval = root.motor.rand(3500, 12000); cai.restart() }
      }
    }
  }

  // Popped onto both sides of the dimmed screen, away from the menu itself.
  Variants {
    model: root.motor.enabledNow && root.menuEm !== "" ? Quickshell.screens.filter(function(s) { return s.name === root.menuEm }) : []
    Camada {
      id: album
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      WlrLayershell.layer: WlrLayer.Overlay
      Repeater {
        model: 16
        Item {
          id: adesivo
          required property int index
          readonly property bool vivo: index < 4
          readonly property int fila: Math.floor(index / 2)
          readonly property real lado: vivo ? 150 : 56 + (index * 37) % 50
          width: lado; height: lado
          x: (index % 2 ? 1 - root.motor.rand(0.03, 0.17) : root.motor.rand(0.03, 0.17)) * album.width - lado / 2
          y: (0.1 + ((fila * 5) % 8) / 8 * 0.86) * album.height - lado / 2
          rotation: root.motor.rand(-22, 22)
          scale: 0
          SequentialAnimation on scale {
            PauseAnimation { duration: 40 + adesivo.index * 28 }
            NumberAnimation { to: 1; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
          }
          Loader {
            anchors.fill: parent
            sourceComponent: adesivo.vivo ? olho : figura
          }
          Component {
            id: olho
            Vivo {
              readonly property point para: root.motor.look(album.modelData.name, adesivo.x + adesivo.lado / 2, adesivo.y + adesivo.lado / 2, root.motor.cursor)
              dir: root.motor.dir; kit: root.motor.kit; cor: adesivo.index % root.motor.kit.vivos
              olharX: para.x; olharY: para.y
            }
          }
          Component {
            id: figura
            Image { mipmap: true; source: root.motor.dir + root.motor.pick(root.motor.sweet.concat(root.motor.grim)) + ".png" }
          }
        }
      }
    }
  }

  function espiar() {
    var livres = Object.values(motor.monitors).filter(function(m) { return !m.full })
    if (motor.enabledNow && livres.length && menuEm === "") espiaEm = motor.pick(livres).name
  }
  Timer {
    interval: root.motor.rand(180000, 420000); repeat: true; running: root.motor.enabledNow
    onTriggered: { interval = root.motor.rand(240000, 480000); root.espiar() }
  }
  ShellIpc { target: "efeitos"; function espiar(): string { root.espiar(); return root.espiaEm } }

  Variants {
    model: root.espiaEm ? Quickshell.screens.filter(function(s) { return s.name === root.espiaEm }) : []
    Camada {
      id: janela
      required property var modelData
      screen: modelData
      anchors { bottom: true; left: true; right: true }
      implicitHeight: 150
      WlrLayershell.layer: WlrLayer.Overlay
      Vivo {
        id: curioso
        readonly property point para: root.motor.look(janela.modelData.name, x + width / 2, janela.modelData.height - 80, root.motor.cursor)
        dir: root.motor.dir; kit: root.motor.kit; cor: Math.floor(Math.random() * root.motor.kit.vivos)
        width: 150; x: root.motor.rand(0.08, 0.8) * janela.width; y: 160
        olharX: para.x; olharY: para.y
        SequentialAnimation {
          running: true
          NumberAnimation { target: curioso; property: "y"; to: 26; duration: 700; easing.type: Easing.OutBack }
          NumberAnimation { target: curioso; property: "rotation"; to: -9; duration: 900; easing.type: Easing.InOutSine }
          NumberAnimation { target: curioso; property: "rotation"; to: 9; duration: 1300; easing.type: Easing.InOutSine }
          NumberAnimation { target: curioso; property: "aberto"; to: 0; duration: 90 }
          NumberAnimation { target: curioso; property: "aberto"; to: 1; duration: 120 }
          NumberAnimation { target: curioso; property: "rotation"; to: 0; duration: 700; easing.type: Easing.InOutSine }
          NumberAnimation { target: curioso; property: "y"; to: 160; duration: 420; easing.type: Easing.InBack }
          ScriptAction { script: root.espiaEm = "" }
        }
      }
    }
  }
}
