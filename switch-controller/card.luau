--!strict

local body_art_path: string? = nil
local lines_art_path: string? = nil
local l_art_path: string? = nil
local r_art_path: string? = nil
local zl_art_path: string? = nil
local zr_art_path: string? = nil
local last_art_sig: string? = nil
local current_state: { [string]: any }? = nil
local stream_handle: HttpStreamHandle? = nil

local SVG_BASE = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path d="M 27.5 16.5 H 36.5 V 30.2 H 27.5 Z" fill="__BODY__"/>
  <path d="M 91.5 16.5 H 100.5 V 30.2 H 91.5 Z" fill="__BODY__"/>
  <g transform="translate(0, 12)">
    <path d="M 8.2 51.0 C 12.2 34.5, 18.0 19.0, 28.5 18.2 H 39.0 L 43.0 21.5 H 85.0 L 89.0 18.2 H 99.5 C 110.0 19.0, 115.8 34.5, 119.8 51.0 C 123.5 66.0, 125 76.0, 125 84.5 C 125 96.5, 119.5 102.5, 113.5 103.5 C 109.5 104.2, 106.5 101.5, 104 98.5 L 93.5 85.5 C 91 82.8, 88 82, 84.5 82 H 43.5 C 40 82, 37 82.8, 34.5 85.5 L 24 98.5 C 21.5 101.5, 18.5 104.2, 14.5 103.5 C 8.5 102.5, 3 96.5, 3 84.5 C 3 76.0, 4.5 66.0, 8.2 51.0 Z" fill="__BODY__"/>
    <path d="M 8.2 51.0 L 34.5 85.5 L 24 98.5 C 21.5 101.5, 18.5 104.2, 14.5 103.5 C 8.5 102.5, 3 96.5, 3 84.5 C 3 76.0, 4.5 66.0, 8.2 51.0 Z" fill="__GRIP__"/>
    <path d="M 119.8 51.0 L 93.5 85.5 L 104 98.5 C 106.5 101.5, 109.5 104.2, 113.5 103.5 C 119.5 102.5, 125 96.5, 125 84.5 C 125 76.0, 123.5 66.0, 119.8 51.0 Z" fill="__GRIP__"/>
  </g>
</svg>]]

