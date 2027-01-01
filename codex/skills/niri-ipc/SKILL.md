---
name: niri-ipc
description: 在 CachyOS 的 Niri 会话使用原生 IPC 查询窗口、聚焦应用、切换工作区、移动窗口、调宽及切换浮动。适用于 fish 和嵌套 Niri。
---

先核对桌面。普通终端的 niri msg 控制主桌面。沙盒内通过 desktop-use 的 app_launch 运行 niri，确认 NIRI_SOCKET 的父目录是同一个沙盒的 XDG_RUNTIME_DIR，不能从宿主终端直接操作。地址缺失或不匹配就停下。
先用以下只读查询，仅在重名需要区分时读取必要的窗口标题。保存原焦点、工作区和浮动状态。多个目标不确定时询问。
```fish
niri msg -j windows | jq 'map({id,app_id,workspace_id,is_focused,is_floating})'
niri msg -j workspaces | jq 'map({id,idx,name,is_focused,output})'
niri msg -j focused-window | jq '{id,app_id,workspace_id}'
```
按需执行单条。将 WIN 替换为窗口 id，WS 替换为工作区当前 idx 或名称（非内部 id）。工作区会动态重排，每次动作前后重新查询。切换焦点后先核对 id 再输入。
```fish
niri msg action focus-window --id WIN
niri msg action focus-workspace WS
niri msg action move-window-to-workspace --window-id WIN --focus false WS
niri msg action set-window-width --id WIN 520
niri msg action toggle-window-floating --id WIN
```
仅在当前浮动状态和预期不同时切换。调宽后读 layout.window_size。测试完成恢复原焦点和布局。关闭前确认未保存数据，可能导致数据丢失时须经用户确认。不要按标题猜测后批量操作。
