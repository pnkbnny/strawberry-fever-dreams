#!/usr/bin/env python3
"""Prints one JSON line of system readings every 2 s, and closes what it is told to on stdin:
{"apps": [ids]} or {"pid": "123", "start": "456"}, with "force": true to kill. `--test` checks the parsing."""
import glob, json, os, re, signal, subprocess, sys, threading, time, urllib.request

APP = re.compile(r'^app-(?:(?:Hyprland|gnome|flatpak)-)?(.+?)(?:-[0-9a-f]{8}|-\d+|@[^.]*)?\.(?:scope|service)$')
PAGE, TICK = os.sysconf('SC_PAGE_SIZE'), os.sysconf('SC_CLK_TCK')
gpu, gpu_procs, disks, weather = {}, {}, [], {}
latest = {}  # (pid, start time) -> process, as last printed
# Closing one of these takes the session down with it.
VITAL = re.compile(r'systemd|\(sd-pam\)|Hyprland|start-hyprland|hyprland-|quickshell|omarchy-|uwsm|Xwayland|dbus-|pipewire|wireplumber|xdg-|gnome-keyring|polkit|login|sshd')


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
    keys = {'use': 'utilization.gpu', 'temp': 'temperature.gpu', 'used': 'memory.used', 'total': 'memory.total', 'power': 'power.draw', 'clock': 'clocks.gr', 'fan': 'fan.speed'}
    # it ends by itself when the computer sleeps
    for line in stream(['nvidia-smi', '--query-gpu=' + ','.join(keys.values()), '--format=csv,noheader,nounits', '-lms', '2000']):
        found = {}
        for key, value in zip(keys, line.split(',')):
            try:
                found[key] = float(value)
            except ValueError:  # a reading this card does not have
                found[key] = None
        if found.get('use') is not None and found.get('temp') is not None:
            gpu.update(found)
    gpu.clear()


def watch_gpu_procs():
    for line in stream(['nvidia-smi', 'pmon', '-s', 'um', '-d', '2']):
        f = line.split()
        if len(f) > 9 and f[1].isdigit():
            gpu_procs[f[1]] = (int(f[3]) if f[3].isdigit() else 0, int(f[9]) * 1048576 if f[9].isdigit() else 0, time.monotonic())


def again(watch):
    def forever():
        while True:
            watch()
            time.sleep(10)
    return forever


def stream(command):
    try:
        yield from subprocess.Popen(command, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True).stdout
    except OSError:
        return


def drive_of(dev):
    """The physical drive behind a mounted device: through encryption, then from the partition to its disk."""
    name = os.path.basename(os.path.realpath(dev))
    while True:
        below = glob.glob(f'/sys/class/block/{name}/slaves/*')
        if not below:
            break
        name = os.path.basename(below[0])
    path = os.path.realpath('/sys/class/block/' + name)
    return os.path.basename(os.path.dirname(path) if os.path.exists(path + '/partition') else path)


def drive_times(text):
    """Each drive's bytes read, bytes written and milliseconds busy."""
    return {f[2]: (int(f[5]) * 512, int(f[9]) * 512, int(f[12])) for f in map(str.split, text.splitlines()) if len(f) > 12}


def drives(then, now, span):
    out = {}
    for disk in list(disks):
        a, b = then.get(disk['drive']), now.get(disk['drive'])
        if a and b:
            row = out.setdefault(disk['drive'], {'names': [], 'read': max(0, b[0] - a[0]) / span, 'write': max(0, b[1] - a[1]) / span, 'use': min(100, max(0, b[2] - a[2]) / span / 10)})
            row['names'].append(disk['name'])
    rows = list(out.values())
    return {'use': max((r['use'] for r in rows), default=0), 'read': sum(r['read'] for r in rows), 'write': sum(r['write'] for r in rows), 'drives': rows}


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
                found.append({'name': '' if where == '/' else os.path.basename(where)[:40], 'drive': drive_of(dev), 'path': where, 'free': s.f_bavail * s.f_frsize, 'total': total})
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
    """(total, idle) ticks of the whole processor, then of each core."""
    out = []
    for line in read('/proc/stat').splitlines():
        if not line.startswith('cpu'):
            break
        v = [int(x) for x in line.split()[1:9]]
        out.append((sum(v), v[3] + v[4]))
    return out