local SVG_LINES = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path d="M 27.5 16.5 H 36.5 V 30.2 H 27.5 Z" stroke="__COLOR__" stroke-width="2.0" stroke-linejoin="round"/>
  <path d="M 91.5 16.5 H 100.5 V 30.2 H 91.5 Z" stroke="__COLOR__" stroke-width="2.0" stroke-linejoin="round"/>
  <g transform="translate(0, 12)">
    <path d="M 8.2 51.0 C 12.2 34.5, 18.0 19.0, 28.5 18.2 H 39.0 L 43.0 21.5 H 85.0 L 89.0 18.2 H 99.5 C 110.0 19.0, 115.8 34.5, 119.8 51.0 C 123.5 66.0, 125 76.0, 125 84.5 C 125 96.5, 119.5 102.5, 113.5 103.5 C 109.5 104.2, 106.5 101.5, 104 98.5 L 93.5 85.5 C 91 82.8, 88 82, 84.5 82 H 43.5 C 40 82, 37 82.8, 34.5 85.5 L 24 98.5 C 21.5 101.5, 18.5 104.2, 14.5 103.5 C 8.5 102.5, 3 96.5, 3 84.5 C 3 76.0, 4.5 66.0, 8.2 51.0 Z" stroke="__COLOR__" stroke-width="2.0" stroke-linejoin="round"/>
    <path d="M 13.2 35.5 C 18.2 25.2, 27.8 21.8, 43.0 21.5" stroke="__COLOR__" stroke-width="1.8" stroke-linecap="round"/>
    <path d="M 114.8 35.5 C 109.8 25.2, 100.2 21.8, 85.0 21.5" stroke="__COLOR__" stroke-width="1.8" stroke-linecap="round"/>
    <line x1="8.2" y1="51.0" x2="34.5" y2="85.5" stroke="__COLOR__" stroke-width="1.2" stroke-opacity="0.7" stroke-linecap="round"/>
    <line x1="119.8" y1="51.0" x2="93.5" y2="85.5" stroke="__COLOR__" stroke-width="1.2" stroke-opacity="0.7" stroke-linecap="round"/>
    <circle cx="51.5" cy="34.5" r="2.6" stroke="__COLOR__" stroke-width="1.05"/>
    <circle cx="76.5" cy="34.5" r="2.6" stroke="__COLOR__" stroke-width="1.05"/>
    <rect x="53.9" y="42.6" width="4.8" height="4.8" rx="0.8" stroke="__COLOR__" stroke-width="1.05"/>
    <circle cx="71.7" cy="45.0" r="2.7" stroke="__COLOR__" stroke-width="1.05"/>
    <circle cx="30.0" cy="43.5" r="10.2" stroke="__COLOR__" stroke-width="1.15"/>
    <circle cx="30.0" cy="43.5" r="6.5" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="0.9"/>
    <circle cx="80.5" cy="64.5" r="10.2" stroke="__COLOR__" stroke-width="1.15"/>
    <circle cx="80.5" cy="64.5" r="6.5" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="0.9"/>
    <path d="M 45.5 55.5 H 49.5 V 61.5 H 55.5 V 65.5 H 49.5 V 71.5 H 45.5 V 65.5 H 39.5 V 61.5 H 45.5 Z" stroke="__COLOR__" stroke-width="1.1" stroke-linejoin="round"/>
    <circle cx="96.5" cy="34.5" r="3.9" stroke="__COLOR__" stroke-width="1.1"/>
    <circle cx="87.8" cy="43.5" r="3.9" stroke="__COLOR__" stroke-width="1.1"/>
    <circle cx="105.2" cy="43.5" r="3.9" stroke="__COLOR__" stroke-width="1.1"/>
    <circle cx="96.5" cy="52.5" r="3.9" stroke="__COLOR__" stroke-width="1.1"/>
    <text x="96.5" y="36.0" text-anchor="middle" font-family="sans-serif" font-size="4.2" font-weight="bold" fill="__COLOR__">X</text>
    <text x="87.8" y="45.0" text-anchor="middle" font-family="sans-serif" font-size="4.2" font-weight="bold" fill="__COLOR__">Y</text>
    <text x="105.2" y="45.0" text-anchor="middle" font-family="sans-serif" font-size="4.2" font-weight="bold" fill="__COLOR__">A</text>
    <text x="96.5" y="54.0" text-anchor="middle" font-family="sans-serif" font-size="4.2" font-weight="bold" fill="__COLOR__">B</text>
  </g>
</svg>]]

local SVG_L = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 12)">
    <path fill="__ACCENT__" d="M 13.2 35.5 C 16.2 24.5, 20.8 18.6, 28.5 18.2 H 39.0 L 43.0 21.5 C 27.8 21.8, 18.2 25.2, 13.2 35.5 Z"/>
  </g>
</svg>]]

local SVG_R = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 12)">
    <path fill="__ACCENT__" d="M 114.8 35.5 C 111.8 24.5, 107.2 18.6, 99.5 18.2 H 89.0 L 85.0 21.5 C 100.2 21.8, 109.8 25.2, 114.8 35.5 Z"/>
  </g>
</svg>]]

local SVG_ZL = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path fill="__ACCENT__" d="M 27.5 16.5 H 36.5 V 30.2 H 27.5 Z"/>
</svg>]]

local SVG_ZR = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path fill="__ACCENT__" d="M 91.5 16.5 H 100.5 V 30.2 H 91.5 Z"/>
</svg>]]
local function valid_hex(c: any): boolean
  if type(c) ~= "string" then
    return false
  end
  return string.match(c, "^#%x%x%x%x%x%x$") ~= nil
    or string.match(c, "^#%x%x%x$") ~= nil
end

local function svg_hex(value: any, fallback: string): string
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

local function darken_hex(hex: string, factor: number): string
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

