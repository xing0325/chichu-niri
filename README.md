# chichu-niri · 我的 Linux 桌面地图

**CachyOS 上主用 GNOME，保留 niri+DMS。** 我希望换桌面后，左 Alt 仍能复制粘贴，右 Alt 仍能按住说话，截图也仍然只在按下 Shift 时保存。

[GNOME 使用记录](docs/awsome-chichu-gnome.md) · [12 月 13 日实测与待验项](LINUX_2026-12-13.md) · [按层查配置](MY_LINUX_CONFIG.md#分层索引) · [按习惯查实现](MY_LINUX_CONFIG.md#习惯对照表) · [切换桌面](MY_LINUX_CONFIG.md#切换桌面) · [维护规范](AGENTS.md) · [变更记录](MY_LINUX_CONFIG.md#变更记录)

![系统从 Limine 引导到 CachyOS，经 GDM 选择 niri+DMS 或 GNOME。下方列出希望共用的操作习惯。](docs/linux-map.svg)

本机配置总目录为 `~/ai-dojo/awsome-chichu-CachyOS/`。本仓库位于其中的 `chichu-niri/`。同级还有 `chichu-gnome/`、`chichu-fan/` 和 `desktop-tools/`，详见[目录与回退](MY_LINUX_CONFIG.md#维护与清理)。

Codex 默认使用无窗口 Sway 后台，可指定前台。操作主桌面时按会话选用 Niri IPC 或 GNOME Shell 与 Portal。[查看验证范围和回退](MY_LINUX_CONFIG.md#习惯对照表)。

## 想改哪里

| 我想改的体验 | 从哪里下手 | 换桌面时怎么办 |
| --- | --- | --- |
| Super+Enter 与终端外观 | [双桌面终端](MY_LINUX_CONFIG.md#双桌面终端) | GNOME 用 [Choose Life](MY_LINUX_CONFIG.md#choose-life) 剧照图库、锁屏背景、候选框配色及半透明 Kitty，左 Alt+V 分流图片和文字，Niri 用 Nord 主题 Alacritty，共用 Fish |
| 开机输入密码的页面 | GDM 登录界面 | 同一个登录管理器可以继续用 |
| 查看风扇转速、切换自动和全速 | [DMS 顶栏或 Super+S → 风扇](MY_LINUX_CONFIG.md#风扇控制) | 同一账号共用 ASense 和 chichu-fan，GNOME 待验 |
| 修改闲置动画和锁屏 | Niri 的 OLED 动画服务与 DMS 锁屏 | 其他桌面独立管理空闲时间 |
| 调整窗口、焦点和工作区 | Niri 的布局、规则和快捷键 | 为新合成器另写一套 |
| 让中文输入、语音和截图保持顺手 | 先看习惯对照表，再查输入法、改键与桌面命令 | 保留操作，逐项测试新桌面的实现 |

2026-12-22 开始主用 **GNOME**，GDM 可切回 **niri+DMS**，另有 GNOME Classic。已撤下重复 Niri 入口，卸载 Hyprland 和 Noctalia，归档 Omarchy。12 月 14 日更新了 DMS 锁屏操作。空框按回车用 Howdy 刷脸，输入密码后按回车只验密码。升级 DMS 后需复核本地界面补丁。开机登录仍用密码。Niri 的 Karing 自启和 OLED 动画已验证。GNOME 独立自启已验证跳过已有 Karing，冷启动待验。Spokenly 已启动，语音回填和 Codex 登录待测。

## 早期装机存档

下方保留 2026-12-05 的原始方案。当前输入法与语音已迁至 WowType 和 Spokenly。旧版 `install.sh` 会覆盖配置，不能用来切换桌面。最新状态见[实机手册](MY_LINUX_CONFIG.md)。

<details>
<summary>展开旧软件清单、快捷键和安装步骤</summary>

## 一、系统底座

安装 CachyOS 时选择的桌面组合：
- **发行版**：CachyOS（Limine 引导 + Snapper Btrfs 快照）
- **合成器 / 桌面**：`niri` + `noctalia`（`cachyos-niri-noctalia`）
- **默认终端 / 文件管理器**：`alacritty` + `nautilus`
- **默认浏览器**：`zen-browser-bin`（已配置于 `mimeapps.list`）

---

## 二、已装软件清单

### 1. 效率 / 输入 / 外设增强
| 软件 | 来源 | 用途 |
|---|---|---|
| `xremap-niri-bin` | AUR | Wayland 底层改键（支持 Niri 窗口识别），实现 Mac 风格键位与 CapsLock 多功能层 |
| `fcitx5` + `fcitx5-rime` + `rime-ice-git` | 官方 + AUR | 中文输入法 + 雾凇拼音词库 |
| `juhradial-mx` + `ydotool` | AUR + 官方 | Logitech MX Master 4 径向轮盘控制 |
| `handy-bin` + `wtype` | AUR + 官方 | 本地语音输入（已设开机自启） |

### 2. 日常应用与工具
| 软件 | 来源 | 用途 |
|---|---|---|
| `zen-browser-bin` | CachyOS | 主力浏览器 |
| `feishu-bin` | AUR | 飞书（已配 Wayland + Fcitx5 适配参数） |
| `karing-bin` | AUR | 代理客户端 |
| `antigravity-cli` | CachyOS | AI CLI 工具 |
| `spacex-grok-bot` | AUR | Grok 桌面工具 |
| `paru` | CachyOS | AUR 助手 |

完整列表见 [`packages/official.txt`](./packages/official.txt) 与 [`packages/aur.txt`](./packages/aur.txt)。

---

## 三、核心配置与 Mac 化快捷键总览

### 1. Mac 风格编辑快捷键（`config/xremap/config.yml`）
使用物理 **`左 Alt`** 复刻 Mac `Command` 键位（紧挨空格键，完全不和 Niri 的 `Super` 窗口管理键冲突；**保留 `右 Alt` 原样兜底**）：

| 快捷键 | 终端（Alacritty 等） | 其他应用（浏览器 / 编辑器 / Nautilus） |
|---|---|---|
| `左 Alt + C` | `Ctrl + Shift + C`（复制，不误杀进程） | `Ctrl + C`（复制） |
| `左 Alt + V` | `Ctrl + Shift + V`（粘贴） | `Ctrl + V`（粘贴） |
| `左 Alt + X` | 保持原样 | `Ctrl + X`（剪切文字 / 直接剪切文件） |
| `左 Alt + A` | 保持原样 | `Ctrl + A`（全选） |
| `左 Alt + Z` | 保持原样 | `Ctrl + Z`（撤销；VSCode 切折行可用 `右 Alt + Z`） |
| `左 Alt + Shift + Z` | 保持原样 | `Ctrl + Shift + Z`（重做） |

### 2. `CapsLock` 多功能层（中英文切换 + 截屏神器）
通过 `xremap` 的 `virtual_modifiers` + `modmap (tap/hold)` 实现：

| 快捷键 | 功能 | 说明 |
|---|---|---|
| **轻点 `CapsLock`** | 切换中英文 | 调用 `fcitx5-remote -t` 在英文与 Rime（雾凇拼音）间切换 |
| **`Shift` + 轻点 `CapsLock`** | 切换大写锁定 | 替代原 Caps Lock，不与截屏组合冲突 |
| **`CapsLock + S`** | 框选截屏 | 仅进剪贴板，不写磁盘 |
| **`CapsLock + W`** | 截当前聚焦窗口 | 仅进剪贴板，不写磁盘 |
| **`CapsLock + F`** | 截全屏 | 仅进剪贴板，不写磁盘 |
| **`CapsLock + Shift + S`** | 框选截屏 + 保存 | 同时进剪贴板 + 保存到 `~/stolenshots/stolenshot_时间戳.png` |
| **`CapsLock + Shift + W`** | 窗口截屏 + 保存 | 同时进剪贴板 + 保存到 `~/stolenshots/stolenshot_时间戳.png` |
| **`CapsLock + Shift + F`** | 全屏截屏 + 保存 | 同时进剪贴板 + 保存到 `~/stolenshots/stolenshot_时间戳.png` |

> Niri 在 `config/niri/cfg/misc.kdl` 中保持 `screenshot-path null`，仅当按了 `Shift` 传入 `--path` 时才写盘。

### 3. Handy 本地语音输入（`config/handy/settings_store.json` + Niri Copilot 键）
- **一键触发**：将笔记本自带的 **Copilot 键**（`Super+Shift+XF86Assistant` / `Super+Shift+XF86TouchpadOff`）直接绑定为 `handy --toggle-transcription`（见 `config/niri/cfg/keybinds.kdl`）；应用内快捷键为 `Ctrl+Shift+D`。
- **模型与识别设置**（`config/handy/settings_store.json`）：
  - 语音模型：`Qwen3-ASR-0.6B-Q8_0.gguf`（换机首次打开 Handy 后会自动/一键下载模型文件）
  - 识别语言：中英混输（`zh` + `en`），输出简体中文，开启 Silero VAD 和去口头禅
  - Wayland 上屏方式：`shift_insert`（配合 `wtype`），`paste_delay_ms: 60`、`paste_delay_after_ms: 500`
  - 自启：`config/autostart/Handy.desktop`

### 4. MX Master 4 鼠标增强（`juhradial-mx` + `scripts/niri-wheel-lock`）
- **径向轮盘**（`config/juhradial/profiles.json`）：8 扇区常用快捷操作（Copy / Paste / Undo / Redo / Select All / Cut / Save / Close），由 Niri `autostart.kdl` + `juhradialmx-daemon.service` + `ydotool.service` 自动拉起。
- **横向滚轮切列锁定**（`scripts/niri-wheel-lock`）：
  - **`Super + \`**（`Mod+Backslash`）：在两种模式间热切换并弹桌面通知：
    - 🔒 **锁定模式**：全局横向滚轮直接切 Niri 窗口列（不被网页/应用截胡）
    - 🔓 **解锁模式**：透传给应用原生横向滚动
  - 配置文件：`config/niri/cfg/wheel-lock.kdl`（由 `config/niri/config.kdl` 引入）。

### 5. 输入法、字体、终端与中文软件适配
- **Fcitx5 + 雾凇拼音**：
  - `config/fcitx5/profile`：英文键盘 + Rime
  - `config/fcitx5/rime/default.custom.yaml`：启用 `rime_ice_suggestion:/`
  - `config/fcitx5/conf/classicui.conf`：使用 `glacier-salt` 主题（仓库同时备份了 `glacier-salt` 与 `catppuccin-mocha` 两套皮肤）和 `Noto Sans CJK SC` 字体
- **等宽字体回退**（`config/fontconfig/fonts.conf`）：`monospace` 优先匹配 `Noto Sans Mono CJK SC` + `Noto Color Emoji`。
- **终端 / 桌面壳 / Shell**：同步备份了 `config/alacritty/alacritty.toml`、`config/noctalia/config.toml`、`config/fish/config.fish` 与 `workspace/ai-dojo/GEMINI.md`。
- **飞书 Wayland 适配**（`config/feishu-flags.conf`）：开启 `--ozone-platform-hint=auto`、`--enable-wayland-ime`、`--wayland-text-input-version=3`，解决 Wayland 下飞书无法打中文的问题。

### 6. 家目录全英文化与服务自启
- **XDG 目录英文化**：`Desktop / Downloads / Documents / Pictures / Videos / Music / Projects / Public / Templates`（`config/user-dirs.dirs` + `config/user-dirs.locale`），外加自定义截图目录 `~/stolenshots`。
- **开机自启**：
  - Niri `spawn-at-startup`：`noctalia`、`xremap --watch ~/.config/xremap/config.yml`、`juhradial-mx`
  - `~/.config/autostart/Handy.desktop`：Handy 语音输入
  - `systemd --user`：`ydotool.service`、`juhradialmx-daemon.service`

---

## 四、新电脑一键复现步骤

```bash
git clone https://github.com/xing0325/chichu-niri.git
cd chichu-niri
chmod +x install.sh

# 完整一键复现（装包 + 同步配置 + input/uinput 权限 + 启服务）
./install.sh --all
```

也可以分步执行：
```bash
./install.sh --packages   # 1. 安装官方源 & AUR 软件
./install.sh --configs    # 2. 同步全部配置文件和脚本
./install.sh --system     # 3. 配置 input 组、uinput 模块和 udev 规则（需 sudo）
./install.sh --services   # 4. 启用 ydotool & juhradialmx 用户服务
```

完成后**注销重新登录一次 Niri**，使 `input` 用户组、英文 XDG 目录与 `xremap` 自启全部生效。

---

## 五、未纳入仓库的个人项（换机后手动处理）

为了保持仓库干净，以下私密或账号绑定数据未上传，换机后按需自行登录：
- Git 凭证与 SSH 密钥
- 浏览器（Zen Browser）登录同步与扩展
- 飞书 / Karing / Grok / Antigravity 账号登录
- Rime 本地词库历史（`~/.local/share/fcitx5/rime/*.userdb`）

</details>
