# chichu-niri · 我的 Linux 桌面地图

**CachyOS 上主用 GNOME，保留 niri+DMS。** 我希望换桌面后，左 Alt 仍能复制粘贴，右 Alt 仍能按住说话，截图也仍然只在按下 Shift 时保存。

[GNOME 使用记录](docs/awsome-chichu-gnome.md) · [12 月 13 日实测与待验项](LINUX_2026-12-13.md) · [按层查配置](MY_LINUX_CONFIG.md#分层索引) · [按习惯查实现](MY_LINUX_CONFIG.md#习惯对照表) · [切换桌面](MY_LINUX_CONFIG.md#切换桌面) · [维护规范](AGENTS.md) · [变更记录](MY_LINUX_CONFIG.md#变更记录) · [换机恢复](RESTORE.md)

![系统从 Limine 引导到 CachyOS，经 GDM 选择 niri+DMS 或 GNOME。下方列出希望共用的操作习惯。](docs/linux-map.svg)

本机配置总目录为 `~/ai-dojo/awsome-chichu-CachyOS/`。本仓库位于其中的 `chichu-niri/`。同级的 `chichu-fan/` 和 `desktop-tools/` 在 [tools/](tools/README.md) 留有副本，详见[目录与回退](MY_LINUX_CONFIG.md#维护与清理)。

Codex 默认旁观独立 Sway 桌面，可指定前台。操作主桌面时按会话选用 Niri IPC 或 GNOME Shell 与 Portal。[查看验证范围和回退](MY_LINUX_CONFIG.md#习惯对照表)。

## 换到新机器

这台 Acer 在 2027-01-01 交还前，把实际在用的配置整份存了进来。**从 [RESTORE.md](RESTORE.md) 开始**，里面有仓库和实机的对应关系、恢复步骤，以及哪些只适合这台机器。主题和壁纸在 [choose-life](https://github.com/xing0325/choose-life)。笔记、记录、对话等私人内容在私有仓库 [chichu-linux-private](https://github.com/xing0325/chichu-linux-private)。**忘了东西放哪，看[存放索引](RESTORE.md#东西都存在哪)。**

`config/` 对应 `~/.config`，`local/` 对应 `~/.local`，`system/` 对应根目录，[tools/](tools/README.md) 是自己写的工具，[legacy/](legacy/README.md) 是退役方案。

## 想改哪里

| 我想改的体验 | 从哪里下手 | 换桌面时怎么办 |
| --- | --- | --- |
| Super+Enter 与终端外观 | [双桌面终端](MY_LINUX_CONFIG.md#双桌面终端) | GNOME 用 [Choose Life](MY_LINUX_CONFIG.md#choose-life) 剧照图库、锁屏背景、候选框配色及半透明 Kitty，左 Alt+V 分流图片和文字，Niri 用同一风格的 Alacritty、景深时钟和总览发车牌，`choose-life-niri off` 换回，共用 Fish |
| 开机输入密码的页面 | GDM 登录界面 | 同一个登录管理器可以继续用 |
| 查看风扇转速、切换自动和全速 | [DMS 顶栏或 Super+S → 风扇](MY_LINUX_CONFIG.md#风扇控制) | 同一账号共用 ASense 和 chichu-fan，GNOME 待验 |
| 修改闲置动画和锁屏 | Niri 的 OLED 动画服务与 DMS 锁屏 | 其他桌面独立管理空闲时间 |
| 调整窗口、焦点和工作区 | Niri 的布局、规则和快捷键 | 为新合成器另写一套 |
| 让中文输入、语音和截图保持顺手 | 先看习惯对照表，再查输入法、改键与桌面命令 | 保留操作，逐项测试新桌面的实现 |

2026-12-22 开始主用 **GNOME**，GDM 可切回 **niri+DMS**，另有 GNOME Classic。已撤下重复 Niri 入口，卸载 Hyprland 和 Noctalia，归档 Omarchy。12 月 14 日更新了 DMS 锁屏操作。空框按回车用 Howdy 刷脸，输入密码后按回车只验密码。升级 DMS 后需复核本地界面补丁。开机登录仍用密码。Niri 的 Karing 自启和 OLED 动画已验证。GNOME 独立自启已验证跳过已有 Karing，冷启动待验。Spokenly 已启动，语音回填和 Codex 登录待测。
