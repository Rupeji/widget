--!nonstrict

local body_art_path = nil
local lines_art_path = nil
local lb_art_path = nil
local rb_art_path = nil
local last_art_sig = nil
local current_state = nil

local SVG_BASE = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path d="M 26.5 16.5 H 35.5 V 32.4 Q 31 31.9 26.5 33.2 Z" fill="__BODY__"/>
  <path d="M 92.5 16.5 H 101.5 V 33.2 Q 97 31.9 92.5 32.4 Z" fill="__BODY__"/>
  <g transform="translate(0, 13)">
    <path d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47 25.5 H 81 L 83.5 23 C 86.5 20, 90.5 18.8, 96 19.5 C 105.5 21, 112 25.5, 112 29.5 V 32.5 C 118 40, 126 67, 126 89 C 126 101.5, 121 107.5, 115.5 108.5 C 112.5 109.2, 110 107, 107.5 104.5 L 95 90.5 C 92 87.5, 89 86.5, 85 86.5 L 43 86.5 C 39 86.5, 36 87.5, 33 90.5 L 20.5 104.5 C 18 107, 15.5 109.2, 12.5 108.5 C 7 107.5, 2 101.5, 2 89 C 2 67, 10 40, 16 32.5 Z" fill="__BODY__"/>
  </g>
</svg>]]

local SVG_LINES = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path d="M 26.5 16.5 H 35.5 V 32.4 Q 31 31.9 26.5 33.2 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <path d="M 92.5 16.5 H 101.5 V 33.2 Q 97 31.9 92.5 32.4 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <g transform="translate(0, 13)">
    <path d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47 25.5 H 81 L 83.5 23 C 86.5 20, 90.5 18.8, 96 19.5 C 105.5 21, 112 25.5, 112 29.5 V 32.5 C 118 40, 126 67, 126 89 C 126 101.5, 121 107.5, 115.5 108.5 C 112.5 109.2, 110 107, 107.5 104.5 L 95 90.5 C 92 87.5, 89 86.5, 85 86.5 L 43 86.5 C 39 86.5, 36 87.5, 33 90.5 L 20.5 104.5 C 18 107, 15.5 109.2, 12.5 108.5 C 7 107.5, 2 101.5, 2 89 C 2 67, 10 40, 16 32.5 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
    <path d="M 15.8 33.2 C 21.5 26.5, 32 24.5, 41.5 28.8" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round"/>
    <path d="M 112.2 33.2 C 106.5 26.5, 96 24.5, 86.5 28.8" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round"/>
    <path d="M 44.5 23.0 L 41.5 28.8 L 49.5 38.2 C 51 39.8, 52.8 40.5, 55 40.5 H 73 C 75.2 40.5, 77 39.8, 78.5 38.2 L 86.5 28.8 L 83.5 23.0" stroke="__COLOR__" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/>
    <circle cx="64" cy="33.0" r="4.3" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="55" cy="49" r="2.8" stroke="__COLOR__" stroke-width="1.9"/>
    <circle cx="73" cy="49" r="2.8" stroke="__COLOR__" stroke-width="1.9"/>
    <circle cx="29" cy="47" r="10.8" stroke="__COLOR__" stroke-width="2.1"/>
    <circle cx="29" cy="47" r="6.8" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="1.4"/>
    <circle cx="81" cy="69" r="10.8" stroke="__COLOR__" stroke-width="2.1"/>
    <circle cx="81" cy="69" r="6.8" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="1.4"/>
    <path d="M 45 59 H 49 V 65 H 55 V 69 H 49 V 75 H 45 V 69 H 39 V 65 H 45 Z" stroke="__COLOR__" stroke-width="2.0" stroke-linejoin="round"/>
    <circle cx="98" cy="37" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="89" cy="47" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="107" cy="47" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="98" cy="57" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <text x="98" y="38.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">Y</text>
    <text x="89" y="48.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">X</text>
    <text x="107" y="48.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">B</text>
    <text x="98" y="58.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">A</text>
  </g>
</svg>]]

local SVG_LB = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 13)">
    <path fill="__ACCENT__" d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23.0 L 41.5 28.8 C 32 24.5, 21.5 26.5, 15.8 33.2 Z"/>
  </g>
</svg>]]

local SVG_RB = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 13)">
    <path fill="__ACCENT__" d="M 112 32.5 V 29.5 C 112 25.5, 105.5 21, 96 19.5 C 90.5 18.8, 86.5 20, 83.5 23.0 L 86.5 28.8 C 96 24.5, 106.5 26.5, 112.2 33.2 Z"/>
  </g>
