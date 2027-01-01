#!/usr/bin/env python3
# som.py against a pretend mixer: python3 testes/test_som.py
import json, os, signal, subprocess, sys, tempfile, time
SOM = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "som.py")
FAKE = r'''#!/usr/bin/env python3
import json, os, sys
f = os.environ["MIX"]; s = json.load(open(f)); a = sys.argv[1:]
if a[0] == "get-default-sink": print("caixa")
elif a[0] == "get-sink-volume": print("Volume: front-left: 1 / %d%% / 0 dB" % s["v"])
elif a[0] == "get-sink-mute": print("Mute: " + ("yes" if s["m"] else "no"))
elif a[0] == "set-sink-volume": s["v"] = int(a[2][:-1])
elif a[0] == "set-sink-mute": s["m"] = a[2] == "1"
json.dump(s, open(f, "w"))
'''
with tempfile.TemporaryDirectory() as t:
    def put(name, text):
        with open(f"{t}/{name}", "w") as f: f.write(text)
        os.chmod(f"{t}/{name}", 0o755)
    put("pactl", FAKE)
    put("pw-play", f"#!/bin/sh\necho \"$@\" >> {t}/played\nexec sleep 30\n")
    put("yt-dlp", "#!/bin/sh\necho \"$@\" > " + t + "/asked\nwhile [ \"$1\" != -o ]; do shift; done\ncp " + os.path.dirname(SOM) + "/sons/nuvem.opus \"$(dirname \"$2\")/Uma; música <b>.opus\"\n")
    env = {**os.environ, "PATH": t + ":" + os.environ["PATH"], "MIX": t + "/mix", "XDG_RUNTIME_DIR": t, "XDG_DATA_HOME": t + "/dados"}
    def mixer(**s):
        if s: json.dump(s, open(t + "/mix", "w"))
        return json.load(open(t + "/mix"))
    def start(*a): p = subprocess.Popen([sys.executable, SOM, *a], env=env); time.sleep(1.2); return p
    def run(*a): return json.loads(subprocess.run([sys.executable, SOM, *a], env=env, capture_output=True, text=True).stdout)
    def loud(): return float(open(t + "/played").read().split("--volume ")[-1].split()[0])

    mixer(v=30, m=True); p = start("play", "sininhos", "80")
    assert mixer() == {"v": 80, "m": False} and loud() == 1, "muted: opened at the alarm's volume"
    p.terminate(); p.wait(5); assert mixer() == {"v": 30, "m": True}, "and put back"
    mixer(v=100, m=False); p = start("play", "sininhos", "50")
    assert mixer() == {"v": 100, "m": False} and loud() == 0.125, "louder already: only the sound is lowered"
    p.terminate(); p.wait(5)
    mixer(v=30, m=True); p = start("play", "x", "80"); mixer(v=55, m=False); p.terminate(); p.wait(5)
    assert mixer() == {"v": 55, "m": False}, "changed by the user meanwhile: left alone"
    mixer(v=30, m=True); p = start("play", "x", "80"); p.send_signal(signal.SIGKILL); p.wait(5)
    p = start("play", "x", "60"); assert mixer()["v"] == 60; p.terminate(); p.wait(5)
    assert mixer() == {"v": 30, "m": True}, "killed: the next one still knows the way back"
    mixer(v=30, m=True); p = start("play", "x", "80"); mixer(v=80, m=True)
    assert p.wait(5) == 3 and mixer() == {"v": 30, "m": True}, "the mute key stops it, and everything goes back"
    mixer(v=90, m=False); p = start("play", "x", "80"); mixer(v=90, m=True); assert p.wait(5) == 3 and mixer() == {"v": 90, "m": False}
    subprocess.run(["pkill", "-f", t + "/played"])

    assert run("add", "/nao/existe.mp3")["error"] == "missing"
    put("texto.mp3", "isto nao e som"); assert run("add", t + "/texto.mp3")["error"] == "audio"
    for bad in ("https://example.com/a", "https://youtube.com.example.com/a", "http://user@evil.test/youtube.com"): assert run("add", bad)["error"] == "link", bad
    a = run("add", "youtu.be/abc"); assert a["added"] == "own:Uma música b", a
    asked = open(t + "/asked").read(); assert asked.rstrip().endswith("-- https://youtu.be/abc"), asked
    assert run("add", "https://www.youtube.com/watch?v=abc")["added"] == "own:Uma música b 2"
    os.rename(t + "/texto.mp3", t + "/-v.opus"); subprocess.run(["cp", os.path.dirname(SOM) + "/sons/nuvem.opus", t + "/-v.opus"])
    assert run("add", "file://" + t + "/-v.opus")["added"] == "own:-v"
    assert [s["id"] for s in run("drop", "own:../../texto")["own"]] == ["own:-v", "own:Uma música b", "own:Uma música b 2"]
    assert len(run("drop", "own:-v")["own"]) == 2
print("ok")
