#!/usr/bin/env python3
import json
import os
import re
import subprocess
import sys
import time

SERVICE_JSON = os.path.expanduser("~/.local/share/com.nebula.karing/service.json")
CONNECT_LABELS = {"连接", "Connect"}
DISCONNECT_LABELS = {"断开", "Disconnect"}
OPEN_LABELS = {"打开", "Open", "显示", "Show"}


def run_cmd(args, timeout=4):
    try:
        proc = subprocess.run(
            args,
            capture_output=True,
            text=True,
            timeout=timeout,
            check=False,
        )
        return proc.returncode, proc.stdout.strip(), proc.stderr.strip()
    except Exception as exc:
        return 1, "", str(exc)


def pgrep_pids(name):
    rc, out, _ = run_cmd(["pgrep", "-x", name])
    if rc != 0 or not out:
        return []
    return [line.strip() for line in out.splitlines() if line.strip().isdigit()]


def read_service_config():
    port = 3057
    secret = ""
    try:
        with open(SERVICE_JSON, "r", encoding="utf-8") as fh:
            data = json.load(fh)
        if isinstance(data.get("control_port"), int):
            port = data["control_port"]
        if isinstance(data.get("secret"), str):
            secret = data["secret"]
    except Exception:
        pass
    return port, secret


def find_karing_sni_dest(pids):
    if not pids:
        return None
    rc, out, _ = run_cmd(["busctl", "--user", "list", "--no-legend"])
    if rc == 0 and out:
        pid_set = set(pids)
        for line in out.splitlines():
            parts = line.split()
            if not parts:
                continue
            name = parts[0]
            if name.startswith("org.kde.StatusNotifierItem-"):
                # org.kde.StatusNotifierItem-<pid>-<idx>
                tokens = name.split("-")
                if len(tokens) >= 3 and tokens[1] in pid_set:
                    return name
    return f"org.kde.StatusNotifierItem-{pids[0]}-1"


def parse_dbusmenu_items(raw):
    items = []
    # Matches: (151354112, {'enabled': <true>, 'visible': <true>, 'label': <'断开'>}, @av [])
    for match in re.finditer(r"\((\d+),\s*\{([^}]*)\}", raw):
        item_id = int(match.group(1))
        props = match.group(2)
        label_match = re.search(r"'label'\s*:\s*<(['\"])(.*?)\1>", props)
        if not label_match:
            continue
        label = label_match.group(2)
        enabled = "'enabled': <false>" not in props
        visible = "'visible': <false>" not in props
        items.append({"id": item_id, "label": label, "enabled": enabled, "visible": visible})
    return items


def get_tray_items(dest):
    if not dest:
        return []
    run_cmd(
        [
            "gdbus",
            "call",
            "--session",
            "--dest",
            dest,
            "--object-path",
            "/StatusNotifierItem/Menu",
            "--method",
            "com.canonical.dbusmenu.AboutToShow",
            "--",
            "0",
        ],
        timeout=2,
    )
    rc, out, _ = run_cmd(
        [
            "gdbus",
            "call",
            "--session",
            "--dest",
            dest,
            "--object-path",
            "/StatusNotifierItem/Menu",
            "--method",
            "com.canonical.dbusmenu.GetLayout",
            "--",
            "0",
            "-1",
            "[]",
        ],
        timeout=3,
    )
    if rc != 0 or not out:
        return []
    return parse_dbusmenu_items(out)


def click_tray_item(dest, item_id):
    ts = int(time.time()) & 0xFFFFFFFF
    rc, out, err = run_cmd(
        [
            "gdbus",
            "call",
            "--session",
            "--dest",
            dest,
            "--object-path",
            "/StatusNotifierItem/Menu",
            "--method",
            "com.canonical.dbusmenu.Event",
            "--",
            str(item_id),
            "clicked",
            "<0>",
            str(ts),
        ],
        timeout=4,
    )
    return rc == 0, err or out


