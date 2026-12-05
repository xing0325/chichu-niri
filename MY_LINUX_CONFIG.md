# 我的 Linux 配置手册（CachyOS + Niri）

> 个人主力机环境沉淀文档，持续演进。  
> 仓库地址：<https://github.com/xing0325/chichu-niri>  
> 最后更新：2026-12-05

---

## 一、系统画像

| 维度 | 当前配置 |
|---|---|
| 发行版 | **CachyOS**（Arch 系性能调优发行版） |
| 引导与快照 | **Limine** + **Btrfs Snapper**（`cachyos-snapper-support`、`limine-snapper-sync`） |
| 桌面合成器 | **Niri**（Wayland 横向滚动平铺合成器） + **Noctalia Shell** |
| 终端 & Shell | **Alacritty** + **Fish**（`cachyos-fish-config`） |
| 主力浏览器 | **Zen Browser**（已设为系统默认浏览器） |
| 文件管理器 | **Nautilus** |
| 输入法 | **Fcitx5** + **Rime（雾凇拼音 `rime-ice`）** + `glacier-salt` 皮肤 |
| 语音输入 | **Handy**（本地 `Qwen3-ASR-0.6B-Q8_0`） |
| 键鼠定制 | **xremap（Niri 版）** + **JuhRadial MX**（MX Master 4） + **`niri-wheel-lock`** |
| 家目录规范 | 全英文 XDG 目录（`Desktop / Downloads / Documents / Pictures / Videos / Music / Projects`）+ `~/stolenshots`（截图存档）+ `~/ai-dojo`（开发总目录） |

---

## 二、核心设计原则

1. **Mac 肌肉记忆，零侵入 Niri**：
   - PC 笔记本物理 `左 Alt` 紧挨空格键，落点与 Mac `Command` 完全一致，因此把常用编辑键放在 **`左 Alt`** 上。
   - `Super`（Win 键）100% 留给 Niri 管理窗口，互不打架。
   - **`右 Alt`** 原样保留作为兜底（遇到极少数软件需要原生 `Alt+Z/C/V` 时直接用右 Alt）。
2. **终端与普通应用智能分流**：
   - 通过支持 Niri IPC 的 `xremap-niri-bin` 实时识别当前聚焦窗口 `app_id`。
   - 终端里 `左 Alt + C / V` 自动发 `Ctrl + Shift + C / V`，原 `Ctrl + C` 继续安心终止命令。
3. **截图默认轻量、按需落盘**：
   - Niri 全局保持 `screenshot-path null`；日常截屏只进剪贴板不产生垃圾文件，需要留存时加按 `Shift` 自动存进 `~/stolenshots/`。
4. **单手 + 鼠标极致联动**：
   - `CapsLock` 承担高频中英文切换与截屏层；
   - 笔记本 Copilot 键一键开关语音输入；
   - MX Master 4 手势键开 Niri Overview、拇指键唤径向轮盘、横向滚轮直接切 Niri 窗口列。

---

## 三、全套快捷键与键鼠速查表

### 1. Mac 风格编辑键（`xremap`）
| 快捷键 | 终端（Alacritty 等） | 普通软件（浏览器 / 编辑器 / Nautilus） | 备注 |
|---|---|---|---|
| `左 Alt + C` | `Ctrl + Shift + C`（复制） | `Ctrl + C`（复制） | 终端内原 `Ctrl+C` 仍为中断 |
| `左 Alt + V` | `Ctrl + Shift + V`（粘贴） | `Ctrl + V`（粘贴） | — |
| `左 Alt + X` | 不拦截 | `Ctrl + X`（剪切） | Nautilus 文件可直接剪切移动 |
| `左 Alt + A` | 不拦截 | `Ctrl + A`（全选） | — |
| `左 Alt + Z` | 不拦截 | `Ctrl + Z`（撤销） | VSCode 切折行改按 `右 Alt + Z` |
| `左 Alt + Shift + Z` | 不拦截 | `Ctrl + Shift + Z`（重做） | 极少数老软件只认 `Ctrl+Y` |

