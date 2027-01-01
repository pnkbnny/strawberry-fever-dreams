import QtQuick

// One of the theme's stickers; nothing when the theme has none.
Image {
  property var p
  property string name
  source: p.kit && name ? p.kit + "icones/" + name + ".png" : ""
  visible: source != ""
  height: width
  mipmap: true
  smooth: true
}
