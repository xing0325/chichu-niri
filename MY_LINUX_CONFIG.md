# 我的 CachyOS 配置手册

**2027-01-01 新加坡时间更新** · [换机恢复](RESTORE.md) · [12 月 13 日实测与收尾](LINUX_2026-12-13.md)

主力桌面改为 **GNOME**，通过 GDM 登录，保留 **niri+DMS**。GNOME 用 Super+Alt+L 锁屏，解锁待测。仅在 DMS 锁屏后，正视镜头，在空密码框按回车即可触发 Howdy。输入密码后提交直接验密码。Windows 固件直启仍停用，本次从 Limine 启动。Windows 在固件顺序中排第一。

CachyOS 于 12 月 5 日安装。路径中的 `~` 指当前用户家目录。配置、软件包记录和本次启动日志分别用来核对设置、安装与启动行为。

## 分层索引

按“谁负责这个行为”查找。系统层跟随机器，会话层跟随登录选择，习惯则描述希望各桌面都能做到的事。表中路径指实机，仓库按 [RESTORE.md](RESTORE.md) 的对应关系收录。原生职责与个人改动分列，便于判断迁移范围。

| 层 | 原生职责 | 本机选择与个人改动 | 配置入口与切换范围 |
| --- | --- | --- | --- |
| L0 硬件与引导 | 固件选启动项，驱动连接设备 | Limine 双系统、双显卡、OLED 内屏、MX Master 4、红外摄像头 | EFI、`/boot`、`/etc/udev/rules.d/`。随机器保留 |
| L1 系统 | CachyOS 提供内核、包管理、文件系统与系统服务 | Btrfs 子卷、Snapper、镜像、日志、合盖策略、Tailscale 和 UFW | `/etc/{fstab,snapper,pacman.d,systemd,ufw}`。各桌面共用 |
| L2 登录与认证 | GDM 展示登录页并选择会话，PAM 负责认证流程 | niri+DMS、GNOME 和 GNOME Classic。仅 DMS 锁屏接入 Howdy | `/etc/gdm/custom.conf`、`/usr/share/wayland-sessions/`、`/etc/pam.d/`。登录和锁屏分别核对 |
| L3 合成器 | Wayland 是显示协议，合成器管理屏幕、窗口、焦点与输入 | Niri 滚动平铺、GNOME 的 Mutter | `~/.config/niri/config.kdl` 引入 `cfg/` 下八个文件 |
| L4 桌面外壳 | 提供面板、启动器、通知、锁屏与空闲管理 | DMS、GNOME Shell 分会话加载 | `~/.config/dms/settings.json`。同一用户复用外壳时检查共享状态 |
| L5 会话服务与输入 | 用户服务连接设备、应用和桌面接口 | Fcitx5、WowType、xremap、JuhRadial、横滚脚本、PipeWire、Portal、Sunshine | `~/.config/systemd/user/`、`~/.config/autostart/`、`~/.config/xremap/`。按后端和启动条件拆分 |
| L6 应用与数据 | 应用自身的偏好、文件关联和用户目录 | Kitty、Alacritty、Fish、Zen、Spokenly、飞书、Obsidian、Steam、Karing、开发工具及英文目录 | `~/.config/mimeapps.list`、`~/.config/user-dirs.dirs`、应用配置和 `~/.local/bin/`。默认共用，桌面特例另记 |

例如锁屏属于 **L4**。Niri 的 `cfg/dms-keys.kdl` 将 Super+Alt+L 交给 `dms ipc call lock lock`。锁屏前的 OLED 动画独立运行，不能代替密码锁。人脸解锁涉及 L0 红外设备、L2 认证和 L4 锁屏入口。仅 DMS 使用专用 PAM 认证服务。

### DMS 人脸解锁（L0 → L2 → L4）