</svg>]]
--!nonstrict

local body_art_path = nil
local lines_art_path = nil
local lb_art_path = nil
local rb_art_path = nil
local lt_art_path = nil
local rt_art_path = nil
local last_art_sig = nil
local last_trig_sig = nil
local current_state = nil

local SVG_BASE = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path d="M 26.5 16.5 H 35.5 V 32.4 Q 31 31.9 26.5 33.2 Z" fill="__BODY__"/>
  <path d="M 92.5 16.5 H 101.5 V 33.2 Q 97 31.9 92.5 32.4 Z" fill="__BODY__"/>
  <g transform="translate(0, 13)">
    <path d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47 25.5 H 81 L 83.5 23 C 86.5 20, 90.5 18.8, 96 19.5 C 105.5 21, 112 25.5, 112 29.5 V 32.5 C 118 40, 126 67, 126 89 C 126 101.5, 121 107.5, 115.5 108.5 C 112.5 109.2, 110 107, 107.5 104.5 L 95 90.5 C 92 87.5, 89 86.5, 85 86.5 L 43 86.5 C 39 86.5, 36 87.5, 33 90.5 L 20.5 104.5 C 18 107, 15.5 109.2, 12.5 108.5 C 7 107.5, 2 101.5, 2 89 C 2 67, 10 40, 16 32.5 Z" fill="__BODY__"/>
  </g>
</svg>]]

local SVG_LINES = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path d="M 26.5 16.5 H 35.5 V 32.4 Q 31 31.9 26.5 33.2 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <path d="M 92.5 16.5 H 101.5 V 33.2 Q 97 31.9 92.5 32.4 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <g transform="translate(0, 13)">
    <path d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47 25.5 H 81 L 83.5 23 C 86.5 20, 90.5 18.8, 96 19.5 C 105.5 21, 112 25.5, 112 29.5 V 32.5 C 118 40, 126 67, 126 89 C 126 101.5, 121 107.5, 115.5 108.5 C 112.5 109.2, 110 107, 107.5 104.5 L 95 90.5 C 92 87.5, 89 86.5, 85 86.5 L 43 86.5 C 39 86.5, 36 87.5, 33 90.5 L 20.5 104.5 C 18 107, 15.5 109.2, 12.5 108.5 C 7 107.5, 2 101.5, 2 89 C 2 67, 10 40, 16 32.5 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
    <path d="M 15.8 33.2 C 21.5 26.5, 32 24.5, 41.5 28.8 L 44.8 33.0" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 112.2 33.2 C 106.5 26.5, 96 24.5, 86.5 28.8 L 83.2 33.0" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 41.5 28.8 L 49.5 38.2 C 51 39.8, 52.8 40.5, 55 40.5 H 73 C 75.2 40.5, 77 39.8, 78.5 38.2 L 86.5 28.8" stroke="__COLOR__" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/>
    <circle cx="64" cy="33.0" r="4.3" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="55" cy="49" r="2.8" stroke="__COLOR__" stroke-width="1.9"/>
    <circle cx="73" cy="49" r="2.8" stroke="__COLOR__" stroke-width="1.9"/>
    <circle cx="29" cy="47" r="10.8" stroke="__COLOR__" stroke-width="2.1"/>
    <circle cx="29" cy="47" r="6.8" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="1.4"/>
    <circle cx="81" cy="69" r="10.8" stroke="__COLOR__" stroke-width="2.1"/>
    <circle cx="81" cy="69" r="6.8" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="1.4"/>
    <path d="M 45 59 H 49 V 65 H 55 V 69 H 49 V 75 H 45 V 69 H 39 V 65 H 45 Z" stroke="__COLOR__" stroke-width="2.0" stroke-linejoin="round"/>
    <circle cx="98" cy="37" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="89" cy="47" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="107" cy="47" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="98" cy="57" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <text x="98" y="38.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">Y</text>
    <text x="89" y="48.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">X</text>
    <text x="107" y="48.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">B</text>
    <text x="98" y="58.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">A</text>
  </g>
</svg>]]

local SVG_LB = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 13)">
    <path fill="__ACCENT__" d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47 25.5 L 44.8 33.0 L 41.5 28.8 C 32 24.5, 21.5 26.5, 15.8 33.2 Z"/>
  </g>
</svg>]]

