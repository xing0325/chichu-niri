--!nonstrict
-- Karing Control — top bar widget.
--
-- Displays Karing icon, status dot, and live latency directly on the bar.
-- Left-click opens the attached popup panel right beneath the bar icon
-- (never opens the main Karing window). Middle-click triggers a latency test.

local PANEL_ID = "local/karing-bar:panel"

local function format_rate(bps)
  local v = tonumber(bps) or 0
  if v >= 1024 * 1024 then
    return string.format("%.1f MB/s", v / (1024 * 1024))
  end
  if v >= 1024 then
    return string.format("%.0f KB/s", v / 1024)
  end
  return string.format("%d B/s", v)
end

local function palette()
  if noctalia.isDarkMode() then
    return {
      good = "#4ade80",
      warn = "#facc15",
      bad = "#f87171",
      muted = "#94a3b8",
    }
  end
  return {
    good = "#15803d",
    warn = "#a16207",
    bad = "#b91c1c",
    muted = "#64748b",
  }
end

local function send_command(cmd)
  cmd.seq = math.floor(os.clock() * 1000000)
  noctalia.state.set("karing.command", cmd)
end

local function dot_and_text(status)
  local colors = palette()
  local show_node = noctalia.getConfig("show_node_name") == true

  if status.busyAction == "connecting" then
    return colors.warn, "连接中..."
  end
  if status.busyAction == "disconnecting" then
    return colors.warn, "断开中..."
  end

  if not status.connected then
    return colors.bad, status.guiRunning and "已断开" or "未运行"
  end

  local delay = status.activeDelay
  local dot_color = colors.good
  local delay_str = "在线"

  if status.testing then
    dot_color = colors.warn
    delay_str = delay ~= nil and delay > 0 and `{delay}ms` or "测速中"
  elseif delay ~= nil then
    if delay <= 0 then
      dot_color = colors.bad
      delay_str = "超时"
    elseif delay <= 250 then
      dot_color = colors.good
      delay_str = `{delay}ms`
    elseif delay <= 600 then
      dot_color = colors.warn
      delay_str = `{delay}ms`
    else
      dot_color = colors.bad
      delay_str = `{delay}ms`
    end
  end

  if show_node and type(status.activeNode) == "string" and status.activeNode ~= "" then
    local name = status.activeNode
    if #name > 14 then
      name = string.sub(name, 1, 13) .. "…"
    end
    return dot_color, `{name} · {delay_str}`
  end

  return dot_color, delay_str
end

local function render()
  local status = noctalia.state.get("karing.status") or {}
  local traffic = noctalia.state.get("karing.traffic") or {}

  local dot_color, label_text = dot_and_text(status)
  local vertical = barWidget.isVertical()

  local children
  if vertical then
    children = {
      ui.image({ path = "icon.png", width = 16, height = 16 }),
      ui.box({ width = 7, height = 7, radius = 4, fill = dot_color }),
    }
  else
    children = {
      ui.image({ path = "icon.png", width = 16, height = 16 }),
      ui.box({ width = 7, height = 7, radius = 4, fill = dot_color }),
      ui.label({
        text = label_text,
        fontSize = 12,
        fontWeight = "medium",
        color = status.connected and "on_surface" or dot_color,
      }),
    }
  end

  local container = vertical and ui.column or ui.row
  barWidget.render(container({ gap = 5, align = "center" }, children))

  -- Hover tooltip
  local status_line = status.connected and "已连接" or (status.guiRunning and "已断开" or "Karing 未运行")
  local delay_line = "—"
  if status.activeDelay ~= nil then
    delay_line = status.activeDelay > 0 and `{status.activeDelay} ms` or "超时"
  end

  local tooltip = {
    { key = "状态", value = status_line },
  }
  if status.connected then
    table.insert(tooltip, { key = "当前节点", value = tostring(status.activeNode ~= "" and status.activeNode or "—") })
    table.insert(tooltip, { key = "实时延迟", value = delay_line })
    table.insert(tooltip, { key = "网速", value = `▼ {format_rate(traffic.down)}  ▲ {format_rate(traffic.up)}` })
    table.insert(tooltip, { key = "连接数", value = tostring(traffic.connectionsCount or 0) })
  end
  table.insert(tooltip, { key = "操作", value = "左键面板 · 中键测速" })

  barWidget.setTooltip(tooltip)
end

noctalia.state.watch("karing.status", function()
  render()
end)

noctalia.state.watch("karing.traffic", function()
  render()
end)

function update()
  noctalia.setUpdateInterval(5000)
  render()
end

function onConfigChanged()
  render()
end

function onClick()
  noctalia.togglePanel(PANEL_ID)
end

function onMiddleClick()
  send_command({ op = "test_all" })
end

render()
