import QtQuick

Text {
  property var p
  textFormat: Text.PlainText
  color: p.ink
  font.family: p.font
  font.pixelSize: 17
  elide: Text.ElideRight
}