local SVG_RB = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 13)">
    <path fill="__ACCENT__" d="M 112 32.5 V 29.5 C 112 25.5, 105.5 21, 96 19.5 C 90.5 18.8, 86.5 20, 83.5 23 L 81 25.5 L 83.2 33.0 L 86.5 28.8 C 96 24.5, 106.5 26.5, 112.2 33.2 Z"/>
  </g>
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
  local fill_on = bool_cfg("show_body_fill", true)
  local raw_body = svg_hex(noctalia.getConfig("controller_body_color") or "#2c3035", "#2c3035")
  local body = fill_on and raw_body or "none"
  local acc = svg_hex(noctalia.getConfig("input_highlight_color") or "primary", "#f5a97f")
  local sig = line .. "|" .. body .. "|" .. acc
  if body_art_path ~= nil and last_art_sig == sig then return end

  local svg_base = string.gsub(SVG_BASE, "__COLOR__", line)
  svg_base = string.gsub(svg_base, "__BODY__", body)

  local svg_lines = string.gsub(SVG_LINES, "__COLOR__", line)
  local svg_lb = string.gsub(SVG_LB, "__ACCENT__", acc)
  local svg_rb = string.gsub(SVG_RB, "__ACCENT__", acc)

  local safe_sig = string.gsub(line .. "_" .. body .. "_" .. acc, "#", "")
  local out_base = dir .. "/xbox-noun-base-v17-" .. safe_sig .. ".svg"
  local out_lines = dir .. "/xbox-noun-lines-v17-" .. safe_sig .. ".svg"
  local out_lb = dir .. "/xbox-noun-lb-v17-" .. safe_sig .. ".svg"
  local out_rb = dir .. "/xbox-noun-rb-v17-" .. safe_sig .. ".svg"

  if noctalia.writeFile(out_base, svg_base) and noctalia.writeFile(out_lines, svg_lines) and noctalia.writeFile(out_lb, svg_lb) and noctalia.writeFile(out_rb, svg_rb) then
    if body_art_path and body_art_path ~= out_base then noctalia.removeFile(body_art_path) end
    if lines_art_path and lines_art_path ~= out_lines then noctalia.removeFile(lines_art_path) end
    if lb_art_path and lb_art_path ~= out_lb then noctalia.removeFile(lb_art_path) end
    if rb_art_path and rb_art_path ~= out_rb then noctalia.removeFile(rb_art_path) end
    body_art_path = out_base
    lines_art_path = out_lines
    lb_art_path = out_lb
    rb_art_path = out_rb
    last_art_sig = sig
  end
end

