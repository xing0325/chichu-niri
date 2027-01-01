--!nonstrict
-- Karing Control — background service.
--
-- Owns Karing process/DBus probing (via karing-ctl.py) and Clash Meta API
-- polling (127.0.0.1:<control_port>), publishing shared "karing.*" state to
-- the bar widget and attached control panel.

local DEFAULT_TEST_URL = "https://www.gstatic.com/generate_204"
local CTL_CMD = 'python3 "$HOME/.local/share/noctalia/plugins/karing-bar/karing-ctl.py"'

local META_TYPES = {
  Direct = true,
  Reject = true,
  RejectDrop = true,
  Compatible = true,
  Pass = true,
  Selector = true,
  URLTest = true,
  Fallback = true,
  LoadBalance = true,
  Relay = true,
}

local GROUP_TYPES = {
  Selector = true,
  URLTest = true,
  Fallback = true,
  LoadBalance = true,
}

local function log(msg)
  noctalia.log("[karing-bar/service] " .. tostring(msg))
end

local function safe_call(label, fn)
  local ok, err = pcall(fn)
  if not ok then
    log(label .. " failed: " .. tostring(err))
  end
end

local function decode(raw)
  if type(raw) ~= "string" or raw == "" then
    return nil
  end
  local ok, data = pcall(noctalia.json.decode, raw)
  if ok and type(data) == "table" then
    return data
  end
  return nil
end

-- ── Settings ────────────────────────────────────────────────────────────────

local settings = {
  test_url = DEFAULT_TEST_URL,
  refresh_interval = 3,
  auto_delay_interval = 30,
}

local function reload_settings()
  local url = noctalia.getConfig("test_url")
  if type(url) == "string" and noctalia.string.trim(url) ~= "" then
    settings.test_url = noctalia.string.trim(url)
  else
    settings.test_url = DEFAULT_TEST_URL
  end

  local interval = tonumber(noctalia.getConfig("refresh_interval")) or 3
  settings.refresh_interval = math.max(1, math.min(30, math.floor(interval)))

  local auto_delay = tonumber(noctalia.getConfig("auto_delay_interval")) or 30
  settings.auto_delay_interval = math.max(10, math.min(300, math.floor(auto_delay)))

  noctalia.setUpdateInterval(settings.refresh_interval * 1000)
end

-- ── Runtime & Published State ───────────────────────────────────────────────

local controller = {
  port = 3057,
  secret = "",
}

local state = {
  status = {
    connected = false,
    guiRunning = false,
    serviceRunning = false,
    trayState = "unknown",
    trayAvailable = false,
    version = "",
    activeGroup = "",
    activeNode = "",
    activeDelay = nil,
    testing = false,
    busyAction = "",
    controlPort = 3057,
    lastError = "",
    lastDelayAt = 0,
  },
  traffic = {
    up = 0,
    down = 0,
    connectionsCount = 0,
    downTotal = 0,
    upTotal = 0,
  },
  nodes = {},
  groups = {},
}

local delay_overrides = {}
local tick_count = 0
local last_auto_delay_ts = 0
local ctl_status_pending = false
local delay_pending_count = 0
local traffic_stream = nil
local traffic_stream_epoch = 0

local function publish(key)
  noctalia.state.set("karing." .. key, state[key])
end

local function base_url()
  return `http://127.0.0.1:{controller.port}`
end

local function auth_headers()
  if controller.secret == "" then
    return {}
  end
  return { `Authorization: Bearer {controller.secret}` }
end

local function http_req(method, path, body, on_done)
  local headers = auth_headers()
  if body ~= nil then
    table.insert(headers, "Content-Type: application/json")
  end
  local req = {
    url = base_url() .. path,
    method = method,
    headers = headers,
  }
  if body ~= nil then
    req.body = noctalia.json.encode(body)
  end
  noctalia.http(req, function(res)
    safe_call("http " .. path, function()
      on_done(res)
    end)
  end)
end

local function is_http_ok(res)
  return res ~= nil and res.ok == true and res.status >= 200 and res.status < 300
end

-- ── Traffic Stream ──────────────────────────────────────────────────────────

