# Logitech MX Master 4 × CachyOS × niri 适配文档与任务清单

> 本文件记录 `Logitech MX Master 4 for Mac` 在 CachyOS + niri + Noctalia 下的完整配置架构、日常用法、排障速查与后续待办任务。

---

## 1. 环境与硬件基线

- **鼠标型号**：`Logitech MX Master 4 for Mac`
- **连接方式**：蓝牙 BLE（`<鼠标蓝牙地址>`，HID ID：`0005:046D:B042`）
- **系统环境**：CachyOS Linux（`7.3.7-2-cachyos`）+ `niri 26.04` + `noctalia`
- **鼠标驱动/套件**：`juhradial-mx 0.4.5beta7-1`（通过官方 `PKGBUILD` 本地打包走 `pacman` 安装）

---

## 2. 当前架构说明（为什么这么配）

```text
MX Master 4 (event28 / hidraw5)
  ├── HID++ 控制通道 ──▶ juhradiald（电量、DPI、SmartShift、触觉反馈 0x19B0、Actions Ring、手势键）
  └── evdev 输入流 ──▶ JuhRadial Virtual Mouse (event31)
                          └──▶ niri-hwheel-daemon ──▶ Niri HWheel Mouse
                                  ├─ 纵向滚轮 / 移动 / 点击：原封不动透传（100% 不失效）
                                  └─ 横向滚轮：
                                       ├─ 🔒 锁定态：底层拦截，直接调用 niri 切列（绝不被应用截胡）
                                       └─ 🔓 解锁态：原封不动透传给应用（表格/画布原生横滚）
```

> **设计原因**：`niri 26.04` 存在上游 bug（#1584 / #3263），在 `config.kdl` 中无修饰键裸绑 `WheelScrollLeft/Right` 会吞掉无修饰键的纵向滚轮。通过独立轻量守护进程 `niri-hwheel-daemon` 在 uinput 层按锁状态拦截横向滚轮，既彻底绕开该 bug，又实现了「不卡窗口、可随时开锁/上锁」的体验。

---

## 3. 已完成清单（Done）

- [x] **安装 `juhradial-mx` 及其依赖**：含 `gtk4-layer-shell`、`python-pyqt6`、`qt6-svg`、`ydotool` 等，走 `pacman` 管理（卸载只需 `sudo pacman -R juhradial-mx`）
- [x] **修复蓝牙 HID 识别**：刷新蓝牙连接使设备识别为 `046D:B042`，开启电量、触觉反馈、SmartShift、DPI 与手势键接管，横向拇指滚轮保持 `divert=false`
- [x] **系统权限与内核模块**：
  - `/etc/modules-load.d/juhradial-uinput.conf`：开机加载 `uinput`
  - `/etc/udev/rules.d/70-niri-hwheel-uaccess.rules`：为 `JuhRadial Virtual Mouse` 授予 `uaccess` ACL
- [x] **部署横向滚轮桥接守护进程与滚动锁**：
  - 守护进程：`~/.local/bin/niri-hwheel-daemon`
  - 切锁脚本：`~/.local/bin/niri-wheel-lock`（状态文件：`~/.cache/niri-wheel-lock.state`）
  - 用户服务：`~/.config/systemd/user/niri-hwheel.service`（已启用自启）
