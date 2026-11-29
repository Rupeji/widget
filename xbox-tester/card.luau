--!nonstrict

local body_art_path = nil
local last_art_sig = nil
local current_state = nil

-- Capa base: cuerpo del mando y fondo oscuro de los 4 rectángulos superiores
local SVG_BASE = [[<svg xmlns="http://w3.org" viewBox="0 0 160 130" fill="none">
  <rect x="28" y="18" width="26" height="5.5" fill="__BODY__"/>
  <rect x="106" y="18" width="26" height="5.5" fill="__BODY__"/>
  <rect x="37" y="3" width="8" height="20.5" fill="__BODY__"/>
  <rect x="115" y="3" width="8" height="20.5" fill="__BODY__"/>
  <path d="M 58 25 C 72 26, 88 26, 102 25 C 118 24, 132 28, 139 40 C 146 52, 152 79, 151 99 C 150 113, 142 120, 133 119 C 124 118, 117 106, 110 93 C 104 84, 94 81, 80 81 C 66 81, 56 84, 50 93 C 43 106, 36 118, 27 119 C 18 120, 10 113, 9 99 C 8 79, 14 52, 21 40 C 28 28, 42 24, 58 25 Z" fill="__BODY__" stroke="__COLOR__" stroke-width="3.2" stroke-linejoin="round"/>
  <circle cx="80" cy="36" r="5.8" stroke="__COLOR__" stroke-width="2.2"/>
  <circle cx="65" cy="49" r="3.3" stroke="__COLOR__" stroke-width="2.0"/>
  <circle cx="95" cy="49" r="3.3" stroke="__COLOR__" stroke-width="2.0"/>
  <circle cx="43" cy="49" r="11.5" stroke="__COLOR__" stroke-width="2.4"/>
  <circle cx="43" cy="49" r="6.5" stroke="__COLOR__" stroke-opacity="0.45" stroke-width="1.4"/>
  <path d="M 56.5 61 H 61.5 V 67.5 H 68 V 72.5 H 61.5 V 79 H 56.5 V 72.5 H 50 V 67.5 H 56.5 Z" stroke="__COLOR__" stroke-width="2.2" stroke-linejoin="round"/>
  <circle cx="99" cy="70" r="11.5" stroke="__COLOR__" stroke-width="2.4"/>
  <circle cx="99" cy="70" r="6.5" stroke="__COLOR__" stroke-opacity="0.45" stroke-width="1.4"/>
  <circle cx="118" cy="39" r="4.6" stroke="__COLOR__" stroke-width="2.2"/>
  <circle cx="108.5" cy="48.5" r="4.6" stroke="__COLOR__" stroke-width="2.2"/>
  <circle cx="127.5" cy="48.5" r="4.6" stroke="__COLOR__" stroke-width="2.2"/>
  <circle cx="118" cy="58" r="4.6" stroke="__COLOR__" stroke-width="2.2"/>
  <text x="118" y="40.8" text-anchor="middle" font-family="sans-serif" font-size="5.2" font-weight="bold" fill="__COLOR__">Y</text>
  <text x="108.5" y="50.3" text-anchor="middle" font-family="sans-serif" font-size="5.2" font-weight="bold" fill="__COLOR__">X</text>
  <text x="127.5" y="50.3" text-anchor="middle" font-family="sans-serif" font-size="5.2" font-weight="bold" fill="__COLOR__">B</text>
  <text x="118" y="59.8" text-anchor="middle" font-family="sans-serif" font-size="5.2" font-weight="bold" fill="__COLOR__">A</text>
</svg>]]

local function valid_hex(c)
  return string.match(tostring(c), "^#%x%x%x%x%x%x$") ~= nil
    or string.match(tostring(c), "^#%x%x%x$") ~= nil
end

local function svg_hex(value, fallback)
  if value == nil or value == "" then return fallback end
  local s = tostring(value)
  if valid_hex(s) then return s end
  if type(noctalia.getColor) == "function" then
    local c = noctalia.getColor(s)
    if valid_hex(c) then return c end
  end
  return fallback