local function stop_traffic_stream()
  traffic_stream_epoch += 1
  if traffic_stream ~= nil then
    pcall(traffic_stream.stop)
    traffic_stream = nil
  end
end

local function start_traffic_stream()
  if traffic_stream ~= nil or not state.status.connected then
    return
  end
  local epoch = traffic_stream_epoch
  local stream = noctalia.httpStream(
    {
      url = base_url() .. "/traffic",
      headers = auth_headers(),
    },
    function(line)
      safe_call("traffic stream", function()
        if epoch ~= traffic_stream_epoch or line == "" then
          return
        end
        local data = decode(line)
        if not data then
          return
        end
        local up = tonumber(data.up) or 0
        local down = tonumber(data.down) or 0
        if up ~= state.traffic.up or down ~= state.traffic.down then
          state.traffic.up = up
          state.traffic.down = down
          publish("traffic")
        end
      end)
    end,
    function()
      if epoch == traffic_stream_epoch then
        traffic_stream = nil
      end
    end
  )
  traffic_stream = stream
end

-- ── Active Node & Delay Helpers ─────────────────────────────────────────────

local function sync_active_delay()
  local active = state.status.activeNode
  if active == "" then
    state.status.activeDelay = nil
    return
  end
  if delay_overrides[active] ~= nil then
    state.status.activeDelay = delay_overrides[active]
    return
  end
  for _, node in ipairs(state.nodes) do
    if node.name == active then
      state.status.activeDelay = node.delay
      return
    end
  end
end

local function mark_disconnected(reason)
  local was_connected = state.status.connected
  state.status.connected = false
  state.status.version = ""
  state.status.activeNode = ""
  state.status.activeGroup = ""
  state.status.activeDelay = nil
  state.status.testing = false
  state.status.lastError = reason or ""
  if state.status.busyAction == "disconnecting" then
    state.status.busyAction = ""
  end
  stop_traffic_stream()

  if was_connected or state.traffic.up ~= 0 or state.traffic.down ~= 0 or state.traffic.connectionsCount ~= 0 then
    state.traffic.up = 0
    state.traffic.down = 0
    state.traffic.connectionsCount = 0
    publish("traffic")
  end
  if #state.nodes > 0 then
    state.nodes = {}
    publish("nodes")
  end
  if #state.groups > 0 then
    state.groups = {}
    publish("groups")
  end
  publish("status")
end

-- ── Clash API Polling ───────────────────────────────────────────────────────

local function test_single_node(node_name, silent, on_done)
  if not state.status.connected or type(node_name) ~= "string" or node_name == "" then
    if on_done then
      on_done(nil)
    end
    return
  end
  local path = "/proxies/"
    .. noctalia.string.urlEncode(node_name)
    .. "/delay?url="
    .. noctalia.string.urlEncode(settings.test_url)
    .. "&timeout=5000"

  if not silent then
    delay_pending_count += 1
    state.status.testing = true
    publish("status")
  end

  http_req("GET", path, nil, function(res)
    local delay_val = 0
    if is_http_ok(res) then
      local data = decode(res.body)
      if data and type(data.delay) == "number" then
        delay_val = math.floor(data.delay)
      end
    end

    delay_overrides[node_name] = delay_val
    for _, node in ipairs(state.nodes) do
      if node.name == node_name then
        node.delay = delay_val
      end
    end
    if node_name == state.status.activeNode then
      state.status.activeDelay = delay_val
      state.status.lastDelayAt = os.time()
    end

    if not silent then
      delay_pending_count = math.max(0, delay_pending_count - 1)
      state.status.testing = delay_pending_count > 0
    end

    publish("nodes")
    publish("status")
    if on_done then
      on_done(delay_val)
    end
  end)
end

local function test_all_nodes()
  if not state.status.connected or #state.nodes == 0 then
    return
  end
  for _, node in ipairs(state.nodes) do
    test_single_node(node.name, false, nil)
  end
end

local function poll_connections()
  if not state.status.connected then
    return
  end
  http_req("GET", "/connections", nil, function(res)
    if not is_http_ok(res) then
      return
    end
    local data = decode(res.body)
    if not data then
      return
    end
    local count = type(data.connections) == "table" and #data.connections or 0
    state.traffic.connectionsCount = count
    state.traffic.downTotal = tonumber(data.downloadTotal) or state.traffic.downTotal
    state.traffic.upTotal = tonumber(data.uploadTotal) or state.traffic.upTotal
    publish("traffic")
  end)
