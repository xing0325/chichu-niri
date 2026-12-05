#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  cat <<'EOF'
用法: ./install.sh [选项]

选项:
  --all        完整执行（装包 + 同步配置 + 系统权限 + 启用服务）
  --packages   仅安装官方源和 AUR 软件包
  --configs    仅同步 ~/.config、~/.local 与 ~/stolenshots
  --system     仅配置 input 用户组、uinput 模块与 udev 规则（需要 sudo）
  --services   仅启用用户级 systemd 服务（ydotool / juhradialmx-daemon）
  -h, --help   显示帮助

不带参数默认显示帮助，避免误操作。
EOF
}

read_pkg_list() {
  grep -Ev '^\s*(#|$)' "$1"
}

install_packages() {
  echo "==> [1/4] 安装官方源 / CachyOS 仓库软件包..."
  mapfile -t official_pkgs < <(read_pkg_list "$REPO_DIR/packages/official.txt")
  sudo pacman -S --needed "${official_pkgs[@]}"

  echo "==> [1/4] 安装 AUR 软件包..."
  mapfile -t aur_pkgs < <(read_pkg_list "$REPO_DIR/packages/aur.txt")
  paru -S --needed "${aur_pkgs[@]}"
}

sync_configs() {
  echo "==> [2/4] 同步用户配置文件到 $HOME..."
  mkdir -p \
    "$HOME/.config/niri" \
    "$HOME/.config/xremap" \
    "$HOME/.config/fcitx5/conf" \
    "$HOME/.local/share/fcitx5/rime" \
    "$HOME/.local/share/fcitx5/themes" \
    "$HOME/.local/share/com.pais.handy" \
    "$HOME/.config/fontconfig" \
    "$HOME/.config/juhradial" \
    "$HOME/.config/autostart" \
    "$HOME/.config/alacritty" \
    "$HOME/.config/noctalia" \
    "$HOME/.config/fish" \
    "$HOME/.local/bin" \
    "$HOME/ai-dojo/caogao" \
    "$HOME/stolenshots"

  # Niri 配置（自动将仓库内 /home/chichu 替换为当前 $HOME）
  cp -r "$REPO_DIR/config/niri/." "$HOME/.config/niri/"
  sed -i "s|/home/chichu|$HOME|g" "$HOME/.config/niri/cfg/autostart.kdl"

  # xremap
  cp "$REPO_DIR/config/xremap/config.yml" "$HOME/.config/xremap/config.yml"

  # Fcitx5 + Rime（雾凇拼音）+ 自定义皮肤
  cp "$REPO_DIR/config/fcitx5/profile" "$HOME/.config/fcitx5/profile"
  cp "$REPO_DIR/config/fcitx5/conf/classicui.conf" "$HOME/.config/fcitx5/conf/classicui.conf"
  cp "$REPO_DIR/config/fcitx5/rime/default.custom.yaml" "$HOME/.local/share/fcitx5/rime/default.custom.yaml"
  cp -r "$REPO_DIR/config/fcitx5/themes/." "$HOME/.local/share/fcitx5/themes/"

  # Handy 语音输入配置（Qwen3-ASR-0.6B 模型配置 + shift_insert 粘贴 + 快捷键）
  cp "$REPO_DIR/config/handy/settings_store.json" "$HOME/.local/share/com.pais.handy/settings_store.json"

  # 终端、桌面壳、Shell、字体、飞书 Wayland 参数、MX Master 径向菜单、自启项、默认应用
  cp "$REPO_DIR/config/alacritty/alacritty.toml" "$HOME/.config/alacritty/alacritty.toml"
  cp "$REPO_DIR/config/noctalia/config.toml" "$HOME/.config/noctalia/config.toml"
  cp "$REPO_DIR/config/fish/config.fish" "$HOME/.config/fish/config.fish"
  cp "$REPO_DIR/config/fontconfig/fonts.conf" "$HOME/.config/fontconfig/fonts.conf"
  cp "$REPO_DIR/config/feishu-flags.conf" "$HOME/.config/feishu-flags.conf"
  cp "$REPO_DIR/config/juhradial/config.json" "$HOME/.config/juhradial/config.json"
  cp "$REPO_DIR/config/juhradial/profiles.json" "$HOME/.config/juhradial/profiles.json"
  cp "$REPO_DIR/config/autostart/Handy.desktop" "$HOME/.config/autostart/Handy.desktop"
  cp "$REPO_DIR/config/mimeapps.list" "$HOME/.config/mimeapps.list"

  # AI Dojo 工作区规则
  cp "$REPO_DIR/workspace/ai-dojo/GEMINI.md" "$HOME/ai-dojo/GEMINI.md"
  cp "$REPO_DIR/workspace/ai-dojo/caogao/GEMINI.md" "$HOME/ai-dojo/caogao/GEMINI.md"

  # 全英文 XDG 用户目录
  cp "$REPO_DIR/config/user-dirs.dirs" "$HOME/.config/user-dirs.dirs"
  cp "$REPO_DIR/config/user-dirs.locale" "$HOME/.config/user-dirs.locale"
  mkdir -p "$HOME"/{Desktop,Downloads,Templates,Public,Documents,Music,Pictures,Videos,Projects}

  # 自定义脚本
  cp "$REPO_DIR/scripts/niri-wheel-lock" "$HOME/.local/bin/niri-wheel-lock"
  chmod +x "$HOME/.local/bin/niri-wheel-lock"

  # 刷新字体缓存
  fc-cache -fv >/dev/null 2>&1 || true

  # 校验 Niri 配置
  if command -v niri >/dev/null 2>&1; then
    niri validate
  fi
}

setup_system() {
  echo "==> [3/4] 配置 input 用户组、uinput 内核模块与 udev 规则（需要 sudo）..."
  sudo gpasswd -a "$USER" input
  sudo cp "$REPO_DIR/system/etc/modules-load.d/uinput.conf" /etc/modules-load.d/uinput.conf
  sudo cp "$REPO_DIR/system/etc/udev/rules.d/99-uinput.rules" /etc/udev/rules.d/99-uinput.rules
  sudo modprobe uinput
  sudo udevadm control --reload-rules
  sudo udevadm trigger --sysname-match=uinput
  echo "    提示：重新登录会话后，input 组权限将全面生效。"
}

enable_services() {
  echo "==> [4/4] 启用用户级 systemd 服务..."
  systemctl --user daemon-reload
  systemctl --user enable --now ydotool.service || true
  systemctl --user enable --now juhradialmx-daemon.service || true
}

if [[ $# -eq 0 ]]; then
  usage
  exit 0
fi

for arg in "$@"; do
  case "$arg" in
    --all)
      install_packages
      sync_configs
      setup_system
      enable_services
      ;;
    --packages)
      install_packages
      ;;
    --configs)
      sync_configs
      ;;
    --system)
      setup_system
      ;;
    --services)
      enable_services
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "未知选项: $arg" >&2
      usage
      exit 1
      ;;
  esac
done

echo "✅ 完成！"
