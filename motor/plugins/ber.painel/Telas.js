.pragma library

// The monitor with the least room, as a list of one. Logical pixels: the
// physical sizes Qt reports are off on a rotated or scaled monitor.
function smallest(screens) {
  return Array.from(screens).sort(function(a, b) { return a.width * a.height - b.width * b.height }).slice(0, 1)
}