local function is_on(v: any): boolean
  return v == true or tonumber(v) == 1
end

local function bool_cfg(key: string, default_val: boolean): boolean
  local v = noctalia.getConfig(key)
  if v == nil then
    return default_val
  end
  return v == true or tostring(v) == "true" or tonumber(v) == 1
end

local function ensure_base_art()
  local dir = noctalia.pluginDataDir()
  if not dir or dir == "" then
    return
  end
  noctalia.mkdirAll(dir)

  local line = svg_hex(noctalia.getConfig("illustration_color") or "#e8ebef", "#e8ebef")
  local fill_on = bool_cfg("show_body_fill", true)
  local raw_body = svg_hex(noctalia.getConfig("controller_body_color") or "#2c3035", "#2c3035")
  local body = fill_on and raw_body or "none"
  local grip = fill_on and darken_hex(raw_body, 0.55) or "none"
  local acc = svg_hex(noctalia.getConfig("input_highlight_color") or "primary", "#f5a97f")

  local sig = line .. "|" .. body .. "|" .. grip .. "|" .. acc
  if body_art_path ~= nil and last_art_sig == sig then
    return
  end

  local svg_base = string.gsub(SVG_BASE, "__COLOR__", line)
  svg_base = string.gsub(svg_base, "__BODY__", body)
  svg_base = string.gsub(svg_base, "__GRIP__", grip)

  local svg_lines = string.gsub(SVG_LINES, "__COLOR__", line)
  local svg_l = string.gsub(SVG_L, "__ACCENT__", acc)
  local svg_r = string.gsub(SVG_R, "__ACCENT__", acc)
  local svg_zl = string.gsub(SVG_ZL, "__ACCENT__", acc)
  local svg_zr = string.gsub(SVG_ZR, "__ACCENT__", acc)

  local safe_sig = string.gsub(line .. "_" .. body .. "_" .. acc, "#", "")
  local out_base = dir .. "/switch-pro-base-v14-" .. safe_sig .. ".svg"
  local out_lines = dir .. "/switch-pro-lines-v14-" .. safe_sig .. ".svg"
  local out_l = dir .. "/switch-pro-l-v14-" .. safe_sig .. ".svg"
  local out_r = dir .. "/switch-pro-r-v14-" .. safe_sig .. ".svg"
  local out_zl = dir .. "/switch-pro-zl-v14-" .. safe_sig .. ".svg"
  local out_zr = dir .. "/switch-pro-zr-v14-" .. safe_sig .. ".svg"

  if noctalia.writeFile(out_base, svg_base)
    and noctalia.writeFile(out_lines, svg_lines)
    and noctalia.writeFile(out_l, svg_l)
    and noctalia.writeFile(out_r, svg_r)
    and noctalia.writeFile(out_zl, svg_zl)
    and noctalia.writeFile(out_zr, svg_zr) then
    if body_art_path and body_art_path ~= out_base then noctalia.removeFile(body_art_path) end
    if lines_art_path and lines_art_path ~= out_lines then noctalia.removeFile(lines_art_path) end
    if l_art_path and l_art_path ~= out_l then noctalia.removeFile(l_art_path) end
    if r_art_path and r_art_path ~= out_r then noctalia.removeFile(r_art_path) end
    if zl_art_path and zl_art_path ~= out_zl then noctalia.removeFile(zl_art_path) end
    if zr_art_path and zr_art_path ~= out_zr then noctalia.removeFile(zr_art_path) end

    body_art_path = out_base
    lines_art_path = out_lines
    l_art_path = out_l
    r_art_path = out_r
    zl_art_path = out_zl
    zr_art_path = out_zr
    last_art_sig = sig
  end