def busy(then, now):
    return 100 * (1 - (now[1] - then[1]) / max(1, now[0] - then[0]))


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
            key, old = (pid, rest[19]), latest.get((pid, rest[19]))
            mem = read(f'/proc/{pid}/statm').split()
            if not old or old['name'] != name:  # what never changes is read once
                group = read(f'/proc/{pid}/cgroup')
                kind = re.search(r'--type=([a-z-]+)', read(f'/proc/{pid}/cmdline').replace('\0', ' '))
                mine = os.stat(f'/proc/{pid}').st_uid == os.getuid()
                old = {'name': name, 'app': app_id(group), 'kind': kind[1] if kind else '',
                       'lock': not mine or bool(VITAL.match(name)) or 'wayland-wm@' in group or pid in (str(os.getpid()), str(os.getppid()))}
        except (OSError, ValueError):
            continue
        try:
            io = [int(line.split()[1]) for line in read(f'/proc/{pid}/io').splitlines() if line.startswith(('read_bytes', 'write_bytes'))]
        except OSError:  # someone else's
            io = [0, 0]
        # Shared pages are left out, or Chrome would count the same memory once per tab.
        out[key] = {**old, 'ticks': int(rest[11]) + int(rest[12]), 'mem': (int(mem[1]) - int(mem[2])) * PAGE, 'core': int(rest[36]), 'io': io}
    return out


def send(pid, start, sig):
    """Signals a process only if it is still the one that was listed: pids get reused."""
    try:
        fd = os.pidfd_open(int(pid))
    except OSError:
        return
    try:
        stat = read(f'/proc/{pid}/stat')
        if stat[stat.rindex(')') + 2:].split()[19] == start:
            signal.pidfd_send_signal(fd, sig)
    except OSError:
        pass
    finally:
        os.close(fd)


def close(order):
    procs, force = dict(latest), order.get('force') is True
    if 'apps' in order:
        chosen = [k for k, p in procs.items() if p['app'] in order['apps'] and not p['lock']]
    else:
        chosen = [k for k in [(order.get('pid'), order.get('start'))] if k in procs and not procs[k]['lock']]
    if 'apps' in order and not force:
        # Ask its windows first, so the app can offer to save.
        pids = {int(pid) for pid, _ in chosen}
        try:
            windows = json.loads(subprocess.run(['hyprctl', 'clients', '-j'], capture_output=True, timeout=5).stdout)
            windows = [w['address'] for w in windows if w['pid'] in pids and re.fullmatch('0x[0-9a-f]+', w['address'])]
        except (OSError, ValueError, KeyError, subprocess.TimeoutExpired):
            windows = []
        for address in windows:
            subprocess.run(['hyprctl', 'dispatch', f'hl.dsp.window.close({{ window = "address:{address}" }})'], capture_output=True, timeout=5)
        if windows:
            return
    for key in chosen:
        send(*key, signal.SIGKILL if force else signal.SIGTERM)


def orders():
    for line in sys.stdin:
        try:
            close(json.loads(line))
        except (ValueError, TypeError, AttributeError, subprocess.TimeoutExpired) as e:
            print('order failed:', e, file=sys.stderr)


