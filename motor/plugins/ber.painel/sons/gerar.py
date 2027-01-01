#!/usr/bin/env python3
# Makes the five built-in sounds from nothing, so they belong to nobody: python3 gerar.py
import array, math, os, random, subprocess
RATE = 44100
HERE = os.path.dirname(os.path.abspath(__file__))

def hz(note): return 440 * 2 ** ((note - 69) / 12)

def mix(seconds, notes):
    """notes: (start, length, function of time since the start); what passes the end wraps, so it loops clean."""
    n = int(seconds * RATE)
    out = [0.0] * n
    for start, length, f in notes:
        first = int(start * RATE)
        for i in range(int(length * RATE)):
            out[(first + i) % n] += f(i / RATE)
    return out

def bell(note, loud=1, fade=2.5, parts=((1, 1), (2.76, .5), (5.4, .25), (8.93, .1))):
    w = 2 * math.pi * hz(note)
    return lambda t: loud * min(1, t * 400) * sum(a * math.sin(w * k * t) * math.exp(-t * fade * (1 + k / 3)) for k, a in parts)

def box(note, loud=1): return bell(note, loud, 2.2, ((1, 1), (2, .35), (3.01, .3), (6.3, .12)))

def square(note, length, loud=.35):
    f = hz(note)
    return lambda t: loud * (1 if f * t % 1 < .5 else -1) * min(1, (length - t) * 60)

def pad(note, length, loud=.5):
    w = 2 * math.pi * hz(note)
    return lambda t: loud * math.sin(math.pi * t / length) ** 2 * (math.sin(w * t) + .5 * math.sin(w * 1.004 * t) + .25 * math.sin(2 * w * t))

def sininhos():
    tune = [76, 72, 74, 67, None, 67, 74, 76, 72]
    return mix(9, [(i * .8, 2.5, bell(n)) for i, n in enumerate(tune) if n])

def caixinha():
    tune = [72, 76, 79, 84, 83, 79, 76, 79, 77, 81, 84, 88, 86, 83, 79, 74]
    return mix(8, [(i * .5, 2, box(n + 12, .8)) for i, n in enumerate(tune)] + [(i * 2, 3, box(n, .7)) for i, n in enumerate([60, 64, 65, 67])])

def despertador():
    hits = [(r * 2 + i * .055, .25, bell(100 if i % 2 else 97, 1, 9)) for r in range(3) for i in range(24)]
    return mix(6, hits)

def fliperama():
    tune = [72, 76, 79, 84, 79, 84, 88, 91, 74, 77, 81, 86, 81, 86, 89, 93]
    notes = [(r * 4 + i * .15, .13, square(n, .13)) for r in range(2) for i, n in enumerate(tune)]
    return mix(8, notes + [(r * 4 + 2.6 + i * .2, .1, square(96, .1)) for r in range(2) for i in range(4)])

def nuvem():
    chords = [(60, 64, 67, 71), (57, 60, 64, 67), (53, 57, 60, 64), (55, 59, 62, 69)]
    random.seed(1)
    notes = [(i * 3, 5, pad(n, 5)) for i, c in enumerate(chords) for n in c]
    return mix(12, notes + [(i * 1.5 + .5, 3, box(random.choice(chords[i // 2]) + 24, .5)) for i in range(8)])

for make in (sininhos, caixinha, despertador, fliperama, nuvem):
    data = make()
    top = max(map(abs, data))
    pcm = array.array("h", (int(v / top * 29000) for v in data)).tobytes()
    # all equally loud, so the volume means the same whichever is picked
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-af", "loudnorm=I=-16:TP=-1.5",
                    "-ar", "48000", "-c:a", "libopus", "-b:a", "80k", os.path.join(HERE, make.__name__ + ".opus")], input=pcm, check=True)