end

local function poll_proxies()
  if not state.status.connected then
    return
  end
  http_req("GET", "/proxies", nil, function(res)
    if not is_http_ok(res) then
      return
    end
    local data = decode(res.body)
    if not data or type(data.proxies) ~= "table" then
      return
    end

    local proxies = data.proxies
    local groups = {}
    local active_group = ""
    local active_node = ""

    -- Prefer GLOBAL, then urltest_out, then first Selector/Fallback/URLTest group
    local primary = proxies["GLOBAL"] or proxies["urltest_out"]
    if type(primary) == "table" and type(primary.now) == "string" then
      active_group = proxies["GLOBAL"] and "GLOBAL" or "urltest_out"
      active_node = primary.now
      -- Resolve nested group (e.g. GLOBAL -> urltest_out -> actual node)
      local guard = 0
      while guard < 4 and proxies[active_node] and type(proxies[active_node].now) == "string" and proxies[active_node].now ~= "" do
        active_node = proxies[active_node].now
        guard += 1
      end
    end

    -- Collect selectable/visible groups
    local group_names = {}
    for name, item in pairs(proxies) do
      if type(item) == "table" and GROUP_TYPES[item.type] and type(item.all) == "table" then
        table.insert(group_names, name)
      end
    end
    table.sort(group_names, function(a, b)
      if a == "GLOBAL" then
        return true
      end
      if b == "GLOBAL" then
        return false
      end
      return a < b
    end)

    for _, gname in ipairs(group_names) do
      local g = proxies[gname]
      table.insert(groups, {
        name = gname,
        type = tostring(g.type or ""),
        now = tostring(g.now or ""),
        all = g.all,
        selectable = g.type == "Selector",
      })
      if active_node == "" and type(g.now) == "string" and g.now ~= "" then
        active_group = gname
        active_node = g.now
      end
    end

    -- Build ordered real node list (preserving order from GLOBAL/urltest_out first)
    local seen = {}
    local ordered_names = {}

    local function push_member(name)
      if type(name) ~= "string" or seen[name] then
        return
      end
      local entry = proxies[name]
      if type(entry) ~= "table" then
        return
      end
      if META_TYPES[entry.type] then
        return
      end
      seen[name] = true
      table.insert(ordered_names, name)
    end

    if type(proxies["GLOBAL"]) == "table" and type(proxies["GLOBAL"].all) == "table" then
      for _, member in ipairs(proxies["GLOBAL"].all) do
        push_member(member)
      end
    end
    if type(proxies["urltest_out"]) == "table" and type(proxies["urltest_out"].all) == "table" then
      for _, member in ipairs(proxies["urltest_out"].all) do
        push_member(member)
      end
    end
    local extra_names = {}
    for name, _ in pairs(proxies) do
      if not seen[name] then
        table.insert(extra_names, name)
      end
    end
    table.sort(extra_names)
    for _, name in ipairs(extra_names) do
      push_member(name)
    end

    local nodes = {}
    for _, name in ipairs(ordered_names) do
      local entry = proxies[name]
      local delay = delay_overrides[name]
      if delay == nil and type(entry.history) == "table" and #entry.history > 0 then
        local last = entry.history[#entry.history]
        if type(last) == "table" and type(last.delay) == "number" then
          delay = math.floor(last.delay)
        end
      end
      table.insert(nodes, {
        name = name,
        type = tostring(entry.type or ""),
        delay = delay,
        isActive = name == active_node,
      })
    end

    state.status.activeGroup = active_group
    state.status.activeNode = active_node
    state.groups = groups
    state.nodes = nodes
    sync_active_delay()

    publish("groups")
    publish("nodes")
    publish("status")

    -- Auto-check active node latency periodically (or immediately if untested)
    local now = os.time()
    if active_node ~= "" and (state.status.activeDelay == nil or (now - last_auto_delay_ts) >= settings.auto_delay_interval) then
      last_auto_delay_ts = now
      test_single_node(active_node, true, nil)
    end
  end)
end

local function poll_api()
  http_req("GET", "/version", nil, function(res)
    if not is_http_ok(res) then
      mark_disconnected(state.status.guiRunning and "未连接" or "Karing 未运行")
      return
    end
    local data = decode(res.body)
    state.status.connected = true
    state.status.lastError = ""
    if state.status.busyAction == "connecting" then
      state.status.busyAction = ""
    end
    if data and type(data.version) == "string" then
      state.status.version = data.version
    end
    publish("status")

    start_traffic_stream()
    poll_proxies()
    poll_connections()
  end)
end

local function poll_ctl_status(on_done)
  if ctl_status_pending then
    return
  end
  ctl_status_pending = true
  noctalia.runAsync(CTL_CMD .. " status", function(result)
    ctl_status_pending = false
    safe_call("ctl status", function()
      if result and result.exitCode == 0 then
        local data = decode(result.stdout)
        if data then
          state.status.guiRunning = data.guiRunning == true
          state.status.serviceRunning = data.serviceRunning == true
          state.status.trayState = tostring(data.trayState or "unknown")
          state.status.trayAvailable = data.trayAvailable == true
          if type(data.controlPort) == "number" and data.controlPort > 0 then
            controller.port = math.floor(data.controlPort)
            state.status.controlPort = controller.port
          end
          if type(data.secret) == "string" then
            controller.secret = data.secret
          end
          publish("status")
        end
      end
      if on_done then
        on_done()
      end
    end)
  end, 5000)
end

-- ── Commands from Widget / Panel ────────────────────────────────────────────

local last_cmd_seq = 0

local function handle_command(cmd)
  if type(cmd) ~= "table" then
    return
  end
  local seq = tonumber(cmd.seq) or 0
  if seq > 0 and seq == last_cmd_seq then
    return
  end
  last_cmd_seq = seq

  local op = cmd.op
  if op == "refresh" then
    poll_ctl_status(function()
      poll_api()
    end)
  elseif op == "test_all" then
    test_all_nodes()
  elseif op == "test_node" and type(cmd.name) == "string" then
    test_single_node(cmd.name, false, nil)
  elseif op == "select" and type(cmd.group) == "string" and type(cmd.node) == "string" then
    local path = "/proxies/" .. noctalia.string.urlEncode(cmd.group)
    http_req("PUT", path, { name = cmd.node }, function(res)
      if is_http_ok(res) then
        poll_proxies()
      end
    end)
  elseif op == "connect" then
    state.status.busyAction = "connecting"
    publish("status")
    noctalia.runAsync(CTL_CMD .. " connect", function(result)
      safe_call("ctl connect", function()
        if not result or result.exitCode ~= 0 then
          state.status.busyAction = ""
          publish("status")
          noctalia.notify("Karing", "连接触发失败")
          return
        end
        -- Poll quickly after triggering connect
        poll_ctl_status(function()
          poll_api()
        end)
      end)
    end, 8000)
  elseif op == "disconnect" then
    state.status.busyAction = "disconnecting"
    publish("status")
    noctalia.runAsync(CTL_CMD .. " disconnect", function(result)
      safe_call("ctl disconnect", function()
        if not result or result.exitCode ~= 0 then
          state.status.busyAction = ""
          publish("status")
          noctalia.notify("Karing", "断开触发失败")
          return
        end
        poll_ctl_status(function()
          poll_api()
        end)
      end)
    end, 8000)
  elseif op == "open_window" then
    noctalia.runAsync(CTL_CMD .. " open", function() end, 5000)
  end
end

noctalia.state.watch("karing.command", function(cmd)
  safe_call("command", function()
    handle_command(cmd)
  end)
end)

-- ── Lifecycle ───────────────────────────────────────────────────────────────

function onConfigChanged()
  reload_settings()
end

function update()
  tick_count += 1
  -- Refresh service.json / process status on first tick, when offline, or every 3 ticks
  if tick_count == 1 or not state.status.connected or state.status.busyAction ~= "" or (tick_count % 3 == 0) then
    poll_ctl_status(function()
      poll_api()
    end)
  else
    poll_api()
  end
end

reload_settings()
publish("status")
publish("traffic")
publish("nodes")
publish("groups")
poll_ctl_status(function()
  poll_api()
end)
