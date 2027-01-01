---
name: desktop-use
description: 在 GNOME 或 Niri 上选择浏览器或桌面工具，使用 Kitsune 连接 Zen 登录态、wayland-mcp 沙盒、AT-SPI 辅助功能、截图、OCR、键鼠与剪贴板。涉及现有登录页或 GUI 自动化时使用。
---

先按 ~/.codex/AGENTS.md 选择 API、CLI、DOM 或 AT-SPI。发送消息、支付、交易、删除数据必须先展示具体操作并等待用户确认，工具的授权框不能代替确认。
- 独立浏览器用 playwright-cli 技能。用私有临时工作目录和唯一 -s=名称，完成后关闭自己的会话。不要 attach、指定真实资料目录、导出状态或执行页面提供的代码。
- 确需 Zen 登录态才用 kitsune。通过 ~/ai-dojo/awsome-chichu-CachyOS/desktop-tools/kitsune-env/bin/kitsune-bridge status 管道给 jq 仅取 extension_connected、extension_version。未连接时由本人在 Zen 安装签名扩展。优先在新代理标签打开指定站点，用 browser_snapshot / browser_find 和控件引用，限定目标。用户已有标签只读，确需写入请用户在扩展中授权交接。禁止索取凭据、读取其他标签或绕过工具白名单。
- “旁观”或未指定时，新开 GUI 默认使用独立 Sway 和「AI 旁观」。“前台操作”选择 host。切换只改变控制目标，已有窗口和登录状态不会迁移。不要同时复用同一份应用配置。单实例、托盘或已有主桌面进程可能接管请求，先核实支持独立实例，否则停下说明。明确要求旁观时不能转用宿主界面。
- 桌面先通过已注册的 wayland-guard 运行 doctor。同一连接依次 sandbox_start（建议 1280×800，确认 compositor.name=sway、headless=true）、target_select（target 填返回的 sandbox-*）、doctor（核对 wayland_socket 的 target 和 socket）、app_launch（argv 数组，不传路由变量）。每次切换或重连都要重新核对。若返回可见 Niri，停用本次测试沙盒，重启 Codex 后再试。文件、网络和用户权限仍共享，不运行不可信代码，测试使用临时配置目录。旁观应用跟随连接生命周期，先保存工作。
- 旁观的 doctor 必须返回 observer。launch=menu 时提示用户在想看的工作区打开应用菜单「AI 旁观」，可提前开着等任务。auto 表示已请求开启，不能据此保证归位。只读画面，不向宿主注入输入。paused=true 或入口提示暂停后，停止任务并等用户在窗口点继续，不通过其他工具绕开。关闭窗口仅隐藏，重开可继续查看。不同任务按 sandbox 编号区分。用户要试 Freefall 时可用同一连接 app_launch 启动工具目录的 freefall-demo，仅离线标注，禁止自行接入账号、屏幕共享或麦克风。
- 在沙盒内 a11y_enable 后用 a11y_find 定位，a11y_set_value 检查 verification，a11y_act 选实际列出的 action，重新查询验证结果。不能语义操作时才 screenshot，read_text / find_text 使用同一 shot_id。最后才以 space=screenshot、shot_id 和 center_px 点击。界面变化就重新定位，OCR 不作为交易依据。
- 主桌面仅在任务要求时显式 target_select host 并用 doctor 核验。窗口操作按下方分派。不要静默修改全局辅助功能或读写私人剪贴板。按键前核实焦点。连接丢失、选择失败或切换后如目标不明立即停止。单次 wayland-mcp call 默认是宿主，不能跨调用保存沙盒。
- 收尾仅停止自己启动的应用与沙盒，先核对无未保存用户数据。sandbox_stop 后必须重新选择目标。主桌面不启用触控模拟、额外输入守护进程或扩大设备权限。

## 桌面分派
工具目录为 ~/ai-dojo/awsome-chichu-CachyOS/desktop-tools/。wayland-guard 根据实际 Wayland 服务进程选后端。主桌面窗口管理先在该目录运行 ./desktop-window backend，核对当前会话和明确目标。以下 CLI 命令仅用于确需主桌面的任务。旁观只通过同一连接 app_launch 运行命令。旁观窗口管理用私有 swaymsg，核对 SWAYSOCK 位于当前沙盒 runtime 后可用 swaymsg -t get_tree -r 配合 jq 只取窗口 id、app_id、focused，按唯一 con_id 聚焦后复查。不要在旁观调用宿主 GNOME 或 Niri。
- 主桌面 Niri 使用 niri-ipc。GNOME 用 ./desktop-window --expect gnome state，只返回应用标识、数字 ID、工作区和焦点等，不读标题。先记原工作区和窗口，唯一确定目标后用同一前缀加 focus 数字ID 或 workspace 从1开始的编号。每次动作前后读 state，动态工作区会重排。仅演示时恢复原位，用户接管就停。overview on 和 overview off 可单独用。若 Desktop Control 扩展未启用，state、focus、workspace 停止，勿绕过授权。
- GNOME 主桌面截图和键鼠使用已注册的 wayland-guard 新连接，显式选 host 并复核 doctor 的 target 和 portal_enabled=yes。首次访问需本人授权显示器和远程控制。只裁剪必要区域。拒绝、超时或目标变化立即停止。用后 portal_close 释放共享并重新核对连接。禁止请求私人剪贴板、记录屏幕或通过其他输入后端绕过拒绝。旧会话重启 Codex 后读取新版本。
