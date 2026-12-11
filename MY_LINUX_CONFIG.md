# 我的 CachyOS 配置手册

最后核对于 **2026-12-12（新加坡时间）**。CachyOS 于 12 月 5 日安装。路径中的 `~` 指当前用户家目录。以下状态来自本机挂载、配置文件、软件包记录和当前启动日志。

## 系统与桌面

| 项目 | 当前配置与路径 |
| --- | --- |
| 系统与显卡 | CachyOS，当前内核 `7.3.7-2-cachyos`，另装 `6.18.66-2` LTS。Intel 核显连接 2560×1600、240 Hz 内屏，另有 RTX 5060 Laptop 供游戏、语音推理和串流使用。16 GB 内存，约 15 GB zram 交换空间。 |
| 引导与分区 | Limine 与 Windows 双系统。CachyOS 用独立 `/boot`，`/etc/fstab` 中 Btrfs 的 `@` 挂载为 `/`，`@home` 挂载为 `/home`，日志、缓存等也有独立子卷。12 月 12 日读到的 EFI 顺序是 Windows Boot Manager 在前、Limine 在后。 |
| 系统快照 | `/etc/snapper/configs/root` 管理 `/` 快照。Snapper 接入 Pacman 安装前后钩子，`limine-snapper-sync` 同步引导项。 |
| 桌面 | SDDM 登录，Niri `26.04` 和 Noctalia `5.6.0`。`~/.config/niri/config.kdl` 引入 `cfg/` 的八个文件，快捷键、输入、窗口规则、显示和布局可分别查找。触控板轻点即点击，启用自然滚动。 |
| 会话服务 | `~/.config/systemd/user/` 管理 Noctalia、xremap、鼠标横滚和 Sunshine。`~/.config/noctalia/config.toml` 开启应用独立 systemd 单元，减少内存压力下游戏、桌面和其他应用被一起终止。 |
| 终端与默认应用 | Alacritty + Fish，配置在 `~/.config/alacritty/`、`~/.config/fish/`。`~/.config/fontconfig/fonts.conf` 为等宽字体优先补齐简体中文和 Emoji。Zen 是系统默认浏览器（`~/.config/mimeapps.list`），`Super+B` 仍单独打开 Firefox。文件管理器用 Nautilus。 |

## 日常键鼠操作