- [x] **接入 niri 配置**：
  - `~/.config/niri/cfg/autostart.kdl`：加入 `spawn-at-startup "juhradial-mx"`
  - `~/.config/niri/cfg/keybinds.kdl`：绑定 `Mod + \`（`Win + \`）一键切换横向滚轮锁（避开 `Mod+Alt+L` 锁屏，保留 `Mod + 横滚` 兜底）
- [x] **调优横向滚轮切列手感**：冷却 `0.26s`、阈值 `240`、冷却期内丢弃惯性残余防止连跳
- [x] **第一个侧键绑定 Overview**：JuhRadial MX 中 `buttons.gesture`（滚轮下方最靠前的手势键）已绑定 `niri msg action toggle-overview`，前进/后退侧键保留原生

---

## 4. 待办任务（TODO）

- [ ] **Actions Ring 径向菜单本土化改造**（替换默认无效的 KDE 应用格子，文件：`~/.config/juhradial/config.json`）：
  - [ ] `New Note (kwrite)` → **横向滚轮锁**（`/home/chichu/.local/bin/niri-wheel-lock toggle`）
  - [ ] `Files (dolphin)` → **文件管理器**（`nautilus`）
  - [ ] `Screenshot (spectacle)` → **niri 截图**（`niri msg action screenshot`）
  - [ ] `Lock (loginctl lock-session)` → **Noctalia 锁屏**（`noctalia msg session lock`）
- [ ] **手感二次微调**：按实际体验调整横向滚轮的 `COOLDOWN_SEC` / `HI_RES_THRESHOLD` / `INVERT_SCROLL`
- [ ] **切锁触觉联动（可选）**：切换 🔒/🔓 时触发 MX Master 4 不同震动波形，盲操确认状态
- [ ] **状态栏指示器（可选）**：调研 Noctalia 是否支持挂载 `~/.local/bin/niri-wheel-lock status` 显示 🔒/↔️ 图标
- [ ] **Per-App Profiles（可选）**：在 `juhradial-settings` 中为常用软件（浏览器、编辑器、剪辑/设计工具）定制专属快捷键或 DPI

---

## 5. 日常操作与参数微调速查

### 快捷键与按键
| 操作 | 触发方式 | 说明 |
| --- | --- | --- |
| 切列（左右窗口） | 横向拇指滚轮 | 🔒 锁定态直接单手切列；🔓 解锁态按 `Win + 横滚` 兜底 |
| 切换滚动锁 🔒/🔓 | `Win + \`（`Mod+Backslash`） | 桌面弹 1.5s 通知；解锁后横滚透传给当前应用 |
| 打开 niri Overview | 滚轮下方第一个侧键（`gesture`） | 执行 `niri msg action toggle-overview` |
| 唤出 Actions Ring | 按住大拇指触觉压板（`thumb`） | 划向扇区松手触发，带触觉反馈 |
| 打开图形设置界面 | 启动器搜 `JuhRadial` 或终端 `juhradial-settings` | 配置 DPI、SmartShift、触觉、按键、轮盘 |

### 调整横向滚轮手感
编辑 `~/.local/bin/niri-hwheel-daemon` 顶部参数：
```python
COOLDOWN_SEC = 0.26        # 切列最小间隔（秒），嫌快调大、嫌慢调小
HI_RES_THRESHOLD = 240     # 触发所需滚动距离（120=1格，240=更稳重）
ACCUM_RESET_SEC = 0.25     # 停顿多久清零未触发的残余滚动
INVERT_SCROLL = False      # 方向反了改成 True
```
修改后生效：
```bash
systemctl --user restart niri-hwheel.service
```

---

## 6. 排障速查

1. **查看服务状态与日志**：
   ```bash
   systemctl --user status juhradialmx-daemon.service niri-hwheel.service ydotool.service
   journalctl --user -u juhradialmx-daemon.service -n 30 --no-pager
   journalctl --user -u niri-hwheel.service -n 30 --no-pager
   ```
2. **蓝牙重配对/唤醒后 `juhradiald` 认不到鼠标（`HID_ID` 变成 `0000:0000`）**：
   ```bash
   bluetoothctl disconnect <鼠标蓝牙地址> && sleep 2 && bluetoothctl connect <鼠标蓝牙地址>
   systemctl --user restart juhradialmx-daemon.service
   ```
3. **手动编辑 `~/.config/juhradial/config.json` 后热重载**（注意先关闭已打开的 `juhradial-settings` 窗口防覆盖）：
   ```bash
   busctl --user call org.kde.juhradialmx /org/kde/juhradialmx/Daemon org.kde.juhradialmx.Daemon ReloadConfig
   ```
4. **临时停用/恢复横向滚轮桥接**：
   ```bash
   systemctl --user stop niri-hwheel.service    # 停用（瞬间释放虚拟鼠标）
   systemctl --user start niri-hwheel.service   # 恢复
   ```
