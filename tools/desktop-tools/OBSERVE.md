# AI 旁观

默认旁观，明确指定前台才操作 host。新建 Computer Use 连接后按 desktop-use 技能先选目标、再 doctor。旁观应用在独立 Sway 里运行。background/README.md 中的无窗口后端仍提供输入隔离。

- 在应用菜单打开「AI 旁观」。可提前在想用的工作区打开。一起运行多个任务时按编号选择。画面只读，关闭窗口不等于暂停。暂停会拒绝所选目标的下一条桌面操作，已经在运行的程序和演示动画仍会运行。恢复需点继续并告知助手。停止或断开会话前先保存工作。
- GNOME 现有 Auto Move Windows 中为 local.CodexObserver.desktop 预设工作区 9。本人启用后才尝试自动打开。Niri 自动打开，规则禁止聚焦，按应用标识和进程查找窗口，再移到当前输出最后一个空闲工作区。
- 应用菜单「AI 旁观 · Freefall 离线演示」单独启动临时任务。freefall-demo 使用 bwrap 隔离网络、个人目录和音频，暴露临时显示连接，只运行 --demo。Freefall 0.19.0 来自 https://github.com/colonelpanic8/freefall/releases/tag/v0.19.0 ，已核对发布包摘要，手动更新。在线使用需另评估账号、语音及屏幕权限。
- 回退时先结束演示，保留后续手改。用 rollback-observe-20261228 中的原件还原 wayland-guard、~/.codex/AGENTS.md、~/.codex/skills/desktop-use/SKILL.md、~/.config/niri/cfg/rules.kdl。移走 ~/.local/share/applications/local.CodexObserver{,Demo}.desktop，Auto Move Windows 仅撤回此应用的规则。重启 Codex。
