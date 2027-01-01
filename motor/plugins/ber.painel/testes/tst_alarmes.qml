import QtQuick
import QtTest
import "../Alarmes.js" as A

TestCase {
  name: "Alarmes"
  readonly property real now: new Date(2026, 11, 31, 21, 0).getTime()   // a Thursday
  function at(y, m, d, h, min) { return new Date(y, m, d, h, min).getTime() }

  function test_next() {
    compare(A.next({ hour: 22, minute: 0, days: [] }, now), at(2026, 11, 31, 22, 0))
    compare(A.next({ hour: 7, minute: 30, days: [] }, now), at(2027, 0, 1, 7, 30))
    compare(A.next({ hour: 21, minute: 0, days: [4] }, now), at(2027, 0, 7, 21, 0), "same minute goes to next week")
    compare(A.next({ hour: 8, minute: 0, days: [1, 2] }, now), at(2027, 0, 4, 8, 0))
    compare(A.next({ hour: 8, minute: 0, days: [], date: "2027-02-10" }, now), at(2027, 1, 10, 8, 0))
    compare(A.next({ hour: 8, minute: 0, days: [], date: "2026-12-31" }, now), null)
  }
  function test_ring_once_and_repeat() {
    var s = A.addAlarm(A.addAlarm(A.empty(), { hour: 22, minute: 0, label: "a" }, now), { hour: 22, minute: 0, days: [4], label: "b" }, now)
    compare(A.check(s, now + 3599000), null)
    var r = A.check(s, now + 3600000)
    compare(r.rings.length, 2)
    compare(r.state.alarms.filter(function(a) { return a.on }).length, 1)
    compare(A.check(r.state, now + 3601000), null, "rings once")
  }
  function test_missed() {
    var s = A.addAlarm(A.empty(), { hour: 22, minute: 0, days: [4] }, now), r = A.check(s, now + 86400000)
    compare([r.rings.length, r.missed.length], [0, 1])
    compare(r.state.alarms[0].at, at(2027, 0, 7, 22, 0))
  }
  function test_timer() {
    var s = A.addTimer(A.empty(), 60000, "x", now), id = s.timers[0].id
    s = A.pauseTimer(s, id, now + 20000)
    compare(A.check(s, now + 900000), null, "paused never rings")
    compare(A.left(s.timers[0], now + 900000), 40000)
    s = A.extendTimer(A.pauseTimer(s, id, now + 100000), id, 60000)
    compare(A.left(s.timers[0], now + 100000), 100000)
    compare(A.check(s, now + 200000).rings[0].label, "x")
    compare(A.check(s, now + 200000).state.timers.length, 0)
  }
  function test_damaged_file() {
    compare(A.parse("{nope"), A.empty())
    compare(A.parse('{"alarms":[null,{"id":"1","hour":99,"minute":0,"days":[]},{"id":"2","hour":7,"minute":0,"days":[]}],"timers":"x"}').alarms.length, 1)
  }
  function test_clock() { compare([A.clock(59001), A.clock(600000), A.clock(3661000)], ["01:00", "10:00", "1:01:01"]) }
    function test_sound_survives_and_wake() {
      var s = A.parse('{"sound":"nuvem","volume":33}')
      s = A.addTimer(A.addTimer(s, 5000, "", 1000), 900, "", 1000); compare(A.wake(s), 1900)
      var c = A.check(s, 2000); compare([c.state.sound, c.state.volume, A.wake(c.state)], ["nuvem", 33, 6000])
      compare(A.wake(A.pauseTimer(c.state, c.state.timers[0].id, 2000)), 0); compare(A.parse('{"volume":"x"}').volume, 70)
    }
}