end
local function render()
  local s: { [string]: any } = type(current_state) == "table" and current_state :: { [string]: any } or {}
  local connected = is_on(s.connected)
  local show_details = bool_cfg("show_details", true)
  local show_status = bool_cfg("show_status", true)

  local width = math.max(160, tonumber(noctalia.getConfig("width")) or 260)
  local scale = width / 128.0
  local height = math.floor(128 * scale + 0.5)

  local accent = tostring(noctalia.getConfig("input_highlight_color") or "primary")
  if accent == "" then
    accent = "primary"
  end

  local function px(v: number): number
    return math.floor(v * scale + 0.5)
  end

  local function overlay_dot(k: string, cx: number, cy: number, r: number, color: string): UiNode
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

  local function overlay_rect(k: string, x1: number, y1: number, x2: number, y2: number, color: string): UiNode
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

  local lx = tonumber(s.lx) or 0.0
  local ly = tonumber(s.ly) or 0.0
  local rx = tonumber(s.rx) or 0.0
  local ry = tonumber(s.ry) or 0.0
  local dx = tonumber(s.dx) or 0
  local dy = tonumber(s.dy) or 0

  local layers: { UiNode } = {}

  -- 1. Fondo del cuerpo y grips del mando
  if body_art_path then
    table.insert(layers, ui.image({
      key = "switch-art-bg",
      path = body_art_path,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if connected then
    -- 2. Rellenos activos ZL / ZR, L / R y brazos rectangulares de la cruceta
    if is_on(s.btn_zl) and zl_art_path then
      table.insert(layers, ui.image({
        key = "ov_zl_svg",
        path = zl_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end
    if is_on(s.btn_zr) and zr_art_path then
      table.insert(layers, ui.image({
        key = "ov_zr_svg",
        path = zr_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end
    if is_on(s.btn_l) and l_art_path then
      table.insert(layers, ui.image({
        key = "ov_l_svg",
        path = l_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end
    if is_on(s.btn_r) and r_art_path then
      table.insert(layers, ui.image({
        key = "ov_r_svg",
        path = r_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end

    -- Cruceta D-Pad (+12 en Y)
    if dy < 0 then table.insert(layers, overlay_rect("ov_du", 45.5, 67.5, 49.5, 73.5, accent)) end
    if dy > 0 then table.insert(layers, overlay_rect("ov_dd", 45.5, 77.5, 49.5, 83.5, accent)) end
    if dx < 0 then table.insert(layers, overlay_rect("ov_dl", 39.5, 73.5, 45.5, 77.5, accent)) end
    if dx > 0 then table.insert(layers, overlay_rect("ov_dr", 49.5, 73.5, 55.5, 77.5, accent)) end
  end

  -- 3. Contorno y detalles por encima de todos los rellenos
  if lines_art_path then
    table.insert(layers, ui.image({
      key = "switch-art-lines",
      path = lines_art_path,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if connected then
    -- 4. Botones centrales (+12 en Y)
    if is_on(s.btn_minus) then table.insert(layers, overlay_dot("ov_mn", 51.5, 46.5, 2.2, accent)) end
    if is_on(s.btn_plus) then table.insert(layers, overlay_dot("ov_pl", 76.5, 46.5, 2.2, accent)) end
    if is_on(s.btn_capture) then table.insert(layers, overlay_rect("ov_cap", 54.4, 55.1, 58.2, 58.9, accent)) end
    if is_on(s.btn_home) then table.insert(layers, overlay_dot("ov_hm", 71.7, 57.0, 2.2, accent)) end

    -- 5. Botones frontales Nintendo (+12 en Y)
    if is_on(s.btn_x) then table.insert(layers, overlay_dot("ov_bx", 96.5, 46.5, 3.1, accent)) end
    if is_on(s.btn_y) then table.insert(layers, overlay_dot("ov_by", 87.8, 55.5, 3.1, accent)) end
    if is_on(s.btn_a) then table.insert(layers, overlay_dot("ov_ba", 105.2, 55.5, 3.1, accent)) end
    if is_on(s.btn_b) then table.insert(layers, overlay_dot("ov_bb", 96.5, 64.5, 3.1, accent)) end

    -- 6. Joysticks (+12 en Y)
    local l_moved = math.abs(lx) > 0.15 or math.abs(ly) > 0.15 or is_on(s.btn_l3)
    local r_moved = math.abs(rx) > 0.15 or math.abs(ry) > 0.15 or is_on(s.btn_r3)
    table.insert(layers, overlay_dot("ov_ls", 30.0 + lx * 6.2, 55.5 + ly * 6.2, is_on(s.btn_l3) and 4.6 or 2.9, l_moved and accent or "on_surface"))
    table.insert(layers, overlay_dot("ov_rs", 80.5 + rx * 6.2, 76.5 + ry * 6.2, is_on(s.btn_r3) and 4.6 or 2.9, r_moved and accent or "on_surface"))
  end

  local function pill(k: string, txt: string, on: boolean): UiNode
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

  local children: { UiNode } = {
    ui.column({ key = "switch-stack", width = width, height = height, gap = -height }, layers),
  }

  if connected and show_details then
    table.insert(children, ui.row({ key = "btns1", gap = 4, justify = "center", align = "center" }, {
      pill("p_zl", "ZL", is_on(s.btn_zl)),
      pill("p_l", "L", is_on(s.btn_l)),
      pill("p_x", "X", is_on(s.btn_x)),
      pill("p_y", "Y", is_on(s.btn_y)),
      pill("p_a", "A", is_on(s.btn_a)),
      pill("p_b", "B", is_on(s.btn_b)),
      pill("p_r", "R", is_on(s.btn_r)),
      pill("p_zr", "ZR", is_on(s.btn_zr)),
    }))

    table.insert(children, ui.row({ key = "btns2", gap = 4, justify = "center", align = "center" }, {
      pill("p_du", "▲", dy < 0),
      pill("p_dd", "▼", dy > 0),
      pill("p_dl", "◀", dx < 0),
      pill("p_dr", "▶", dx > 0),
      pill("p_mn", "−", is_on(s.btn_minus)),
      pill("p_cap", "▣", is_on(s.btn_capture)),
      pill("p_hm", "⌂", is_on(s.btn_home)),
      pill("p_pl", "+", is_on(s.btn_plus)),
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
    local show_battery = bool_cfg("show_battery", true)
    local status_str = noctalia.tr("status.waiting")
    if connected then
      status_str = noctalia.tr("status.connected")
      if type(s.device) == "string" and s.device ~= "" then
        status_str = status_str .. " (" .. s.device .. ")"
      end
      local bat = tonumber(s.battery) or -1
      if show_battery and bat >= 0 then
        local chg_tag = is_on(s.charging) and (" · " .. noctalia.tr("status.charging") .. " ⚡") or ""
        status_str = status_str .. string.format(" · %d%%%s", bat, chg_tag)
      end
    end

    table.insert(children, ui.row({ key = "st-row", gap = 6, align = "center", justify = "center" }, {
      ui.box({ key = "st-dot", width = 8, height = 8, radius = 4, fill = connected and "primary" or "outline" }),
      ui.label({ key = "st-label", text = status_str, fontSize = 12, color = connected and "on_surface" or "on_surface_variant" }),
    }))
  end

  desktopWidget.render(ui.column({ key = "switch-card", gap = 6, align = "center", padding = 6 }, children))
end

local function shell_quote(value: any): string
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function stop_reader()
  if stream_handle ~= nil then
    stream_handle.stop()
    stream_handle = nil
  end
end

local function start_reader()
  stop_reader()
  local pdir = noctalia.pluginDir()
  if not pdir then
    return
  end
  local script = pdir .. "/code/switch_daemon.py"
  if not noctalia.fileExists(script) then
    return
  end
  local idx = math.floor(tonumber(noctalia.getConfig("device_index")) or 0)
  stream_handle = noctalia.runStream(
    "python3 -u " .. shell_quote(script) .. " " .. tostring(idx),
    function(line: string)
      if line == nil or line == "" then
        return
      end
      local decoded = noctalia.json.decode(line)
      if type(decoded) == "table" then
        current_state = decoded
        render()
      end
    end
  )
end

function onConfigChanged()
  ensure_base_art()
  render()
  start_reader()
end

function onExit(_signal: number, _reason: string)
  stop_reader()
end

ensure_base_art()
render()
start_reader()
