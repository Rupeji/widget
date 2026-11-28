--!nonstrict

local STALE_AFTER = 12
local LIVE_SLOTS = 4
local art_seq = 0
local frame_id = 0
local last_svg = ""
local art_path = nil
local current_state = nil

local SVG_TEMPLATE = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 120" fill="none">
  <rect x="28" y="3" width="26" height="8" rx="3" fill="__BODY__" stroke="__COLOR__" stroke-width="2.2"/>
  <rect x="106" y="3" width="26" height="8" rx="3" fill="__BODY__" stroke="__COLOR__" stroke-width="2.2"/>
  <path d="M 23 22 C 27 14, 46 13, 58 15 L 56 22 C 45 20, 31 21, 23 22 Z" fill="__BODY__" stroke="__COLOR__" stroke-width="2.6" stroke-linejoin="round"/>
  <path d="M 137 22 C 133 14, 114 13, 102 15 L 104 22 C 115 20, 129 21, 137 22 Z" fill="__BODY__" stroke="__COLOR__" stroke-width="2.6" stroke-linejoin="round"/>
  <path d="M 58 16 C 72 17, 88 17, 102 16 C 118 15, 132 19, 139 31 C 146 43, 152 70, 151 90 C 150 104, 142 111, 133 110 C 124 109, 117 97, 110 84 C 104 75, 94 72, 80 72 C 66 72, 56 75, 50 84 C 43 97, 36 109, 27 110 C 18 111, 10 104, 9 90 C 8 70, 14 43, 21 31 C 28 19, 42 15, 58 16 Z" fill="__BODY__" stroke="__COLOR__" stroke-width="3.2" stroke-linejoin="round"/>
  <circle cx="80" cy="27" r="5.8" stroke="__COLOR__" stroke-width="2.2"/>
  <circle cx="65" cy="40" r="3.3" stroke="__COLOR__" stroke-width="2.0"/>
  <circle cx="95" cy="40" r="3.3" stroke="__COLOR__" stroke-width="2.0"/>
  <circle cx="43" cy="40" r="11.5" stroke="__COLOR__" stroke-width="2.4"/>
  <circle cx="43" cy="40" r="6.5" stroke="__COLOR__" stroke-opacity="0.45" stroke-width="1.4"/>
  <path d="M 56.5 52 H 61.5 V 58.5 H 68 V 63.5 H 61.5 V 70 H 56.5 V 63.5 H 50 V 58.5 H 56.5 Z" stroke="__COLOR__" stroke-width="2.2" stroke-linejoin="round"/>
  <circle cx="99" cy="61" r="11.5" stroke="__COLOR__" stroke-width="2.4"/>
  <circle cx="99" cy="61" r="6.5" stroke="__COLOR__" stroke-opacity="0.45" stroke-width="1.4"/>
  <circle cx="118" cy="30" r="4.6" stroke="__COLOR__" stroke-width="2.2"/>
  <circle cx="108.5" cy="39.5" r="4.6" stroke="__COLOR__" stroke-width="2.2"/>
  <circle cx="127.5" cy="39.5" r="4.6" stroke="__COLOR__" stroke-width="2.2"/>
  <circle cx="118" cy="49" r="4.6" stroke="__COLOR__" stroke-width="2.2"/>
  __OVERLAY__
</svg>]]

local function resolve_color(value, fallback)
  if value == nil or value == "" then
    return fallback
  end
  if string.sub(tostring(value), 1, 1) == "#" then
    return tostring(value)
  end
  if type(noctalia.getColor) == "function" then
    local c = noctalia.getColor(tostring(value))
    if type(c) == "string" and string.sub(c, 1, 1) == "#" then
      return c
    end
  end
  return fallback
end

local function valid_hex(c)
  return string.match(tostring(c), "^#%x%x%x%x%x%x$") ~= nil
    or string.match(tostring(c), "^#%x%x%x$") ~= nil
end

local function svg_hex(value, fallback)
  local c = resolve_color(value, fallback)
  return valid_hex(c) and c or fallback
end

