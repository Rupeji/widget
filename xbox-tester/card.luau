local SVG_TEMPLATE = [[<svg xmlns="http://w3.org" viewBox="0 0 160 120" fill="none">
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

local function refresh_art()
  local dir = noctalia.pluginDataDir()
  if not dir then
    return
  end

  local line = svg_hex(noctalia.getConfig("illustration_color") or "#e8ebef", "#e8ebef")
  local body = svg_hex(noctalia.getConfig("controller_body_color") or "#2c3035", "#2c3035")
  local overlay = ""
  if is_fresh() and current_state.connected == true then
    overlay = build_overlay(current_state)
  end

  local svg = string.gsub(SVG_TEMPLATE, "__COLOR__", line)
  svg = string.gsub(svg, "__BODY__", body)
  svg = string.gsub(svg, "__OVERLAY__", overlay)

  local out = dir .. "/xbox-live-" .. tostring(art_seq) .. ".svg"
  art_seq = (art_seq + 1) % LIVE_SLOTS
  if noctalia.writeFile(out, svg) then
    art_path = out
  end
end
