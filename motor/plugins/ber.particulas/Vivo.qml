import QtQuick

// A figure whose eye looks around: the body (cego-N) with the iris (iris-N) moving over it.
Item {
  id: vivo
  required property string dir
  required property var kit
  property int cor: 0
  property string tamanho: ""   // "-g" for the big drawings
  property real olharX: 0       // -1..1
  property real olharY: 0
  property real aberto: 1
  height: width

  Image { anchors.fill: parent; source: vivo.dir + "cego-" + vivo.cor + vivo.tamanho + ".png"; mipmap: true; smooth: true }
  Image {
    width: vivo.width * 0.8
    height: width
    x: vivo.width * (vivo.kit.vivo_olho[0] + vivo.olharX * 0.075) - width / 2
    y: vivo.width * (vivo.kit.vivo_olho[1] + vivo.olharY * 0.02) - height / 2
    source: vivo.dir + "iris-" + vivo.cor + vivo.tamanho + ".png"
    mipmap: true; smooth: true
    transform: Scale { origin.x: vivo.width * 0.4; origin.y: vivo.width * 0.4; yScale: vivo.aberto }
  }
}
