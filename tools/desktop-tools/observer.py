"""Only publish sockets created by this guard. Never capture the host display."""
import json, os, socket, struct, subprocess, sys
from pathlib import Path

ROOT = Path(os.environ['XDG_RUNTIME_DIR']) / 'codex-observe'
APP = 'local.CodexObserver'
HERE = Path(__file__).resolve().parent

def source(path):
    info = json.loads(path.read_text())
    way = Path(info['socket'])
    rt = way.parent
    if not (way.is_absolute() and rt.name == 'runtime' and rt.parent.name == path.stem
            and rt.parent.parent.name == 'sandboxes' and path.stem.startswith('sandbox-')
            and way.is_socket() and way != Path(os.environ['XDG_RUNTIME_DIR']) / os.environ['WAYLAND_DISPLAY']):
        raise ValueError('Invalid observer source')
    with socket.socket(socket.AF_UNIX) as sock:
        sock.settimeout(.3)
        sock.connect(str(way))
        pid, uid, _ = struct.unpack('3i', sock.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
    if uid != os.getuid() or pid != info['pid'] or not (rt/f'sway-ipc.{uid}.{pid}.sock').is_socket():
        raise ValueError('Observer source changed')
    return way

def publish(key, wayland, pid, backend):
    ROOT.mkdir(mode=0o700,exist_ok=True)
    path = ROOT/(key+'.json')
    path.write_text(json.dumps(dict(socket=wayland,pid=pid)))
    source(path)
    auto = backend == 'niri'
    if backend == 'gnome':
        from gi.repository import Gio
        settings = Gio.Settings.new('org.gnome.shell.extensions.auto-move-windows')
        rules = settings.get_strv('application-list')
        ext = 'auto-move-windows@gnome-shell-extensions.gcampax.github.com'
        result = subprocess.run(['gnome-extensions','info',ext],env={**os.environ,'LC_ALL':'C'},
                                capture_output=True,text=True,timeout=3)
        auto = 'State: ACTIVE' in result.stdout and APP+'.desktop:9' in rules
    if auto:
        subprocess.Popen([str(HERE/'ai-observe'),'--auto'],stdin=subprocess.DEVNULL,
                         stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,start_new_session=True)
    return 'auto' if auto else 'menu'

def remove(key):
    if key and key.startswith('sandbox-') and '/' not in key:
        for suffix in ['.json','.pause']:
            (ROOT/(key+suffix)).unlink(missing_ok=True)

def place_niri():
    from session_backend import compositor_pid
    with socket.socket(socket.AF_UNIX) as sock:
        sock.connect(os.environ['NIRI_SOCKET'])
        if struct.unpack('3i',sock.getsockopt(socket.SOL_SOCKET,socket.SO_PEERCRED,12))[0] != compositor_pid():
            return False
    def msg(*args):
        return json.loads(subprocess.check_output(['niri','msg','-j',*args],timeout=2))
    windows = [w for w in msg('windows') if w['pid']==os.getpid() and w['app_id']==APP]
    if len(windows)!=1:
        return False
    w=windows[0]
    workspaces=msg('workspaces')
    current=next(x for x in workspaces if x['id']==w['workspace_id'])
    empty=[x for x in workspaces if x['output']==current['output'] and not x['is_active'] and x['active_window_id'] is None]
    if not empty:
        return False
    ws=max(empty,key=lambda x:x['idx'])
    subprocess.run(['niri','msg','action','move-window-to-workspace','--window-id',str(w['id']),
                    '--focus','false',str(ws['idx'])],check=True,timeout=2,stdout=subprocess.DEVNULL)
    return any(x['id']==w['id'] and x['workspace_id']==ws['id'] for x in msg('windows'))