| 操作 | 功能 |
| --- | --- |
| 轻按 `CapsLock` / 加 `Shift` | 切中英 / 切大写锁定。轻按判定阈值 300 ms。 |
| `CapsLock+S/W/F` | 框选 / 当前窗口 / 全屏截图，只进剪贴板。加 `Shift` 用 `~/.local/bin/niri-stolenshot` 同时保存到 `~/stolenshots/`，同秒文件自动避开重名。 |
| 左 `Alt+C/V/X/A/Z`、左 `Alt+Shift+Z` | 普通应用的复制、粘贴、剪切、全选、撤销、重做。终端复制粘贴用 `Ctrl+Shift+C/V`，原 `Ctrl+C` 保留为中断。Obsidian 粘贴单独处理，`Ctrl` 在发出 `v` 后延迟 100 ms 再释放。 |
| 按住右 `Alt` | 经 xremap 映射为 `F14`，供 Spokenly 按住说话，松开转写，轻点有 120 ms 误触过滤。 |
| `Super+Enter` / `Super+Space` / `Super+E` | 打开 Alacritty / Noctalia 启动器 / Nautilus。 |
| `Super+O`、`Super+H/J/K/L`、`Super+1…9` | 打开总览、在窗口与列间移动焦点、切工作区。`Super+Tab` 返回上个工作区。 |
| `Super+Alt+L` / `Super+Shift+P` | 锁屏 / 立即关屏。 |
| MX Master 4 手势键 / 拇指键 | 打开 Niri 总览 / 打开 JuhRadial 径向轮盘。包含 SmartShift、触觉反馈和 DPI 档位。 |
| `Super+\` | 切换鼠标横滚在「切 Niri 的列」和「应用原生横滚」之间的用法。纵向滚动继续传给应用。 |

## 输入、语音与外设配置

- **中文。** `~/.config/fcitx5/profile` 的默认输入法是 WowType，配 `keyboard-us` 和自定义 `glacier-salt` 候选皮肤。雾凇拼音和 Handy 软件包留作历史方案。`~/.config/feishu-flags.conf` 启用 Electron 的 Wayland 输入法接口。
- **改键。** `~/.config/xremap/config.yml` 根据 Niri 当前窗口区分终端、Obsidian 和通用快捷键。`xremap.service` 跟随 Niri 用户会话，监听配置和设备变化，跳过 Spokenly、ydotool 虚拟键盘。Niri 的 `cfg/misc.kdl` 设置 `screenshot-path null`，截图快捷键才按需落盘，剪贴板历史由 Noctalia 提供。
- **语音。** Spokenly `1.5.10` AppImage 位于 `~/.local/opt/spokenly/`。应用菜单入口调用 `~/.local/bin/spokenly`，包装层设置 Wayland 悬浮层、本地 Whisper 的 NVIDIA Vulkan 设备、被动输入监听、粘贴兼容和提示处理。自动启动项当前直接调用 AppImage。两条入口加载的环境不同，12 月 12 日未逐一实测录音和上屏行为。自启项在 `~/.config/autostart/`，桌面入口在 `~/.local/share/applications/`。
- **鼠标。** `~/.config/juhradial/config.json` 和 `profiles.json` 管理 MX Master 4。`juhradialmx-daemon.service` 先处理设备，`niri-hwheel.service` 再调用 `~/.local/bin/niri-hwheel-daemon` 转发滚轮事件。`/etc/udev/rules.d/` 和 `/etc/modules-load.d/` 有虚拟输入设备的权限和加载配置。《只狼》专用鼠标键位已经写入 `profiles.json`。

## 电源、远程与应用

- **OLED 与合盖。** `~/.config/noctalia/config.toml` 调用 `~/.local/bin/oled-screensaver-ctl`，按 150 秒屏保、300 秒锁屏、330 秒关屏的次序处理闲置，电池模式下约 900 秒后可挂起。屏保样式在 `~/.config/niri-screensaver/`。`/etc/systemd/logind.conf.d/10-lid-ac.conf` 配置接电或扩展坞模式下合盖保持运行，电池供电合盖时挂起。
- **远程串流。** 已安装 Tailscale、Sunshine、Moonlight 和 tmux，前两项分别在系统和用户层设为启用。Sunshine 配置在 `~/.config/sunshine/`，本次启动日志确认 Wayland 画面捕获与 NVENC 编码器识别，远端客户端连接仍待实测。
- **代理与游戏。** Karing 用于规则分流，配置在 `~/.local/share/com.nebula.karing/`。Steam 和 CachyOS Proton 用于游戏，游戏库和兼容数据在 `~/.local/share/Steam/`。
- **办公与开发。** 另装飞书、Obsidian、TradingView、Grok Bot 和 Antigravity CLI。`~/.local/bin/` 提供 `gh`、Codex 入口以及本机辅助脚本。英文家目录由 `~/.config/user-dirs.dirs` 管理，工作目录在 `~/ai-dojo/`，其中 BPMmeditate 有桌面入口，`quant-terminal` 有独立项目目录。Obsidian 库路径为 `~/Obnirian/`。

## 待验证及仓库状态

- `~/ai-dojo/caogao/alt-v-paste.patch` 草稿想按剪贴板内容调整 Alacritty 粘贴，并更换 Obsidian 的粘贴触发方式。当前规则仍以上面的 xremap 表为准。
- `~/ai-dojo/caogao/wait-for-mx-master-4.conf` 草稿让鼠标服务开机最多等蓝牙 HID 设备 30 秒，当前用户单元没有启用这个覆盖配置。
- `chichu-niri` 仓库已有早期 dotfiles、软件包清单及安装脚本，`install.sh --all` 对应早期配置。本机后续增加的输入、语音、OLED 和远程配置以本手册及实际路径为准，尚未做整机重装验证。
- 日常修改后，通过正常入口核验。例如 Niri 配置用 `niri validate`，用户服务用 `systemctl --user status` 或 `journalctl --user -u 单元名`，快捷键用相应前台应用实测。记录验证范围，再同步手册到 GitHub。

## 变更记录

| 时间 | 改动 |
| --- | --- |
| 12 月 5–6 日 | 安装 CachyOS 与 Niri/Noctalia，设置双系统、快照、输入法与 Mac 风格快捷键、MX Master 4、字体与飞书；安装 Steam 游戏环境并将 Noctalia 迁入用户服务。 |
| 12 月 7–8 日 | 中文输入迁至 WowType，语音迁至 Spokenly，xremap 纳入 Niri 的用户服务，整理截图脚本和本地项目入口。 |
| 12 月 9 日 | 增加 OLED 屏保、空闲和合盖策略，部署 Sunshine、Moonlight、Tailscale 和 tmux。 |
| 12 月 11–12 日 | 本机 Codex 增加独立命令入口，写入《只狼》鼠标配置，核对当前 UEFI 顺序，记录两个待应用草稿及远程验证范围。 |
