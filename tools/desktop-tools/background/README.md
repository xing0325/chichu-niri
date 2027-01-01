# Computer Use 后台

新连接使用上级 wayland-guard。默认后台由 desktop-use 技能选择 sandbox_start → target_select sandbox-* → doctor → app_launch。前台选择 target_select host → doctor，GNOME 仍需本人授权。切换前先保存工作，停止或断开连接会结束后台应用。适用于可信程序，文件和网络仍共享。后台应用需支持独立实例。

2026-12-28 从 Arch 官方 extra 下载并用本机 archlinux.gpg 校验签名，私有提取 sway 1.12-4、wlroots0.20 0.20.3-2、libliftoff 0.5.0-1、libdisplay-info 0.4.0-1 的必要二进制、库及许可。未全局安装，无登录项。升级时手动更新并重测。bin/sway 限定无窗口模式，使用 pixman 软件绘制和系统 Xwayland，bin/swaymsg 复用加载器。wayland-guard 启动前核对 Wayland、IPC 和 X11 连接对端，首次启动应用前在空桌面发送一次 Shift 初始化虚拟键盘。上游配置格式变化或显示地址不匹配时停止。

回退先退出后台应用，核对后从上级 rollback-background-20261228 还原 wayland-guard、~/.codex/AGENTS.md 和 ~/.codex/skills/desktop-use/SKILL.md，保留后续手动改动，重启 Codex。原有 GNOME.md 的嵌套 Niri 说明仅供历史参考。
