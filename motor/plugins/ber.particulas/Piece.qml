import QtQuick

// One figure. Its place comes from a formula over `t`, so a burst costs one
// animation per piece and nothing once it ends.
Image {
  id: piece
  required property var modelData
  required property string dir
  property real t: 0
  readonly property real s: t * modelData.life / 1000

  source: dir + modelData.icon + ".png"
  width: modelData.size
  height: width
  x: modelData.x + modelData.vx * s - width / 2
  y: modelData.y + modelData.vy * s + modelData.g * s * s / 2 - height / 2
  rotation: modelData.rot + modelData.spin * s
  // Pops in, then fades over the last third.
  scale: Math.min(1, 0.4 + t * 6)
  opacity: Math.min(1, t * 12, (1 - t) * 3)
  smooth: true
  mipmap: true

  NumberAnimation on t { from: 0; to: 1; duration: piece.modelData.life }
}