local function ensure_trigger_art(lt, rt, acc)
  local dir = noctalia.pluginDataDir()
  if not dir then return end
  local lt_pct = math.floor(lt * 100 + 0.5)
  local rt_pct = math.floor(rt * 100 + 0.5)
  local sig = tostring(lt_pct) .. "|" .. tostring(rt_pct) .. "|" .. acc
  if last_trig_sig == sig then return end

  local clean_acc = string.gsub(acc, "#", "")

  if lt_pct > 0 then
    local h = 14.3 * (lt_pct / 100.0)
    local top_l = 32.1 - h
    local top_r = 31.3 - h
    local svg_lt = string.format(
      [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none"><path fill="%s" d="M 27.5 %.2f Q 31 %.2f 34.5 %.2f V 31.3 Q 31 30.8 27.5 32.1 Z"/></svg>]],
      acc, top_l, (top_l + top_r) * 0.5 - 0.3, top_r
    )
    local out_lt = dir .. "/xbox-lt-" .. clean_acc .. "-" .. tostring(lt_pct) .. ".svg"
    if noctalia.writeFile(out_lt, svg_lt) then
      if lt_art_path and lt_art_path ~= out_lt then noctalia.removeFile(lt_art_path) end
      lt_art_path = out_lt
    end
  else
    if lt_art_path then
      noctalia.removeFile(lt_art_path)
      lt_art_path = nil
    end
  end

  if rt_pct > 0 then
    local h = 14.3 * (rt_pct / 100.0)
    local top_l = 31.3 - h
    local top_r = 32.1 - h
    local svg_rt = string.format(
      [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none"><path fill="%s" d="M 93.5 %.2f Q 97 %.2f 100.5 %.2f V 32.1 Q 97 30.8 93.5 31.3 Z"/></svg>]],
      acc, top_l, (top_l + top_r) * 0.5 - 0.3, top_r
    )
    local out_rt = dir .. "/xbox-rt-" .. clean_acc .. "-" .. tostring(rt_pct) .. ".svg"
    if noctalia.writeFile(out_rt, svg_rt) then
      if rt_art_path and rt_art_path ~= out_rt then noctalia.removeFile(rt_art_path) end
      rt_art_path = out_rt
    end
  else
    if rt_art_path then
      noctalia.removeFile(rt_art_path)
      rt_art_path = nil
    end
  end

  last_trig_sig = sig
end

local function render()
  ensure_base_art()

  local s = type(current_state) == "table" and current_state or {}
  local connected = is_on(s.connected)
  local show_details = bool_cfg("show_details", true)
  local show_status = bool_cfg("show_status", true)

  local width = math.max(160, tonumber(noctalia.getConfig("width")) or 260)
  local scale = width / 128.0
  local height = math.floor(128 * scale + 0.5)

  local accent = tostring(noctalia.getConfig("input_highlight_color") or "primary")
  if accent == "" then accent = "primary" end
  local acc_hex = svg_hex(accent, "#f5a97f")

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
  local lx = tonumber(s.lx) or 0.0
  local ly = tonumber(s.ly) or 0.0
  local rx = tonumber(s.rx) or 0.0
  local ry = tonumber(s.ry) or 0.0
  local lt = math.max(0, math.min(1, tonumber(s.lt) or 0))
  local rt = math.max(0, math.min(1, tonumber(s.rt) or 0))
  local dx = tonumber(s.dx) or 0
  local dy = tonumber(s.dy) or 0

  if connected then
    ensure_trigger_art(lt, rt, acc_hex)
  end

  local layers = {}

  -- 1. Fondo del cuerpo del mando
  if body_art_path then
    table.insert(layers, ui.image({
      key = "xbox-art-bg",
      path = body_art_path,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if connected then
    -- 2. Rellenos activos LT / RT (curvos en su base y visibles desde el 1%) y LB / RB
    if lt > 0.005 and lt_art_path then
      table.insert(layers, ui.image({
        key = "ov_lt_svg",
        path = lt_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end
    if rt > 0.005 and rt_art_path then
      table.insert(layers, ui.image({
        key = "ov_rt_svg",
        path = rt_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end
    if is_on(s.btn_lb) and lb_art_path then
      table.insert(layers, ui.image({
        key = "ov_lb_svg",
        path = lb_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end
    if is_on(s.btn_rb) and rb_art_path then
      table.insert(layers, ui.image({
        key = "ov_rb_svg",
        path = rb_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end
  end

  -- 3. Contorno y detalles blancos por encima de todos los rellenos
  if lines_art_path then
    table.insert(layers, ui.image({
      key = "xbox-art-lines",
      path = lines_art_path,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if connected then
    -- 4. Botones centrales (+13 en Y): Xbox (64, 46.0), View (55, 62), Menu (73, 62)
    if is_on(s.btn_xbox) then table.insert(layers, overlay_dot("ov_xb", 64, 46.0, 3.7, accent)) end
    if is_on(s.btn_view) then table.insert(layers, overlay_dot("ov_vw", 55, 62, 2.2, accent)) end
    if is_on(s.btn_menu) then table.insert(layers, overlay_dot("ov_mn", 73, 62, 2.2, accent)) end

    -- 5. Cruceta D-Pad centrada en (47, 80)
    if dy < 0 then table.insert(layers, overlay_dot("ov_du", 47, 74, 2.0, accent)) end
    if dy > 0 then table.insert(layers, overlay_dot("ov_dd", 47, 86, 2.0, accent)) end
    if dx < 0 then table.insert(layers, overlay_dot("ov_dl", 41, 80, 2.0, accent)) end
    if dx > 0 then table.insert(layers, overlay_dot("ov_dr", 53, 80, 2.0, accent)) end

    -- 6. Botones frontales (+13 en Y): Y (98,50), X (89,60), B (107,60), A (98,70)
    if is_on(s.btn_y) then table.insert(layers, overlay_dot("ov_by", 98, 50, 3.3, accent)) end
    if is_on(s.btn_x) then table.insert(layers, overlay_dot("ov_bx", 89, 60, 3.3, accent)) end
    if is_on(s.btn_b) then table.insert(layers, overlay_dot("ov_bb", 107, 60, 3.3, accent)) end
    if is_on(s.btn_a) then table.insert(layers, overlay_dot("ov_ba", 98, 70, 3.3, accent)) end

    -- 7. Joysticks (+13 en Y): LS (29, 60) y RS (81, 82)
    local l_moved = math.abs(lx) > 0.15 or math.abs(ly) > 0.15 or is_on(s.btn_l3)
    local r_moved = math.abs(rx) > 0.15 or math.abs(ry) > 0.15 or is_on(s.btn_r3)
    table.insert(layers, overlay_dot("ov_ls", 29 + lx * 6.5, 60 + ly * 6.5, is_on(s.btn_l3) and 4.8 or 3.0, l_moved and accent or "on_surface"))
    table.insert(layers, overlay_dot("ov_rs", 81 + rx * 6.5, 82 + ry * 6.5, is_on(s.btn_r3) and 4.8 or 3.0, r_moved and accent or "on_surface"))
  end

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
    ui.column({ key = "xbox-stack", width = width, height = height, gap = -height }, layers),
  }

  if connected and show_details then
    table.insert(children, ui.row({ key = "trigs", gap = 6, align = "center", justify = "center" }, {
      ui.row({ key = "lt_lbl_box", width = 52, justify = "start", align = "center" }, {
        ui.label({ text = string.format("LT %d%%", math.floor(lt * 100 + 0.5)), fontSize = 10, color = lt > 0.05 and accent or "on_surface_variant" }),
      }),
      ui.progress({ width = math.floor(width * 0.25), height = 6, progress = lt, fill = accent, track = "surface_container_highest", radius = 3 }),
      ui.progress({ width = math.floor(width * 0.25), height = 6, progress = rt, fill = accent, track = "surface_container_highest", radius = 3 }),
      ui.row({ key = "rt_lbl_box", width = 52, justify = "end", align = "center" }, {
        ui.label({ text = string.format("RT %d%%", math.floor(rt * 100 + 0.5)), fontSize = 10, color = rt > 0.05 and accent or "on_surface_variant" }),
      }),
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
  local fill_on = bool_cfg("show_body_fill", true)
  local raw_body = svg_hex(noctalia.getConfig("controller_body_color") or "#2c3035", "#2c3035")
  local body = fill_on and raw_body or "none"
  local acc = svg_hex(noctalia.getConfig("input_highlight_color") or "primary", "#f5a97f")
  local sig = line .. "|" .. body .. "|" .. acc
  if body_art_path ~= nil and last_art_sig == sig then return end

  local svg_base = string.gsub(SVG_BASE, "__COLOR__", line)
  svg_base = string.gsub(svg_base, "__BODY__", body)

  local svg_lines = string.gsub(SVG_LINES, "__COLOR__", line)
  local svg_lb = string.gsub(SVG_LB, "__ACCENT__", acc)
  local svg_rb = string.gsub(SVG_RB, "__ACCENT__", acc)

  local safe_sig = string.gsub(line .. "_" .. body .. "_" .. acc, "#", "")
  local out_base = dir .. "/xbox-noun-base-v18-" .. safe_sig .. ".svg"
  local out_lines = dir .. "/xbox-noun-lines-v18-" .. safe_sig .. ".svg"
  local out_lb = dir .. "/xbox-noun-lb-v18-" .. safe_sig .. ".svg"
  local out_rb = dir .. "/xbox-noun-rb-v18-" .. safe_sig .. ".svg"

  if noctalia.writeFile(out_base, svg_base) and noctalia.writeFile(out_lines, svg_lines) and noctalia.writeFile(out_lb, svg_lb) and noctalia.writeFile(out_rb, svg_rb) then
    if body_art_path and body_art_path ~= out_base then noctalia.removeFile(body_art_path) end
    if lines_art_path and lines_art_path ~= out_lines then noctalia.removeFile(lines_art_path) end
    if lb_art_path and lb_art_path ~= out_lb then noctalia.removeFile(lb_art_path) end
    if rb_art_path and rb_art_path ~= out_rb then noctalia.removeFile(rb_art_path) end
    body_art_path = out_base
    lines_art_path = out_lines
    lb_art_path = out_lb
    rb_art_path = out_rb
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
  local scale = width / 128.0
  local height = math.floor(128 * scale + 0.5)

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
  local lt_left = px(27.2)
  local rt_left = px(93.2)
  local trig_top = px(16.8)
  local trig_w = px(7.6)
  local trig_h = math.max(1, px(31.8) - trig_top)

  -- 1. Fondo del cuerpo del mando
  if body_art_path then
    table.insert(layers, ui.image({
      key = "xbox-art-bg",
      path = body_art_path,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if connected then
    -- 2. Rellenos activos LT / RT (suelo en 31.8: visible desde el 1% por encima de la línea blanca) y LB / RB
    local b_lt = placed_trigger("ov_lt", lt_left, trig_top, trig_w, trig_h, lt, accent)
    if b_lt then table.insert(layers, b_lt) end

    local b_rt = placed_trigger("ov_rt", rt_left, trig_top, trig_w, trig_h, rt, accent)
    if b_rt then table.insert(layers, b_rt) end

    if is_on(s.btn_lb) and lb_art_path then
      table.insert(layers, ui.image({
        key = "ov_lb_svg",
        path = lb_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end
    if is_on(s.btn_rb) and rb_art_path then
      table.insert(layers, ui.image({
        key = "ov_rb_svg",
        path = rb_art_path,
        width = width,
        height = height,
        fit = "contain",
      }))
    end
  end

  -- 3. Contorno y detalles blancos por encima de todos los rellenos
  if lines_art_path then
    table.insert(layers, ui.image({
      key = "xbox-art-lines",
      path = lines_art_path,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if connected then
    -- 4. Botones centrales (+13 en Y): Xbox (64, 46.0), View (55, 62), Menu (73, 62)
    if is_on(s.btn_xbox) then table.insert(layers, overlay_dot("ov_xb", 64, 46.0, 3.7, accent)) end
    if is_on(s.btn_view) then table.insert(layers, overlay_dot("ov_vw", 55, 62, 2.2, accent)) end
    if is_on(s.btn_menu) then table.insert(layers, overlay_dot("ov_mn", 73, 62, 2.2, accent)) end

    -- 5. Cruceta D-Pad centrada en (47, 80)
    if dy < 0 then table.insert(layers, overlay_dot("ov_du", 47, 74, 2.0, accent)) end
    if dy > 0 then table.insert(layers, overlay_dot("ov_dd", 47, 86, 2.0, accent)) end
    if dx < 0 then table.insert(layers, overlay_dot("ov_dl", 41, 80, 2.0, accent)) end
    if dx > 0 then table.insert(layers, overlay_dot("ov_dr", 53, 80, 2.0, accent)) end

    -- 6. Botones frontales (+13 en Y): Y (98,50), X (89,60), B (107,60), A (98,70)
    if is_on(s.btn_y) then table.insert(layers, overlay_dot("ov_by", 98, 50, 3.3, accent)) end
    if is_on(s.btn_x) then table.insert(layers, overlay_dot("ov_bx", 89, 60, 3.3, accent)) end
    if is_on(s.btn_b) then table.insert(layers, overlay_dot("ov_bb", 107, 60, 3.3, accent)) end
    if is_on(s.btn_a) then table.insert(layers, overlay_dot("ov_ba", 98, 70, 3.3, accent)) end

    -- 7. Joysticks (+13 en Y): LS (29, 60) y RS (81, 82)
    local l_moved = math.abs(lx) > 0.15 or math.abs(ly) > 0.15 or is_on(s.btn_l3)
    local r_moved = math.abs(rx) > 0.15 or math.abs(ry) > 0.15 or is_on(s.btn_r3)
    table.insert(layers, overlay_dot("ov_ls", 29 + lx * 6.5, 60 + ly * 6.5, is_on(s.btn_l3) and 4.8 or 3.0, l_moved and accent or "on_surface"))
    table.insert(layers, overlay_dot("ov_rs", 81 + rx * 6.5, 82 + ry * 6.5, is_on(s.btn_r3) and 4.8 or 3.0, r_moved and accent or "on_surface"))
  end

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
    ui.column({ key = "xbox-stack", width = width, height = height, gap = -height }, layers),
  }

  if connected and show_details then
    table.insert(children, ui.row({ key = "trigs", gap = 6, align = "center", justify = "center" }, {
      ui.row({ key = "lt_lbl_box", width = 52, justify = "start", align = "center" }, {
        ui.label({ text = string.format("LT %d%%", math.floor(lt * 100 + 0.5)), fontSize = 10, color = lt > 0.05 and accent or "on_surface_variant" }),
      }),
      ui.progress({ width = math.floor(width * 0.25), height = 6, progress = lt, fill = accent, track = "surface_container_highest", radius = 3 }),
      ui.progress({ width = math.floor(width * 0.25), height = 6, progress = rt, fill = accent, track = "surface_container_highest", radius = 3 }),
      ui.row({ key = "rt_lbl_box", width = 52, justify = "end", align = "center" }, {
        ui.label({ text = string.format("RT %d%%", math.floor(rt * 100 + 0.5)), fontSize = 10, color = rt > 0.05 and accent or "on_surface_variant" }),
      }),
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