- 已安装 Howdy 3.0.2、CPU 版 python-dlib 20.1 和 OpenCV 5.1。以 AUR 配方在本机构建，未构建 CUDA 版，省略了与锁屏无关的 Polkit 服务覆盖文件。升级时复核这两项差异。
- `/etc/howdy/config.ini` 通过 `/dev/v4l/by-path/` 指向本机红外节点，换设备后需重新确认。成功和失败快照均关闭。原配置在 `/etc/howdy/config.ini.bak-initial`。
- **使用**。Super+Alt+L 锁屏，唤醒后正视摄像头，在空密码框按一次回车，或点提交。输入密码后按回车或点提交，直接验密码，不启动摄像头。刷脸失败可输入密码再提交。避免连续提交空密码。Howdy 便利性高，[项目说明](https://github.com/boltgolt/howdy#a-note-on-security)提醒照片也可能误通过。开机 GDM、GNOME、sudo 和系统授权未接入人脸。
- **实现与验证**。2026-12-13，`~/.config/dms/settings.json` 的 `lockPamPath` 指向 `/etc/pam.d/dms-face`。先检查登录限制与账号锁定，再用 `pam_howdy.so`，失败转系统密码。只给当前用户穿过模型目录及只读本人模板的 ACL，权限也适用于该账号运行的程序。未开放目录列表或写权限。DMS 配置校验及运行时读回通过，使用同一 Quickshell PamContext 验证正脸成功、超时出现密码提示。已用正常锁屏入口实测安全锁定、正脸通过、恢复桌面。未实测密码提交和合盖唤醒。
- **日常坐姿补录（12 月 13 日）**。保留旧模板，新增一组日常坐姿特征。原图仅在内存中处理，未保存照片。红外视频源为 640×360，识别按原配置缩放到 320 像素高。对照时先按 Howdy 的流程增强灰度图局部对比度，再判断亮度。留出的同轮画面新旧方案均通过，新增后匹配距离下降，未验证跨光线成功率或耗时改善。未放宽认证门槛。补录后 DMS 专用 PAM 接口实测通过，未再次锁屏。需要撤销本次补录时，用 Howdy 的 list 核对新增条目编号，再用 remove 仅移除该条。
- **暗光解锁（2026-12-14）**。L0 → L2 → L4，仅 DMS 锁屏使用。Howdy 根据整帧的暗区占比过滤画面。将 `/etc/howdy/config.ini` 中的 `dark_threshold` 从 60 调至 85，保留匹配标准 `certainty = 3.5`，继续关闭快照。两轮暗光测试中，原值会跳过全部画面，新值放行的画面均检出人脸。修改后通过 DMS 使用的 `dms-face` 接口完成一次身份匹配，未重新锁屏或验证其他光线。仅撤销这项调整时改回 60，修改前备份为 `/etc/howdy/config.ini.bak-20261214-dark60`。
- **按提交内容分流（2026-12-14，L4 → L2，刷脸关联 L0）**。仅当前用户的 niri+DMS。原版 DMS 每次提交均启动同一认证服务。用户服务覆盖文件 `~/.config/systemd/user/dms.service.d/lock-routing.conf` 通过 `~/.local/lib/dms-lock/start` 启动 DMS 2.1.2 的本地界面副本。认证分流仅修改 `ui/Modules/Lock/Pam.qml`，差异保存在同目录树根的 `routing.patch`。选中 `/etc/pam.d/dms-face` 时，每次开始认证先判断输入长度。非空（含空格）走 `/etc/pam.d/system-local-login`，空框沿用人脸服务。系统登录规则未改。
- **验证与升级**。隔离运行修改后的锁屏组件，非空测试进入系统密码提示后中止，空框通过 Howdy。重启用户服务后进程路径、加载日志和锁屏状态查询正常。未提交真实密码或实测改动后的整屏锁定。启动脚本用 `version.sha256` 核对 DMS 程序，升级后若文件变化，下次启动会回到原版界面，输入密码也可能启动摄像头。需对新版复核补丁。同时撤销分流和锁后关屏补丁时，在解锁状态移走上述覆盖文件，运行 `systemctl --user daemon-reload` 和 `systemctl --user restart dms`。
- **回退**。在 DMS 锁屏设置将 PAM 来源恢复自动，确认 `dms ipc call settings get lockPamPath` 为空，移除专用服务文件，用管理员权限执行 `setfacl --restore=/root/pre-dms-only-20261213/howdy.acl` 复原模板权限。个人模板、设备详情和日志仅存本机。

## 习惯对照表

下表列的是目标操作和已写入的配置。当前已登录 GNOME，各项习惯仍需逐项验收。隔离测试范围见下节。详细键位见[日常键鼠操作](#日常键鼠操作)。

| 习惯与验收动作 | 层与范围 | niri+DMS | GNOME |
| --- | --- | --- | --- |
| Codex 默认旁观，可指定前台 | L6 → L5/L4/L3 · 当前用户 | 嵌套 Niri 已测自动移到空工作区，保留原焦点。前台 Niri IPC | 旁观窗口与演示已测，工作区 9 自动归位待本人启用 Auto Move Windows。前台 Portal 待验 |
| 左 Alt 复制粘贴，终端 Ctrl+C 仍可中断 | L5 → L6 分别适配 | xremap 按窗口分流，Alacritty 与 Obsidian 有例外 | Kitty 左 Alt+C 转 Ctrl+Shift+C，左 Alt+V 图片转 Ctrl+V，文本转 Ctrl+Shift+V。隔离测试通过，实键待测 |
| 轻按 CapsLock 切中英，Shift 组合切大写 | L5 共用输入法 | xremap + Fcitx5 / WowType | Fcitx5 + Kimpanel，用户 IBus 会话单元已屏蔽 |
| 右 Alt 按住说话，松开上屏 | L5 → L6 分别适配 | F14 → Spokenly 包装器 | F14，XDG 自启，XWayland 启动通过，语音回填待测 |
| CapsLock + S/W/F 截图，加 Shift 才存档 | L5 → L3 分别适配 | Niri 截图命令与 `niri-stolenshot` | F15–F20 交给 desk-habits 扩展 |
| Super + Enter / Space / E 启动常用工具 | L3 → L4/L6 分别适配 | Alacritty、Spotlight、Nautilus | Kitty（Choose Life）、活动总览、主目录 |
| 选壁纸 | L4 ← L6，分桌面 | DMS 的 Super+Shift+Enter，或 `choose-life-niri wall 07`，编号 00 到 13 | Super 搜 Choose Life，00 回铁路图，图库在隔离会话实测 |
| Super + H/J/K/L 移焦点，数字切工作区 | L3 桌面专属 | Niri 按列与窗口移动 | 扩展按几何位置聚焦，9 个固定工作区，Tab 返回 |
| 触控板单指按左键、双指按右键、三指按中键 | L0 → L3 分会话 | `clickfinger` 已加载，关闭轻点，按压待测 | `click-method` 读回 `fingers`，按压待测 |
| 鼠标手势开总览，横滚可切换用途 | L5 → L3 分别适配 | JuhRadial 与 niri-hwheel 切列，高精度横滚累计到 270 触发 | 搜索总览，原生横滚 |
| 键盘保持低亮静态蓝 | L1 → L0，整机 | 共用 ASense，切换会话未测 | 已下发，见[键盘背光](#键盘背光) |
| 查看双风扇和切换自动、全速 | L4 → L6 → L1 → L0，系统服务共用 | 顶栏风扇或 Super+S → 风扇，面板和状态同步已验证 | 同一账号可用 ASense 和 chichu-fan，GNOME 会话未测，无专用插件 |
| Fn + F5 / F6 调暗、调亮内屏 | L3 → L0，L4 显示亮度 | Niri 指定 intel_backlight，每次 5%，锁屏时也可用 | 未测 |
| Super + Alt + L 锁屏，闲置后关屏 | L3 → L4，合盖另属 L1 | 闲置 150 秒播放 OLED 动画，300 秒 DMS 锁屏，锁后无输入 30 秒关屏，空框提交刷脸，填密码提交只验密码 | GNOME Shell 配合 GDM，待实测 |
| Codex 浏览器与桌面操作 | L6 → L5/L3，当前用户 | 独立 Chromium 优先，登录态用 Zen，桌面用嵌套 Niri 和原生 IPC，见下文 | 浏览器配置共用，未实测。Niri IPC 不适用，未启用 Portal 控制 |
| 默认浏览器与文件目录保持一致 | L6 共用 | Zen 与 XDG 目录，Super+B 单独开 Firefox | 共用 |
| 共享屏幕、远程串流 | L1 → L5 分别适配 | Tailscale、Niri 使用 GNOME 和 GTK Portal、Sunshine。系统整屏采集见下，会议端到端待测 | GNOME Portal，腾讯会议待测。局域网投屏已验本机页面，安卓大屏遥控已验终端与窗口启动，Moonlight 从应用菜单「玉林市井投屏」按次解锁，用「退出玉林市井投屏」结束 |
| 登录后启动 Karing | L5 → L6，依赖 L4 | 已验证登录自启 | 独立 karing-gnome.service 已启用，已有实例跳过，冷启动待测 |

## 切换桌面

2026-12-13 GDM 已接管，保留 SDDM。保存工作后注销。点选用户，输入密码前点右下角齿轮，选下表中的名称再登录。锁屏解锁仍回原会话。现在主用 **GNOME**。GNOME Classic 共用 GNOME Shell，按 `/usr/share/gnome-shell/modes/classic.json` 启用应用菜单、位置菜单、底部窗口列表和浅色外观。GDM 登录页的 logo 设置指向 `/usr/share/icons/cachyos.svg`。

| 登录项 | 启动与配置 | 检查结果 |
| --- | --- | --- |
| niri+DMS | `/usr/local/bin/niri-dms-session` 设置 `NIRI_CONFIG` 和 `CHICHU_DMS=1`。`~/.config/niri/dms.kdl` 引用 `cfg/dms-keys.kdl`，其他布局与输入文件共用 | Dux Modular Shell 2.1.2。入口文件 `/usr/share/wayland-sessions/niri-dms.desktop` 保持原标识，名称改为 niri+DMS。改名前已通过 GDM 登录，现保留作切换入口。配置校验通过，隔离 Niri 里 Spotlight 响应，锁屏状态可读 |
| GNOME | GNOME Shell 51.2 + Mutter，键位由 GSettings 管理，用户扩展位于 `~/.local/share/gnome-shell/extensions/` | 12 月 22 日真实会话中 xremap、desk-habits、Kimpanel、WowType 四个扩展活动，GNOME Portal 和改键服务运行。此前虚拟显示器全屏截图已落盘，Codex 登录超时待复核，锁屏待测。12 月 28 日新增搜索框焦点补丁，见 [GNOME 搜索框补丁](#gnome-搜索框补丁) |

- **外壳隔离**。DMS 由 `niri.service.wants/dms.service` 启动，`~/.config/systemd/user/dms.service.d/desktop.conf` 要求 `XDG_CURRENT_DESKTOP=niri`。DMS 的 `~/.config/dms/settings.json` 关闭跨应用配色模板。Quickshell 构建与运行时 Qt 补丁版本不同，OLED 动画已实测。
- **输入与鼠标**。Niri 沿用 `xremap.service`。GNOME 使用 `desktop-remap@gnome.service`，引用 `~/.config/xremap/gnome.yml`。GNOME 从 `~/.config/autostart/desktop-remap.desktop` 启动改键，XKB 选项 `fkeys:basic_13-24` 保留 F14–F20 功能键。JuhRadial 手势交给 `~/.local/bin/desktop-overview`，横滚切列服务只随 Niri 启动。没有修改鼠标固件。单独核对游戏配置、图片粘贴、右 Alt 上屏和输入法候选框。
- **锁屏与电源**。DMS 配置为 300 秒锁定、330 秒关屏，电池模式 900 秒挂起。GNOME 空闲 300 秒关屏，接电不自动挂起。150 秒 OLED 屏保仅在 niri+DMS。GDM 包的密码入口在 `/usr/lib/pam.d/gdm-password`。DMS 已实测手动锁屏和刷脸返回桌面。密码提交、合盖唤醒及 GNOME 锁屏待测。
- **精简入口（12 月 13 日）**。将 `/usr/share/wayland-sessions/niri.desktop` 改为 `niri.desktop.disabled`，`/etc/pacman.d/hooks/99-niri-dms-session.hook` 在安装或升级 Niri 后重复此操作，升级待测。GLib 解析仅有 niri+DMS、GNOME 和 GNOME Classic，待下次登录核对菜单。回退移除该钩子，恢复原文件名。登录项备份在 `/root/pre-dms-only-20261213/`。
- **退役 Hyprland**。移除 hyprland、hyprland-guiutils、hypridle、hyprlock 和 xdg-desktop-portal-hyprland。Omarchy、Hyprland 配置、专属脚本和改键后端移到 `~/.local/state/dms-only-20261213/`，保留共用 Quickshell。回退可从 `~/ai-dojo/caogao/desks/pkgs/` 重装上述包并按相对路径恢复归档配置和脚本，重载用户单元。卸载前系统快照 65。GNOME 的 Codex 登录超时待查。
- **复核与回退**。登录后运行 `echo "$XDG_CURRENT_DESKTOP"`、`systemctl --user is-active dms dms-screensaver` 和 `systemctl --user --failed`。检查输入、截图、锁屏、Portal 选屏及串流。配置备份在 `~/ai-dojo/caogao/desks/backup/`，按需恢复对应文件或 GNOME 键值。恢复原 GNOME 输入后端可执行 `systemctl --user unmask org.freedesktop.IBus.session.GNOME.service` 后注销。系统快照不覆盖独立的家目录。
- **Noctalia 退役（12 月 13 日）**。已卸载 `noctalia`、`cachyos-niri-noctalia`，保留 `/etc/dconf/profile/user` 和 `/etc/dconf/db/local.d/00-cachyos.conf` 的共用主题配置，现由本机维护。原包、新用户模板和雪山锁屏配置见 `~/.local/state/pre-dms-20261213/` 的包及用户备份。回退时先停用动画服务，移开这两个 dconf 文件并备份，使用 pacman -U 安装备份包，移开 config.kdl 链接，按原相对路径恢复 Niri、外壳、用户单元和 OLED 脚本，重新加载并启用 noctalia.service，按精简入口说明恢复普通 Niri，注销后选 Niri。卸载前系统快照 63，不含家目录。
- **回退登录管理器**。在终端或用 Ctrl+Alt+F3 登录文本控制台，执行 `sudo systemctl enable --force sddm.service`，保存工作后重启。回到 SDDM 后选 niri+DMS。GNOME 原生锁屏依赖 GDM。

## 系统与桌面

| 项目 | 当前配置与路径 |
| --- | --- |
| 系统与显卡 | CachyOS，当前内核 `7.3.7-2-cachyos`，另装 `6.18.66-2` LTS。Intel 核显连接 2560×1600、240 Hz 内屏，另有 RTX 5060 Laptop 供游戏、语音推理和串流使用。16 GB 内存，约 15 GB zram 交换空间。 |
| 引导与分区 | Limine 与 Windows 双系统。CachyOS 用独立 `/boot`，`/etc/fstab` 中 Btrfs 的 `@` 挂载为 `/`，`@home` 挂载为 `/home`，日志、缓存等也有独立子卷。12 月 13 日从 Limine 启动后发现 Windows Boot Manager 再次排第一。已用 `/usr/bin/efibootmgr -o` 恢复 Limine 第一、Windows 第二，随后停用 Windows 固件直启，其余顺序不变。12 月 22 日复核，Windows 再次排第一但仍停用，本次从 Limine 启动，改序来源未知。 |
| 系统快照 | `/etc/snapper/configs/root` 管理 `/` 快照，定时创建关闭，Pacman 安装前后钩子仍生成快照。桌面包、附加依赖和 GDM 安装后分别生成快照 `58`、`60` 和 `62`。卸载 Noctalia 和 Hyprland 前后分别生成 `63/64` 和 `65/66`。独立家目录需另留备份。 |
| 桌面 | GDM 已启动本次会话。当前为 GNOME。切回 Niri `26.04` + DMS 时读取 `~/.config/niri/dms.kdl`。`~/.config/niri/config.kdl` 引入 `cfg/` 的八个文件。`input.kdl` 启用自然滚动、Num Lock、焦点跟随鼠标以及工作区往返，`tap` 被注释，触控板按下才点击，按手指数区分左右键和中键。`layout.kdl` 设置 16 像素间距，`rules.kdl` 管理窗口圆角、Steam 浮窗和屏保。 |
| GNOME 壁纸 | 2026-12-22，L4 ← L6。深浅色常驻 00 铁路图 `~/Pictures/Wallpapers/trainspotting-grey-red.png`，保留 zoom，不轮播。见下节。 |
| 会话服务 | `~/.config/systemd/user/` 管理 DMS、OLED 动画、xremap、鼠标横滚和 Sunshine。旧 Noctalia 启动器的应用分组设置已随外壳归档。 |
| 终端与默认应用 | GNOME 用 Kitty，Niri 用 Alacritty，共用 Fish。登录 shell 是 `/bin/fish`，`~/.config/fish/config.fish` 载入 CachyOS 配置，Alacritty 欢迎页在 `~/.config/fastfetch/`，Kitty 欢迎页在 `~/.config/kitty/`。`~/.config/fontconfig/fonts.conf` 为等宽字体优先补齐简体中文和 Emoji。Zen 是系统默认浏览器（`~/.config/mimeapps.list`），`Super+B` 仍单独打开 Firefox。文件管理器用 Nautilus。 |
| 音频与桌面接口 | 本次启动日志有 PipeWire、PipeWire Pulse、WirePlumber 和 XDG Desktop Portal。`/usr/share/xdg-desktop-portal/niri-portals.conf` 指定 Niri 会话使用的后端。Fcitx5 软件包提供 XWayland 登录脚本和桌面自启项。 |

### GNOME 搜索框补丁

2026-12-28，L4 ← L5，当前用户 GNOME。

- **现象。** 按 Super 搜索时，字母能输入，退格和回车没反应，一旦出现会持续到注销。
- **原因。** GNOME 51 的上游问题（[mutter#5335](https://gitlab.gnome.org/GNOME/mutter/-/issues/5335)、[mutter#5094](https://gitlab.gnome.org/GNOME/mutter/-/issues/5094)）。输入法还有未上屏内容时搜索框失焦，它会误以为自己仍有焦点，之后拿不到真正的键盘焦点。与本机改键和扩展无关。
- **处理。** `~/.local/share/gnome-shell/extensions/search-focus-fix@local/` 只在检测到这种状态时复位焦点，已加入 enabled-extensions。
- **验证。** 两个隔离的无界面 GNOME Shell 51.2 对照：不装扩展时退格和回车失效，装上后恢复。主会话待注销重登，用 `gnome-extensions info search-focus-fix@local` 核对 ACTIVE。
- **回退。** 这是临时补救，上游修复 [mutter!5557](https://gitlab.gnome.org/GNOME/mutter/-/merge_requests/5557) 截至当日未合并。合并并升级后运行 `gnome-extensions disable search-focus-fix@local`，再删除该目录。

### Choose Life

2026-12-22，主层 L4，关联 L3/L5/L6，仅普通 GNOME，niri 见 [Choose Life · niri](#choose-life--niri)。项目在 `~/ai-dojo/choose-life/`。按 Super 搜 Choose Life，入口为 `~/.local/share/applications/choose-life.desktop`。00 铁路原图为默认，07 台球桌保留。01–13 全部为局部留色电影剧照，撤下摆拍海报，只手动切换。两套配色分别为褪色橙与暗红，默认橙。GNOME 背景的 `picture-uri` 和 `picture-uri-dark` 已回读。DMS 从自己的 SessionData 选图。共享 GTK、字体和应用默认配置未改。

- **输入法。** `~/.local/share/gnome-shell/extensions/kimpanel@kde.org/user.css` 为当前会话提供褪色橙，原 stylesheet.css 未改。Kimpanel 已重新启用，WowType 活动。重登后 GNOME 专属扩展目录里的 `orange.css`、`red.css` 调整 Kimpanel 候选栏、WowType 网格和语音条底色。语音波形和麦克风仍由 WowType 自绘。隔离会话用模拟候选词实看两种高亮，未测试语音、展开面板和当前主会话输入。Fcitx5 共用皮肤未改。
- **锁屏（L4 ← L3）。** 桌面仍是 00。扩展 v2 的 `lock.js` 在普通 GNOME 的 unlock-dialog 模式只装饰原生背景，使用 `~/ai-dojo/choose-life/wallpapers/selective-color/13-television.jpg`，模糊半径由 90 调为 16（随 Shell 缩放），亮度由 0.65 调为 0.74。时钟、通知、验证和 GDM 登录页保持原样。隔离 Shell 原生解锁界面实例中实看背景及移除效果，主会话待重登，未实际锁定或解锁。
- **外壳。** `~/.local/share/gnome-shell/extensions/choose-life@local/` 通过 CSS 调整原生顶栏、工作区指示器、总览和快捷设置的颜色。实机已加入 enabled-extensions，当前 Shell 仍只有原四个扩展活动。下次正常登录后用 `gnome-extensions info choose-life@local` 核对 ACTIVE。沿用原有动画和 9 个固定工作区，动态工作区原为关闭。
- **验证。** 内屏 2560×1600，约 133%。独立 GNOME Shell 51.2 会话中扩展 ACTIVE，实看两种配色、空桌面、总览、快捷设置、Nautilus、Kitty 和图库。隔离设置库重复应用和回滚一致。Niri 和 DMS 配置摘要未变，Niri 校验通过。未重登、未测锁屏、物理外屏和真实 Niri 会话。
- **回退。** 在 GNOME 运行 `~/ai-dojo/choose-life/choose-life rollback` 恢复项目接管的背景、终端命令与 GNOME 终端选择，移出扩展和两个启动器，还原未另行修改的 GNOME 改键文件并移出项目的 Kimpanel 样式。保留项目及其 backups 目录。重新应用用同一路径加 `apply`。

### Choose Life · niri

2026-12-28，主层 L4，关联 L3/L5/L6，当前用户 niri+DMS。文件在 `~/ai-dojo/choose-life/niri/`，命令 `~/.local/bin/choose-life-niri` 链接到其中的 `look`。

- **开关。** `choose-life-niri on` 换上，`off` 换回，`status` 查看，`wall 07` 换剧照。全程热更新，不重启 DMS，锁屏时也能切换。
- **Niri（L3）。** `~/.config/niri/dms.kdl` 末尾多一行 `include optional=true`，引入项目的 `look.kdl`，覆盖焦点框、阴影、圆角（20 改 14）、标签条、总览底色和切换器高亮。`cfg/` 下八个文件未改，键位、动画、输入和间距不变。项目文件缺失时 niri 会跳过这行，仍能登录。
- **DMS（L4）。** 插件 `~/.config/dms/plugins/ChooseLife` 链接到项目 `niri/plugin`，提供景深时钟（层名 `choose-life:desk`）和总览发车牌（`choose-life:board`）。`settings.json` 只改 `niri/dms.json` 列出的键，包括自定义主题、字体、经典样式、锁屏第 13 张和顶栏组件。顶栏撤下启动器按钮、天气、CPU、内存，保留托盘、剪贴板、风扇、通知、电池和控制中心。DMS 本地界面副本和锁屏认证未改。
- **终端与候选框（L6、L5）。** `~/.config/alacritty/alacritty.toml` 去掉原配色，引入项目 `niri/alacritty.toml`，70% 不透明度加模糊，欢迎页同 GNOME。Fcitx5 皮肤由 glacier-salt 改为 `choose-life`，GNOME 用 Kimpanel，不受影响。
- **验证。** 隔离 Niri 26.04 + DMS 2.1.2 实看空桌面、平铺、总览、启动器、控制中心、通知、电源菜单、锁屏、14 张剧照和 WowType 候选框。开关往返后配置与原件一致，仅插件设置多一条停用记录。实机已切换，插件加载，锁屏已目视。实机桌面、外接显示器和重新登录待看。
- **回退。** `choose-life-niri off`。原配置整份在 `~/ai-dojo/choose-life/backups/niri/original/`。移动项目前先 off。

### 双桌面终端

- **启动（2026-12-22，L4 → L5 → L6，当前用户）。** GNOME 的 GSettings 自定义键 `/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/desk-terminal/` 绑定 Super+Enter，命令为 `~/ai-dojo/choose-life/scripts/terminal`（实际存绝对路径）。它给 Kitty 追加独立配色和 Fish 欢迎函数，使用项目 `profiles/greeting.fish`、`profiles/choose.txt` 的双色 ASCII「Choose life.」和 Fastfetch，不显示图片。窄窗口只用普通字样。应用菜单选 Kitty — Choose Life。直接运行 kitty 仍使用下述默认外观。Niri 的 `~/.config/niri/cfg/dms-keys.kdl` 仍直接启动 Alacritty。已用 Pacman 安装 `xdg-terminal-exec`，支持该入口的应用按 `~/.config/gnome-xdg-terminals.list` 和 `~/.config/niri-xdg-terminals.list` 分别选 choose-life-kitty.desktop 和 Alacritty.desktop。Nautilus 本地目录右键可用「脚本 → 在此打开终端」，对应 `~/.local/share/nautilus/scripts/在此打开终端`。指定程序的独立入口如 Yazi 继续用 Kitty。
- **GNOME 终端（2026-12-22，L6 ← L5/L4）。** Choose Life 的 `profiles/{orange,red}.conf` 使用 #151515、70% 不透明度、background_blur 6。Mutter 支持背景模糊，实际半径由合成器决定。仅新开的专属窗口生效。GNOME 全部 Kitty 窗口由 `~/.config/xremap/gnome.yml` 把左 Alt+V 交给 `~/ai-dojo/choose-life/scripts/kitty-paste`，按键时只查格式和窗口类。图片经 ydotool 发送 Ctrl+V，文本发送 Ctrl+Shift+V，保留 Ctrl+C 中断。图片需要前台程序支持。实机服务已热重载。独立 GNOME 会话用测试图和文字验证分流，模拟键盘替代 ydotool，物理键待测。原件见项目 `backups/lock/gnome.yml`。
- **共用设置（L6，当前用户）。** 两个终端都用 Fish。Kitty 的 `~/.config/kitty/from-alacritty.py` 只从 `~/.config/alacritty/alacritty.toml` 读取字体、字号和窗口尺寸，当前为 MesloLGS Nerd Font Mono 12、100×30。Alacritty 原为 Nord、80% 不透明度和红牛图案，2026-12-28 起由 [Choose Life · niri](#choose-life--niri) 接管外观，off 后恢复。其 `~/.config/fastfetch/config.jsonc` 继续由同目录 desktop-logo 分派桌面文字。
- **Kitty 专属外观（L6，按应用）。** `~/.config/kitty/kitty.conf` 加载同目录 trainspotting.conf，使用《猜火车》橙黑配色、暖白正文、橙色选区和编号标签。背景不透明，内边距 12 点。`~/.config/fish/config.fish` 只在 Kitty 的交互式 Fish 中加载 `~/.config/kitty/choose-life.fish`，调整 Pure 提示符，用 kitten icat 显示 choose-life.png，再由 Fastfetch 读取 credits.jsonc。横幅源为同目录 choose-life.svg。小于 55 列或 18 行时用文字代替。新开窗口或标签页显示，不覆盖正常命令输出。
- **验证和回退。** 两个桌面标识分别选中正确的终端，隔离 Mutter 下 Kitty 的图像命令和欢迎函数均返回成功，Alacritty 仍调用原欢迎函数。GNOME 键位已回读，Niri 配置校验通过，文件管理器菜单待实测。恢复 Kitty 的 Nord 方案可从 `~/.local/state/terminal-20261222/before-trainspotting/` 恢复 kitty.conf、from-alacritty.py 和 Fish 的 config.fish。恢复更早的单终端配置可将 GNOME 自定义键命令改回 alacritty，从上一级备份目录恢复 Alacritty 与 Fastfetch 原文件，移走新增的 Kitty 配置、图案脚本、两份终端选择文件和 Nautilus 脚本。按需卸载 xdg-terminal-exec。

## 日常键鼠操作

下表以 niri+DMS 为基准。其他桌面的差异见习惯对照表。

| 操作 | 功能 |
| --- | --- |
| 轻按 `CapsLock` / 加 `Shift` | 切中英 / 切大写锁定。轻按判定阈值 300 ms。 |
| `CapsLock+S/W/F` | 框选 / 当前窗口 / 全屏截图，只进剪贴板。加 `Shift` 用 `~/.local/bin/niri-stolenshot` 同时保存到 `~/stolenshots/`，同秒文件自动避开重名。 |
| 左 `Alt+C/V/X/A/Z`、左 `Alt+Shift+Z` | 普通应用的复制、粘贴、剪切、全选、撤销、重做。Alacritty 原生绑定 Alt+C/V，xremap 对左 Alt+V 按剪贴板类型分流，物理 Ctrl+C 仍是中断。Obsidian 窗口内左 Alt 映射为 Ctrl，覆盖画板里的组合键。 |
| 按住右 `Alt` | 经 xremap 映射为 `F14`，供 Spokenly 按住说话，松开转写，轻点有 120 ms 误触过滤。 |
| `Super+Enter` / `Super+Space` / `Super+E` | 打开 Alacritty / DMS Spotlight 启动器 / Nautilus。 |
| `Super+O`、`Super+H/J/K/L`、`Super+1…9` | 打开总览、在窗口与列间移动焦点、切工作区。`Super+Tab` 返回上个工作区。 |
| `Fn+F5` / `Fn+F6` | 2026-12-16，当前用户 niri+DMS。内屏 eDP-1 接 Intel，默认 brightnessctl 选到未接内屏的 nvidia_0。`~/.config/niri/cfg/dms-keys.kdl` 的两个亮度键显式用 `brightnessctl -d intel_backlight set`，分别传 `5%-` 和 `+5%`。若切换独显直连需复核设备。 |
| `Super+Alt+L` / `Super+Shift+P` | 锁屏 / 立即关屏。 |
| MX Master 4 手势键 / 拇指键 | 打开 Niri 总览 / 打开 JuhRadial 径向轮盘。包含 SmartShift、触觉反馈和 DPI 档位。 |
| `Super+\` | 切换鼠标横滚在「切 Niri 的列」和「应用原生横滚」之间的用法。切列时，`~/.local/bin/niri-hwheel-daemon` 的高精度横滚阈值为 270，切换间隔至少 0.26 秒。纵向滚动继续传给应用。 |

## 输入、语音与外设配置

- **中文。** `~/.config/fcitx5/profile` 的默认输入法是 WowType，配 `keyboard-us`，候选皮肤为 `choose-life`（2026-12-28 前为自定义 `glacier-salt`）。已卸载雾凇拼音、Fcitx5 的 Rime 插件及旧语音工具 Handy，保留个人数据。`~/.config/feishu-flags.conf` 启用 Electron 的 Wayland 输入法接口。 12 月 28 日在 `~/.config/fcitx5/conf/wowtype.conf` 打开模糊音，只开 in=ing 一组：打 `weixing` 也能出「微信」，代价是引用、紧急、卫星等词会让位给更常用的近音词，退到第二位。可在 WowType 设置里关闭。
- **改键。** `~/.config/xremap/config.yml` 根据 Niri 当前窗口区分终端、Obsidian 和通用快捷键。`xremap.service` 跟随 Niri 用户会话，监听配置和设备变化，跳过 Spokenly、ydotool 虚拟键盘。Niri 的 `cfg/misc.kdl` 设置 `screenshot-path null`，截图快捷键才按需落盘，DMS 提供 `dms ipc call clipboard toggle` 剪贴板面板。
- **语音。** Spokenly `1.5.10` AppImage 位于 `~/.local/opt/spokenly/`。应用菜单入口调用 `~/.local/bin/spokenly`，包装层设置 Wayland 悬浮层、本地 Whisper 的 NVIDIA Vulkan 设备、被动输入监听、粘贴兼容和提示处理。自启项和应用菜单均调用包装器。Spokenly 会重新生成 URL 处理器，当前协议默认入口已选为调用包装器的 spokenly.desktop。迁移前配置的备份保存在 `~/.local/share/` 的 `input-migration-backup-2026-12-07` 和 `spokenly-niri-fix-backup-2026-12-07`。
- **GNOME 语音（2026-12-22，L5 → L6）。** `~/.config/autostart/Spokenly.desktop` 自启时因 Mutter 缺少 wlr-layer-shell 退出。`~/.local/bin/spokenly` 现仅在 GNOME 用 XWayland 兼容层，经原自启单元启动成功。`~/.local/opt/spokenly/bin/wtype` 在 GNOME 用 xremap 的 WMClass 查询窗口类别，再调用 ydotool。已模拟验证终端 Ctrl+Shift+V、普通应用 Ctrl+V、无焦点和自身跳过。未录音或实际粘贴。Niri 保留 Wayland 和原粘贴逻辑。退出应用后从 `~/.local/state/gnome-adapt-20261222/` 恢复同名文件可回退。
- **Spokenly 断开设备后空转（2026-12-22，L6 ← L5，当前用户，仅经包装器启动的 Spokenly）。** 本机 `~/.local/lib/spokenly-evdev-passive.c` 编译为同目录 `libspokenly-evdev-passive.so`。输入设备断开返回 ENODEV 时，从进程的 epoll 事件监听集合移除该设备，避免重复唤醒。文件描述符仍由应用持有，重启可释放。Niri 下通过 `app-Spokenly@autostart.service` 重启验证，四次虚拟设备断开后 CPU 采样低于 1%，xremap 仍在监听，F14 注册成功。未实测语音上屏。源文件和库仅在本机更新。回退时退出 Spokenly，将 `~/.local/state/spokenly-fix-20261222/` 内原版源文件与库复制回 `~/.local/lib/`，再从应用菜单启动。
- **悬停聚焦。** `~/.config/niri/cfg/input.kdl` 使用 `focus-follows-mouse max-scroll-amount="0%"`。只有聚焦无需横向滚动时，鼠标移入才会切换平铺窗口。露出一部分但需滚动的列也要主动切换，可用 `Super+H/L` 或点击可见部分。`cfg/misc.kdl` 已有 `prefer-no-csd`，应用仍可能保留超出可见边框的缩放感应区。实测 Zen 左缘跳列符合这一机制，未直接测量其输入区域。
- **鼠标。** `~/.config/juhradial/config.json` 和 `profiles.json` 管理 MX Master 4。`juhradialmx-daemon.service` 先处理设备，`niri-hwheel.service` 再调用 `~/.local/bin/niri-hwheel-daemon` 转发滚轮事件。`/etc/udev/rules.d/` 和 `/etc/modules-load.d/` 有虚拟输入设备的权限和加载配置。本机 `profiles.json` 的 `steam_app_814380` 按前台窗口切换《只狼》键位，手势、前进、后退和拇指键分别发 J、K、L、U。仓库的同名配置尚无这一条。
- **退出游戏后仍输出字母（L5 ← L3/L6，Niri）。** 桌面上手势键应打开总览，侧键前进、后退，拇指键打开轮盘。若游戏已退出但手势日志仍为 `kind=shortcut`，可先执行 `systemctl --user stop niri-hwheel`，再用 `systemctl --user restart juhradialmx-daemon`，等日志出现 `Device grabbed` 后执行 `systemctl --user start niri-hwheel`。单独重启鼠标服务可能遇到设备占用。用 `journalctl --user -u niri-hwheel -n 3` 核对已接到 `JuhRadial Virtual Mouse`。

## 电源、远程与应用

### 键盘背光

**2026-12-22 · L1 → L0，整机共用**。内置键盘 9 区统一用静态蓝 `#286AFF`，亮度 15%，顶盖灯和原有熄灯策略不变。通过 `/run/asense-control.sock` 向 ASense 发送全局颜色，服务使用 `/var/lib/asense/enek5130.json` 缓存灯效。GNOME 下服务确认已下发，控制器不支持回读。实际观感、重启及唤醒后恢复待验。可在 ASense 中重新选择动态灯效，原参数未知。

### 风扇控制

**2026-12-16 当前状态 · L1 → L0 整机，L6 当前用户共用，L4 仅 niri+DMS**。双风扇默认按固件自动策略运行。顶栏显示较高转速（RPM，每分钟转数），点击或用 Super+S → 风扇可看两路温度、转速及模式，右键顶栏图标打开中文 ASense。全速会持续，结束后点自动或运行 `chichu-fan auto`。风扇按钮不改变桌面电源偏好。ASense 显示的“均衡”不能确认整机档位，内核读取当前档位仍返回不支持。

- **系统层**。本地构建的 [ASense 0.4.0](https://github.com/fladirm/asense/tree/3860157ce1f2b7a5148dd7d0966d68470dba2e82) 由 pacman 管理。DKMS 在内核更新时重编第三方驱动，主内核和 LTS 均已安装 `asense_rgb`，WMI 设备别名匹配。内核自带 `acer_wmi` 通过 `/etc/modprobe.d/acer-wmi-predator.conf` 加载 `predator_v4=1`，实机读回 Y。`asense.socket` 已启用，通过仅指定用户可用的 `/run/asense-control.sock` 按需启动 `asense.service`。本地软件包升级需另行维护。
- **用户入口**。`~/.config/asense/ui-locale` 选简体中文。`~/.local/bin/chichu-fan` 和 `~/.config/dms/plugins/ChichuFan` 链接至 `~/ai-dojo/awsome-chichu-CachyOS/chichu-fan/` 下的脚本和插件目录。脚本支持 `status`、`auto`、`max`、`toggle`、`watch`、`gui`。DMS 通过 `~/.config/dms/plugin_settings.json` 启用 chichuFan，`~/.config/dms/settings.json` 放置顶栏及控制中心组件。两个入口共享监控，约 4 秒刷新转速。项目源文件在本机，公开仓库只记录用法。
- **验证与回退**。niri+DMS 实测中文窗口、顶栏弹窗、控制中心详情、命令切换全速和回到自动，DMS 同步显示全速。未实按面板调速按钮，重启、睡眠恢复和 LTS 启动待验。先切回自动，移除两处组件，将运行中应用恢复至 7 列，再禁用插件。原设置和本地安装包在 `~/.local/state/chichu-fan/20261216/`。完整撤销见 `~/ai-dojo/awsome-chichu-CachyOS/chichu-fan/README.md`，卸载 asense 后移走上面的驱动参数文件并重启。

**2026-12-18 标定 · L1 → L0 整机，关联 L6 和 L4**。用 ASense 临时测试风扇，插电桌面低负载首轮自动约 1650 RPM，手动 20% 约 2260 RPM，100% 和全速约 4800–4900 RPM。交叉设定确认两路能独立调整，百分比不能直接换算固定转速。电池测试只完成自动及 40%、30%，接电后已重新分组。插电复测在 CPU 升至 80°C 时按测试规则退出。实测结束已回读双路自动，未切整机档位。数据、方法与待实施方案在本机 `~/ai-dojo/awsome-chichu-CachyOS/chichu-fan/docs/2026-12-18/方案.md`。DMS 入口仍为自动和全速，未部署新预设，异常时可运行 `chichu-fan auto`。

**以下三项为安装前的临时验证记录。**

- **掠夺者风扇与性能档位（L1 → L0，整机）**。2026-12-16 在 PHN16S-71 上临时重载内核驱动 `acer_wmi` 并传入 `predator_v4=1`。`/sys/class/hwmon/hwmon*/fan{1,2}_input` 两次均读到约 1760–1770 转/分。`/sys/firmware/acpi/platform_profile_choices` 列出五档，但读取同目录的 `platform_profile` 返回 `Operation not supported`。未切档、未调速。已卸载并按默认参数重载，`/sys/module/acer_wmi/parameters/predator_v4` 恢复为 `N`，未写开机配置。桌面性能模式可确认作用于 Intel CPU，整机档位未知。
- **ASense 只读验证（L1 → L0，整机）**。2026-12-16 临时加载 ASense 0.4.0 的 `asense_rgb` 模块，两次读取 `/sys/bus/wmi/devices/*/asense_diagnostics/`，`diagnostic_cpu_mode` 与 `diagnostic_gpu_mode` 均为 `2`（自动），`profile_raw` 为 `02`（整机档位未知）。未切档、未调速。模块已卸载，未安装或自启。内核保留本次加载未签名模块的标记至重启。
- **风扇调速实测（L1 → L0，整机）**。2026-12-16 临时组合使用 `acer_wmi predator_v4=1` 和 ASense 0.4.0 的 `asense_rgb`。通过 `/sys/bus/wmi/devices/*/gaming_fan/{cpu,gpu}_mode` 从自动（2）切至最大（0）约 8 秒，两路转速从 1804、1767 升至 3704、3401 转/分，未测物理上限。两路写回 2 并复读确认，9 秒后降至 3125、2937 转/分。整机原始档位始终为 `02`。已卸载临时模块并按默认参数重载 Acer 驱动，未配置常驻控制。

### 其他电源、远程与应用设置

- **微信（2026-12-28，L6 ← L4，当前用户两桌面共用）**。在应用菜单搜「微信」「WeChat」或「weixin」。`~/.local/share/applications/wechat.desktop` 调用 `~/.local/opt/wechat/launch`，图标和程序均来自腾讯 Linux 4.1.13 x86_64 AppImage。下载件与官网文件 SHA-256 一致，校验内包后解包到用户目录，未运行系统安装脚本。需手动更新。菜单索引和隔离 Sway 下的 Wayland 窗口已验证，主会话、登录和音视频未测。回退可移走菜单文件和程序目录，保留个人数据与 `~/Downloads/WeChatLinux_x86_64.AppImage`。

- **锁屏后关屏（2026-12-16，L4 → L3，仅当前用户 niri+DMS）**。手动或自动锁屏后，连续 30 秒无输入就请求关屏，唤醒后仍锁定则重新计时。接电和电池均用 `~/.config/dms/settings.json` 中的锁后超时。本机 `~/.local/lib/dms-lock/ui/Services/IdleService.qml` 仅将 `postLockMonitorOffMonitor` 的 `respectInhibitors` 设为 `false`，忽略应用保持亮屏的请求。解锁后沿用原策略。DMS 升级触发原版回退时需复核 `~/.local/lib/dms-lock/post-lock.patch`。单独回退可在解锁时进入该目录，运行 `chmod u+w ui/Services/IdleService.qml && cp -p IdleService.qml.before-20261216 ui/Services/IdleService.qml`，再运行 `systemctl --user restart dms`。
- **OLED 与合盖。** Niri 用 `~/.config/systemd/user/dms-screensaver.service` 加载 `~/.config/niri-screensaver/dms-idle.qml`。Quickshell 监听空闲 150 秒，经 `~/.local/bin/oled-screensaver-ctl idle` 检查 DMS 防休眠及锁定状态，复用原黑底字符动画、标志和特效。恢复操作即退出，301 秒兜底清理。DMS 独立负责 300 秒锁屏、330 秒关屏、电池 900 秒挂起。可用 `systemctl --user disable --now dms-screensaver.service` 单独关闭动画。`/etc/systemd/logind.conf.d/10-lid-ac.conf` 配置接电或扩展坞模式下合盖保持运行，电池供电合盖时挂起。
- **远程串流。** 已安装 Tailscale、Sunshine、Moonlight 和 tmux，前两项分别在系统和用户层设为启用。UFW 持久配置在 `/etc/ufw/`，可读到 Tailscale 接口规则。Tailscale 本次日志进入 `Running`，随后有控制面超时；端到端连通仍待测试。Sunshine 配置在 `~/.config/sunshine/`，12 月 28 日 `app-dev.lizardbyte.app.Sunshine.service` 的启动日志显示 NVENC 探测失败，已找到 H.264、HEVC、AV1 的 VA-API 硬件编码器。
- **电脑串流至安卓大屏（2026-12-28，L6 → L1/L5，当前用户 GNOME 和指定 Wi-Fi）。** 大屏通过 ADB 安装校验过官方发布摘要的 Moonlight Android 12.2 非 Root 版。应用菜单「玉林市井投屏」（`~/.local/share/applications/local.HorionCast.desktop`）在 Kitty 里运行 `~/.local/bin/horion-cast`（链接到 `~/ai-dojo/lan-cast/horion-cast`），也可直接在终端运行，失败时窗口停住显示原因。命令按需拉起遥控窗口（该分支仅验语法）。本人在终端完成 sudo 认证，首次还需登录 Sunshine 本机管理页配对。配对后仍需每次解锁。`~/ai-dojo/lan-cast/horion-remote` 跳过发现结果中混入的 IPv6 地址，搜不到时最多搜 4 次（局域网广播会丢包，2026-12-28 加入，连测 10 次通过）。启动时核对大屏名称、ADB 已授权状态、指定 Wi-Fi 配置和同网段地址。原 8901 规则仍在。需要时 NetworkManager 为当前地址对增加临时直连规则（8902，断开 Wi-Fi 后失效）。`horion-cast --check` 可修复直连，不开启串流。入口用 sudo 运行 `/usr/local/sbin/horion-gate`（root 所有，普通程序改不了），项目内同名文件是源码，两份不一致时入口会停下并给出安装命令。认证后复核网络，并将临时规则插入 UFW 用户链，仅为指定大屏经 wlan0 到电脑开放 TCP 47984、47989、48010 和 UDP 47998–48000，管理端口不放行。最多三分钟，首个匹配 UDP 包触发撤销 TCP 放行，十秒后撤销 UDP 放行。既有连接由 UFW 保持。结束用应用菜单「退出玉林市井投屏」（`local.HorionStop.desktop`）或 `~/.local/bin/horion-stop`，它关闭遥控窗口和大屏上的 Moonlight，约 15 秒仍未断开就重启 Sunshine，会同时断开其他串流设备。仅控制此地址对的新连接，授权窗口内同一大屏上的人也能操作。同一 Wi-Fi 换地址后重新启动投屏，换网则拒绝放行。已验直连 HTTP 200、规则加载与撤销、锁定时连接超时、无密码不能执行。12 月 28 日 02:10 配对完成并开始串流，02:29 用退出入口断开，用时 9 秒。启动图标的完整流程、画质与延迟、临时规则自动撤销和 Niri 待验。本次已验遥控连接和重复直连检查，模拟验证规则清理，新版实播待验。Sunshine 由 `~/.config/systemd/user/app-dev.lizardbyte.app.Sunshine.service.d/session.conf` 绑定桌面会话，注销时一起停止，换桌面后重新启动，避免仍连着旧桌面。实际切换待验。回退地址适配用项目内三个 `.before-dhcp` 副本恢复同名脚本，并把旧版 `horion-gate` 重新安装到 `/usr/local/sbin`。完全停用时退出会话，关闭启动入口并撤销配对，移除快捷链接及门控脚本，按原值撤回该 Wi-Fi 的 8901 规则。
- **局域网投屏（2026-12-28，L1 → L6，整机防火墙、当前用户应用）。** 本地项目 `~/ai-dojo/lan-cast/lan-cast.py` 可附加电脑 Wi-Fi IPv4 地址启动，默认选择 Wi-Fi，监听套接字绑定相应网卡以免回包走虚拟网卡。本机快捷脚本 `~/ai-dojo/lan-cast/horion` 传入 `--screen`，仅指定来源可从端口首页跳转，原完整路径仍有效。Chromium 选择共享窗口，大屏浏览器收藏观看页。HTTP 明文，仅限可信网络。旧网页路径不受串流解锁保护，GNOME 临时用户服务 `lan-cast.service` 已停，停止用 `systemctl --user stop lan-cast`，未设自启。Niri 未测。大屏访问 TCP 8765 的 UFW 持久规则已于 12 月 28 日删除，大屏目前打不开这个网页。要重新启用，需先为指定大屏经 wlan0 重新放行该端口。新版已验回环跳转 HTTP 200 和实际 Wi-Fi 监听，快捷脚本通过语法检查，实屏待验。脚本回退副本为项目内 `lan-cast.py.before-wifi`。
- **安卓大屏遥控（2026-12-28，L6 → L1/L5，当前用户命令、整机软件）。** Pacman 安装 Arch extra 的 android-tools 和 scrcpy，归档包签名验证通过。`~/.local/bin/horion` 链接到本机 `~/ai-dojo/lan-cast/horion-remote`，用 Avahi 在无线网卡匹配目标的 AirPlay 和无线调试公告。仅在可信网络使用。终端运行 `horion` 打开遥控窗口（默认关闭音频和剪贴板自动同步），`horion shell` 进入 Android 调试命令行，`horion status` 检查连接。使用 ADB，未配置 SSH。与项目目录内的 `./horion` 投屏方向相反。GNOME 下实测电脑端 ADB 重启后可重新连接并查询系统版本，遥控进程已启动并收到数据，画面、按键和重启大屏后的授权保留待本人确认。Niri 未验。关闭窗口并用 exit 退出终端，停用时可在大屏关闭无线调试、移除本机快捷链接。
- **Karing 登录自启（2026-12-13，L5 → L6，niri+DMS）。** 图形会话通过 systemd 用户服务 `~/.config/systemd/user/karing-dms.service` 在 `XDG_CURRENT_DESKTOP=niri` 时等待 `dms.service` 启动完成。若当前用户尚未运行 Karing，执行一次 `/usr/bin/karing`。不轮询，退出后不重启。服务已启用，校验通过，实测已有实例时跳过。12 月 13 日已验证重新登录后服务启动，进程运行中。回退执行 `systemctl --user disable karing-dms.service`。
- **GNOME 登录自启（2026-12-22，L4 → L5 → L6）。** 普通 GNOME 通过 `gnome-session.target` 拉起 `~/.config/systemd/user/karing-gnome.service`，仅匹配 `XDG_CURRENT_DESKTOP=GNOME`。同用户已有 karing 时跳过，否则执行一次 `/usr/bin/karing`，退出不重启。服务校验和防重复测试通过，未重登。回退用 `systemctl --user disable karing-gnome.service`。
- **代理与游戏。** Karing 用于规则分流，配置在 `~/.local/share/com.nebula.karing/`。Steam 和 CachyOS Proton 用于游戏，`~/.local/share/Steam/` 的清单包含《Raft》《只狼》《The Stanley Parable: Ultra Deluxe》等，也有 Proton Experimental 运行环境。
- **《极地煎蛋》鼠标（2026-12-17，L6 ← L5，仅 Steam Linux 原生版）。** 从 Steam 启动《Arctic Eggs》（2763670），重开游戏加载本地补丁。实机 `~/.local/share/Steam/steamapps/common/ArcticEggs/game.pck` 内的 `res://autoloads/game_input.gd` 分别为视角和锅累计位移，按画面帧和物理步各读取一次。暂停或焦点切换清空余量，忽略长度达 256 游戏坐标单位的单次移动，极快甩鼠也可能被过滤。保留滚轮调锅、存档和桌面鼠标设置。游戏包未入库。Steam 更新或验证文件可能覆盖补丁。回退可在退出游戏后验证文件完整性，同版本也可用 `~/.local/state/arctic-eggs/20261217/game.pck` 覆盖还原。
- **GitHub CLI（2026-12-21，L6 ← L1，整机）。** 从 Arch 官方归档安装签名验证通过的 `github-cli` 2.106.1-1，后续随 Pacman 更新。Fish 的 `gh` 指向 `/usr/bin/gh`，已验证版本和 GitHub 仓库查询。回退时将 `~/.local/state/caogao-migration/2026-12-21/gh` 复制回 `~/.local/bin/gh`。
- **OBS Studio（2026-12-21，L6 ← L1/L4，整机各桌面共用）。** 用 Pacman 安装 `cachyos-extra-v3/obs-studio` 33.0.3-1.1。菜单搜 OBS Studio，`/usr/share/applications/com.obsproject.Studio.desktop` 调用 `/usr/bin/obs`。`obs --version` 返回 33.0.3，包文件齐全。隔离 Niri 桌面启动通过，识别 NVENC H.264、HEVC、AV1，屏幕采集和录制待测。回退可用 `sudo pacman -R obs-studio`，保留用户设置和录像。
- **Telegram Desktop（2026-12-19，L6 ← L4，当前用户各桌面共用）。** 从 Telegram 官网安装 Linux x64 稳定版 7.5.3，程序为 `~/.local/opt/Telegram/Telegram`，同目录含更新器。启动器搜「Telegram」，入口由应用生成在 `~/.local/share/applications/org.telegram.desktop._*.desktop`。在 Niri 验证了启动版本、窗口及菜单入口唤起，未测试登录、消息收发或 GNOME。卸载时先完全退出，移除 `~/.local/opt/Telegram/` 和指向该程序的菜单文件，保留 `~/.local/share/TelegramDesktop/` 用户数据。
- **腾讯会议（2026-12-18，L6 ← L5/L3，整机安装，仅在 Niri 验证）。** 用 pacman 安装 AUR 构建包 `wemeet-bin` 3.26.10.401-6。启动器搜「腾讯会议」或 `WemeetApp`，会议链接也由 `/usr/share/applications/wemeetapp.desktop` 接管。默认入口 `/usr/bin/wemeet` 通过 XWayland 运行并设置 `WEMEET_XWAYLAND=1`。已验证菜单入口打开窗口、默认麦克风有信号、彩色摄像头输出 1080p 画面。登录窗默认浮动，普通拖动据反馈无效，可按 Super 加鼠标左键拖动。已通过 Niri 命令验证移动并复位，手势待实测。独立测试通过 Niri 和 PipeWire 收到内屏 2560×1600 画面。系统共享选择框已弹出，等待选屏超时。腾讯会议内音视频和参会者接收效果待测。卸载用 `sudo pacman -R wemeet-bin`，保留 `~/.local/share/wemeetapp/`。
- **腾讯会议深色外观（2026-12-18，L6，当前用户）。** 完全退出后，从应用菜单或会议链接重开。用户入口 `~/.local/share/applications/wemeetapp.desktop` 调用 `~/.local/bin/wemeet-dark`，仅对 `wemeet-bin 3.26.10.401-6` 预加载 `~/.local/lib/wemeet-dark/theme.so`，让客户端选择内置夜间配色。源码同目录 `theme.cc`，非官方适配，包版本变化后自动使用原版。隔离环境中已通过该脚本验证深色登录页，协议弹窗和设置主体也已验证，设置顶栏仍白底、标题对比度低。桌面入口解析通过，已登录主页与会中效果待验。临时回退可完全退出再运行 `/usr/bin/wemeet`，长期回退可移走用户级 desktop 文件并刷新应用菜单。
- **办公与开发。** 另装飞书、Obsidian、TradingView、Grok Bot 和 Antigravity CLI。`~/.local/bin/` 提供 `gh`、Codex 入口以及本机辅助脚本。英文家目录由 `~/.config/user-dirs.dirs` 管理，工作目录在 `~/ai-dojo/`，其中 BPMmeditate 有桌面入口，`quant-terminal` 有独立项目目录。Obsidian 库路径为 `~/Obnirian/`。
- **Slack 和 Notion（2026-12-14，L1 → L4 → L6，整机安装）。** 用 pacman 安装 AUR 构建包 `slack-desktop` 4.53.304-1 和 `notion-app-electron` 7.45.2-1，后者从 Notion 官方签名 Linux 包提取，依赖 `electron45-bin`。日后用 `paru -Syu` 一并检查更新。命令为 `/usr/bin/slack`、`/usr/bin/notion-app`，菜单入口在 `/usr/share/applications/{slack,notion}.desktop`。仓库同名 `notion` 是窗口管理器。Niri 已验证 Notion 窗口、Slack 独立测试登录页和两项协议关联，未测新包登录和 GNOME。旧版已退出，清除用户目录下的旧程序、回退入口和 Notion 网页版临时缓存，保留账号和本地资料。实测 Slack 由系统菜单入口重启，Notion 桌面版仍在运行。需要恢复程序时用 paru 重新安装对应包。
- **Claude 用 Chromium（2026-12-14，L1 → L5 → L6，整机安装、当前用户按需启动）。** CachyOS 的 `chromium` 159.0.8154.58-1.1 来自 cachyos-extra-v3，默认浏览器仍为 Zen。通过已有 Tailscale SSH 会话运行 `systemctl --user start claude-chromium`，由 `~/.config/systemd/user/claude-chromium.service` 调用 `/usr/bin/chromium`，无窗口运行，独立资料在 `~/.local/share/claude-chromium/`。调试接口只监听本机回环地址，通过 SSH 本地转发访问。未设自启，已验证本机 CDP 版本查询、停止后端口关闭，远端未联测。用完执行 `systemctl --user stop claude-chromium`。回退时停止并移除单元，执行 `systemctl --user daemon-reload`，按需用 pacman 卸载程序，保留资料。

### 视频创作（2026-12-21，L6 ← L1/L4，整机软件与当前用户配置）

- **素材入口**。菜单搜「Yazi 素材管理 (Kitty)」，或在素材目录运行 `kitty -e yazi`。入口为 `~/.local/share/applications/yazi-kitty.desktop`。图片和视频使用 Yazi 内置预览，`~/.config/yazi/yazi.toml` 中仅视频优先用 mpv，按 `o` 打开。Kitty 注册目录处理器后，在 `~/.local/share/applications/defaults.list` 保留原来的 Nautilus。未改 Alacritty、Niri 键位或 `~/.config/mimeapps.list`。此前未指定播放器的类型可由桌面自动匹配到新安装的应用。
- **播放**。`~/.config/mpv/mpv.conf` 使用 `hwdec=auto`，关闭内置 OSC 与进度条。该目录下 `scripts/uosc` 和 `fonts/uosc_*` 链接至 `/usr/share/mpv/` 对应文件。thumbfast 从 `/etc/mpv/scripts/thumbfast.lua` 自动加载。隔离 Niri 桌面实测 Kitty 图像和视频预览、Yazi 调用 mpv、uosc 悬停缩略图。合成 3840×2160 HEVC Main 10、30/60 fps 均自动选择 NVDEC，采样时无丢帧。未测 DJI 原片和 GNOME。
- **工具与更新**。Pacman 管理 mpv、Yazi、Kitty、MediaInfo、ExifTool、Blender、Kdenlive、Audacity、Node.js 24 LTS、pnpm 和 uv，复用 FFmpeg、FFprobe、ffmpegthumbnailer、Python 和 OBS。Paru 获取 AUR 配方，makepkg 构建后由 Pacman 安装 `mpv-uosc`、`mpv-thumbfast-git`、`losslesscut-bin`。随常规系统更新使用 `paru -Syu`，Git 版可另查 `paru -Qua --devel`。创作框架和模型依赖随项目管理，原有系统 OpenCV 与自动化工具的独立 Node 保留。
- **创作验证**。FFmpeg 实测 NVENC 编码 H.264、HEVC、AV1 和 NVDEC 解码 HEVC。Blender 5.3.0 的 Cycles 分别只启用 RTX 5060 Laptop 的 CUDA 或 OptiX 设备，均成功渲染测试图，未改全局渲染偏好。LosslessCut 打开测试片，自带 FFmpeg 完成关键帧附近的无重编码裁切。Audacity 导入 WAV。Kdenlive 用 `-i` 导入素材，MLT 导出 H.264。隔离桌面无音频服务时 Kdenlive 报预览错误，仅测试进程使用虚拟音频后通过，主会话实际剪辑与监听未验。
- **回退**。按需移走本次新增的 mpv 配置和链接、Yazi 配置、`yazi-kitty.desktop`。卸载 Kitty 后可移走上述仅保留 Nautilus 的 `defaults.list`。软件由 Pacman 按需卸载，保留原有工具、项目和素材。

### 恢复默认启动项（L0，整机）

若 Windows 再次排第一，从固件启动菜单选 Limine，进入 Linux 后运行 `~/.local/bin/limine-first`（仅本机）。它检查唯一启用的 Limine 和现有顺序，需要调整时显示原顺序，经系统认证写入并读回。不会常驻或锁定顺序。回退时用 `efibootmgr` 核对编号，再用 `sudo efibootmgr -o 原顺序` 恢复，或在固件中把 Windows 调回首位。

12 月 13 日标准 BootOrder 以 Limine 开头，Insyde 的 PhysicalBootOrder 首项编号对应 Windows。未改厂商变量，不能确定上次改序原因。`/boot/limine.conf` 有 Windows 相关条目，未实测进入 Windows。

**临时进入 Windows（12 月 22 日复核）**。开机时在 Limine 的 5 秒倒计时内用方向键选中 Other systems and bootloaders 下的 Windows Boot Manager，按回车。已核对 `/boot/limine.conf` 中的分区标识与 Windows EFI 分区一致，且 `/EFI/Microsoft/Boot/bootmgfw.efi` 存在。尚未实测 Windows 登录。当前固件顺序中 Windows 排在 Limine 前面，重新启用直启可能改变默认启动系统。

**Windows 重装备用介质（2026-12-22，L0 · 整机）**。原 TPU301 已制成 FAT32 安装盘，卷标 `WIN11_ZH`。开机用 F12 临时选 USB 的 UEFI 入口，SanDisk 留作 CachyOS 救援盘。仅当内置盘布局与本机对照卡 `~/ai-dojo/caogao/Windows-CachyOS.pdf` 一致时，才格式化第 3 分区 Acer（290.3 GiB）。保留其他分区。安装程序看不到内置盘时可加载 U 盘 `Drivers/VMD`，无线驱动在 `Drivers/WiFi`。若重装后直接进 Windows，用 F12 选 Limine，再按本节恢复顺序。找不到 Limine 时先用救援盘检查引导。本地 8.5 GiB 安装镜像已删除，保留安装 U 盘和 `~/ai-dojo/caogao/win-media/SHA256SUMS`。如需镜像须重新下载并核对版本和校验值。

**Windows 直启开关（L0，整机）**。12 月 13 日已停用 Windows Boot Manager 的 UEFI 自动启动标志，保留原条目、Windows 文件和 Limine 菜单。本机 `~/.local/bin/windows-boot status` 查看状态，`windows-boot on` 恢复直启，`windows-boot off` 再停用。变更需系统认证，变量备份留在 `~/.local/state/windows-boot/`。恢复直启不会调整顺序。需要 Windows 连续重启更新时可先恢复直启并手选 Windows。更新或固件重置后复查，条目可能被重新启用或重建。

### Codex 浏览器与桌面操作（2026-12-22，主层 L6，关联 L5/L4/L3）

当前用户安装，12 月 19 日实测环境为 CachyOS、Niri 26.04、Wayland 和 fish。默认浏览器仍为 Zen。主目录 `~/ai-dojo/awsome-chichu-CachyOS/desktop-tools/` 下文记为工具目录。新开 Codex 会话读取 `~/.codex/config.toml`，已查到两个 MCP 服务和三个启用的技能。MCP 是 Codex 与本地工具通信的接口。自己写的部分和规则收录在仓库 `tools/desktop-tools/` 与 `codex/`，第三方安装文件仅存本机。

- **策略**。`~/.codex/AGENTS.md` 要求按可信 API、CLI、DOM 或 AT-SPI、最小截图与本地 OCR、坐标点击的顺序选择。先用独立环境。发送消息、支付、交易和删除数据须先说明对象、范围与影响，等本人逐次确认。这是操作规则，无法从系统层拦截所有操作。
- **独立网页**。工具目录 `node/` 是独立 Node 24.24.0，`pw/` 用 npm 安装 [@playwright/cli](https://github.com/microsoft/playwright-cli) 0.1.27。将上游技能放在 `~/.codex/skills/playwright-cli/` 并加本机说明。`~/.local/bin/playwright-cli` 读取工具目录 `playwright.json`，使用已有 `/usr/bin/chromium`。在私有临时目录运行 `playwright-cli -s=demo open about:blank`、同会话 `snapshot --raw`，最后 `playwright-cli -s=demo close`。已确认无界面、内存资料、输入、点击、结果回读与关闭。
- **Zen 登录态**。将 [Kitsune v0.9.2](https://github.com/junyeong-nero/kitsune/releases/tag/v0.9.2) 的 Python 包和 packages/kitsune-browser-mcp 安装到工具目录 `kitsune-env/` 虚拟环境。Zen 从文件安装同版本签名 XPI，核对发布摘要和源码 signed 构建，脚本一致，清单仅末尾换行差异。扩展可自动更新，权限包括所有站点、Cookie、网络请求拦截、剪贴板、下载与浏览数据，历史和书签为可选项。只在任务需要时使用。桥接只监听本机回环，HTTP 检查 Host 与令牌，WebSocket 检查扩展来源，不能防范同账号程序或保证只有该扩展接入。实测普通未认证请求返回 401，错误 Host 返回 403。
- **使用与限制**。`~/.local/bin/kitsune` 关闭脚本模式与站点助手，用户标签只读，锁定敏感操作询问，设置空闲 300 秒退出。Codex 只列出 15 个获准工具。用 `browser_tabs` 新开后台标签，`browser_snapshot` 定位后点击，原标签须交接。Zen 1.25b 实测扩展连接、本地两标签共享测试状态、DOM 点击和另一连接只读限制，未验证实际账号。检查连接用工具目录内 `kitsune-env/bin/kitsune-bridge status | jq '{status,extension_connected,extension_version}'`。
- **桌面**。校验 [wayland-mcp v0.6.0](https://github.com/alex-oleshkevich/wayland-mcp/releases/tag/v0.6.0) 发布包 SHA-256 后安装到 `~/.local/bin/wayland-mcp`。先运行 `wayland-mcp doctor`。复用已有 wl-clipboard 和 ydotool，实测走原生 Wayland，无新增输入设备权限。OCR 首次按需下载模型到 `~/.cache/ocrs/`。主桌面截图成功，保留原有辅助功能关闭状态。当时未配置触控、无窗口沙盒或 GNOME 输入。
- **12 月 28 日旁观和前台（L6 → L5/L4/L3，当前用户）**。新 Codex 连接按 `~/.codex/AGENTS.md` 和 `~/.codex/skills/desktop-use/SKILL.md` 默认旁观。工具目录的 `wayland-guard` 调用 `background/bin/sway` 创建无窗口桌面，不新增登录选项或常驻服务。Arch 官方包验签后私有提取 Sway 1.12、wlroots 0.20.3、libliftoff 0.5.0 和 libdisplay-info 0.4.0，手动更新。会话通过独立 XWayland 兼容 X11。仅隔离交互，仍共享文件、网络和用户权限。
- **操作**。同一连接先运行 doctor，旁观用 sandbox_start 确认 sway 和 headless=true，再 target_select 选返回的 sandbox-*，doctor 复核后 app_launch。入口核对显示及控制连接，空桌面首次启动应用前用 Shift 初始化虚拟键盘。说“前台”时选 host 并复核 doctor，GNOME 仍需本人授权。切换控制目标不会迁移窗口。单实例应用可能唤起原窗口，先确认支持独立实例。保存后再 sandbox_stop 或断开连接，失败不自动转到前台。
- **实测与回退**。GNOME 下通过注册入口新建连接，GTK 的 Wayland 和 X11 窗口均通过 AT-SPI 查询、首字符输入、退格、截图、点击和清理。1280×800 空桌面两显示进程按比例分摊共享内存后合计约 35 MiB。拒绝未核验目标和覆盖显示地址。前后台切换已测，未直接读取宿主焦点，未测微信、主桌面键鼠或 Niri 登录会话下的新后台。工具目录 `background/README.md` 记录维护方法。回退从 `rollback-background-20261228/` 还原入口及两份规则，重启 Codex。
- **AI 旁观**。工具目录的 `observer.py` 登记已核验的独立显示连接，`ai-observe` 用 grim 在内存中更新只读画面。应用菜单入口为 `~/.local/share/applications/local.CodexObserver.desktop`。可以提前打开，按编号选择任务。关闭窗口只隐藏画面。暂停会阻止该任务后续的桌面指令，已运行的程序仍会继续。实测画面变化、暂停拦截、恢复和会话清理。
- **工作区**。普通 GNOME 有 9 个固定工作区。`org.gnome.shell.extensions.auto-move-windows` 的 application-list 已加入该应用的第 9 区规则。Auto Move Windows 未启用，可先在所需工作区手动打开。Niri 的 `~/.config/niri/cfg/rules.kdl` 对此窗口设置 open-focused false，查看器按进程和应用标识移到同屏最后一个空闲工作区。嵌套 Niri 已验证原窗口保留焦点，未切换登录桌面。仓库历史配置不含此规则。
- **离线演示**。应用菜单 `local.CodexObserverDemo.desktop` 通过工具目录 `observe-demo`、`freefall-demo` 调用 `~/.local/opt/freefall-0.19.0/` 下的 [Freefall](https://github.com/colonelpanic8/freefall/releases/tag/v0.19.0)。这个非官方客户端由本人手动更新。已核对发布包 SHA-256，隔离 GNOME 实测启动与结束。演示断网，不接入个人目录、账号、主屏幕或麦克风，只演示标注。旁观与前台的使用及回退见工具目录 `OBSERVE.md`、`rollback-observe-20261228/`。
- **历史验证（12 月 19 日嵌套 Niri）**。Codex 用工具目录 `wayland-guard` 包装标准输入输出，原版提供 43 个工具。使用 `~/.codex/skills/desktop-use/`，同连接依次 `sandbox_start`、`target_select`、`doctor` 核对目标、`app_launch`，最后 `sandbox_stop`。直接调用原程序默认指向主桌面，实测沙盒子程序还可能继承宿主 Niri 控制地址。包装器要求先选目标，并将子程序的 `NIRI_SOCKET` 指向沙盒自身，缺失时拒绝启动。嵌套 Niri 有可见窗口，隔离显示、会话总线和剪贴板，仍共享文件与网络。已实测拒绝未选目标的输入、沙盒 GTK 文本输入与退格、AT-SPI 控件查找、设值回读和点击、截图、英文识别定位、鼠标点击、剪贴板与停止清理。OCR 会错字，中文未验。
- **原生窗口管理**。`~/.codex/skills/niri-ipc/` 通过 Niri 自带的进程通信接口操作。Niri 主桌面用 `niri msg -j windows` 和 `niri msg -j workspaces` 查询。沙盒内核对私有地址后实测按窗口 ID 聚焦、工作区切换、跨区移动、浮动切换与调宽，读取宽度为 520。未改快捷键或登录会话。
- **12 月 22 日双桌面分派**。重启 Codex 后，工具目录的 `wayland-guard` 通过 `session_backend.py` 核对 Wayland 服务进程。Niri 继续使用原版，GNOME 使用同目录 `wayland-mcp-gnome --portal`。未知桌面停止。默认使用嵌套 Niri，必须明确选择目标。新连接实测未选目标时拒绝操作，嵌套会话正确选择原版，测试窗口截图、移动鼠标、输入回读和停止通过。未切换登录会话。
- **GNOME 共享**。Portal 是由桌面向本人请求共享和输入授权的接口。仅在确需主桌面时选择 host 并核对 doctor。工具目录 `gnome-portal.patch` 修正 0.6.0 的截图后端判断，去除 Portal 剪贴板和触屏请求，加入 `portal_close` 结束共享。请求范围为显示器、键盘和指针，裁剪在取得画面后进行。首次主桌面授权请求超时，截图与键鼠待验证。新连接授权等待上限为 45 秒。无共享时关闭接口已测。构建和回退见工具目录 `GNOME.md`。
- **窗口**。工具目录运行 `./desktop-window backend` 确认桌面。GNOME 原生概览已实测。`~/.local/share/gnome-shell/extensions/desktop-control@local/` 已安装，GNOME 51 重登后由本人在扩展中启用 Desktop Control。启用后同一会话可访问该总线的程序可查询应用标识和焦点、聚焦窗口和切换工作区，不返回标题。隔离 GNOME 已实测 `./desktop-window --expect gnome state`、切换工作区和按 ID 恢复测试窗口，主会话未启用。Niri 另用 niri-ipc。规则见 `~/.codex/AGENTS.md` 与 `~/.codex/skills/desktop-use/SKILL.md`。回退可停用扩展，从工具目录 `rollback-gnome-20261222/` 还原入口和规则，再重启 Codex。
- **卸载与回退**。先停止自建会话，在 Zen 附加组件中移除 Kitsune，工具目录内运行 `kitsune-env/bin/kitsune-bridge stop`。执行 `codex mcp remove kitsune` 和 `codex mcp remove wayland-mcp`，退出相关会话后移走上述三个技能、三个 `~/.local/bin/` 入口和工具目录。仅撤销 `~/.codex/AGENTS.md` 对应段落，保留其他规则、用户资料、`~/.kitsune/` 及共用依赖。OCR 缓存确认无其他引用后再处理。

## 维护与清理

**本机目录（2026-12-22，L6 → L5/L4，当前用户）。** `~/ai-dojo/awsome-chichu-CachyOS/` 的 README 列出四个入口。chichu-niri 仍单独管理 Git，chichu-gnome 保存 GNOME 记录和自启单元副本，chichu-fan 与 desktop-tools 直接提供运行入口。已更新风扇链接、浏览器命令、Kitsune 虚拟环境、Codex 配置及技能路径。回退时把四个目录移回上一级，将 chichu-gnome 改回 awsome-chichu-gnome，同步恢复上述路径及草稿区的维护链接。

**视频环境（L6，当前用户）。** `~/ai-dojo/video-studio/` 已修正项目名、锁文件、Python 链接、解释器配置和虚拟环境脚本。已移除旧别名 video-studuo。旧脚本若还依赖该别名，可在 ai-dojo 下用 `ln -s video-studio video-studuo` 临时恢复。

2026-12-22（L6 → L5，整机）。用 Pacman 仅卸载 `handy-bin`、`fcitx5-rime`、`rime-ice-git`、`hyprcursor`、`hyprtoolkit`、`hyprwire`，包体合计 208.28 MiB。未递归清理依赖，保留个人数据、构建缓存和 SDDM。卸载前后根分区 Snapper 快照分别为 85 和 86。需要恢复时可用 paru 按包名重装。Handy 和雾凇拼音安装包还在 `~/.cache/paru/clone/` 的对应子目录。

2026-12-13 已清理约 786 MiB 临时文件。按清理前各文件占用估算，包含 `/tmp`，不等于磁盘净增可用空间。本机 `/tmp` 挂载为 tmpfs，内容随重启清空。注销不会自动清理家目录中的构建树。

| 需要恢复的内容 | 本机保留位置 |
| --- | --- |
| 卸载前的桌面、输入配置与 Hyprland 五个安装包及签名 | `~/ai-dojo/caogao/desks/backup/`、`desks/pkgs/` |
| Noctalia、雪山锁屏及更改前布局 | `~/.local/state/pre-dms-20261213/`，原布局另存为 `before-snow-lock.toml` |
| Omarchy、Hyprland、改键脚本及 DMS 原设置 | `~/.local/state/dms-only-20261213/` |
| Howdy 与 CPU 版 python-dlib 构建配方和成品包 | `~/.local/state/howdy-build-20261213/`，模型权限回退见 DMS 人脸解锁 |
| Windows 启动项修改前副本 | `~/.local/state/windows-boot/`，相同副本去重，平时使用上面的开关命令 |

每次实验结束，先核对运行入口、引用和回退需要，再清理本次生成的下载副本、构建树、测试会话、截图和日志。只处理来源明确的文件，保留个人资料和有效备份。清理后复查服务与配置。

## 待验证及仓库状态

- `~/ai-dojo/caogao/alt-v-paste.patch` 草稿想按剪贴板内容调整 Alacritty 粘贴，并更换 Obsidian 的粘贴触发方式。当前规则仍以上面的 xremap 表为准。
- `~/ai-dojo/caogao/wait-for-mx-master-4.conf` 草稿让鼠标服务开机最多等蓝牙 HID 设备 30 秒，当前用户单元没有启用这个覆盖配置。
- 2027-01-01 起，`chichu-niri` 仓库的 `config/`、`local/`、`system/` 与实机一致，早期方案移到 `legacy/`。恢复步骤见 [RESTORE.md](RESTORE.md)，尚未在另一台机器上完整验证。
- 日常修改后，通过正常入口核验。例如 Niri 配置用 `niri validate`，用户服务用 `systemctl --user status` 或 `journalctl --user -u 单元名`，快捷键用相应前台应用实测。记录验证范围，再同步手册到 GitHub。

## 安装后软件与系统配置复核（12 月 12 日历史统计）

以 12 月 5 日 01:11 首次用户会话时段作为统计切点，Pacman 日志记录 **229 项安装、11 项升级**。229 个新增包名在当时 `pacman -Q` 中均仍存在，其中 33 个当时标为显式安装。其余是安装时拉入的依赖或包组成员。AppImage、独立 CLI 和用户脚本来自单独的路径检查。

| 类型 | 33 个显式安装包 |
| --- | --- |
| 输入与外设 | `fcitx5`、`fcitx5-configtool`、`fcitx5-gtk`、`fcitx5-qt`、`fcitx5-rime`、`rime-ice-git`、`wowtype`、`handy-bin`、`xremap-niri-bin`、`juhradial-mx`、`wtype`、`ydotool` |
| 游戏、桌面与远程 | `cachyos-gaming-applications`、`cachyos-gaming-meta`、`niri-screensaver`、`python-terminaltexteffects`、`tailscale`、`sunshine`、`moonlight-qt`、`tmux` |
| 应用与工具 | `zen-browser-bin`、`feishu-bin`、`karing-bin`、`spacex-grok-bot`、`tradingview`、`obsidian`、`antigravity-cli`、`paru` |
| 构建及图形支持 | `gtk4-layer-shell`、`python-cryptography`、`python-pyqt6`、`qt6-svg`、`rust` |

- 12 月 11 日刷新了 `/etc/pacman.d/` 下 Arch 与 CachyOS 的普通、v3、v4 镜像列表，旁边有相应的备份和 `.pacnew`。文件时间还覆盖了 AppArmor、audit 与 Paru 的由软件包拥有的文件，这些仅按安装或升级痕迹记录，手工改动需另有证据。
- 本机账户在磁盘上的 `input` 组。`/etc/modules-load.d/` 持久加载 `uinput`，`/etc/udev/rules.d/` 有 xremap、Spokenly 与鼠标滚轮使用的权限规则。本次重启日志显示横滚服务接管了 JuhRadial Virtual Mouse，起始状态为锁定切列。
- 本次 `niri validate` 通过。xremap YAML 可解析，且核对了 CapsLock、右 Alt 和 Obsidian 修饰键规则。JuhRadial 的两个配置 JSON、抽查的 Bash 包装脚本与 Python 脚本通过语法检查。输入修复的用户反馈见下文，远端串流与快照恢复仍待实测。

## 右 Alt、终端与画板

Spokenly 先前在登录时绕过包装器，日志显示注册 F14 后抓取输入设备失败。修复后进程已加载被动监听库。Alacritty 用原生绑定处理复制，文本和图片的粘贴分别走 Ctrl+Shift+V 与 Ctrl+V。图片粘贴取决于前台程序支持。Obsidian 使用窗口级左 Alt → Ctrl，原生左 Alt 组合的行为也随之改变。用户已反馈本次输入修复恢复正常，未逐项说明测试场景。实机修改前的四个配置保存在 `~/.local/share/input-fixes-c8f2696z/`。

## 安装历史可核实的范围（12 月 12 日 04:49）

从 12 月 5 日 00:31 起读取整份 Pacman 日志，重放 1282 次安装、11 次升级、3 次移除和 2 次重装。最终得到的 1279 个包名和版本与当时 pacman -Q 逐项一致。当时账户能读到的 systemd 启动日志仅覆盖 12 月 11 日晚以来两次启动。Snapper 仅配置 root，家目录独立挂载为 @home，当前账户没有列出根快照的权限。手工修改后又还原的配置、包外脚本及早期会话操作只能按留存证据追溯。

## 12 月 12 日配置巡检

journal 保存在 /var/log/journal，发行版配置 SystemMaxUse=50M。04:50 时占 43.3M，当前账户能读取上一次启动，11 个可读日志文件通过完整性校验。可保留的启动次数随日志写入量变化。

实机 Niri 与 xremap 通过原生校验，抽查的十个 Bash/Python 脚本和四份 TOML/JSON 通过语法检查。系统和用户服务当时的 failed 数均为零。维护时有以下已知问题：

- 本地 chichu-niri/install.sh 会逐项覆盖配置，且仍引用本地检出中已删除的 Handy.desktop。运行它可能在覆盖一部分新配置后中止。
- alt-v-paste.patch 在当前 xremap 配置上试应用，两处均不匹配。它属于历史草稿。鼠标等待配置同样属于草稿，当前 JuhRadial 服务没有加载覆盖项。
- apply-input-fixes.py 预演仍会尝试改写 Spokenly 会自行生成的 URL 处理器。当前协议默认已指向使用包装器的 spokenly.desktop，日常无需重跑此迁移脚本。
- niri-stolenshot 先检查文件名再交给 Niri 写入。同秒并发时有机会选中同一路径，串行的重名检查无法排除这种情况。此项为代码检查发现，尚无覆盖实录。

本次巡检没有执行安装脚本或应用草稿。

## 变更记录

| 时间 | 改动 |
| --- | --- |
| 12 月 5–6 日 | 安装 CachyOS 与 Niri/Noctalia，设置双系统、快照、输入法与 Mac 风格快捷键、MX Master 4、字体与飞书；安装 Steam 游戏环境并将 Noctalia 迁入用户服务。 |
| 12 月 7–8 日 | 中文输入迁至 WowType，语音迁至 Spokenly，xremap 纳入 Niri 的用户服务，整理截图脚本和本地项目入口。 |
| 12 月 9 日 | 增加 OLED 屏保、空闲和合盖策略，部署 Sunshine、Moonlight、Tailscale 和 tmux。 |
| 12 月 11–12 日 | 本机 Codex 增加独立命令入口，写入《只狼》鼠标配置，核对当前 UEFI 顺序，记录两个待应用草稿及远程验证范围。 |
| 12 月 12 日复核 | 确认 EFI 已将 Limine 调回第一，修正触控板轻点描述，补录系统音频、镜像刷新、Spokenly 协议入口、显式软件包清单、服务日志和语法验证结果。 |
| 12 月 12 日 04:46 | 实机应用键盘与语音修复。xremap 日志确认热重载，Spokenly 通过自启用户服务重启并注册 F14。 |

| 日期 | 主层及关联层 · 范围 | 习惯与实际改动 | 路径或章节 | 状态与验证 | 回退 |
| --- | --- | --- | --- | --- | --- |
| 2026-12-12 | L0–L6 · 整机与会话 | 新增分层索引、桌面对照、切换步骤和维护规范 | 本手册、README、AGENTS.md、docs/linux-map.svg | 仅更新文档。核对会话入口、用户服务、锁屏组件和快捷键。未切换桌面 | 回退本次文档提交 |
| 2026-12-12 | L0 → L2/L4 · 本机 | 红外视频预检 | `~/ai-dojo/caogao/check-acer-ir.py`，见分层索引 | 两轮短测确认出帧，未保存图像、录入人脸或改动认证 | 无系统改动，测试脚本可单独移除 |
| 2026-12-12 | L2 → L0/L4 · 本机 | 安装 Howdy 并选择红外设备 | 见人脸解锁准备 | 已验证依赖和模型加载，未启用认证 | 恢复配置备份，按需卸载 Howdy |
| 2026-12-12 | L2 · 本机 | Howdy 本地录入 | `/etc/howdy/models/` | 核实列表和仅管理员可读写的文件权限，未启用 PAM 人脸认证 | 通过 Howdy 的 list 和 remove 按编号移除 |
| 2026-12-12 | L2 · 本机 | Howdy 独立比对 | `/usr/lib/howdy/compare.py` | 正脸匹配通过一次，未接入锁屏 | 无配置改动 |
| 2026-12-13 | L3 · 本机 | 限制悬停引发的横向滚动 | `~/.config/niri/cfg/input.kdl` | `niri validate` 和热加载通过。Zen 左缘纯移动在旧配置下跳列，新配置下连测两次保持焦点。并排窗口悬停和主动左右切列通过。未实测物理点击和触控板手势 | 去掉 `max-scroll-amount="0%"`。原文件备份在 `~/.local/state/niri-backups/20261213-032049-focus/niri/cfg/input.kdl` |
| 2026-12-13 | L5 ← L3/L6 · Niri | 《只狼》退出后手势键仍发快捷键，按顺序重启鼠标和横滚服务 | `~/.config/juhradial/{config,profiles}.json`，见鼠标恢复步骤 | 已核对默认配置加载、实体和虚拟鼠标接管。跟踪已启用但桌面标为 unknown，未验证实体按键及再次退游戏自动恢复 | 仅重启服务，保留原键位，无文件需回退 |
| 2026-12-13 | L5 → L3 · Niri | 侧滚轮切列需稍多滚动，高精度阈值从 240 调到 270 | `~/.local/bin/niri-hwheel-daemon`（仓库未收录） | 模拟左右滚动 269 未触发、270 切列，原生模式透传通过。用户服务重启后已接管虚拟鼠标，实际手感待确认 | 从 `~/.local/state/niri-backups/20261213-043954-hwheel/` 恢复同名脚本，执行 `systemctl --user restart niri-hwheel` |
| 2026-12-13 | L4 ← L3 · Niri / Noctalia 内屏 | 锁屏左侧看时间、日期及输入密码 | 见分层索引，实验文件移入 `~/ai-dojo/caogao/noctalia-preview-rh8C/` | 合并配置校验、运行时读取及空工作区编辑器预览通过，未实测锁定与唤醒 | 从实验目录 `before` 恢复原锁屏组件段，移除新增的锁屏背景覆盖后执行 `noctalia msg config-reload` |
| 2026-12-13 | L3/L4 → L2/L5/L6 · 四个登录选项 | 保留原 Niri，添加 DMS、Hyprland 配 Omarchy Shell、GNOME。按桌面分派快捷键、鼠标和空闲管理 | 见切换桌面 | 已安装并做隔离测试，真实登录、解锁和硬件待测，GNOME 锁屏依赖 GDM | 注销选 Niri，按需从 desks/backup 恢复 |
| 2026-12-13 | L2 → L3/L4 · 整机 | 下次启动由 GDM 选择桌面，保留 SDDM | `/etc/systemd/system/display-manager.service` | 已核对服务链接，未重启或验证解锁 | 见切换桌面中回退登录管理器 |
| 2026-12-13 | L5 → L6 · Niri + DMS | 已登录 DMS，新增 Karing 单次自启，保留 Noctalia 插件 | `~/.config/systemd/user/karing-dms.service` | 已启用并验证跳过已有实例，待重新登录验证启动 | `systemctl --user disable karing-dms.service` |
| 2026-12-13 | L0 · 整机 | 恢复 Limine 优先，保留 Windows | 见恢复默认启动项 | 固件读回通过，脚本已测无需写入、模拟乱序和异常列表，未重启 | 按原顺序恢复，可移除本机脚本 |
| 2026-12-13 | L2 → L3/L4/L5/L6 · 各会话 | GDM 已接管，DMS 的 Karing 登录自启通过 | 见切换桌面 | GNOME 和 Hyprland 均已登录，Codex、Karing 和挂起异常待查 | 注销选 Niri，登录管理器回退见正文 |
| 2026-12-13 | L4 ↔ L2/L3/L5/L6 · Niri | DMS 成为主力，卸载 Noctalia，两个登录入口共用 DMS，移植 OLED 动画 | 见切换桌面、OLED 与合盖 | 两份配置校验通过，DMS、Karing 和动画服务运行，缩时测试看到动画窗口、特效进程及自动退出。新条件重登、完整闲置和解锁待测 | 见 Noctalia 退役及快照 63 |
| 2026-12-13 | L0 · 整机 | 停用 Windows 固件直启，保留 Limine 第一和 Windows 菜单 | 见 Windows 直启开关 | 实机读回仅启用位改变，副本开关往返比对通过。未重启，未实测 Windows | `windows-boot on` |
| 2026-12-13 | L4 · Niri + DMS | 复核 OLED 自动动画 | `~/.config/niri-screensaver/dms-idle.qml` | 实际 150 秒计时后确认屏保和特效进程运行，未测试密码解锁 | 停用 dms-screensaver.service |
| 2026-12-13 | L2 → L3/L4/L5 · 整机及当前用户 | 保留 niri+DMS 唯一 Niri 入口，移除 Hyprland，归档 Omarchy | 见切换桌面 | 三个会话文件解析通过，Niri 校验、DMS、Portal、Karing 和改键服务正常，未重登 | 恢复普通入口和归档，见精简入口与退役 Hyprland |
| 2026-12-13 | L0 → L2 → L4 · 仅 niri+DMS 锁屏 | 启用 Howdy，保留密码 | 见 DMS 人脸解锁 | DMS 专用认证服务正脸成功，超时转密码提示，真实锁屏及人脸解锁通过 | 恢复自动 PAM 来源与模型权限 |
| 2026-12-13 | L0–L6 · 整机和用户桌面 | 汇总实测，清理构建、试验和预览文件，保留恢复材料 | 见维护与清理及本次实测与收尾 | 核对启动顺序、会话文件、Niri 配置、DMS 认证和用户服务。跨重启验证待做 | 备份见维护与清理，临时产物按需重建 |
| 2026-12-13 | L0 → L2 → L4 · 仅 DMS 锁屏 | 补录日常坐姿，保留原模板和认证参数 | `/etc/howdy/models/`，见 DMS 人脸解锁 | 模板读回、只读权限与专用 PAM 验证通过，测试文件已清理 | 按编号移除新增条目 |
| 2026-12-14 | L4 → L6 · 当前用户共用 | 安装 Slack Linux 版和 Notion 网页独立窗口 | 见电源、远程与应用 | 两个桌面入口校验通过，Niri 实测到登录页，账号未测 | 移除相应入口与程序，保留用户配置 |
| 2026-12-14 | L1 → L4/L5 → L6 · 整机应用、用户服务 | Slack 和 Notion 改用 AUR 包，新增 Chromium 独立调试会话 | 见电源、远程与应用 | pacman 文件检查、桌面入口、本机 CDP 收发及停服通过，远端待测 | 旧入口见 app-rollback/20261214，停用并移除用户单元 |
| 2026-12-14 | L4 → L6 · 当前用户 | 清理旧 Slack、Notion 网页壳、回退入口及临时缓存 | `~/.local/opt/{slack,notion-web}/`、`~/.local/share/app-rollback/20261214/`、`~/.config/Notion Web/` 下的缓存 | 旧程序已退出，系统版窗口、协议关联及三个应用包文件检查通过 | 旧入口已移除，保留用户资料，可用 paru 重装 |
| 2026-12-14 | L0 → L3 · 当前用户 Niri | 触控板改为单指按左键、双指按右键、三指按中键。保留轻点关闭和自然滚动 | `~/.config/niri/cfg/input.kdl` 的 `touchpad` 增加 `click-method "clickfinger"` | libinput 确认设备支持，`niri validate` 通过，日志确认重新加载 `~/.config/niri/dms.kdl`。未实测物理按压 | 删除新增行恢复分区模式。原件在 `~/.local/state/niri-backups/20261214-clickfinger-OhqWYm/input.kdl` |
| 2026-12-14 | L0 → L2 → L4 · DMS 锁屏 | 暗区占比上限从 60% 调至 85%，人脸匹配标准不变 | `/etc/howdy/config.ini` | 核对仅修改 `dark_threshold`，Quickshell 调用 `dms-face` 认证成功，实际锁屏待复测 | 改回 60，备份见 DMS 人脸解锁 |
| 2026-12-14 | L4 → L2，关联 L0 · niri+DMS | 空框刷脸，填写密码直接验密 | `~/.local/lib/dms-lock/` 与用户服务 `lock-routing.conf` | 组件测试人脸成功、密码提示正常，服务加载通过。真实密码和整屏流程待测 | 移走覆盖文件并重载、重启用户服务，见 DMS 人脸解锁 |
| 2026-12-16 | L4 → L3 · 当前用户 niri+DMS | 锁后 30 秒无输入关屏，忽略应用防熄屏请求 | `~/.local/lib/dms-lock/ui/Services/IdleService.qml` | DMS 热重载成功。模拟防熄屏时新计时器触发，旧计时器未触发。未实测游戏中整屏锁定、面板断电及唤醒 | `~/.local/lib/dms-lock/IdleService.qml.before-20261216`，见锁屏后关屏 |
| 2026-12-16 | L3 → L0，关联 L4 · niri+DMS | Fn+F5/F6 控制 Intel 内屏 | `~/.config/niri/cfg/dms-keys.kdl` | 校验、热加载通过。游戏运行时执行绑定命令，内屏读数 92→112→92，DMS 同步，未实按功能键 | 从 `~/.local/state/niri-backups/20261216-brightness/dms-keys.kdl` 恢复两条亮度绑定 |
| 2026-12-16 | L1 → L0 · 整机 | 临时测试 Acer 风扇与整机档位 | 见电源、远程与应用 | 双风扇转速可读，当前档位读取失败，未测试切换 | 已按默认参数重载 `acer_wmi`，无线网络正常 |
| 2026-12-16 | L1 → L0 · 整机 | ASense 只读查询 | 见电源、远程与应用 | 两路风扇自动，整机档位未识别 | 已卸载临时模块并清理构建文件，原性能偏好保持不变 |
| 2026-12-16 | L1 → L0 · 整机 | 临时测试双风扇最大模式 | 见电源、远程与应用 | 两路均提速，恢复自动后均降速，未切整机档位 | 已恢复自动并卸载临时模块，Acer 驱动恢复默认 |
| 2026-12-16 | L4 → L6 → L1 → L0 · 当前用户与整机 | 安装 ASense，加入共用命令、DMS 顶栏与控制中心 | 见风扇控制 | 双内核驱动已安装，当前会话验证转速、两处面板和命令切换，已回自动。重启待验 | 先恢复自动，禁用插件，原配置见 `~/.local/state/chichu-fan/20261216/` |
| 2026-12-17 | L6 ← L5 · Arctic Eggs 原生版 | 修正锅随帧率漏读或重复读鼠标位移，过滤异常大跳 | 见《极地煎蛋》鼠标 | 已应用。原生程序无窗口启动通过，模拟 30、60、240 帧及同帧多事件，锅与视角累计一致，单次 400 单位跳变被过滤。Steam 重开后实操待验 | 退出后验证游戏文件或恢复上述原包 |
| 2026-12-18 | L6 ← L5/L3 · 整机安装，Niri 验证 | 安装 AUR 腾讯会议，使用默认启动入口 | `/usr/bin/wemeet`，见腾讯会议 | 窗口、系统麦克风、摄像头及本地整屏采集和窗口移动命令通过，选屏超时，会议内待验 | `sudo pacman -R wemeet-bin` |
| 2026-12-18 | L1 → L0，关联 L6/L4 · 整机 | 双风扇临时标定及面板方案 | 见风扇控制及本机 chichu-fan 项目 | 插电联动与交叉测试完成，电池及往返复测部分完成，方案未部署 | 已恢复双路自动，保留原 DMS 配置 |
| 2026-12-18 | L6 · 当前用户 | 腾讯会议菜单与链接启用版本限定的夜间配色 | `~/.local/bin/wemeet-dark`，见腾讯会议深色外观 | 隔离登录页和设置主体通过，设置顶栏仍亮，会议内待验 | 完全退出后用 `/usr/bin/wemeet` |
| 2026-12-19 | L6 ← L4 · 当前用户 | 安装 Telegram Desktop 7.5.3，菜单搜 Telegram | `~/.local/opt/Telegram/Telegram` | Niri 启动及菜单唤起通过，登录与收发待测 | 退出后移除程序目录及对应菜单文件，保留用户数据 |
| 2026-12-19 | L6 → L5/L3 · 当前用户，Niri 实测 | 配置独立 Chromium、Zen 桥接、嵌套桌面及 Niri IPC | 见 Codex 浏览器与桌面操作 | 三技能、两个 MCP、跨标签测试状态、控件和窗口管理通过，实际账号与 GNOME 未验 | 按章节卸载，保留用户数据 |
| 2026-12-21 | L6 ← L1/L4 · 整机 | 安装 CachyOS 版 OBS Studio，菜单搜 OBS Studio | `/usr/bin/obs`，见电源、远程与应用 | 版本与包文件已核对，图形界面和录制待测 | `sudo pacman -R obs-studio`，保留用户数据 |
| 2026-12-21 | L6 ← L1 · 整机 | GitHub CLI 从用户独立版迁移到 Pacman | `/usr/bin/gh` | Fish 入口、包文件与 GitHub 查询通过 | 见 GitHub CLI 章节的用户版备份 |
| 2026-12-21 | L6 ← L1/L4 · 整机与当前用户 | 配置 Kitty 中的 Yazi 素材入口与 mpv 播放，安装创作工具 | 见视频创作章节 | 预览、合成 4K HEVC、编解码、CUDA 与 OptiX 渲染通过，实拍和录屏待测 | 按章节撤回配置并按需卸载新增包 |
| 2026-12-22 | L0 · 整机 | 复核双系统启动顺序与临时进入 Windows 的路径 | `/boot/limine.conf`，见恢复默认启动项 | 本次从 Limine 启动，Windows 排第一但直启仍停用，引导文件和菜单目标吻合，Windows 启动待测 | 只读核对，无需回退 |
| 2026-12-22 | L6 ← L5 · 当前用户 Spokenly | 断开设备后停止重复监听，保留右 Alt 语音入口 | `~/.local/lib/libspokenly-evdev-passive.so` | 新旧库对照及 Niri 虚拟热插拔通过，实际听写待测 | `~/.local/state/spokenly-fix-20261222/`，见语音章节 |
| 2026-12-22 | L0 · 整机 | 制作 Windows 11 简体中文安装盘，保留 CachyOS 救援盘 | 见 Windows 重装备用介质 | 官方 ISO 校验、写入范围全量回读、只读挂载及 EFI 和驱动文件检查通过，未实测启动或重装 | 拔下安装盘沿用原引导，未改内置分区或固件顺序 |
| 2026-12-22 | L4 → L5/L6，关联 L2/L3 · 当前用户 GNOME | 主用 GNOME，保留 niri+DMS，新增 Karing 自启和 Spokenly 兼容分支 | 见切换桌面、GNOME 登录自启和 GNOME 语音，本地记录在 `~/ai-dojo/awsome-chichu-CachyOS/chichu-gnome/README.md` | 真实会话四扩展活动，Karing 跳过已有实例，Spokenly 运行，Niri DMS 配置校验通过。重登及语音实测待验 | 禁用 karing-gnome，恢复上述两份脚本，GDM 可选 niri+DMS |
| 2026-12-22 | L6 → L5 · 整机，两桌面共用 | 卸载 Handy、雾凇拼音、Fcitx5 Rime 插件和三个 Hyprland 遗留库 | 见维护与清理 | 六包已移除，Pacman 数据库和 Niri DMS 配置校验通过，GNOME 改键与 Spokenly 服务运行，当前输入法 WowType。未重登 Niri | 按包名重装，卸载前根分区快照 85 |
| 2026-12-22 | L6 → L5/L4 · 当前用户 | 四个配置和工具目录归入 `~/ai-dojo/awsome-chichu-CachyOS/` | 见维护与清理、风扇控制和 Codex 浏览器与桌面操作 | 已读两路风扇、核对插件链接、测试独立 Chromium 空白页及 43 个桌面工具的列举。Kitsune 状态命令可用，桥接停止，未实测 Zen 连接和 DMS 界面 | 见本机目录 |
| 2026-12-22 | L6 → L0 · 当前用户文件 | 移除 video-studuo 链接和 Windows 11 本地 ISO | 见视频环境、Windows 重装备用介质 | 视频项目锁文件和 53 个 Python 包检查通过，Manim 可启动，镜像已移除，保留校验文件 | 可重建别名，镜像需重新下载 |
| 2026-12-22 | L4 ← L6 · 当前用户 GNOME | 深浅色共用灰红壁纸，未改 DMS | 见系统与桌面 | 已核对 PNG 和两项设置的回读值，未目视检查 | 恢复该节两张 Adwaita 背景 |
| 2026-12-22 | L1 → L0 · 整机 | 键盘改为 15% 静态幽蓝 | 见键盘背光 | ASense 确认下发，硬件无法回读 | 在 ASense 重新选择动态灯效 |
| 2026-12-22 | L4 → L5 → L6 · GNOME 和 Niri | Super+Enter 分别启动 Kitty 和 Alacritty，统一 Nord 配色、字形和红牛图案 | 见双桌面终端 | 两种桌面选择、隔离启动、Fish 和 16 色比对通过。快捷键已读回，未模拟物理按键 | 见双桌面终端和 `~/.local/state/terminal-20261222/` |
| 2026-12-22 | L6 · Kitty 专属，两个桌面可用 | 《猜火车》启动横幅、橙黑配色和 Fish 提示符，Alacritty 保留 Nord 和红牛 | 见双桌面终端 | 隔离启动验证 Kitty 图像命令及两种欢迎函数，已向原 Kitty 发送配置重载信号 | 见 before-trainspotting 备份 |
| 2026-12-22 | L4 ← L3/L5/L6 · 普通 GNOME | Choose Life 图库、双配色 Shell 和 Super+Enter 的 Kitty 专属配色 | 见 [Choose Life](#choose-life) | 实机回读壁纸和终端命令，独立会话验证扩展与应用。主会话扩展待重登，Niri 仅静态验证 | `~/ai-dojo/choose-life/choose-life rollback` |
| 2026-12-22 | L4 → L5/L6 · 普通 GNOME | 00 铁路常驻、9 张新剧照、输入法双配色、Kitty ASCII 欢迎页 | 见 [Choose Life](#choose-life) 和 [双桌面终端](#双桌面终端) | 壁纸和双桌面终端选择已回读，隔离会话验证候选框、字符画及回滚。主会话配色待重登 | 项目 rollback，旧图库和配置在项目 `backups/stills/` |
| 2026-12-22 | L4 → L5/L6 · 普通 GNOME | 13 锁屏、候选框褪色橙、Kitty 半透明与左 Alt+V 图文分流 | 见 [Choose Life](#choose-life) 和 [双桌面终端](#双桌面终端) | 实机 Kimpanel 活动，xremap 已重载。独立会话验视觉、图文分流和回滚。锁屏待重登，实键待测 | 项目 rollback，改动前原件在 backups/lock |
| 2026-12-22 | L6 → L5/L4/L3 · 当前用户两桌面 | Codex 自动识别 GNOME 和 Niri，默认保留独立桌面 | 见 Codex 浏览器与桌面操作，工具目录 wayland-guard | 嵌套 Niri 和隔离 GNOME 已测，主桌面扩展和共享待验 | 停用 Desktop Control，恢复 rollback-gnome-20261222 |
| 2026-12-28 | L6 → L5/L3 · 当前用户两桌面 | Computer Use 默认无窗口后台，可指定前台 | 工具目录 wayland-guard、background/ 和 desktop-use 规则 | GNOME 下两种显示协议的测试应用及目标切换通过，前台授权、微信及 Niri 登录环境待验 | rollback-background-20261228 |
| 2026-12-28 | L6 → L5/L4/L3 · 当前用户两桌面 | 默认旁观，可选前台，增加暂停与 Freefall 离线标注 | 工具目录 OBSERVE.md、应用菜单、Niri rules.kdl | 画面、暂停恢复、隔离 GNOME 演示和嵌套 Niri 焦点通过。GNOME 自动移动未启用，在线功能未接入 | rollback-observe-20261228 |
| 2026-12-28 | L1 → L6 · 整机及当前用户 | 局域网投屏仅放行指定大屏 | `/etc/ufw/user.rules`、`~/ai-dojo/lan-cast/` | 已核对持久规则和 GNOME 本机观看页，实屏及 Niri 待验 | 停临时服务，按编号撤销对应 UFW 规则 |
| 2026-12-28 | L6 → L1 · 当前用户 GNOME | 投屏固定使用 Wi-Fi 回包，指定大屏可用短网址 | `~/ai-dojo/lan-cast/horion` | 已验回环跳转和接口绑定，实屏待验 | 停服务并恢复 `lan-cast.py.before-wifi` |
| 2026-12-28 | L6 → L1/L5 · 整机安装、当前用户 GNOME | 增加安卓大屏遥控和命令行入口 | `~/.local/bin/horion`、`~/ai-dojo/lan-cast/horion-remote` | 已验 ADB 重连、命令执行、遥控进程启动，交互及 Niri 待验 | 关闭遥控和无线调试，移除快捷链接 |
| 2026-12-28 | L6 → L1/L5 · GNOME、指定 Wi-Fi 和整机临时放行 | Moonlight 串流按次解锁，旧网页服务已停 | `~/.local/bin/horion-cast`、`/usr/local/sbin/horion-gate`、NetworkManager | 直连和锁定已验，配对与串流待验 | 退出会话，按正文撤回入口和直连规则 |
| 2026-12-28 | L6 → L5 · 当前用户 GNOME | 应用菜单增加「玉林市井投屏」和「退出玉林市井投屏」 | `~/.local/share/applications/local.HorionCast.desktop`、`local.HorionStop.desktop`、`~/.local/bin/horion-stop` | 配对和串流已通，退出入口实测 9 秒断开，启动图标的完整流程待验 | 移除两个菜单文件、快捷链接及 `~/ai-dojo/lan-cast/horion-stop` |
| 2026-12-28 | L1 · 整机 | 删除大屏访问旧网页投屏的 TCP 8765 放行规则 | `/etc/ufw/user.rules` | 已核对规则不存在 | 需要网页投屏时重新放行指定大屏 |
| 2026-12-28 | L4 ← L5 · 当前用户 GNOME | 修补搜索框退格和回车失效 | `~/.local/share/gnome-shell/extensions/search-focus-fix@local/` | 隔离会话复现并对照通过，主会话待重登 | 停用扩展并删除目录，见 [GNOME 搜索框补丁](#gnome-搜索框补丁) |
| 2026-12-28 | L5 · 当前用户，两桌面共用 | WowType 打开 in=ing 模糊音 | `~/.config/fcitx5/conf/wowtype.conf` | 隔离 Fcitx5 用 31 个词句对照，运行中的设置已回读，日常使用待观察 | 在 WowType 设置关闭模糊音，或删除该文件的 Fuzzy 各行后重载 |
| 2026-12-28 | L4 ← L3/L5/L6 · 当前用户 niri+DMS | niri 换上 Choose Life：景深时钟、总览发车牌，顶栏、锁屏、Alacritty、候选框同色 | 见 [Choose Life · niri](#choose-life--niri) | 隔离会话实看并往返切换，实机已应用，锁屏已目视，桌面待本人解锁后看 | `choose-life-niri off` |
| 2026-12-28 | L6 ← L4 · 当前用户两桌面 | 加入微信 4.1.13 菜单入口 | `~/.local/opt/wechat/`、`~/.local/share/applications/wechat.desktop` | 搜索与隔离启动通过，未登录 | 移走入口和程序目录，保留下载原件 |
| 2026-12-28 | L6 → L5/L1 · GNOME 指定 Wi-Fi | 玉林市井投屏按当前地址直连，跳过异常发现记录 | `~/ai-dojo/lan-cast/horion-{remote,cast,gate}` | 遥控、直连复查通过，防火墙清理仅模拟，新版实播待验 | 恢复三个 `.before-dhcp` 副本，断开 Wi-Fi 清除临时路由 |
| 2026-12-28 | L6 → L1/L5 · 当前用户 GNOME 与 niri | 投屏解锁改回只运行 root 所有的脚本，Sunshine 随桌面会话停止和启动 | `~/ai-dojo/lan-cast/horion-cast`、`/usr/local/sbin/horion-gate`、`~/.config/systemd/user/app-dev.lizardbyte.app.Sunshine.service.d/session.conf` | 已配置，版本核对和单元依赖已验。新版 root 脚本待本人安装，实投和切换桌面待验 | 按投屏章节用 `.before-dhcp` 副本恢复，删除 `session.conf` 后 `systemctl --user daemon-reload` |
| 2026-12-28 | L1 → L3 · 整机，发生在 niri | 故障记录，未改配置。11:19 内屏持续闪烁，内核日志为 i915 `GPU HANG`、GuC 重置失败、`device wedged` | `journalctl -k -g "GPU HANG\|wedged"` | 重启后核显无报错。触发原因未确定，当时有微信、scrcpy 和 niri 在用核显 | 再次出现先存日志再重启 |
| 2027-01-01 | L0–L6 · 仓库，实机未改 | 交还机器前把实际配置、自写脚本和工具、GNOME 键值、软件与服务清单整份入库，旧方案移到 `legacy/` | [RESTORE.md](RESTORE.md) | 与实机逐文件比对一致，已查凭据和地址。未在新机器上恢复过 | 旧仓库状态在提交 `4a87a4d` |
