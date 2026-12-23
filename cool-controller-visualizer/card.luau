--!nonstrict

local xbox_def = require("./controllers/xbox.luau")
local switch_def = require("./controllers/switch.luau")
local apex_def = require("./controllers/apex.luau")
local steam_def = require("./controllers/steam.luau")
local dualsense_def = require("./controllers/dualsense.luau")

local CONTROLLERS = {
  xbox = xbox_def,
  switch = switch_def,
  apex = apex_def,
  steam = steam_def,
  dualsense = dualsense_def,
}

math.randomseed(noctalia.nowMs())
local instance_id = string.format("%d_%06d", math.floor(noctalia.nowMs()), math.random(0, 999999))
local pid_path = "/tmp/noctalia-gamepad-locks/reader_" .. instance_id .. ".pid"

local cached_art = {}
local last_art_sig = nil
local current_state = nil
local reader_gen = 0
local was_connected = false
local notified_python_missing = false

local pulse = 1.0
local pulse_phase = 0.0
local frame_accum = 0.0

local function valid_hex(c)
  if type(c) ~= "string" then
    return false
  end
  return string.match(c, "^#%x%x%x%x%x%x$") ~= nil
    or string.match(c, "^#%x%x%x$") ~= nil
end

local function svg_hex(value, fallback)
  if value == nil or value == "" then
    return fallback
  end
  local s = tostring(value)
  if valid_hex(s) then
    return s
  end
  local c = noctalia.getColor(s)
  if valid_hex(c) and c ~= nil then
    return c
  end
  return fallback
end

local function darken_hex(hex, factor)
  local h = string.match(hex, "^#(%x%x%x%x%x%x)$")
  if not h then
    return hex
  end
  local r_num = tonumber(string.sub(h, 1, 2), 16) or 0
  local g_num = tonumber(string.sub(h, 3, 4), 16) or 0
  local b_num = tonumber(string.sub(h, 5, 6), 16) or 0
  local r = math.floor(r_num * factor + 0.5)
  local g = math.floor(g_num * factor + 0.5)
  local b = math.floor(b_num * factor + 0.5)
  return string.format("#%02x%02x%02x", math.max(0, r), math.max(0, g), math.max(0, b))
end

local function is_on(v)
  return v == true or tonumber(v) == 1
end

local function bool_cfg(key, default_val)
  local v = noctalia.getConfig(key)
  if v == nil then
    return default_val
  end
  return v == true or tostring(v) == "true" or tonumber(v) == 1
end

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function resolve_model(state_type)
  local forced = tostring(noctalia.getConfig("controller_model") or "auto")
  if forced ~= "auto" and CONTROLLERS[forced] ~= nil then
    return forced
  end
  local detected = tostring(state_type or "xbox")
  if CONTROLLERS[detected] ~= nil then
    return detected
  end
  return "xbox"
end

local function clear_cached_art()
  for _, old_path in pairs(cached_art) do
    noctalia.removeFile(old_path)
  end
  cached_art = {}
  last_art_sig = nil
end

local function ensure_art_for(model_id)
  local def = CONTROLLERS[model_id] or xbox_def
  local dir = noctalia.pluginDataDir()
  if not dir or dir == "" then
    return
  end
  noctalia.mkdirAll(dir)

  local line = svg_hex(noctalia.getConfig("illustration_color") or "#e8ebef", "#e8ebef")
  local fill_on = bool_cfg("show_body_fill", true)
  local raw_body = svg_hex(noctalia.getConfig("controller_body_color") or "#2c3035", "#2c3035")
  local body = fill_on and raw_body or "none"
  local grip_factor = tonumber(def.gripFactor) or 0.55
  local grip = fill_on and darken_hex(raw_body, grip_factor) or "none"
  local acc = svg_hex(noctalia.getConfig("input_highlight_color") or "primary", "#f5a97f")

  local sig = model_id .. "|" .. line .. "|" .. body .. "|" .. grip .. "|" .. acc
  if last_art_sig == sig and cached_art.base ~= nil then
    return
  end

  clear_cached_art()

  local safe_sig = string.gsub(model_id .. "_" .. line .. "_" .. body .. "_" .. acc, "#", "")
  local all_ok = true

  local raw_map = {
    base = def.svgBase,
    lines = def.svgLines,
  }
  for part_name, part_svg in pairs(def.svgParts or {}) do
    raw_map[part_name] = part_svg
  end

  for layer_name, raw_svg in pairs(raw_map) do
    local svg = string.gsub(raw_svg, "__COLOR__", line)
    svg = string.gsub(svg, "__BODY__", body)
    svg = string.gsub(svg, "__GRIP__", grip)
    svg = string.gsub(svg, "__ACCENT__", acc)

    local out_path = dir .. "/ctrl-" .. instance_id .. "-" .. layer_name .. "-" .. safe_sig .. ".svg"
    if noctalia.writeFile(out_path, svg) then
      cached_art[layer_name] = out_path
    else
      all_ok = false
    end
  end

  if all_ok then
    last_art_sig = sig
  end
