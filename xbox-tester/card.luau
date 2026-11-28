--!nonstrict

local art_path = nil
local current_state = nil

local SVG_STATIC = [[<svg xmlns="http://w3.org" viewBox="0 0 160 120" fill="none">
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
  <text x="118" y="31.8" text-anchor="middle" font-family="sans-serif" font-size="5.2" font-weight="bold" fill="__COLOR__">Y</text>
  <text x="108.5" y="41.3" text-anchor="middle" font-family="sans-serif" font-size="5.2" font-weight="bold" fill="__COLOR__">X</text>
  <text x="127.5" y="41.3" text-anchor="middle" font-family="sans-serif" font-size="5.2" font-weight="bold" fill="__COLOR__">B</text>
  <text x="118" y="50.8" text-anchor="middle" font-family="sans-serif" font-size="5.2" font-weight="bold" fill="__COLOR__">A</text>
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

local function ensure_art()
  if art_path ~= nil then return end
  local dir = noctalia.pluginDataDir()
  if not dir then return end
  local line = svg_hex(noctalia.getConfig("illustration_color") or "#e8ebef", "#e8ebef")
  local body = svg_hex(noctalia.getConfig("controller_body_color") or "#2c3035", "#2c3035")
  local svg = string.gsub(SVG_STATIC, "__COLOR__", line)
  svg = string.gsub(svg, "__BODY__", body)
  local out = dir .. "/xbox-base.svg"
  if noctalia.writeFile(out, svg) then
    art_path = out
  end
end
local function render()
  local s = type(current_state) == "table" and current_state or {}
  local connected = is_on(s.connected)
  local width = math.max(160, tonumber(noctalia.getConfig("width")) or 260)
  local height = math.floor(width * 120 / 160 + 0.5)

  local accent = tostring(noctalia.getConfig("input_highlight_color") or "primary")
  if accent == "" then accent = "primary" end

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

  local lx = tonumber(s.lx) or 0.0
  local ly = tonumber(s.ly) or 0.0
  local rx = tonumber(s.rx) or 0.0
  local ry = tonumber(s.ry) or 0.0
  local lt = math.max(0, math.min(1, tonumber(s.lt) or 0))
  local rt = math.max(0, math.min(1, tonumber(s.rt) or 0))
  local dx = tonumber(s.dx) or 0
  local dy = tonumber(s.dy) or 0

  local children = {}
  if art_path then
    table.insert(children, ui.image({
      key = "xbox-art",
      path = art_path,
      width = width,
      height = height,
      fit = "contain",
    }))
  end

  if connected then
    -- Gatillos LT / RT
    table.insert(children, ui.row({ key = "trigs", gap = 8, align = "center" }, {
      ui.label({ text = string.format("LT %d%%", math.floor(lt * 100 + 0.5)), fontSize = 10, color = lt > 0.05 and accent or "on_surface_variant" }),
      ui.progress({ width = math.floor(width * 0.28), height = 6, progress = lt, fill = accent, track = "surface_container_highest", radius = 3 }),
      ui.progress({ width = math.floor(width * 0.28), height = 6, progress = rt, fill = accent, track = "surface_container_highest", radius = 3 }),
      ui.label({ text = string.format("RT %d%%", math.floor(rt * 100 + 0.5)), fontSize = 10, color = rt > 0.05 and accent or "on_surface_variant" }),
    }))

    -- Fila 1 de botones: LB, Y, X, B, A, RB
    table.insert(children, ui.row({ key = "btns1", gap = 4, justify = "center", align = "center" }, {
      pill("p_lb", "LB", is_on(s.btn_lb)),
      pill("p_y", "Y", is_on(s.btn_y)),
      pill("p_x", "X", is_on(s.btn_x)),
      pill("p_b", "B", is_on(s.btn_b)),
      pill("p_a", "A", is_on(s.btn_a)),
      pill("p_rb", "RB", is_on(s.btn_rb)),
    }))

    -- Fila 2: Cruceta, View, Xbox, Menu, L3, R3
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

    -- Coordenadas en vivo de joysticks LS y RS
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

ensure_art()
render()
start_reader()
