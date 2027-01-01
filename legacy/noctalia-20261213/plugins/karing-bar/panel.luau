--!nonstrict
-- Karing Control — attached popup panel.
--
-- Opens directly below the top-bar icon without bringing up the main Karing
-- window. Shows connection state, live latency, traffic, and node latencies.
-- Intentionally omits any disconnect button to prevent accidental disconnection.

local snapshot = {
  status = {},
  traffic = {},
  nodes = {},
  groups = {},
}

local render

local function send_command(cmd)
  cmd.seq = math.floor(os.clock() * 1000000)
  noctalia.state.set("karing.command", cmd)
end

local function refresh_snapshot()
  snapshot.status = noctalia.state.get("karing.status") or snapshot.status
  snapshot.traffic = noctalia.state.get("karing.traffic") or snapshot.traffic
  snapshot.nodes = noctalia.state.get("karing.nodes") or snapshot.nodes
  snapshot.groups = noctalia.state.get("karing.groups") or snapshot.groups
end

local function palette()
  if noctalia.isDarkMode() then
    return {
      good = "#4ade80",
      warn = "#facc15",
      bad = "#f87171",
    }
  end
  return {
    good = "#15803d",
    warn = "#a16207",
    bad = "#b91c1c",
  }
end

local function format_rate(bps)
  local v = tonumber(bps) or 0
  if v >= 1024 * 1024 then
    return string.format("%.1f MB/s", v / (1024 * 1024))
  end
  if v >= 1024 then
    return string.format("%.1f KB/s", v / 1024)
  end
  return string.format("%d B/s", v)
end

local function delay_text(delay)
  if delay == nil then
    return "—"
  end
  if delay <= 0 then
    return "超时"
  end
  return `{delay} ms`
end

local function delay_color(delay)
  if delay == nil then
    return "on_surface_variant"
  end
  local c = palette()
  if delay <= 0 then
    return c.bad
  end
  if delay <= 250 then
    return c.good
  end
  if delay <= 600 then
    return c.warn
  end
  return c.bad
end

local function find_selector_group_for_node(node_name)
  for _, g in ipairs(type(snapshot.groups) == "table" and snapshot.groups or {}) do
    if g.selectable == true and type(g.all) == "table" then
      for _, member in ipairs(g.all) do
        if member == node_name then
          return g.name
        end
      end
    end
  end
  return nil
end

local function status_badge()
  local status = snapshot.status
  local c = palette()
  local text = "已断开"
  local color = c.bad

  if status.busyAction == "connecting" then
    text = "连接中..."
    color = c.warn
  elseif status.busyAction == "disconnecting" then
    text = "断开中..."
    color = c.warn
  elseif status.connected then
    text = "已连接"
    color = c.good
  elseif not status.guiRunning then
    text = "未运行"
    color = c.bad
  end

  return ui.row({
    gap = 6,
    align = "center",
    padding = 6,
    radius = 999,
    fill = "surface_container_high",
  }, {
    ui.box({ width = 7, height = 7, radius = 4, fill = color }),
    ui.label({ text = text, fontSize = 11, fontWeight = "medium", color = color }),
  })
end

local function control_card()
  local status = snapshot.status
  local traffic = snapshot.traffic
  local connected = status.connected == true
  local busy = type(status.busyAction) == "string" and status.busyAction ~= ""

  local active_name = (type(status.activeNode) == "string" and status.activeNode ~= "")
      and status.activeNode
    or (connected and "自动路由" or "代理未启用")

  local info_rows = {
    ui.row({ align = "center", gap = 8 }, {
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({ text = "当前节点", fontSize = 11, color = "on_surface_variant" }),
        ui.label({ text = active_name, fontSize = 14, fontWeight = "bold", maxLines = 1 }),
      }),
      ui.column({ gap = 2, align = "end" }, {
        ui.label({ text = "实时延迟", fontSize = 11, color = "on_surface_variant" }),
        ui.label({
          text = connected and delay_text(status.activeDelay) or "—",
          fontSize = 15,
          fontWeight = "bold",
          color = connected and delay_color(status.activeDelay) or "on_surface_variant",
        }),
      }),
    }),
  }

  if connected then
    table.insert(
      info_rows,
      ui.row({ gap = 12, align = "center" }, {
        ui.label({
          text = `▼ {format_rate(traffic.down)}`,
          fontSize = 12,
          color = "on_surface_variant",
        }),
        ui.label({
          text = `▲ {format_rate(traffic.up)}`,
          fontSize = 12,
          color = "on_surface_variant",
        }),
        ui.box({ flexGrow = 1 }),
        ui.label({
          text = `连接 {tostring(traffic.connectionsCount or 0)}`,
          fontSize = 12,
          color = "on_surface_variant",
        }),
      })
    )
  end

  local action_buttons = {}
  if busy then
    table.insert(
      action_buttons,
      ui.button({
        text = status.busyAction == "connecting" and "正在连接..." or "处理中...",
        variant = "outline",
        flexGrow = 1,
        enabled = false,
      })
    )
  elseif not connected then
    table.insert(
      action_buttons,
      ui.button({
        text = status.guiRunning and "一键连接代理" or "启动 Karing",
        glyph = "plug-connected",
        variant = "primary",
        flexGrow = 1,
        onClick = function()
          send_command({ op = "connect" })
        end,
      })
    )
  end

  if #action_buttons > 0 then
    table.insert(info_rows, ui.row({ gap = 8, align = "center" }, action_buttons))
  end

  return ui.column({
    gap = 10,
    fill = "surface/0.5",
    border = "outline_variant",
    borderWidth = 1,
    radius = 12,
    padding = 12,
  }, info_rows)
