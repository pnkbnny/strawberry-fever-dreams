#!/usr/bin/env python3
"""The alarm's voice.
  som.py play <sound> <volume>   over and over until stopped
  som.py taste <sound> <volume>  three seconds of it
  som.py list                    the user's own sounds
  som.py add <file or YouTube link> | pick <title> | drop <sound>   then the list again
Muting the computer while `play` rings stops it (exit code 3), which works on the lock screen too.
It is heard with the computer muted: the output is opened for as long as it plays, then put back."""
import ctypes, fcntl, json, os, re, shutil, signal, subprocess, sys, tempfile, time
from urllib.parse import unquote, urlparse

HERE = os.path.dirname(os.path.abspath(__file__))
OWN = os.path.join(os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share"), "ber-painel/sons")
RUN = os.environ.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()
UNDO = os.path.join(RUN, "ber-painel-som.json")
DEFAULT = "sininhos"
LONGEST = 600  # seconds kept of a sound
HOSTS = {"youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com", "youtu.be"}


def find(sound):
    own = sound.startswith("own:")
    path = os.path.join(OWN if own else os.path.join(HERE, "sons"), os.path.basename(sound[4:] if own else sound) + ".opus")
    return path if os.path.isfile(path) else os.path.join(HERE, "sons", DEFAULT + ".opus")


def pactl(*args):
    return subprocess.run(["pactl", *args], capture_output=True, text=True, timeout=5, env={**os.environ, "LC_ALL": "C"}).stdout


def output():
    """The output in use: name, volume in %, muted."""
    name = pactl("get-default-sink").strip()
    level = re.search(r"(\d+)%", pactl("get-sink-volume", name)) if name else None
    return (name, int(level[1]), "yes" in pactl("get-sink-mute", name)) if level else None


def restore():
    """Puts back every output that play() opened, unless someone changed it meanwhile."""
    try:
        with open(UNDO) as f:
            saved = json.load(f)
        for name, (volume, muted, ours) in saved.items():
            level = re.search(r"(\d+)%", pactl("get-sink-volume", name))
            if level and int(level[1]) == ours:
                pactl("set-sink-volume", name, f"{volume}%")
                if muted:
                    pactl("set-sink-mute", name, "1")
        os.unlink(UNDO)
    except (OSError, ValueError, subprocess.SubprocessError):
        pass


def open_output(volume, saved):
    """Makes sure `volume` can be heard; returns how loud the sound itself must be (0 to 1)."""
    now = output()
    if not now:
        return 1
    name, level, muted = now
    if name not in saved and (muted or level < volume):
        saved[name] = (level, muted, volume)
        with open(UNDO, "w") as f:
            json.dump(saved, f)
        # the volume first: unmuting at the old one could be a shout
        pactl("set-sink-volume", name, f"{volume}%")
        pactl("set-sink-mute", name, "0")
        level = volume
    return min(1, volume / max(1, level)) ** 3  # the percentages are cubic, pw-play's volume is not


def play(sound, volume, seconds=None):
    ctypes.CDLL(None).prctl(1, signal.SIGTERM)  # stop if the shell dies
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    lock = open(os.path.join(RUN, "ber-painel-som.lock"), "w")
    fcntl.flock(lock, fcntl.LOCK_EX)
    restore()
    volume = max(5, min(100, int(volume)))
    saved, player, path = {}, None, find(sound)
    try:
        while True:
            try:
                loud = open_output(volume, saved)
            except (OSError, subprocess.SubprocessError):
                loud = 1
            began = time.monotonic()
            player = subprocess.Popen(["pw-play", "-P", "{ application.name = ber-painel state.restore-props = false }", "--volume", f"{loud:.4f}", path])
            if seconds:
                try:
                    player.wait(seconds)
                except subprocess.TimeoutExpired:
                    pass
                return
            while player.poll() is None:
                time.sleep(0.4)
                now = output()
                if now and now[2]:
                    pactl("set-sink-mute", now[0], "0")  # the key was meant for the alarm
                    sys.exit(3)
            if time.monotonic() - began < 0.5:  # it did not play: fall back, and give the audio time to come up
                path = find(DEFAULT)
                time.sleep(1)
    finally:
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        if player and player.poll() is None:
            player.terminate()
            player.wait()
        restore()


def own():
    try:
        return [{"id": "own:" + f[:-5], "name": f[:-5]} for f in sorted(os.listdir(OWN), key=lambda f: f[:-5].lower()) if f.endswith(".opus")]
    except OSError:
        return []


def add(what):
    """Keeps a copy of the sound; returns (id, error)."""
    what = what.strip()
    with tempfile.TemporaryDirectory(prefix="ber-painel-") as tmp:
        if re.match(r"https?://", what) or re.match(r"((www|m|music)\.)?(youtube\.com|youtu\.be)/", what):
            link = urlparse(what if "://" in what else "https://" + what)
            if link.hostname not in HOSTS:
                return None, "link"
            if not shutil.which("yt-dlp"):
                return None, "ytdlp"
            got = subprocess.run(["yt-dlp", "--ignore-config", "--js-runtimes", "deno", "--js-runtimes", "node", "--no-playlist", "--quiet", "--no-warnings", "-f", "bestaudio/best", "--match-filters", "!is_live",
                                  "--download-sections", f"*0-{LONGEST}", "-o", os.path.join(tmp, "%(title).60s.%(ext)s"), "--", link._replace(scheme="https").geturl()],
                                 stdout=subprocess.DEVNULL, timeout=300)
            files = os.listdir(tmp)
            if got.returncode or not files:
                return None, "download"
            source = os.path.join(tmp, files[0])
        else:
            source = os.path.expanduser(unquote(what[7:]) if what.startswith("file://") else what)
            if not os.path.isfile(source):
                return None, "missing"
        name = re.sub(r"\s+", " ", re.sub(r"[^\w .,!()&'-]", " ", os.path.splitext(os.path.basename(source))[0])).strip(" .")[:60] or "som"
        os.makedirs(OWN, exist_ok=True)
        made, n, final = os.path.join(tmp, "out.opus"), 1, name
        # written whole and equally loud, so the volume means the same for every sound
        done = subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", "file:" + os.path.abspath(source), "-map", "0:a:0", "-map_metadata", "-1", "-t", str(LONGEST),
                               "-af", "loudnorm=I=-16:TP=-1.5", "-ar", "48000", "-c:a", "libopus", "-b:a", "96k", made], timeout=300)
        if done.returncode or os.path.getsize(made) < 1000:
            return None, "audio"
        while os.path.exists(os.path.join(OWN, final + ".opus")):
            n += 1
            final = f"{name} {n}"
        shutil.move(made, os.path.join(OWN, final + ".opus"))
        return "own:" + final, None


def main(order, *args):
    if order == "play":
        return play(*args)
    if order == "taste":
        return play(*args, seconds=3)
    added = error = None
    if order == "pick":
        music = os.path.expanduser("~/Music/")
        args = (subprocess.run(["zenity", "--file-selection", "--title", args[0], *(["--filename", music] if os.path.isdir(music) else [])], capture_output=True, text=True).stdout.rstrip("\n"),)
        order = "add" if args[0] else "list"
    if order == "add":
        try:
            added, error = add(args[0])
        except (OSError, subprocess.SubprocessError):
            error = "download" if "://" in args[0] else "audio"
    if order == "drop" and args[0] in [s["id"] for s in own()]:
        os.unlink(os.path.join(OWN, args[0][4:] + ".opus"))
    print(json.dumps({"own": own(), "added": added, "error": error}))


if __name__ == "__main__":
    main(*sys.argv[1:])