def main():
    global latest
    for f in (again(watch_gpu), again(watch_gpu_procs), watch_disks, watch_weather, orders):
        threading.Thread(target=f, daemon=True).start()
    cpu, net, drive, then = cpu_times(), net_bytes(), drive_times(read('/proc/diskstats')), time.monotonic()
    latest = processes()
    time.sleep(1)
    while True:
        cpu2, net2, drive2, procs, now = cpu_times(), net_bytes(), drive_times(read('/proc/diskstats')), processes(), time.monotonic()
        span = now - then
        info = {k: int(v.split()[0]) * 1024 for k, v in (line.split(':') for line in read('/proc/meminfo').splitlines())}
        ram, free = info['MemTotal'], info['MemAvailable']
        apps, rows = {}, []
        for key, p in procs.items():
            use = max(0, p['ticks'] - latest[key]['ticks']) / TICK / span / os.cpu_count() * 100 if key in latest else 0
            got, put = (max(0, b - a) / span for a, b in zip(latest[key]['io'], p['io'])) if key in latest else (0, 0)
            sm, vram, seen = gpu_procs.get(key[0], (0, 0, 0))
            if now - seen > 6:
                sm = vram = 0
            name = p['app'] or p['name']
            a = apps.setdefault(name, {'id': name, 'app': bool(p['app']), 'cpu': 0, 'mem': 0, 'lock': True})
            a['cpu'] += use
            a['mem'] += p['mem']
            a['lock'] = a['lock'] and (p['lock'] or not p['app'])
            if use > 0.05 or p['mem'] > 20e6 or vram or got or put:
                rows.append({'pid': key[0], 'start': key[1], 'name': p['name'], 'kind': p['kind'], 'app': p['app'] or '', 'lock': p['lock'],
                             'cpu': round(use, 2), 'mem': p['mem'], 'core': p['core'], 'gpu': sm, 'vram': vram, 'read': got, 'write': put})
        latest = procs
        weight = lambda a: a['cpu'] + a['mem'] / ram * 100
        try:
            io = float(re.search(r'full avg10=([\d.]+)', read('/proc/pressure/io'))[1])
        except (OSError, TypeError):
            io = 0
        same = net and net2 and net[0] == net2[0]
        print(json.dumps({
            'cpu': {'use': busy(cpu[0], cpu2[0]), 'temp': cpu_temp(), 'cores': [round(busy(a, b)) for a, b in zip(cpu[1:], cpu2[1:])]},
            'gpu': dict(gpu) or None, 'io': io, 'disk': drives(drive, drive2, span), 'disks': disks, 'weather': dict(weather) or None,
            'mem': {'used': ram - free, 'total': ram, 'cache': max(0, free - info['MemFree']), 'free': info['MemFree'],
                    'swap': info['SwapTotal'] - info['SwapFree'], 'swapTotal': info['SwapTotal']},
            'apps': sorted(apps.values(), key=weight, reverse=True)[:40], 'procs': sorted(rows, key=lambda r: weight(r) + (r['read'] + r['write']) / 1e6, reverse=True)[:120],
            'net': {'down': max(0, net2[1] - net[1]) / span, 'up': max(0, net2[2] - net[2]) / span} if same else None,
            'uptime': float(read('/proc/uptime').split()[0])}), flush=True)
        cpu, net, drive, then = cpu2, net2, drive2, now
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
    a = drive_times(' 8 0 sda 1 0 100 5 1 0 200 5 0 1000 9 0 0')
    b = drive_times(' 8 0 sda 1 0 2100 5 1 0 4200 5 0 2000 9 0 0')
    disks[:] = [{'name': '', 'drive': 'sda'}, {'name': 'x', 'drive': 'sda'}, {'name': 'y', 'drive': 'gone'}]
    assert drives(a, b, 2) == {'use': 50, 'read': 512000, 'write': 1024000, 'drives': [{'names': ['', 'x'], 'read': 512000, 'write': 1024000, 'use': 50}]}
    assert VITAL.match('Hyprland') and VITAL.match('quickshell') and not VITAL.match('chrome') and not VITAL.match('steam')
    print('ok')
else:
    try:
        main()
    except (BrokenPipeError, KeyboardInterrupt):
        os._exit(0)