end

local function is_on(v)
  return v == true or tonumber(v) == 1
end

local function bool_cfg(key, default_val)
  local v = noctalia.getConfig(key)
  if v == nil then return default_val end
  return v == true or tostring(v) == "true" or tonumber(v) == 1
end

local function ensure_base_art()
  local dir = noctalia.pluginDataDir()
  if not dir then return end
  local line = svg_hex(noctalia.getConfig("illustration_color") or "#e8ebef", "#e8ebef")
  local body = svg_hex(noctalia.getConfig("controller_body_color") or "#2c3035", "#2c3035")
  local sig = line .. "|" .. body
  if body_art_path ~= nil and last_art_sig == sig then return end

  local svg_base = string.gsub(SVG_BASE, "__COLOR__", line)
  svg_base = string.gsub(svg_base, "__BODY__", body)

  local safe_sig = string.gsub(line .. "_" .. body, "#", "")
  local out_base = dir .. "/xbox-base-v8-" .. safe_sig .. ".svg"

  if noctalia.writeFile(out_base, svg_base) then
    if body_art_path and body_art_path ~= out_base then
      noctalia.removeFile(body_art_path)
    end
    body_art_path = out_base
    last_art_sig = sig
  end
end

local function render()
  ensure_base_art()

  local s = type(current_state) == "table" and current_state or {}
  local connected = is_on(s.connected)
  local show_details = bool_cfg("show_details", true)
  local show_status = bool_cfg("show_status", true)

  local width = math.max(160, tonumber(noctalia.getConfig("width")) or 260)
  local scale = width / 160.0
  local height = math.floor(130 * scale + 0.5)

  local line_color = tostring(noctalia.getConfig("illustration_color") or "#e8ebef")
  if line_color == "" then line_color = "#e8ebef" end

  local accent = tostring(noctalia.getConfig("input_highlight_color") or "primary")
  if accent == "" then accent = "primary" end

  local function px(v) return math.floor(v * scale + 0.5) end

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

  local function placed_box(k, left_px, top_px, w_px, h_px, fill_c, border_c, bw)
    local w = math.max(1, w_px)
    local h = math.max(1, h_px)
    return ui.column({ key = k, width = width, height = height, align = "start" }, {
      ui.box({ key = k .. "_sp_v", width = 1, height = math.max(0, top_px) }),
      ui.row({ key = k .. "_row", width = width, height = h, align = "start" }, {
        ui.box({ key = k .. "_sp_h", width = math.max(0, left_px), height = 1 }),
        ui.box({
          key = k .. "_box",
          width = w,
          height = h,
          radius = 0,
          fill = fill_c,
          border = border_c,
          borderWidth = bw or 0,
        }),
      }),
    })
  end

  -- Gatillo vertical con contenedor de altura fija anclado al suelo (justify = "end") para que crezca de abajo hacia arriba sin moverse nunca
  local function placed_trigger(k, left_px, top_px, w_px, max_h_px, ratio, fill_c)
    local fill_h = math.floor(max_h_px * ratio + 0.5)
    if fill_h < 1 then return nil end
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
  local lt = math.max(0, math.min(1, tonumber(s.lt) or 0))
  local rt = math.max(0, math.min(1, tonumber(s.rt) or 0))
  local dx = tonumber(s.dx) or 0
  local dy = tonumber(s.dy) or 0

  local layers = {}
  if body_art_path then
    table.insert(layers, ui.image({
      key = "xbox-art",
      path = body_art_path,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  local lb_left = px(28.0)
  local rb_left = px(106.0)
  local lb_top = px(18.0)
  local lb_w = px(26.0)
  local lb_h = math.max(1, px(23.5) - lb_top)

  local lt_left = px(37.0)
  local rt_left = px(115.0)
  local trig_top = px(3.0)
  local trig_w = px(8.0)
  local trig_h = math.max(1, px(23.5) - trig_top)

  if connected then
    -- 1. Primero los rellenos horizontales LB / RB
    if is_on(s.btn_lb) then
      table.insert(layers, placed_box("ov_lb", lb_left, lb_top, lb_w, lb_h, accent, nil, 0))
    end
    if is_on(s.btn_rb) then
      table.insert(layers, placed_box("ov_rb", rb_left, lb_top, lb_w, lb_h, accent, nil, 0))
    end

    -- 2. Encima, los rellenos verticales LT / RT anclados al suelo (crecen de abajo hacia arriba sin moverse)
    local b_lt = placed_trigger("ov_lt", lt_left, trig_top, trig_w, trig_h, lt, accent)
    if b_lt then table.insert(layers, b_lt) end

    local b_rt = placed_trigger("ov_rt", rt_left, trig_top, trig_w, trig_h, rt, accent)
    if b_rt then table.insert(layers, b_rt) end

    -- 3. Botones centrales y frontales
    if is_on(s.btn_xbox) then table.insert(layers, overlay_dot("ov_xb", 80, 36, 5.2, accent)) end
    if is_on(s.btn_view) then table.insert(layers, overlay_dot("ov_vw", 65, 49, 3.0, accent)) end
    if is_on(s.btn_menu) then table.insert(layers, overlay_dot("ov_mn", 95, 49, 3.0, accent)) end

    if dy < 0 then table.insert(layers, overlay_dot("ov_du", 59, 64, 2.2, accent)) end
    if dy > 0 then table.insert(layers, overlay_dot("ov_dd", 59, 76, 2.2, accent)) end
    if dx < 0 then table.insert(layers, overlay_dot("ov_dl", 53, 70, 2.2, accent)) end
    if dx > 0 then table.insert(layers, overlay_dot("ov_dr", 65, 70, 2.2, accent)) end

    if is_on(s.btn_y) then table.insert(layers, overlay_dot("ov_by", 118, 39, 4.3, accent)) end
    if is_on(s.btn_x) then table.insert(layers, overlay_dot("ov_bx", 108.5, 48.5, 4.3, accent)) end
    if is_on(s.btn_b) then table.insert(layers, overlay_dot("ov_bb", 127.5, 48.5, 4.3, accent)) end
    if is_on(s.btn_a) then table.insert(layers, overlay_dot("ov_ba", 118, 58, 4.3, accent)) end

    local l_moved = math.abs(lx) > 0.15 or math.abs(ly) > 0.15 or is_on(s.btn_l3)
    local r_moved = math.abs(rx) > 0.15 or math.abs(ry) > 0.15 or is_on(s.btn_r3)
    table.insert(layers, overlay_dot("ov_ls", 43 + lx * 6.2, 49 + ly * 6.2, is_on(s.btn_l3) and 4.5 or 2.8, l_moved and accent or "on_surface"))
    table.insert(layers, overlay_dot("ov_rs", 99 + rx * 6.2, 70 + ry * 6.2, is_on(s.btn_r3) and 4.5 or 2.8, r_moved and accent or "on_surface"))
  end

  -- 4. Encima de todo: los 4 bordes nativos completos (LB, RB, LT, RT)
  local bw = math.max(1, px(1.8))
  table.insert(layers, placed_box("bd_lb", lb_left, lb_top, lb_w, lb_h, nil, line_color, bw))
  table.insert(layers, placed_box("bd_rb", rb_left, lb_top, lb_w, lb_h, nil, line_color, bw))
  table.insert(layers, placed_box("bd_lt", lt_left, trig_top, trig_w, trig_h, nil, line_color, bw))
  table.insert(layers, placed_box("bd_rt", rt_left, trig_top, trig_w, trig_h, nil, line_color, bw))

  local function pill(k, txt, on)
    return ui.row({
      key = k,
      padding = 4,
      radius = 6,
      fill = on and accent or "surface_container_high",
      border = on and accent or "outline_variant",
      borderWidth = 1,
      justify = "center",
      align = "center",
    }, {
      ui.label({
        text = txt,
        fontSize = 11,
        fontWeight = "bold",
        color = on and "on_primary" or "on_surface",
      }),
    })
  end

  local children = {
    ui.column({ key = "xbox-stack", width = width, height = height, gap = -height, align = "start" }, layers),
  }

  if connected and show_details then
    table.insert(children, ui.row({ key = "trigs", gap = 8, align = "center" }, {
      ui.label({ text = string.format("LT %d%%", math.floor(lt * 100 + 0.5)), fontSize = 10, color = lt > 0.05 and accent or "on_surface_variant" }),
      ui.progress({ width = math.floor(width * 0.28), height = 6, progress = lt, fill = accent, track = "surface_container_highest", radius = 3 }),
      ui.progress({ width = math.floor(width * 0.28), height = 6, progress = rt, fill = accent, track = "surface_container_highest", radius = 3 }),
      ui.label({ text = string.format("RT %d%%", math.floor(rt * 100 + 0.5)), fontSize = 10, color = rt > 0.05 and accent or "on_surface_variant" }),
    }))

    table.insert(children, ui.row({ key = "btns1", gap = 4, justify = "center", align = "center" }, {
      pill("p_lb", "LB", is_on(s.btn_lb)),
      pill("p_y", "Y", is_on(s.btn_y)),
      pill("p_x", "X", is_on(s.btn_x)),
      pill("p_b", "B", is_on(s.btn_b)),
      pill("p_a", "A", is_on(s.btn_a)),
      pill("p_rb", "RB", is_on(s.btn_rb)),
    }))

    table.insert(children, ui.row({ key = "btns2", gap = 4, justify = "center", align = "center" }, {
      pill("p_du", "▲", dy < 0),
      pill("p_dd", "▼", dy > 0),
      pill("p_dl", "◀", dx < 0),
      pill("p_dr", "▶", dx > 0),
      pill("p_vw", "⧉", is_on(s.btn_view)),
      pill("p_xb", "XBOX", is_on(s.btn_xbox)),
      pill("p_mn", "☰", is_on(s.btn_menu)),
      pill("p_l3", "L3", is_on(s.btn_l3)),
      pill("p_r3", "R3", is_on(s.btn_r3)),
    }))

    table.insert(children, ui.row({ key = "sticks", gap = 12, justify = "center", align = "center" }, {
      ui.label({
        text = string.format("LS: %.2f, %.2f", lx, ly),
        fontSize = 11,
        color = (math.abs(lx) > 0.15 or math.abs(ly) > 0.15) and accent or "on_surface_variant",
      }),
      ui.label({
        text = string.format("RS: %.2f, %.2f", rx, ry),
        fontSize = 11,
        color = (math.abs(rx) > 0.15 or math.abs(ry) > 0.15) and accent or "on_surface_variant",
      }),
    }))
  end

  if show_status then
    local status_str = noctalia.tr("status.waiting")
    if connected then
      status_str = noctalia.tr("status.connected")
      if type(s.device) == "string" and s.device ~= "" then
        status_str = status_str .. " (" .. s.device .. ")"
      end
    end

    table.insert(children, ui.row({ key = "st-row", gap = 6, align = "center", justify = "center" }, {
      ui.box({ key = "st-dot", width = 8, height = 8, radius = 4, fill = connected and "primary" or "outline" }),
      ui.label({ key = "st-label", text = status_str, fontSize = 12, color = connected and "on_surface" or "on_surface_variant" }),
    }))
  end

  desktopWidget.render(ui.column({ key = "xbox-card", gap = 6, align = "center", padding = 6 }, children))
end

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function start_reader()
  local pdir = noctalia.pluginDir()
  if not pdir then return end
  local script = pdir .. "/code/xbox_daemon.py"
  if not noctalia.fileExists(script) then return end
  local idx = math.floor(tonumber(noctalia.getConfig("device_index")) or 0)
  noctalia.runStream(
    "python3 -u " .. shell_quote(script) .. " " .. tostring(idx),
    function(line)
      if line == nil or line == "" then return end
      local decoded = noctalia.json.decode(line)
      if type(decoded) == "table" then
        current_state = decoded
        render()
      end
    end
  )
end

ensure_base_art()
render()
start_reader()
