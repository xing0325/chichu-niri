# GNOME 与 Niri 的桌面工具

Codex 每次启动 wayland-guard 都会检查 Wayland 套接字对端进程。GNOME 用同目录 wayland-mcp-gnome --portal，Niri 使用 ~/.local/bin/wayland-mcp。未知桌面停止。不要把裸 CLI 当成已选择目标的 MCP 连接。

GNOME 版基于 alex-oleshkevich/wayland-mcp v0.6.0（96131e6b47c055490290c3fb70726ecc8bba4c45）。原版 capture_any 只在收到 “not advertised” 时尝试 Portal，wayland.rs 返回的措辞不同。补丁统一措辞，并移除剪贴板授权和触屏请求，增加 portal_close 断开共享。重新构建时在该版本干净源码根目录执行（工具目录绝对路径记作 D）：

    patch -p1 < "$D/gnome-portal.patch"
    CARGO_PROFILE_DEV_DEBUG=0 cargo build --locked --bin wayland-mcp
    install -m700 target/debug/wayland-mcp "$D/wayland-mcp-gnome.new"
    mv "$D/wayland-mcp-gnome.new" "$D/wayland-mcp-gnome"

升级时先检查上游修复情况。以实际授权后的截图验证，不能只看 doctor。GNOME 共享授权面向显示器，裁剪发生在获得画面之后。结束时用 portal_close 或断开连接，拒绝时停止。新连接的授权等待上限为 45 秒。

desktop-window backend 检查会话。窗口命令见 ~/.codex/skills/desktop-use/SKILL.md。GNOME 的 Desktop Control 扩展位于 ~/.local/share/gnome-shell/extensions/desktop-control@local/。重新登录后由本人启用。启用时，同一会话可访问该总线的程序也能列出应用标识、焦点与工作区，切换工作区及聚焦窗口。接口不返回标题，不接受脚本。停用该扩展即撤销这些能力。概览使用 Shell 已有接口。

回退时将 rollback-gnome-20261222/wayland-guard 还原到工具目录，AGENTS.md 还原到 ~/.codex/，desktop-use.md 还原到 ~/.codex/skills/desktop-use/SKILL.md。保留此后用户变更。重启 Codex。