local function svg_circle(cx, cy, r, fill, opacity, stroke, sw)
  local out = string.format(
    '<circle cx="%.2f" cy="%.2f" r="%.2f" fill="%s" opacity="%.2f"',
    cx, cy, r, fill, opacity
  )
  if stroke and sw then
    out = out .. string.format(' stroke="%s" stroke-width="%.2f"', stroke, sw)
  end
  return out .. "/>"
end

local function svg_rect(x, y, w, h, rx, fill, opacity)
  return string.format(
    '<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" rx="%.2f" fill="%s" opacity="%.2f"/>',
    x, y, w, h, rx, fill, opacity
  )
end

local function is_on(v)
  return v == true or tonumber(v) == 1
end
local function build_overlay(s)
  local accent = svg_hex(noctalia.getConfig("input_highlight_color") or "primary", "#f5b041")
  local line = svg_hex(noctalia.getConfig("illustration_color") or "#e8ebef", "#e8ebef")
  local body = svg_hex(noctalia.getConfig("controller_body_color") or "#2c3035", "#2c3035")
  local parts = {}
  local function add(m)
    parts[#parts + 1] = m
  end

  local lt = math.max(0, math.min(1, tonumber(s.lt) or 0))
  local rt = math.max(0, math.min(1, tonumber(s.rt) or 0))
  if lt > 0.02 then add(svg_rect(28.5, 3.5, 25 * lt, 7, 2.5, accent, 0.95)) end
  if rt > 0.02 then add(svg_rect(106.5, 3.5, 25 * rt, 7, 2.5, accent, 0.95)) end

  if is_on(s.btn_lb) then add('<path d="M 23 22 C 27 14, 46 13, 58 15 L 56 22 C 45 20, 31 21, 23 22 Z" fill="' .. accent .. '" opacity="0.9"/>') end
  if is_on(s.btn_rb) then add('<path d="M 137 22 C 133 14, 114 13, 102 15 L 104 22 C 115 20, 129 21, 137 22 Z" fill="' .. accent .. '" opacity="0.9"/>') end

  if is_on(s.btn_xbox) then add(svg_circle(80, 27, 5.4, accent, 0.95)) end
  if is_on(s.btn_view) then add(svg_circle(65, 40, 3.1, accent, 0.95)) end
  if is_on(s.btn_menu) then add(svg_circle(95, 40, 3.1, accent, 0.95)) end

  local dx = tonumber(s.dx) or 0
  local dy = tonumber(s.dy) or 0
  if dy < 0 then add(svg_rect(56.8, 52.3, 4.4, 5.8, 1.0, accent, 0.95)) end
  if dy > 0 then add(svg_rect(56.8, 63.9, 4.4, 5.8, 1.0, accent, 0.95)) end
  if dx < 0 then add(svg_rect(50.3, 58.8, 5.8, 4.4, 1.0, accent, 0.95)) end
  if dx > 0 then add(svg_rect(61.9, 58.8, 5.8, 4.4, 1.0, accent, 0.95)) end

  local face = {
    { on = is_on(s.btn_y), cx = 118, cy = 30, txt = "Y" },
    { on = is_on(s.btn_x), cx = 108.5, cy = 39.5, txt = "X" },
    { on = is_on(s.btn_b), cx = 127.5, cy = 39.5, txt = "B" },
    { on = is_on(s.btn_a), cx = 118, cy = 49, txt = "A" },
  }
  for _, b in ipairs(face) do
    if b.on then
      add(svg_circle(b.cx, b.cy, 4.3, accent, 0.95))
    end
    add(string.format(
      '<text x="%.2f" y="%.2f" text-anchor="middle" font-family="sans-serif" font-size="5.2" font-weight="bold" fill="%s">%s</text>',
      b.cx, b.cy + 1.8, b.on and body or line, b.txt
    ))
  end

  local function stick(cx, cy, vx, vy, pressed)
    local nx = math.max(-1, math.min(1, tonumber(vx) or 0))
    local ny = math.max(-1, math.min(1, tonumber(vy) or 0))
    if pressed then add(svg_circle(cx, cy, 11.2, accent, 0.28)) end
    local moved = math.abs(nx) > 0.15 or math.abs(ny) > 0.15 or pressed
    add(svg_circle(cx + nx * 6.2, cy + ny * 6.2, 2.7, moved and accent or line, 0.95, line, 0.6))
  end
  stick(43, 40, s.lx, s.ly, is_on(s.btn_l3))
  stick(99, 61, s.rx, s.ry, is_on(s.btn_r3))

  return "<g>" .. table.concat(parts) .. "</g>"
end

local function is_fresh()
  if type(current_state) ~= "table" then return false end
  local ts = tonumber(current_state.ts)
  return ts ~= nil and (os.time() - ts <= STALE_AFTER)
end

local function refresh_art()
  local dir = noctalia.pluginDataDir()
  if not dir then return end
  local line = svg_hex(noctalia.getConfig("illustration_color") or "#e8ebef", "#e8ebef")
  local body = svg_hex(noctalia.getConfig("controller_body_color") or "#2c3035", "#2c3035")
  local overlay = ""
  if is_fresh() and current_state.connected == true then
    overlay = build_overlay(current_state)
  end
  local svg = string.gsub(SVG_TEMPLATE, "__COLOR__", line)
  svg = string.gsub(svg, "__BODY__", body)
  svg = string.gsub(svg, "__OVERLAY__", overlay)

  if svg == last_svg and art_path ~= nil then
    return
  end
  last_svg = svg
  frame_id = frame_id + 1

  local out = dir .. "/xbox-live-" .. tostring(art_seq) .. ".svg"
  art_seq = (art_seq + 1) % LIVE_SLOTS
  if noctalia.writeFile(out, svg) then
    art_path = out
  end
end

local function render()
  local s = type(current_state) == "table" and current_state or {}
  local fresh = is_fresh()
  local connected = fresh and s.connected == true
  local charging = connected and s.charging == true
  local pct = connected and (tonumber(s.battery_pct) or -1) or -1

  local width = math.max(160, tonumber(noctalia.getConfig("width")) or 260)
  local height = math.floor(width * 120 / 160 + 0.5)
  local show_bat = noctalia.getConfig("show_battery")
  if show_bat == nil then show_bat = true end
  local show_st = noctalia.getConfig("show_status")
  if show_st == nil then show_st = true end

  local children = {}
  if art_path then
    table.insert(children, ui.image({
      key = "xbox-art-" .. tostring(frame_id),
      path = art_path,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if show_bat and connected and pct >= 0 then
    table.insert(children, ui.row({ key = "bat-row", gap = 4, align = "center", justify = "center" }, {
      ui.glyph({ key = "bat-glyph", name = charging and "bolt" or "battery-3", size = 14, color = charging and "primary" or "on_surface" }),
      ui.label({ key = "bat-text", text = tostring(math.floor(pct)) .. "%", fontSize = 16, fontWeight = "semibold", color = "on_surface" }),
    }))
  end

  if show_st then
    local status_str = noctalia.tr("status.waiting")
    if connected then
      status_str = charging and noctalia.tr("status.charging") or noctalia.tr("status.connected")
      if type(s.device) == "string" and s.device ~= "" then
        status_str = status_str .. " (" .. s.device .. ")"
      end
    end
    table.insert(children, ui.row({ key = "st-row", gap = 6, align = "center", justify = "center" }, {
      ui.box({ key = "st-dot", width = 8, height = 8, radius = 4, fill = connected and "primary" or "outline" }),
      ui.label({ key = "st-label", text = status_str, fontSize = 12, color = connected and "on_surface" or "on_surface_variant" }),
    }))
  end

  desktopWidget.render(ui.column({ key = "xbox-card", gap = 6, align = "center", padding = 4 }, children))
end

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function start_reader()
  local pdir = noctalia.pluginDir()
  if not pdir then
    return
  end
  local script = pdir .. "/code/xbox_daemon.py"
  if not noctalia.fileExists(script) then
    return
  end
  local idx = math.floor(tonumber(noctalia.getConfig("device_index")) or 0)
  noctalia.runStream(
    "python3 -u " .. shell_quote(script) .. " " .. tostring(idx),
    function(line)
      if line == nil or line == "" then
        return
      end
      local decoded = noctalia.json.decode(line)
      if type(decoded) == "table" then
        current_state = decoded
        refresh_art()
        render()
      end
    end
  )
end

refresh_art()
render()
start_reader()
