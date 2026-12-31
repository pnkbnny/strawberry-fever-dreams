import QtQuick

// One screensaver scene. Everything is a formula over `t`, in seconds.
Item {
  id: cena
  required property string dir
  required property var kit
  property string nome: "chuva"
  property real t: 0
  property bool running: true
  readonly property var nomes: ["chuva", "olhos", "tunel", "mandala", "quica", "derrete", "revoada"]
  readonly property var todos: kit.destaque.concat(kit.doces, kit.sombrios)
  readonly property real u: Math.min(width, height)
  clip: true

  // Fixed pseudo-random numbers, so a piece keeps its own place in the scene.
  function h(i, k) { var v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v) }
  function fig(i) { return dir + (h(i, 9) < 0.4 ? kit.destaque[i % kit.destaque.length] : todos[Math.floor(h(i, 8) * todos.length)]) + ".png" }
  function mod(a, b) { return ((a % b) + b) % b }

  FrameAnimation { running: cena.running; onTriggered: cena.t += Math.min(frameTime, 0.1) }
  component Fig: Image { height: width; smooth: true; mipmap: true }

  Loader {
    anchors.fill: parent
    sourceComponent: ({ chuva: chuva, olhos: olhos, tunel: tunel, mandala: mandala, quica: quica, derrete: derrete, revoada: revoada })[cena.nome]
  }

  Component {
    id: chuva
    Item {
      Repeater {
        model: 60
        Fig {
          required property int index
          readonly property real p: Math.pow(index / 59, 2.2)   // far to near
          readonly property real vai: cena.t * (0.05 + p * 0.22) + cena.h(index, 1)
          source: cena.fig(index)
          width: cena.u * (0.03 + p * 0.17)
          x: cena.h(index + Math.floor(vai) * 61, 2) * (cena.width + width) - width + Math.sin(cena.t * 0.7 + index) * width * 0.3
          y: (vai % 1) * (cena.height + 2 * height) - height
          rotation: Math.sin(cena.t * 0.8 + index * 2) * 28
          opacity: 0.35 + p * 0.65
        }
      }
    }
  }

  Component {
    id: olhos
    Item {
      id: parede
      readonly property int cols: Math.max(3, Math.round(cena.width / (cena.u / 4.4)))
      readonly property real passo: cena.width / cols
      readonly property int linhas: Math.ceil(cena.height / passo) + 1
      readonly property real mx: cena.width * (0.5 + 0.55 * Math.sin(cena.t * 0.53))
      readonly property real my: cena.height * (0.5 + 0.55 * Math.sin(cena.t * 0.81 + 1))
      Repeater {
        model: parede.cols * parede.linhas
        Vivo {
          required property int index
          readonly property real cx: (index % parede.cols + 0.5) * parede.passo
          readonly property real cy: (Math.floor(index / parede.cols) + 0.4) * parede.passo
          readonly property real d: Math.hypot(parede.mx - cx, parede.my - cy) + 1
          readonly property real pisca: cena.mod(cena.t + cena.h(index, 3) * 6, 6)
          dir: cena.dir; kit: cena.kit; cor: Math.floor(cena.h(index, 4) * cena.kit.vivos)
          width: parede.passo * (0.72 + 0.16 * Math.exp(-d / parede.passo))
          x: cx - width / 2; y: cy - width / 2
          olharX: (parede.mx - cx) / d; olharY: (parede.my - cy) / d
          aberto: pisca < 0.24 ? Math.abs(pisca - 0.12) / 0.12 : 1
          rotation: Math.sin(cena.t * 0.6 + index) * 5
        }
      }
    }
  }

  Component {
    id: tunel
    Item {
      Repeater {
        model: 56
        Fig {
          required property int index
          readonly property real vai: cena.t * 0.13 + index / 56
          readonly property real p: Math.pow(vai % 1, 2.6)
          readonly property real a: cena.h(index + Math.floor(vai) * 57, 5) * 6.283 + cena.t * 0.12
          source: cena.fig(index)
          width: cena.u * (0.01 + p * 0.34)
          x: cena.width / 2 + Math.cos(a) * p * cena.width * 0.75 - width / 2
          y: cena.height / 2 + Math.sin(a) * p * cena.height * 0.75 - height / 2
          z: p
          rotation: cena.t * 30 * (index % 2 ? 1 : -1)
          opacity: Math.min(1, (vai % 1) * 3)
        }
      }
    }
  }

  Component {
    id: mandala
    Item {
      Repeater {
        model: 6
        Item {
          id: anel
          required property int index
          readonly property int n: 6 + index * 4
          readonly property real raio: cena.u * (0.26 + index * 0.135) * (1 + 0.05 * Math.sin(cena.t * 0.9 - index * 0.8))
          x: cena.width / 2; y: cena.height / 2
          rotation: cena.t * (index % 2 ? -7 : 7)
          Repeater {
            model: anel.n
            Fig {
              required property int index
              readonly property real a: index / anel.n * 6.283
              source: cena.dir + (anel.index % 2 ? cena.kit.sombrios : cena.kit.doces)[(anel.index * 3 + index % 2) % 10] + ".png"
              width: cena.u * 0.1 * (1 + 0.14 * Math.sin(cena.t * 1.6 + anel.index))
              x: Math.cos(a) * anel.raio - width / 2; y: Math.sin(a) * anel.raio - height / 2
              rotation: a * 57.3 + 90
            }
          }
        }
      }
      Vivo {
        dir: cena.dir; kit: cena.kit; cor: 1; tamanho: "-g"
        width: cena.u * (0.36 + 0.015 * Math.sin(cena.t * 1.8)); anchors.centerIn: parent
        olharX: Math.sin(cena.t * 0.7); olharY: Math.sin(cena.t * 1.1)
        aberto: cena.t % 5 < 0.24 ? Math.abs(cena.t % 5 - 0.12) / 0.12 : 1
      }
    }
  }

  Component {
    id: quica
    Item {
      id: sala
      readonly property real lado: cena.u * 0.34
      readonly property real w: cena.width - lado
      readonly property real hh: cena.height - lado
      readonly property real vx: cena.t * cena.u * 0.17 + w * 0.3
      readonly property real vy: cena.t * cena.u * 0.125 + hh * 0.2
      readonly property int batidas: Math.floor(vx / w) + Math.floor(vy / hh)
      function vaivem(v, m) { var p = cena.mod(v, 2 * m); return p < m ? p : 2 * m - p }
      Repeater {
        model: 14   // the trail
        Fig {
          required property int index
          readonly property real s: index * 0.42 + 0.7
          source: cena.dir + (index % 2 ? cena.kit.doces : cena.kit.sombrios)[(index + sala.batidas) % 10] + ".png"
          width: sala.lado * (0.42 - index * 0.022)
          x: sala.vaivem(sala.vx - s * cena.u * 0.17, sala.w) + (sala.lado - width) / 2
          y: sala.vaivem(sala.vy - s * cena.u * 0.125, sala.hh) + (sala.lado - width) / 2
          z: -index; opacity: 1 - index / 15; rotation: Math.sin(cena.t * 2 - index * 0.5) * 20
        }
      }
      Fig {
        source: cena.dir + cena.kit.gigantes[sala.batidas % cena.kit.gigantes.length] + ".png"
        width: sala.lado; x: sala.vaivem(sala.vx, sala.w); y: sala.vaivem(sala.vy, sala.hh)
        rotation: Math.sin(cena.t * 1.4) * 8
      }
    }
  }

  Component {
    id: derrete
    Item {
      Repeater {
        model: 3
        Item {
          id: camada
          required property int index
          readonly property int n: Math.ceil(cena.width / (cena.u * 0.055))
          readonly property real w: cena.width / n
          Repeater {
            model: camada.n
            Rectangle {
              required property int index
              readonly property real alvo: (0.22 + cena.h(index + camada.index * 50, 6) * 0.66) * (1 - camada.index * 0.27)
              readonly property real p: Math.max(0, Math.min(1, (cena.t - cena.h(index, 7 + camada.index) * 4) / 17))
              x: index * camada.w; width: camada.w + 0.5
              y: -radius
              height: radius + cena.height * alvo * (1 - Math.pow(1 - p, 2)) + Math.sin(cena.t * 1.2 + index) * 5 + 8
              radius: width / 2
              color: cena.kit.cores.calda[camada.index]
            }
          }
        }
      }
      Vivo {
        dir: cena.dir; kit: cena.kit; cor: 1; tamanho: "-g"
        width: cena.u * 0.5
        x: (cena.width - width) / 2; y: cena.height * 0.62 - width / 2 + Math.sin(cena.t) * cena.u * 0.015
        olharX: Math.sin(cena.t * 0.6); olharY: -0.6 + 0.4 * Math.sin(cena.t * 0.9)
        rotation: Math.sin(cena.t * 0.8) * 4
        aberto: cena.t % 4.3 < 0.24 ? Math.abs(cena.t % 4.3 - 0.12) / 0.12 : 1
      }
      Repeater {
        model: 9
        Fig {
          required property int index
          readonly property real vai: cena.t * 0.35 + cena.h(index, 11)
          source: cena.dir + cena.kit.gota + ".png"
          width: cena.u * 0.05
          x: cena.h(index + Math.floor(vai) * 10, 12) * cena.width
          y: cena.height * (0.25 + Math.pow(vai % 1, 2) * 0.9)
          opacity: Math.min(1, (vai % 1) * 5)
        }
      }
    }
  }

  Component {
    id: revoada
    Item {
      Repeater {
        model: 70   // stars
        Rectangle {
          required property int index
          width: 2 + cena.h(index, 13) * 4; height: width; radius: width / 2; color: cena.kit.cores.borda
          x: cena.h(index, 14) * cena.width; y: cena.h(index, 15) * cena.height
          opacity: 0.25 + 0.5 * Math.abs(Math.sin(cena.t * 0.8 + index))
        }
      }
      Vivo {   // the moon
        dir: cena.dir; kit: cena.kit; cor: 3; tamanho: "-g"; width: cena.u * 0.42
        x: cena.width * 0.5 - width / 2; y: cena.height * 0.36 - width / 2
        olharX: 1 - 2 * (cena.t * 0.09 % 1); olharY: 0.3
      }
      Repeater {
        model: 45
        Fig {
          required property int index
          readonly property int bando: index % 5
          readonly property int lugar: Math.floor(index / 5)
          readonly property real s: 0.55 + bando * 0.2
          readonly property real vai: cena.mod(cena.t * (0.05 + bando * 0.014) + cena.h(bando, 16), 1)
          source: cena.dir + cena.kit.voadores[index % cena.kit.voadores.length] + ".png"
          width: cena.u * 0.1 * s
          // A V, seen from the side: each one a step behind and to one side.
          x: cena.width * (1.1 - vai * 1.6) + Math.ceil(lugar / 2) * width * 0.95
          y: cena.height * (0.14 + bando * 0.17) + (lugar % 2 ? -1 : 1) * Math.ceil(lugar / 2) * width * 0.55 + Math.sin(cena.t * 2.2 + index) * 12
          rotation: Math.sin(cena.t * 9 + index * 1.7) * 9
          transform: Scale { origin.y: width / 2; yScale: 0.86 + 0.14 * Math.sin(cena.t * 9 + index * 1.7) }
        }
      }
    }
  }
}
