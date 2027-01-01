import json
import os
import subprocess
import tempfile
from pathlib import Path


BUTTON_KEYS = {"gesture": "j", "forward": "k", "back": "l", "thumb": "u"}


def add_profile(path):
    data = json.loads(path.read_text(encoding="utf-8"))
    profile = data.setdefault("hardware", {}).setdefault("steam_app_814380", {})
    buttons = profile.setdefault("buttons", {})
    custom = profile.setdefault("custom", {})
    shortcuts = {
        button: {"kind": "shortcut", "value": key, "label": f"Sekiro ({key.upper()})", "hold": True}
        for button, key in BUTTON_KEYS.items()
    }

    if all(buttons.get(button) == "custom" and custom.get(button) == shortcut
           for button, shortcut in shortcuts.items()):
        return

    buttons.update(dict.fromkeys(shortcuts, "custom"))
    custom.update(shortcuts)
    with tempfile.NamedTemporaryFile(
        mode="w", encoding="utf-8", dir=path.parent, prefix="profiles.", delete=False
    ) as temporary:
        temporary_path = Path(temporary.name)
        try:
            json.dump(data, temporary, indent=2, ensure_ascii=False)
            temporary.write("\n")
            temporary.close()
            temporary_path.replace(path)
        finally:
            temporary_path.unlink(missing_ok=True)


if __name__ == "__main__":
    config_dir = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    add_profile(config_dir / "juhradial" / "profiles.json")
    result = subprocess.run(
        [
            "busctl", "--user", "call", "org.kde.juhradialmx",
            "/org/kde/juhradialmx/Daemon", "org.kde.juhradialmx.Daemon", "ReloadConfig",
        ],
        check=False,
    )
    if result.returncode:
        raise SystemExit("配置已保存。重启 JuhRadial MX 后生效。")
    print("《只狼》配置已加载：手势键 J、前进键 K、后退键 L、Actions Ring 键 U。")
