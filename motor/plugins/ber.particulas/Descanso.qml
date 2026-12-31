import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons

// The screensaver: a different scene on each monitor, changing every 24 s, gone at the first touch.
Item {
  id: root
  required property string dir
  required property var kit
  property bool ativo: false
  property string fixa: ""
  property bool podeSair: false
  property int volta: Math.floor(Math.random() * 7)

  function abrir(cena) { fixa = cena; podeSair = false; volta++; ativo = true; graca.restart() }
  function fechar() { if (podeSair) ativo = false }
  // Opening it makes the pointer enter a new surface, which is not the user.
  Timer { id: graca; interval: 1200; onTriggered: root.podeSair = true }
  Timer { interval: 24000; repeat: true; running: root.ativo; onTriggered: root.volta++ }

  // The mouse as Hyprland sees it (particulas.lua), whichever monitor or surface it is on.
  property var partida: null
  onAtivoChanged: partida = null
  Connections {
    target: Hyprland
    enabled: root.ativo
    function onRawEvent(e) {
      if (e.name !== "custom" || !e.data.startsWith("ber-olhos ")) return
      var p = e.data.split(" ").slice(1).map(Number)
      if (!root.partida || !root.podeSair) root.partida = p
      else if (Math.abs(p[0] - root.partida[0]) + Math.abs(p[1] - root.partida[1]) > 12) root.fechar()
    }
  }

  // Same moment and same exceptions as Omarchy's own (stay awake, video playing, toggled off, locked).
  IdleMonitor {
    timeout: 150
    respectInhibitors: true
    onIsIdleChanged: if (isIdle) consulta.running = true; else root.fechar()
  }
  // The lock comes at 300 s; nothing to draw under it.
  IdleMonitor { timeout: 302; respectInhibitors: true; onIsIdleChanged: if (isIdle) root.ativo = false }
  Process {
    id: consulta
    command: ["bash", "-c", "! omarchy-toggle-enabled screensaver-off && [[ $(omarchy-shell lock isLocked) != true && $(omarchy-shell idle status | jq .enabled) == true ]]"]
    onExited: function(code) { if (code === 0) root.abrir("") }
  }
  ShellIpc {
    target: "descanso"
    function abrir(): string { root.abrir(""); return "ok" }
    function cena(nome: string): string { root.abrir(nome); return "ok" }
    function fechar(): string { root.ativo = false; return "ok" }
  }

  Variants {
    model: root.ativo ? Quickshell.screens : []
    PanelWindow {
      id: tela
      required property var modelData
      readonly property int lugar: Quickshell.screens.indexOf(modelData)
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: root.kit.cores.fundo
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "ber-descanso"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

      Cena {
        id: cena
        anchors.fill: parent
        dir: root.dir; kit: root.kit
        nome: root.fixa || nomes[(root.volta + tela.lugar * 3) % nomes.length]
        onNomeChanged: { t = 0; surge.restart() }
        NumberAnimation on opacity { id: surge; from: 0; to: 1; duration: 900 }
      }
      Image { width: 1920; height: 1440; opacity: 0.5; source: root.dir + "../papel.png" }
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        property real sx: -1
        property real sy: -1
        onPositionChanged: function(m) {
          if (sx < 0 || !root.podeSair) { sx = m.x; sy = m.y }
          else if (Math.abs(m.x - sx) + Math.abs(m.y - sy) > 12) root.fechar()
        }
        onPressed: root.fechar()
        onWheel: root.fechar()
      }
      Item { focus: true; Keys.onPressed: function(e) { e.accepted = true; root.fechar() } }
    }
  }
}
