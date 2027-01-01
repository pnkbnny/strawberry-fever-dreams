#!/usr/bin/env python3
"""Prints one JSON line of system readings every 2 s. `--test` checks the parsing."""
import glob, json, os, re, subprocess, sys, threading, time, urllib.request

APP = re.compile(r'^app-(?:(?:Hyprland|gnome|flatpak)-)?(.+?)(?:-[0-9a-f]{8}|-\d+|@[^.]*)?\.(?:scope|service)$')
PAGE, TICK = os.sysconf('SC_PAGE_SIZE'), os.sysconf('SC_CLK_TCK')
gpu, disks, weather = {}, [], {}


def read(path):
    with open(path, errors='replace') as f:
        return f.read()


def app_id(cgroup):
    """The app a systemd scope was started for, or None outside one."""
    for part in reversed(cgroup.strip().split('/')):
        m = APP.match(part)
        if m:
            return re.sub(r'\\x([0-9a-f]{2})', lambda h: chr(int(h[1], 16)), m[1])


def watch_gpu():
    # shortcut: NVIDIA only, read amdgpu's gpu_busy_percent when the card changes
    try:
        p = subprocess.Popen(['nvidia-smi', '--query-gpu=utilization.gpu,temperature.gpu', '--format=csv,noheader,nounits', '-lms', '2000'],
                             stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    except OSError:
        return
    for line in p.stdout:
        try:
            use, temp = (float(x) for x in line.split(','))
            gpu.update(use=use, temp=temp)
        except ValueError:
            gpu.clear()
    gpu.clear()


def watch_disks():
    # In a thread: a sleeping or failing drive can block statvfs.
    while True:
        found, seen = [], set()
        for line in read('/proc/mounts').splitlines():
            dev, where, kind = line.split()[:3]
            where = re.sub(r'\\([0-7]{3})', lambda o: chr(int(o[1], 8)), where)
            if not dev.startswith('/dev/') or dev in seen or kind in ('iso9660', 'squashfs') or where.startswith('/boot'):
                continue
            seen.add(dev)
            try:
                s = os.statvfs(where)
            except OSError:
                continue
            total = s.f_blocks * s.f_frsize
            if total:
                found.append({'name': '' if where == '/' else os.path.basename(where)[:40], 'free': s.f_bavail * s.f_frsize, 'total': total})
        disks[:] = found[:4]
        time.sleep(30)


def fetch(url):
    # Open-Meteo turns away the default user agents.
    req = urllib.request.Request(url, headers={'User-Agent': 'omarchy-desktop-panel'})
    with urllib.request.urlopen(req, timeout=10) as res:
        return json.loads(res.read(100_000))


def place():
    """Where Omarchy's own weather widget looks: the pinned place, or the network's."""
    try:
        where = json.loads(read(os.path.expanduser('~/.local/state/omarchy/settings/weather.json')))
        return float(where['latitude']), float(where['longitude'])
    except (OSError, ValueError, KeyError, TypeError):
        where = fetch('https://geo.omarchy.org/')
        return float(where['latitude']), float(where['longitude'])


def sky(code):
    """An Open-Meteo weather code as one of the panel's words."""
    return ('clear' if code == 0 else 'partly' if code <= 2 else 'cloudy' if code == 3 else 'fog' if code <= 48
            else 'snow' if code in (71, 73, 75, 77, 85, 86) else 'storm' if code >= 95 else 'rain')


def watch_weather():
    while True:
        try:
            lat, lon = place()
            w = fetch(f'https://api.open-meteo.com/v1/forecast?latitude={lat:.2f}&longitude={lon:.2f}&timezone=auto&forecast_days=4'
                      '&current=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min')
            now, day = w['current'], w['daily']
            weather.update(temp=float(now['temperature_2m']), sky=sky(int(now['weather_code'])), night=not now['is_day'], days=[
                {'date': str(t)[:10], 'sky': sky(int(c)), 'max': float(hi), 'min': float(lo)}
                for t, c, hi, lo in zip(day['time'], day['weather_code'], day['temperature_2m_max'], day['temperature_2m_min'])][1:4])
            wait = 1800
        except (OSError, ValueError, KeyError, TypeError):
            wait = 120  # keeps the last forecast on screen
        time.sleep(wait)


def cpu_temp():
    for d in glob.glob('/sys/class/hwmon/hwmon*'):
        try:
            if read(d + '/name').strip() in ('k10temp', 'coretemp', 'zenpower'):
                return int(read(d + '/temp1_input')) / 1000
        except OSError:
            pass


def cpu_times():
    v = [int(x) for x in read('/proc/stat').split('\n', 1)[0].split()[1:9]]
    return sum(v), v[3] + v[4]


def net_bytes():
    for line in read('/proc/net/route').splitlines()[1:]:
        f = line.split()
        if f[1] == '00000000' and f[7] == '00000000':
            base = f'/sys/class/net/{f[0]}/statistics/'
            return f[0], int(read(base + 'rx_bytes')), int(read(base + 'tx_bytes'))


def processes():
    out = {}
    for pid in filter(str.isdigit, os.listdir('/proc')):
        try:
            stat = read(f'/proc/{pid}/stat')
            name, rest = stat[stat.index('(') + 1:stat.rindex(')')], stat[stat.rindex(')') + 2:].split()
            if rest[1] == '2' or pid == '2':  # kernel threads
                continue
            mem = read(f'/proc/{pid}/statm').split()
            app = app_id(read(f'/proc/{pid}/cgroup'))
        except (OSError, ValueError):
            continue
        # Shared pages are left out, or Chrome would count the same memory once per tab.
        out[pid, rest[19]] = (app or name, bool(app), int(rest[11]) + int(rest[12]), (int(mem[1]) - int(mem[2])) * PAGE)
    return out


def main():
    for f in (watch_gpu, watch_disks, watch_weather):
        threading.Thread(target=f, daemon=True).start()
    cpu, net, procs, then = cpu_times(), net_bytes(), processes(), time.monotonic()
    time.sleep(1)
    while True:
        cpu2, net2, procs2, now = cpu_times(), net_bytes(), processes(), time.monotonic()
        span = now - then
        total = max(1, cpu2[0] - cpu[0])
        info = dict(line.split(':') for line in read('/proc/meminfo').splitlines())
        ram, free = (int(info[k].split()[0]) * 1024 for k in ('MemTotal', 'MemAvailable'))
        apps = {}
        for key, (name, is_app, ticks, mem) in procs2.items():
            a = apps.setdefault(name, {'id': name, 'app': is_app, 'cpu': 0, 'mem': 0})
            a['cpu'] += max(0, ticks - procs[key][2]) / TICK / span / os.cpu_count() * 100 if key in procs else 0
            a['mem'] += mem
        heavy = sorted(apps.values(), key=lambda a: a['cpu'] + a['mem'] / ram * 100, reverse=True)[:12]
        try:
            io = float(re.search(r'full avg10=([\d.]+)', read('/proc/pressure/io'))[1])
        except (OSError, TypeError):
            io = 0
        same = net and net2 and net[0] == net2[0]
        print(json.dumps({
            'cpu': {'use': 100 * (1 - (cpu2[1] - cpu[1]) / total), 'temp': cpu_temp()},
            'gpu': dict(gpu) or None, 'mem': {'used': ram - free, 'total': ram}, 'io': io, 'disks': disks, 'weather': dict(weather) or None, 'apps': heavy,
            'net': {'down': max(0, net2[1] - net[1]) / span, 'up': max(0, net2[2] - net[2]) / span} if same else None,
            'uptime': float(read('/proc/uptime').split()[0])}), flush=True)
        cpu, net, procs, then = cpu2, net2, procs2, now
        time.sleep(2)


if '--test' in sys.argv:
    for given, want in {
        r'0::/user.slice/app.slice/app-Hyprland-google\x2dchrome\x2dstable-d0098a2a.scope': 'google-chrome-stable',
        '0::/app.slice/app-com.google.Chrome-264430.scope': 'com.google.Chrome',
        '0::/app.slice/app-flatpak-org.gimp.GIMP-991.scope': 'org.gimp.GIMP',
        '0::/app.slice/app-Hyprland-steam-f9ae253b.scope/sub': 'steam',
        '0::/system.slice/avahi-daemon.service': None, '0::/': None}.items():
        assert app_id(given) == want, (given, app_id(given))
    assert [sky(c) for c in (0, 2, 3, 45, 61, 80, 75, 86, 95, 99)] == ['clear', 'partly', 'cloudy', 'fog', 'rain', 'rain', 'snow', 'snow', 'storm', 'storm']
    print('ok')
else:
    try:
        main()
    except (BrokenPipeError, KeyboardInterrupt):
        os._exit(0)