end

function onBuzzController()
  local s = type(current_state) == "table" and current_state or {}
  if not is_on(s.connected) then
    return
  end
  local pdir = noctalia.pluginDir()
  if not pdir then
    return
  end
  local script = pdir .. "/code/gamepad_daemon.py"
  local ctype = tostring(s.type or "xbox")
  local jname = tostring(s.js or "")
  noctalia.runAsync(
    "python3 " .. shell_quote(script) .. " --buzz " .. shell_quote(ctype) .. " " .. shell_quote(jname)
  )
end

local function render()
  local s = type(current_state) == "table" and current_state or {}
  local connected = is_on(s.connected)
  local is_idle = is_on(s.idle)
  local hide_disconnected = bool_cfg("hide_when_disconnected", true)
  local charging = is_on(s.charging)

  if type(desktopWidget.setNeedsFrameTick) == "function" then
    desktopWidget.setNeedsFrameTick(connected and charging and not is_idle)
  end

  if not connected then
    desktopWidget.setVisible(not hide_disconnected)
    if hide_disconnected then
      return
    end
  elseif is_idle then
    desktopWidget.setVisible(false)
    return
  else
    desktopWidget.setVisible(true)
  end

  local model_id = resolve_model(s.type)
  ensure_art_for(model_id)
  local def = CONTROLLERS[model_id] or xbox_def
  local show_details = bool_cfg("show_details", true)
  local show_status = bool_cfg("show_status", true)
  local show_battery_bar = bool_cfg("show_battery_bar", true)

  local vb_w = tonumber(def.viewBoxW) or 128.0
  local vb_h = tonumber(def.viewBoxH) or 128.0
  local width = math.max(160, tonumber(noctalia.getConfig("width")) or 260)
  local scale = width / vb_w
  local height = math.floor(vb_h * scale + 0.5)

  local accent = tostring(noctalia.getConfig("input_highlight_color") or "primary")
  if accent == "" then
    accent = "primary"
  end

  local function px(v)
    return math.floor(v * scale + 0.5)
  end

  local function overlay_dot(k, cx, cy, r, color)
    local d = math.max(3, px(r * 2))
    local left = math.max(0, px(cx - r))
    local top = math.max(0, px(cy - r))
    return ui.column({ key = k, width = width, height = height, align = "start" }, {
      ui.box({ key = k .. "_sp_v", width = 1, height = top }),
      ui.row({ key = k .. "_row", width = width, height = d, align = "start" }, {
        ui.box({ key = k .. "_sp_h", width = left, height = 1 }),
        ui.box({ key = k .. "_dot", width = d, height = d, radius = math.floor(d / 2), fill = color }),
      }),
    })
  end

  local function overlay_rect(k, x1, y1, x2, y2, color)
    local left = math.max(0, px(x1))
    local top = math.max(0, px(y1))
    local w = math.max(2, px(x2) - left)
    local h = math.max(2, px(y2) - top)
    return ui.column({ key = k, width = width, height = height, align = "start" }, {
      ui.box({ key = k .. "_sp_v", width = 1, height = top }),
      ui.row({ key = k .. "_row", width = width, height = h, align = "start" }, {
        ui.box({ key = k .. "_sp_h", width = left, height = 1 }),
        ui.box({ key = k .. "_rect", width = w, height = h, radius = 0, fill = color }),
      }),
    })
  end

  local function placed_trigger(k, left_px, top_px, w_px, max_h_px, ratio, fill_c)
    local fill_h = math.floor(max_h_px * ratio + 0.5)
    if fill_h < 1 then
      return nil
    end
    return ui.column({ key = k, width = width, height = height, align = "start" }, {
      ui.box({ key = k .. "_sp_v", width = 1, height = math.max(0, top_px) }),
      ui.row({ key = k .. "_row", width = width, height = max_h_px, align = "start" }, {
        ui.box({ key = k .. "_sp_h", width = math.max(0, left_px), height = 1 }),
        ui.column({ key = k .. "_col", width = w_px, height = max_h_px, justify = "end", align = "start" }, {
          ui.box({ key = k .. "_fill", width = w_px, height = fill_h, radius = 0, fill = fill_c }),
        }),
      }),
    })
  end

  local lx = tonumber(s.lx) or 0.0
  local ly = tonumber(s.ly) or 0.0
  local rx = tonumber(s.rx) or 0.0
  local ry = tonumber(s.ry) or 0.0

  local layers = {}

  if cached_art.base then
    table.insert(layers, ui.image({
      key = model_id .. "-art-bg",
      path = cached_art.base,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if connected then
    if def.triggers then
      local t = def.triggers
      local trig_top = px(t.topY)
      local trig_w = px(t.width)
      local trig_h = math.max(1, px(t.bottomY) - trig_top)

      local l_val = math.max(0, math.min(1, tonumber(s[t.leftFlag]) or 0))
      local r_val = math.max(0, math.min(1, tonumber(s[t.rightFlag]) or 0))

      local b_lt = placed_trigger("ov_lt", px(t.leftX), trig_top, trig_w, trig_h, l_val, accent)
      if b_lt then table.insert(layers, b_lt) end

      local b_rt = placed_trigger("ov_rt", px(t.rightX), trig_top, trig_w, trig_h, r_val, accent)
      if b_rt then table.insert(layers, b_rt) end
    end

    for _, ap in ipairs(def.activeParts or {}) do
      if is_on(s[ap.flag]) and cached_art[ap.part] then
        table.insert(layers, ui.image({
          key = "ov_svg_" .. ap.part,
          path = cached_art[ap.part],
          width = width,
          height = height,
          fit = "contain",
        }))
      end
    end

    for _, r in ipairs(def.rects or {}) do
      if r.cond(s) then
        table.insert(layers, overlay_rect(r.key, r.x1, r.y1, r.x2, r.y2, accent))
      end
    end
  end
  if cached_art.lines then
    table.insert(layers, ui.image({
      key = model_id .. "-art-lines",
      path = cached_art.lines,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if connected then
    for _, b in ipairs(def.dots or {}) do
      if is_on(s[b.flag]) then
        table.insert(layers, overlay_dot(b.key, b.cx, b.cy, b.r, accent))
      end
    end

    local st_def = def.sticks
    if st_def then
      local l_click = is_on(s[st_def.lClickFlag])
      local r_click = is_on(s[st_def.rClickFlag])
      local l_moved = math.abs(lx) > 0.15 or math.abs(ly) > 0.15 or l_click
      local r_moved = math.abs(rx) > 0.15 or math.abs(ry) > 0.15 or r_click

      table.insert(layers, overlay_dot(
        "ov_ls",
        st_def.lx + lx * st_def.lRadius,
        st_def.ly + ly * st_def.lRadius,
        l_click and 4.7 or 3.0,
        l_moved and accent or "on_surface"
      ))
      table.insert(layers, overlay_dot(
        "ov_rs",
        st_def.rx + rx * st_def.rRadius,
        st_def.ry + ry * st_def.rRadius,
        r_click and 4.7 or 3.0,
        r_moved and accent or "on_surface"
      ))
    end

    local tp_def = def.touchpads
    if tp_def then
      if is_on(s[tp_def.lTouchFlag]) or is_on(s[tp_def.lClickFlag]) then
        local lpx = tonumber(s[tp_def.lxKey]) or 0.0
        local lpy = tonumber(s[tp_def.lyKey]) or 0.0
        table.insert(layers, overlay_dot(
          "ov_lpad_pt",
          tp_def.lx + lpx * tp_def.lRadius,
          tp_def.ly + lpy * tp_def.lRadius,
          is_on(s[tp_def.lClickFlag]) and 2.6 or 1.8,
          accent
        ))
      end
      if is_on(s[tp_def.rTouchFlag]) or is_on(s[tp_def.rClickFlag]) then
        local rpx = tonumber(s[tp_def.rxKey]) or 0.0
        local rpy = tonumber(s[tp_def.ryKey]) or 0.0
        table.insert(layers, overlay_dot(
          "ov_rpad_pt",
          tp_def.rx + rpx * tp_def.rRadius,
          tp_def.ry + rpy * tp_def.rRadius,
          is_on(s[tp_def.rClickFlag]) and 2.6 or 1.8,
          accent
        ))
      end
    end
  end

  local bat_pct = tonumber(s.battery) or -1

  local ctrl_stack = ui.column({
    key = "ctrl-stack",
    width = width,
    height = height,
    gap = -height,
    onClick = "onBuzzController",
  }, layers)

  local top_row_children = { ctrl_stack }
  if show_battery_bar and connected and bat_pct >= 0 then
    local bar_w = 22
    local bar_h = 38
    local active_segs = 0
    if bat_pct > 75 then
      active_segs = 4
    elseif bat_pct > 50 then
      active_segs = 3
    elseif bat_pct > 20 then
      active_segs = 2
    elseif bat_pct > 0 then
      active_segs = 1
    end

    local bat_color = "#4caf50"
    if active_segs == 3 then
      bat_color = "#f9a825"
    elseif active_segs == 2 then
      bat_color = "#ef6c00"
    elseif active_segs <= 1 then
      bat_color = "#e53935"
    end

    local seg_items = {}
    for idx = 4, 1, -1 do
      local lit = idx <= active_segs
      table.insert(seg_items, ui.box({
        key = "bat-seg-" .. tostring(idx),
        width = bar_w - 6,
        height = 6,
        radius = 1.5,
        fill = lit and bat_color or "surface_container_highest",
        opacity = (lit and charging) and pulse or 1.0,
      }))
    end

    table.insert(top_row_children, ui.column({
      key = "bat-bar-wrap",
      gap = 2,
      align = "center",
      justify = "center",
    }, {
      ui.box({ key = "bat-bar-nub", width = 10, height = 3, radius = 1.5, fill = bat_color }),
      ui.column({
        key = "bat-bar-body",
        width = bar_w,
        height = bar_h,
        radius = 5,
        border = bat_color,
        borderWidth = 2,
        padding = 2,
        gap = 2,
        justify = "center",
        align = "center",
      }, seg_items),
      ui.label({
        key = "bat-bar-pct",
        text = string.format("%d%%", bat_pct),
        fontSize = 10,
        fontWeight = "bold",
        color = active_segs <= 1 and "#e53935" or "on_surface_variant",
      }),
    }))
  end
  local function pill(k, txt, on, min_w)
    local props = {
      key = k,
      height = 24,
      paddingH = 6,
      radius = 6,
      fill = on and accent or "surface_container_high",
      border = on and accent or "outline_variant",
      borderWidth = 1,
      justify = "center",
      align = "center",
    }
    if min_w then
      props.minWidth = min_w
    end
    return ui.row(props, {
      ui.label({
        text = txt,
        fontSize = 11,
        fontWeight = "bold",
        color = on and "on_primary" or "on_surface",
      }),
    })
  end

  local function trigger_pill(k, trig_spec, align_right)
    if not trig_spec then
      return nil
    end
    local ratio = 0.0
    local active = false
    if trig_spec.digital then
      active = is_on(s[trig_spec.flag])
      ratio = active and 1.0 or 0.0
    else
      ratio = math.max(0, math.min(1, tonumber(s[trig_spec.flag]) or 0))
      active = ratio > 0.05
    end

    local txt_color = active and accent or "on_surface_variant"
    local bar = ui.progress({
      width = 46,
      height = 6,
      progress = ratio,
      fill = accent,
      track = "surface_container_highest",
      radius = 3,
    })

    if trig_spec.digital then
      local dig_box = ui.row({
        width = 24,
        justify = align_right and "start" or "end",
        align = "center",
      }, {
        ui.label({
          text = trig_spec.label,
          fontSize = 10,
          fontWeight = "bold",
          color = txt_color,
        }),
      })
      local items = align_right and { bar, dig_box } or { dig_box, bar }
      return ui.row({ key = k, gap = 5, align = "center" }, items)
    end

    local name_box = ui.row({
      width = 18,
      justify = align_right and "start" or "end",
      align = "center",
    }, {
      ui.label({
        text = trig_spec.label,
        fontSize = 10,
        fontWeight = "bold",
        color = txt_color,
      }),
    })

    local pct_box = ui.row({
      width = 34,
      justify = align_right and "start" or "end",
      align = "center",
    }, {
      ui.label({
        text = string.format("%d%%", math.floor(ratio * 100 + 0.5)),
        fontSize = 10,
        fontWeight = "bold",
        color = txt_color,
      }),
    })

    local row_items = align_right
      and { bar, name_box, pct_box }
      or { pct_box, name_box, bar }

    return ui.row({ key = k, gap = 4, align = "center" }, row_items)
  end

  local children = {
    ui.row({ key = "top-visual", gap = 10, align = "center", justify = "center" }, top_row_children),
  }

  if connected and show_details then
    if def.shoulderLeft and def.shoulderRight then
      local s_left = {}
      local tl = trigger_pill("trig_l", def.shoulderLeft.trigger, false)
      if tl then table.insert(s_left, tl) end
      if def.shoulderLeft.bumper then
        local b = def.shoulderLeft.bumper
        table.insert(s_left, pill(b.key, b.label, b.cond(s), 28))
      end

      local s_right = {}
      if def.shoulderRight.bumper then
        local b = def.shoulderRight.bumper
        table.insert(s_right, pill(b.key, b.label, b.cond(s), 28))
      end
      local tr = trigger_pill("trig_r", def.shoulderRight.trigger, true)
      if tr then table.insert(s_right, tr) end

      table.insert(children, ui.row({ key = "row_shoulders", gap = 12, align = "center", justify = "center" }, {
        ui.row({ key = "shoulder_l", gap = 5, align = "center" }, s_left),
        ui.row({ key = "shoulder_r", gap = 5, align = "center" }, s_right),
      }))
    end

    local action_items = {}
    if def.dpadPills then
      local dp = {}
      for _, p in ipairs(def.dpadPills) do
        table.insert(dp, pill(p.key, p.label, p.cond(s), 24))
      end
      table.insert(action_items, ui.row({ key = "grp_dpad", gap = 3, align = "center" }, dp))
    end
    if def.facePills then
      local fp = {}
      for _, p in ipairs(def.facePills) do
        table.insert(fp, pill(p.key, p.label, p.cond(s), 24))
      end
      table.insert(action_items, ui.row({ key = "grp_face", gap = 3, align = "center" }, fp))
    end
    if #action_items > 0 then
      table.insert(children, ui.row({ key = "row_action", gap = 12, align = "center", justify = "center" }, action_items))
    end

    if def.systemPills then
      local sys_row = {}
      for _, p in ipairs(def.systemPills) do
        table.insert(sys_row, pill(p.key, p.label, p.cond(s), 26))
      end
      table.insert(children, ui.row({ key = "row_system", gap = 4, align = "center", justify = "center" }, sys_row))
    end

    if def.extraPills and #def.extraPills > 0 then
      local ext_row = {}
      for _, p in ipairs(def.extraPills) do
        table.insert(ext_row, pill(p.key, p.label, p.cond(s), 26))
      end
      table.insert(children, ui.row({ key = "row_extra", gap = 4, align = "center", justify = "center" }, ext_row))
    end

    table.insert(children, ui.row({ key = "row_sticks", gap = 14, justify = "center", align = "center" }, {
      ui.label({
        width = 96,
        textAlign = "center",
        text = string.format("LS: %+.2f, %+.2f", lx, ly),
        fontSize = 11,
        color = (math.abs(lx) > 0.15 or math.abs(ly) > 0.15) and accent or "on_surface_variant",
      }),
      ui.label({
        width = 96,
        textAlign = "center",
        text = string.format("RS: %+.2f, %+.2f", rx, ry),
        fontSize = 11,
        color = (math.abs(rx) > 0.15 or math.abs(ry) > 0.15) and accent or "on_surface_variant",
      }),
    }))
  end

  if show_status then
    local show_battery = bool_cfg("show_battery", true)
    local status_str = noctalia.tr("status.waiting")
    if connected then
      status_str = noctalia.tr("status.connected")
      local dev_label = type(s.device) == "string" and s.device or ""
      if tostring(s.product or "") == "0df2" then
        dev_label = "DualSense Edge"
      end
      if dev_label ~= "" then
        status_str = status_str .. " (" .. dev_label .. ")"
      end
      if show_battery and bat_pct >= 0 then
        local chg_tag = charging and (" · " .. noctalia.tr("status.charging") .. " ⚡") or ""
        status_str = status_str .. string.format(" · %d%%%s", bat_pct, chg_tag)
      end
    end

    table.insert(children, ui.row({ key = "st-row", gap = 6, align = "center", justify = "center" }, {
      ui.box({ key = "st-dot", width = 8, height = 8, radius = 4, fill = connected and "primary" or "outline" }),
      ui.label({ key = "st-label", text = status_str, fontSize = 12, color = connected and "on_surface" or "on_surface_variant" }),
    }))
  end

  desktopWidget.render(ui.column({ key = "ctrl-card", gap = 6, align = "center", padding = 6 }, children))
end

function onFrameTick(delta_ms)
  local s = type(current_state) == "table" and current_state or {}
  if not is_on(s.connected) or not is_on(s.charging) or is_on(s.idle) then
    return
  end
  frame_accum = frame_accum + (tonumber(delta_ms) or 16)
  if frame_accum < 33 then
    return
  end
  pulse_phase = (pulse_phase + frame_accum / 380) % (math.pi * 2)
  frame_accum = 0
  pulse = 0.35 + 0.65 * (0.5 + 0.5 * math.cos(pulse_phase))
  render()
end

local function stop_reader()
  reader_gen += 1
  local pid_str = noctalia.readFile(pid_path)
  if pid_str ~= nil then
    local pid = string.match(pid_str, "%d+")
    if pid ~= nil then
      noctalia.runAsync({ "kill", "-TERM", pid })
    end
  end
  noctalia.removeFile(pid_path)
end

local function should_notify_device(js_name)
  if js_name == "" then
    return false
  end
  noctalia.mkdirAll("/tmp/noctalia-gamepad-locks")
  local marker = "/tmp/noctalia-gamepad-locks/notified_" .. js_name
  if noctalia.fileExists(marker) then
    return false
  end
  noctalia.writeFile(marker, "1")
  return true
end

local function clear_notify_markers()
  local files = noctalia.listDir("/tmp/noctalia-gamepad-locks")
  if type(files) == "table" then
    for _, fname in ipairs(files) do
      if string.sub(fname, 1, 9) == "notified_" then
        local js = string.sub(fname, 10)
        if not noctalia.fileExists("/dev/input/" .. js) then
          noctalia.removeFile("/tmp/noctalia-gamepad-locks/" .. fname)
        end
      end
    end
  end
end

local function start_reader()
  reader_gen += 1
  local my_gen = reader_gen

  if not noctalia.commandExists("python3") then
    if not notified_python_missing then
      notified_python_missing = true
      noctalia.notifyError("Cool Controller Visualizer", "No se encontró 'python3' en PATH")
    end
    return
  end

  local pdir = noctalia.pluginDir()
  if not pdir then
    return
  end
  local script = pdir .. "/code/gamepad_daemon.py"
  if not noctalia.fileExists(script) then
    return
  end

  noctalia.mkdirAll("/tmp/noctalia-gamepad-locks")

  local idx = math.floor(tonumber(noctalia.getConfig("device_index")) or 0)
  local dz = bool_cfg("hide_drift", false) and 10 or 0
  local idle_sec = math.floor(tonumber(noctalia.getConfig("idle_hide_seconds")) or 0)
  local model_filter = tostring(noctalia.getConfig("controller_model") or "auto")
  if model_filter == "" then
    model_filter = "auto"
  end

  local q_pid = shell_quote(pid_path)
  local cmd = string.format(
    'if [ -f %s ]; then kill "$(cat %s)" 2>/dev/null || true; fi; echo $$ > %s && exec python3 -u %s %d %d %d %s 2>&1',
    q_pid,
    q_pid,
    q_pid,
    shell_quote(script),
    idx,
    dz,
    idle_sec,
    shell_quote(model_filter)
  )

  local started = noctalia.runStream(
    cmd,
    function(line)
      if my_gen ~= reader_gen then
        return
      end
      if line == nil or line == "" then
        return
      end
      local decoded = noctalia.json.decode(line)
      if type(decoded) == "table" then
        local now_connected = is_on(decoded.connected)
        if now_connected and not was_connected then
          clear_notify_markers()
          local js_name = tostring(decoded.js or "")
          if bool_cfg("notify_on_connect", false) and should_notify_device(js_name) then
            local dev_name = tostring(decoded.device or "")
            local bat = tonumber(decoded.battery) or -1
            local extra = bat >= 0 and string.format(" (%d%%)", bat) or ""
            noctalia.notify(noctalia.tr("notify.connected_title"), dev_name .. extra)
          end
        elseif not now_connected and was_connected then
          clear_notify_markers()
        end
        was_connected = now_connected
        current_state = decoded
        render()
      else
        noctalia.log("[cool-controller-visualizer] daemon: " .. tostring(line))
      end
    end
  )

  if not started then
    noctalia.notifyError("Cool Controller Visualizer", "No se pudo arrancar gamepad_daemon.py")
  end
end

function onConfigChanged()
  last_art_sig = nil
  render()
  start_reader()
end

function onExit(_signal, _reason)
  stop_reader()
  clear_cached_art()
end

render()
start_reader()