def find_item_by_labels(items, labels):
    for item in items:
        if item["label"] in labels and item["enabled"] and item["visible"]:
            return item
    return None


def cmd_status():
    gui_pids = pgrep_pids("karing")
    svc_pids = pgrep_pids("karingService")
    port, secret = read_service_config()
    dest = find_karing_sni_dest(gui_pids)
    items = get_tray_items(dest) if dest else []

    tray_state = "unknown"
    if find_item_by_labels(items, DISCONNECT_LABELS):
        tray_state = "connected"
    elif find_item_by_labels(items, CONNECT_LABELS):
        tray_state = "disconnected"

    print(
        json.dumps(
            {
                "guiRunning": len(gui_pids) > 0,
                "serviceRunning": len(svc_pids) > 0,
                "controlPort": port,
                "secret": secret,
                "trayState": tray_state,
                "trayAvailable": len(items) > 0,
            },
            ensure_ascii=False,
        )
    )


def launch_karing():
    subprocess.Popen(
        ["/usr/bin/karing"],
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )


def cmd_connect():
    gui_pids = pgrep_pids("karing")
    if not gui_pids:
        launch_karing()
        print(json.dumps({"ok": True, "action": "launched"}))
        return

    dest = find_karing_sni_dest(gui_pids)
    items = get_tray_items(dest)
    if find_item_by_labels(items, DISCONNECT_LABELS):
        print(json.dumps({"ok": True, "action": "already_connected"}))
        return

    connect_item = find_item_by_labels(items, CONNECT_LABELS)
    if not connect_item:
        print(json.dumps({"ok": False, "error": "tray_connect_not_found"}))
        return

    ok, detail = click_tray_item(dest, connect_item["id"])
    print(json.dumps({"ok": ok, "action": "connect_clicked", "detail": detail}))


def cmd_disconnect():
    gui_pids = pgrep_pids("karing")
    if not gui_pids:
        print(json.dumps({"ok": True, "action": "not_running"}))
        return

    dest = find_karing_sni_dest(gui_pids)
    items = get_tray_items(dest)
    if find_item_by_labels(items, CONNECT_LABELS):
        print(json.dumps({"ok": True, "action": "already_disconnected"}))
        return

    disconnect_item = find_item_by_labels(items, DISCONNECT_LABELS)
    if not disconnect_item:
        print(json.dumps({"ok": False, "error": "tray_disconnect_not_found"}))
        return

    ok, detail = click_tray_item(dest, disconnect_item["id"])
    print(json.dumps({"ok": ok, "action": "disconnect_clicked", "detail": detail}))


def cmd_open():
    gui_pids = pgrep_pids("karing")
    if not gui_pids:
        launch_karing()
        print(json.dumps({"ok": True, "action": "launched"}))
        return

    dest = find_karing_sni_dest(gui_pids)
    items = get_tray_items(dest)
    open_item = find_item_by_labels(items, OPEN_LABELS)
    if open_item:
        ok, detail = click_tray_item(dest, open_item["id"])
        print(json.dumps({"ok": ok, "action": "opened", "detail": detail}))
        return

    # Fallback: activate the tray item itself
    rc, out, err = run_cmd(
        [
            "gdbus",
            "call",
            "--session",
            "--dest",
            dest,
            "--object-path",
            "/StatusNotifierItem",
            "--method",
            "org.kde.StatusNotifierItem.Activate",
            "--",
            "0",
            "0",
        ],
        timeout=3,
    )
    print(json.dumps({"ok": rc == 0, "action": "activated", "detail": err or out}))


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "status"
    if action == "status":
        cmd_status()
    elif action == "connect":
        cmd_connect()
    elif action == "disconnect":
        cmd_disconnect()
    elif action == "open":
        cmd_open()
    else:
        print(json.dumps({"ok": False, "error": f"unknown action: {action}"}))
        sys.exit(1)


if __name__ == "__main__":
    main()
