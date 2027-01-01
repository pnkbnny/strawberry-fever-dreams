.pragma library

// Alarms and timers as plain data, so they can be saved as they are:
// { sound, volume, alarms: [{ id, hour, minute, days, date, label, on, at }], timers: [{ id, label, total, end, left }] }
// `at` and `end` are moments in ms. A paused timer has no `end`, only what is `left`.
var LATE = 10 * 60000   // past this, it is reported as missed instead of rung

function empty() { return { sound: "sininhos", volume: 70, alarms: [], timers: [] } }

// What a saved file holds, without whatever would break the rest.
function parse(text) {
  var s
  try { s = JSON.parse(text) } catch (e) { return empty() }
  function list(v) { return Array.isArray(v) ? v.filter(function(x) { return x && typeof x === "object" && x.id }) : [] }
  return {
    sound: s && typeof s.sound === "string" && s.sound || "sininhos",
    volume: s && s.volume >= 5 && s.volume <= 100 ? Math.round(s.volume) : 70,
    alarms: list(s && s.alarms).filter(function(a) { return a.hour >= 0 && a.hour < 24 && a.minute >= 0 && a.minute < 60 && Array.isArray(a.days) }),
    timers: list(s && s.timers).filter(function(t) { return t.total > 0 && (t.end > 0 || t.left > 0) })
  }
}

// The next moment an alarm rings after `now`, or null when it never will again.
function next(alarm, now) {
  var n = new Date(now), at
  if (alarm.date) {
    var d = alarm.date.split("-").map(Number)
    at = new Date(d[0], d[1] - 1, d[2], alarm.hour, alarm.minute).getTime()
    return at > now ? at : null
  }
  for (var i = 0; i < 8; i++) {
    at = new Date(n.getFullYear(), n.getMonth(), n.getDate() + i, alarm.hour, alarm.minute)
    if (at.getTime() > now && (!alarm.days.length || alarm.days.indexOf(at.getDay()) >= 0)) return at.getTime()
  }
  return null
}

function id() { return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36) }
function copy(s, change) { return Object.assign({}, s, change) }
function swap(list, id, f) { return list.map(function(x) { return x.id === id ? Object.assign({}, x, f(x)) : x }) }
function without(list, id) { return list.filter(function(x) { return x.id !== id }) }

function addAlarm(s, a, now) {
  var made = Object.assign({ id: id(), days: [], date: "", label: "" }, a)
  made.at = next(made, now)
  made.on = made.at !== null
  return copy(s, { alarms: s.alarms.concat([made]).sort(function(x, y) { return x.hour * 60 + x.minute - y.hour * 60 - y.minute }) })
}
function toggleAlarm(s, id, now) {
  return copy(s, { alarms: swap(s.alarms, id, function(a) { var at = a.on ? null : next(a, now); return { on: at !== null, at: at } }) })
}
function removeAlarm(s, id) { return copy(s, { alarms: without(s.alarms, id) }) }

function addTimer(s, ms, label, now) { return copy(s, { timers: s.timers.concat([{ id: id(), label: label || "", total: ms, end: now + ms, left: ms }]) }) }
function pauseTimer(s, id, now) {
  return copy(s, { timers: swap(s.timers, id, function(t) { return t.end ? { end: 0, left: Math.max(1000, t.end - now) } : { end: now + t.left } }) })
}
function extendTimer(s, id, ms) {
  return copy(s, { timers: swap(s.timers, id, function(t) { return t.end ? { end: t.end + ms, total: t.total + ms } : { left: t.left + ms, total: t.total + ms } }) })
}
function removeTimer(s, id) { return copy(s, { timers: without(s.timers, id) }) }
function left(t, now) { return Math.max(0, t.end ? t.end - now : t.left) }

// Whatever is due: { state, rings, missed }, or null when nothing is.
function check(s, now) {
  var rings = [], missed = []
  function due(item, at, kind) { (now - at > LATE ? missed : rings).push({ id: item.id, kind: kind, label: item.label, at: at }) }
  var timers = s.timers.filter(function(t) { if (!t.end || t.end > now) return true; due(t, t.end, "timer"); return false })
  var alarms = s.alarms.map(function(a) {
    if (!a.on || !a.at || a.at > now) return a
    due(a, a.at, "alarm")
    var at = a.days.length ? next(a, now) : null
    return Object.assign({}, a, { on: at !== null, at: at })
  })
  return rings.length || missed.length ? { state: copy(s, { alarms: alarms, timers: timers }), rings: rings, missed: missed } : null
}

function soonest(s) {
  return s.alarms.reduce(function(best, a) { return a.on && a.at && (!best || a.at < best.at) ? a : best }, null)
}
// When the computer has to be awake for the next ring, 0 for never.
function wake(s) {
  var all = s.alarms.filter(function(a) { return a.on && a.at }).map(function(a) { return a.at }).concat(s.timers.filter(function(t) { return t.end }).map(function(t) { return t.end }))
  return all.length ? Math.min.apply(null, all) : 0
}
function nextTimer(s, now) {
  return s.timers.reduce(function(best, t) { return !best || left(t, now) < left(best, now) ? t : best }, null)
}
function clock(ms) {
  var t = Math.ceil(ms / 1000), h = Math.floor(t / 3600)
  function two(v) { return (v < 10 ? "0" : "") + v }
  return (h ? h + ":" : "") + two(Math.floor(t / 60) % 60) + ":" + two(t % 60)
}
