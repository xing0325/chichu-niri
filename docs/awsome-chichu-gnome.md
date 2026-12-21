# awsome-chichu-gnome

2026-12-22 开始在 CachyOS 上主用 GNOME。保留 niri+DMS，两个桌面共用家目录。切换前保存工作、注销，在 GDM 点用户名后从齿轮选择桌面。普通 GNOME 已登录，Classic 未测。

## 每天怎么用

| 操作 | GNOME 实现 | 验证进度 |
| --- | --- | --- |
| Super + Enter 打开终端 | GNOME 直接启动 Kitty，Niri 保留 Alacritty。Kitty 用《猜火车》主题，Alacritty 保留 Nord 和红牛 | GNOME 键位已回读，隔离启动通过 |
| 登录后打开 Karing | L4 → L5 → L6，GNOME 会话拉起用户服务，已有进程就跳过，手动退出后不重启 | 已验证跳过已有实例，待下次登录检查冷启动 |
| CapsLock 切中英、左 Alt 复制粘贴 | L5，desktop-remap@gnome.service、xremap 扩展和 Fcitx5 | 服务运行，当前输入法是 WowType，Kimpanel 和主题扩展活动 |
| 右 Alt 按住说话 | L5 → L6，F14 交给 Spokenly，GNOME 用 XWayland 兼容层 | 启动成功，模拟验证粘贴分流，待实测识别与回填 |
| CapsLock + S/W/F 截图，加 Shift 存档 | L5 → L3/L4，desk-habits 扩展接收 F15–F20 | 扩展活动，待逐项实测 |
| Super + 数字切工作区，H/J/K/L 移焦点 | L3/L4，Mutter 配合 desk-habits | 固定 9 个工作区，Super+1 配置已读回 |
| Super + Alt + L 锁屏 | L3/L4 → L2，GNOME Shell 和 GDM | 键位已读回，待实测解锁。Howdy 仅用于 DMS |
| 共享屏幕 | L5，GNOME Portal 负责让应用选择共享内容 | 服务运行，待会议实测 |

## 下次登录的检查顺序

1. 先不手动打开 Karing。运行 `systemctl --user is-active karing-gnome.service` 和 `pgrep -u "$USER" -xc karing`。若服务未运行但已有一个进程，查看 `systemctl --user show karing-gnome -p Result` 判断是否跳过。
2. 在空白草稿中用右 Alt 说一句短话，检查只插入一次。终端用 Ctrl+Shift+V，普通应用用 Ctrl+V。检查 Codex 联网，之前出现过登录超时。
3. 用无敏感内容的窗口测试截图与共享，再试锁屏和唤醒。需要 DMS 风扇面板或 OLED 动画时仍可切回 niri+DMS。

## 配置与回退

- `~/.config/systemd/user/karing-gnome.service` 挂到 `gnome-session.target`，只匹配普通 GNOME。用 `systemctl --user disable karing-gnome.service` 取消下次自启。保留 Niri 的 `karing-dms.service`。
- `~/.config/autostart/Spokenly.desktop` 调用 `~/.local/bin/spokenly`。GNOME 缺少悬浮层协议 wlr-layer-shell，因此指定 X11 后端。私有 `~/.local/opt/spokenly/bin/wtype` 通过 xremap 查询窗口类别，再由 ydotool 模拟粘贴，查询失败、无焦点或焦点在 Spokenly 时跳过。Niri 继续走原分支。
- 退出 Spokenly 后，可把 `~/.local/state/gnome-adapt-20261222/` 下的 spokenly 和 wtype 分别复制回上述路径。旧版在本机 GNOME 启动时会退出。
- [跨桌面手册](https://github.com/xing0325/chichu-niri/blob/main/MY_LINUX_CONFIG.md) 记录共用配置与变更历史。
