import os
from pathlib import Path
import socket, struct

def compositor_pid():
    path = Path(os.environ['XDG_RUNTIME_DIR']) / os.environ['WAYLAND_DISPLAY']
    with socket.socket(socket.AF_UNIX) as s:
        s.connect(str(path))
        pid, uid, _ = struct.unpack('3i', s.getsockopt(socket.SOL_SOCKET, socket.SO_PEERCRED, 12))
    if uid != os.getuid():
        raise RuntimeError('Unexpected compositor owner')
    return pid

def desktop():
    pid = compositor_pid()
    name = Path(f'/proc/{pid}/exe').resolve(strict=True).name
    if name == 'gnome-shell':
        return 'gnome'
    if name == 'niri':
        return 'niri'
    raise RuntimeError('Unsupported compositor: ' + name)