### 2. `CapsLock` 多功能层（`xremap`）
| 快捷键 | 功能 | 说明 |
|---|---|---|
| **轻点 `CapsLock`** | 切换中英文 | 调用 `fcitx5-remote -t`（判定阈值 `300ms`） |
| **`Shift` + 轻点 `CapsLock`** | 切换大写锁定 | 替代原 Caps Lock，避免与截屏组合误触 |
| **`CapsLock + S`** | 框选截屏 | 仅进剪贴板 |
| **`CapsLock + W`** | 截当前聚焦窗口 | 仅进剪贴板 |
| **`CapsLock + F`** | 截全屏 | 仅进剪贴板 |
| **`CapsLock + Shift + S`** | 框选截屏 + 保存 | 剪贴板 + `~/stolenshots/stolenshot_时间戳.png` |
| **`CapsLock + Shift + W`** | 窗口截屏 + 保存 | 剪贴板 + `~/stolenshots/stolenshot_时间戳.png` |
| **`CapsLock + Shift + F`** | 全屏截屏 + 保存 | 剪贴板 + `~/stolenshots/stolenshot_时间戳.png` |

### 3. Niri 窗口、语音与滚轮（`~/.config/niri/cfg/keybinds.kdl`）
| 快捷键 | 功能 |
|---|---|
| `Super + Return` / `Super + B` / `Super + E` | 打开 Alacritty / Firefox / Nautilus |
| `Super + Ctrl + Return` | 打开 Noctalia 应用启动器 |
| `Super + Q` / `Super + O` | 关闭窗口 / 切换 Niri Overview 总览 |
| `Super + C` / `Super + Ctrl + C` | 居中当前列 / 居中可见列 |
| `Super + H / J / K / L`（或方向键） | 切换焦点窗口/列 |
| `Super + Ctrl + H / J / K / L` | 移动窗口/列 |
| `Super + F` / `Super + Shift + F` / `Super + T` | 最大化列 / 全屏 / 切换浮动 |
| `Super + 1~9` / `Super + Tab` | 切换工作区 / 返回上一工作区 |
| **`Super + \`**（`Mod+Backslash`） | 切换 MX Master 4 横向滚轮锁定（🔒 全局切列 ↔ 🔓 应用原生横滚） |
| **Copilot 键**（`Super+Shift+XF86Assistant`） | 一键开关 Handy 语音输入（`handy --toggle-transcription`） |

### 4. MX Master 4 鼠标定制（`juhradial-mx`）
| 鼠标按键 | 功能 |
|---|---|
| **手势键（Gesture）** | 执行 `niri msg action toggle-overview`（开关 Niri 总览） |
| **拇指键（Thumb）** | 唤出 JuhRadial 径向轮盘（`phosphor` 主题 + `azure` 风格 + 触觉反馈） |
| **横向滚轮（Thumbwheel）** | 配合 `niri-wheel-lock` 锁定时直接左右切换 Niri 窗口列 |

---

## 四、已装软件矩阵

### 1. 官方 / CachyOS 仓库（`packages/official.txt`）
- **核心工具**：`paru`、`antigravity-cli`、`zen-browser-bin`
- **中文输入**：`fcitx5`、`fcitx5-configtool`、`fcitx5-gtk`、`fcitx5-qt`、`fcitx5-rime`
- **Wayland 键鼠辅助**：`wtype`、`ydotool`、`gtk4-layer-shell`、`python-pyqt6`、`python-cryptography`、`qt6-svg`
- **游戏全家桶**：`cachyos-gaming-meta`、`cachyos-gaming-applications`（含 Steam、Lutris、Heroic、Proton-CachyOS、Wine、MangoHud、GOverlay）

### 2. AUR 仓库（`packages/aur.txt`）
- **改键与外设**：`xremap-niri-bin`、`juhradial-mx`
- **词库与语音**：`rime-ice-git`（雾凇拼音）、`handy-bin`（本地语音转文字）
- **办公 / 网络 / AI**：`feishu-bin`、`karing-bin`、`spacex-grok-bot`

---

## 五、本机配置文件地图（3 秒定位）

| 模块 | 本机真实路径 | 仓库对应路径 | 作用 |
|---|---|---|---|
| Niri 主配置 | `~/.config/niri/config.kdl` & `cfg/*.kdl` | `config/niri/` | 窗口布局、快捷键、开机自启、滚轮锁定 |
| Mac 改键 & CapsLock | `~/.config/xremap/config.yml` | `config/xremap/config.yml` | 左 Alt 编辑键、CapsLock 切中英文/大写/截屏 |
| 滚轮锁定脚本 | `~/.local/bin/niri-wheel-lock` | `scripts/niri-wheel-lock` | `Super+\` 热切换横向滚轮切列模式 |
| Handy 语音设置 | `~/.local/share/com.pais.handy/settings_store.json` | `config/handy/settings_store.json` | `Qwen3-ASR-0.6B` 模型、`shift_insert` 上屏、`Ctrl+Shift+D` |
| Handy 自启 | `~/.config/autostart/Handy.desktop` | `config/autostart/Handy.desktop` | 登录自动启动 Handy |
| MX Master 4 配置 | `~/.config/juhradial/{config,profiles}.json` | `config/juhradial/` | 径向轮盘、手势键、DPI 与触觉反馈 |
| Fcitx5 & 雾凇拼音 | `~/.config/fcitx5/` & `~/.local/share/fcitx5/` | `config/fcitx5/` | 英文+Rime 组、雾凇方案、`glacier-salt` 皮肤 |
| 字体回退 | `~/.config/fontconfig/fonts.conf` | `config/fontconfig/fonts.conf` | `monospace` 优先 `Noto Sans Mono CJK SC` + Emoji |
| 飞书 Wayland 适配 | `~/.config/feishu-flags.conf` | `config/feishu-flags.conf` | 开启 Wayland IME（`text-input-version=3`）解决无法打中文 |
| 终端 / 壳 / Shell | `~/.config/{alacritty,noctalia,fish}/` | `config/{alacritty,noctalia,fish}/` | Alacritty、Noctalia、Fish 基础配置 |
| 英文目录 & 默认应用 | `~/.config/{user-dirs.dirs,user-dirs.locale,mimeapps.list}` | `config/` | 全英文家目录 + Zen Browser 默认关联 |
| uinput 系统权限 | `/etc/modules-load.d/uinput.conf` & `/etc/udev/rules.d/99-uinput.rules` | `system/etc/` | 让普通用户（`input` 组）免 `sudo` 运行 `xremap` |
| AI Dojo 规则 | `~/ai-dojo/GEMINI.md` & `~/ai-dojo/caogao/GEMINI.md` | `workspace/ai-dojo/` | 个人工作区协作约定 |

---

## 六、底层机制与踩坑备忘

1. **为什么 `xremap` 必须用户级启动（放进 Niri `autostart.kdl`）而不是系统级 root 服务？**
   - `xremap-niri-bin` 需要连接当前用户的 `NIRI_SOCKET` 才能识别焦点窗口 `app_id`。用 Niri `spawn-at-startup` 启动可直接继承 `NIRI_SOCKET` 与 `DBUS_SESSION_BUS_ADDRESS`（`fcitx5-remote -t` 依赖 D-Bus）。
   - 同时把当前用户加入 `input` 组并配置 `99-uinput.rules`（`GROUP="input", MODE="0660", TAG+="uaccess"`），即可免 `sudo` 读写键盘与 `/dev/uinput`。
2. **新加入 `input` 组想免重启立刻拉起 `xremap` 时**：
   - Arch / CachyOS 新版 `shadow` 已移除 `sg` 命令，改用 `newgrp input` 临时激活组权限即可：
     ```bash
     pkill -x xremap 2>/dev/null || true
     newgrp input <<'EOF'
     setsid -f xremap --watch ~/.config/xremap/config.yml >/tmp/xremap.log 2>&1 </dev/null
     EOF
     ```
3. **Niri 截屏只进剪贴板 vs 同时写盘的原理**：
   - `misc.kdl` 中保持 `screenshot-path null`；不传 `--path` 时只复制进剪贴板，传了 `--path "$HOME/stolenshots/..."` 时会**异步编码 PNG 写盘 + 同时复制到剪贴板**。
4. **飞书在 Wayland 下无法调出中文输入法**：
   - 依靠 `~/.config/feishu-flags.conf` 传入 `--ozone-platform-hint=auto --enable-wayland-ime --wayland-text-input-version=3` 解决。
5. **Handy 语音输入上屏兼容**：
   - 在 Wayland 下使用 `paste_method: "shift_insert"` 搭配 `wtype`，避免和普通粘贴键冲突。

---

## 七、日常维护与换机复现

### 1. 修改 `xremap` 规则后热重启
```bash
pkill -x xremap && setsid -f xremap --watch ~/.config/xremap/config.yml >/tmp/xremap.log 2>&1 </dev/null
```
### 2. 修改 Niri 配置后校验语法
```bash
niri validate
```
### 3. 新电脑一键复刻
```bash
git clone https://github.com/xing0325/chichu-niri.git
cd chichu-niri
./install.sh --all
```
*(完成后注销重登一次 Niri，使 `input` 组与英文 XDG 目录生效。)*