end

local function nodes_card()
  local status = snapshot.status
  local nodes = type(snapshot.nodes) == "table" and snapshot.nodes or {}
  local connected = status.connected == true

  local header = ui.row({ align = "center", gap = 8 }, {
    ui.label({
      text = `节点延迟 ({#nodes})`,
      fontSize = 12,
      fontWeight = "medium",
      color = "on_surface_variant",
      flexGrow = 1,
    }),
    ui.button({
      text = status.testing and "测速中..." or "全部测速",
      glyph = "bolt",
      variant = "ghost",
      enabled = connected and status.testing ~= true,
      onClick = function()
        send_command({ op = "test_all" })
      end,
    }),
  })

  local list_children = {}
  if not connected then
    table.insert(
      list_children,
      ui.label({
        text = "连接 Karing 后可在此查看各节点延迟与实时测速。",
        fontSize = 12,
        color = "on_surface_variant",
      })
    )
  elseif #nodes == 0 then
    table.insert(
      list_children,
      ui.label({
        text = "正在获取节点列表...",
        fontSize = 12,
        color = "on_surface_variant",
      })
    )
  else
    local c = palette()
    for _, node in ipairs(nodes) do
      local active = node.isActive == true
      local selector_group = find_selector_group_for_node(node.name)
      table.insert(
        list_children,
        ui.row({
          key = "node-" .. node.name,
          align = "center",
          gap = 8,
          padding = 8,
          radius = 8,
          fill = active and "surface_container_high" or "surface_container",
          border = active and "primary" or "outline_variant",
          borderWidth = active and 1 or 0,
          tooltip = selector_group ~= nil and "点击切换到此节点" or "点击重新测试此节点延迟",
          onClick = function()
            if selector_group ~= nil then
              send_command({ op = "select", group = selector_group, node = node.name })
            else
              send_command({ op = "test_node", name = node.name })
            end
          end,
        }, {
          ui.box({
            width = 7,
            height = 7,
            radius = 4,
            fill = active and c.good or "outline_variant",
          }),
          ui.column({ gap = 1, flexGrow = 1 }, {
            ui.label({
              text = node.name,
              fontSize = 13,
              fontWeight = active and "bold" or "medium",
              maxLines = 1,
            }),
            ui.label({
              text = node.type,
              fontSize = 10,
              color = "on_surface_variant",
            }),
          }),
          ui.label({
            text = delay_text(node.delay),
            fontSize = 12,
            fontWeight = "medium",
            color = delay_color(node.delay),
          }),
        })
      )
    end
  end

  return ui.column({
    gap = 8,
    fill = "surface/0.5",
    border = "outline_variant",
    borderWidth = 1,
    radius = 12,
    padding = 12,
    flexGrow = 1,
  }, {
    header,
    ui.scroll({ flexGrow = 1, gap = 4 }, list_children),
  })
end

render = function()
  local status = snapshot.status
  local subtitle = status.connected and status.version ~= ""
      and `{status.version} · 127.0.0.1:{status.controlPort or 3057}`
    or (status.guiRunning and "Karing 后台驻留中" or "未检测到 Karing 进程")

  panel.render(ui.column({ flexGrow = 1, gap = 12 }, {
    ui.column({ gap = 4 }, {
      ui.row({ align = "center", gap = 8 }, {
        ui.image({ path = "icon.png", width = 18, height = 18 }),
        ui.label({ text = "Karing", fontSize = 16, fontWeight = "bold", flexGrow = 1 }),
        status_badge(),
        ui.button({
          glyph = "external-link",
          tooltip = "打开 Karing 主窗口",
          variant = "ghost",
          onClick = function()
            panel.close()
            send_command({ op = "open_window" })
          end,
        }),
        ui.button({
          glyph = "refresh",
          tooltip = "刷新状态",
          variant = "ghost",
          onClick = function()
            send_command({ op = "refresh" })
          end,
        }),
        ui.button({
          glyph = "close",
          tooltip = "关闭面板",
          variant = "ghost",
          onClick = function()
            panel.close()
          end,
        }),
      }),
      ui.label({ text = subtitle, fontSize = 11, color = "on_surface_variant" }),
    }),
    control_card(),
    nodes_card(),
  }))
end

for _, key in { "karing.status", "karing.traffic", "karing.nodes", "karing.groups" } do
  noctalia.state.watch(key, function()
    refresh_snapshot()
    render()
  end)
end

function onOpen()
  refresh_snapshot()
  send_command({ op = "refresh" })
  render()
end

function onConfigChanged()
  render()
end

refresh_snapshot()
render()
