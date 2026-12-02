--!strict

local function is_on(v: any): boolean
  return v == true or tonumber(v) == 1
end

local spec = {
  id = "dualsense",
  viewBoxW = 128,
  viewBoxH = 110,
  gripFactor = 0.62,

  svgBase = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 110" fill="none">
  <path d="M 22 14 H 34 V 23 H 22 Z" fill="__GRIP__"/>
  <path d="M 94 14 H 106 V 23 H 94 Z" fill="__GRIP__"/>
  <path d="M 18 22 C 23 19, 34 19, 41 21 H 87 C 94 19, 105 19, 110 22 C 117 31, 123 58, 122 83 C 121 96, 115 103, 108 102 C 102 101, 96 89, 90 76 C 85 68, 77 65, 64 65 C 51 65, 43 68, 38 76 C 32 89, 26 101, 20 102 C 13 103, 7 96, 6 83 C 5 58, 11 31, 18 22 Z" fill="__BODY__"/>
  <path d="M 14 66 L 34 76 C 29 89, 25 101, 20 102 C 13 103, 7 96, 6 83 C 5.5 77, 8 71, 14 66 Z" fill="__GRIP__"/>
  <path d="M 114 66 L 94 76 C 99 89, 103 101, 108 102 C 115 103, 121 96, 122 83 C 122.5 77, 120 71, 114 66 Z" fill="__GRIP__"/>
  <path d="M 38 66 C 43 63, 51 61, 64 61 C 77 61, 85 63, 90 66 L 90 76 C 85 68, 77 65, 64 65 C 51 65, 43 68, 38 76 Z" fill="__GRIP__"/>
  <path d="M 42 20 H 86 L 83 41 C 82.5 43, 81 44, 79 44 H 49 C 47 44, 45.5 43, 45 41 Z" fill="__GRIP__"/>
</svg>]],

  svgLines = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 110" fill="none">
  <g stroke="__COLOR__" fill="none" stroke-linejoin="round" stroke-linecap="round">
    <path d="M 22 14 H 34 V 20 H 22 Z" stroke-width="1.3"/>
    <path d="M 94 14 H 106 V 20 H 94 Z" stroke-width="1.3"/>
    <path d="M 18 22 C 23 19, 34 19, 41 21 H 87 C 94 19, 105 19, 110 22 C 117 31, 123 58, 122 83 C 121 96, 115 103, 108 102 C 102 101, 96 89, 90 76 C 85 68, 77 65, 64 65 C 51 65, 43 68, 38 76 C 32 89, 26 101, 20 102 C 13 103, 7 96, 6 83 C 5 58, 11 31, 18 22 Z" stroke-width="1.7"/>
    <path d="M 17.5 23.5 C 24 20.5, 33 20.5, 40 22.5" stroke-width="1.3"/>
    <path d="M 110.5 23.5 C 104 20.5, 95 20.5, 88 22.5" stroke-width="1.3"/>
    <path d="M 42 20 H 86 L 83 41 C 82.5 43, 81 44, 79 44 H 49 C 47 44, 45.5 43, 45 41 Z" stroke-width="1.2"/>
    <line x1="43" y1="22.5" x2="45.8" y2="41.5" stroke="__ACCENT__" stroke-width="1.2" stroke-opacity="0.85"/>
    <line x1="85" y1="22.5" x2="82.2" y2="41.5" stroke="__ACCENT__" stroke-width="1.2" stroke-opacity="0.85"/>
    <rect x="36.2" y="22.5" width="2.6" height="5.2" rx="1.2" transform="rotate(-12 37.5 25.1)" stroke-width="0.95"/>
    <rect x="89.2" y="22.5" width="2.6" height="5.2" rx="1.2" transform="rotate(12 90.5 25.1)" stroke-width="0.95"/>
    <circle cx="64" cy="52.5" r="3.6" stroke-width="1.1"/>
    <rect x="61.5" y="59.0" width="5.0" height="2.4" rx="1.1" stroke-width="0.9"/>
    <circle cx="46" cy="55" r="8.6" stroke-width="1.3"/>
    <circle cx="46" cy="55" r="5.2" stroke-opacity="0.5" stroke-width="0.9"/>
    <circle cx="82" cy="55" r="8.6" stroke-width="1.3"/>
    <circle cx="82" cy="55" r="5.2" stroke-opacity="0.5" stroke-width="0.9"/>
    <path d="M 25.5 31 H 29.5 V 36.5 H 35 V 40.5 H 29.5 V 46 H 25.5 V 40.5 H 20 V 36.5 H 25.5 Z" stroke-width="1.2"/>
    <circle cx="100.5" cy="30.5" r="3.5" stroke-width="1.15"/>
    <circle cx="92.5" cy="38.5" r="3.5" stroke-width="1.15"/>
    <circle cx="108.5" cy="38.5" r="3.5" stroke-width="1.15"/>
    <circle cx="100.5" cy="46.5" r="3.5" stroke-width="1.15"/>
    <polygon points="100.5,28.5 98.7,31.7 102.3,31.7" stroke-width="0.85"/>
    <rect x="90.9" y="36.9" width="3.2" height="3.2" stroke-width="0.85"/>
    <circle cx="108.5" cy="38.5" r="1.8" stroke-width="0.85"/>
    <path d="M 98.9 44.9 L 102.1 48.1 M 102.1 44.9 L 98.9 48.1" stroke-width="0.9"/>
  </g>
</svg>]],

  svgParts = {
    l1 = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 110" fill="none">
  <path fill="__ACCENT__" d="M 18 22 C 23 19, 34 19, 41 21 L 40 23.5 C 33 21.5, 24 21.5, 17.5 24 Z"/>
</svg>]],
    r1 = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 110" fill="none">
  <path fill="__ACCENT__" d="M 110 22 C 105 19, 94 19, 87 21 L 88 23.5 C 95 21.5, 104 21.5, 110.5 24 Z"/>
</svg>]],
    tpad = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 110" fill="none">
  <path fill="__ACCENT__" fill-opacity="0.38" d="M 42 20 H 86 L 83 41 C 82.5 43, 81 44, 79 44 H 49 C 47 44, 45.5 43, 45 41 Z"/>
</svg>]],
  },

  activeParts = {
    { flag = "btn_l", part = "l1" },
    { flag = "btn_r", part = "r1" },
    { flag = "lpad_click", part = "tpad" },
  },

  triggers = {
    leftFlag = "lt",
    rightFlag = "rt",
    leftX = 22.5,
    rightX = 94.5,
    topY = 14.3,
    width = 11.0,
    bottomY = 19.7,
  },

  rects = {
    { key = "ov_du", cond = function(s) return (tonumber(s.dy) or 0) < 0 end, x1 = 25.5, y1 = 31.0, x2 = 29.5, y2 = 36.5 },
    { key = "ov_dd", cond = function(s) return (tonumber(s.dy) or 0) > 0 end, x1 = 25.5, y1 = 40.5, x2 = 29.5, y2 = 46.0 },
    { key = "ov_dl", cond = function(s) return (tonumber(s.dx) or 0) < 0 end, x1 = 20.0, y1 = 36.5, x2 = 25.5, y2 = 40.5 },
    { key = "ov_dr", cond = function(s) return (tonumber(s.dx) or 0) > 0 end, x1 = 29.5, y1 = 36.5, x2 = 35.0, y2 = 40.5 },
    { key = "ov_mt", cond = function(s) return is_on(s.btn_misc) end, x1 = 61.5, y1 = 59.0, x2 = 66.5, y2 = 61.4 },
  },

  dots = {
    { key = "ov_ps", flag = "btn_home", cx = 64.0, cy = 52.5, r = 3.1 },
    { key = "ov_cr", flag = "btn_select", cx = 37.5, cy = 25.1, r = 1.9 },
    { key = "ov_op", flag = "btn_start", cx = 90.5, cy = 25.1, r = 1.9 },
    { key = "ov_by", flag = "btn_north", cx = 100.5, cy = 30.5, r = 2.9 },
    { key = "ov_bx", flag = "btn_west", cx = 92.5, cy = 38.5, r = 2.9 },
    { key = "ov_bb", flag = "btn_east", cx = 108.5, cy = 38.5, r = 2.9 },
    { key = "ov_ba", flag = "btn_south", cx = 100.5, cy = 46.5, r = 2.9 },
  },

  sticks = {
    lx = 46.0, ly = 55.0, lRadius = 5.2, lClickFlag = "btn_l3",
    rx = 82.0, ry = 55.0, rRadius = 5.2, rClickFlag = "btn_r3",
  },

  touchpads = {
    lx = 64.0, ly = 32.0, lRadius = 11.0, lTouchFlag = "lpad_touch", lClickFlag = "lpad_click", lxKey = "lpad_x", lyKey = "lpad_y",
    rx = 64.0, ry = 32.0, rRadius = 11.0, rTouchFlag = "rpad_touch", rClickFlag = "rpad_click", rxKey = "rpad_x", ryKey = "rpad_y",
  },

  shoulderLeft = {
    trigger = { label = "L2", flag = "lt", digital = false },
    bumper = { key = "p_lb", label = "L1", cond = function(s) return is_on(s.btn_l) end },
  },
  shoulderRight = {
    bumper = { key = "p_rb", label = "R1", cond = function(s) return is_on(s.btn_r) end },
    trigger = { label = "R2", flag = "rt", digital = false },
  },

  dpadPills = {
    { key = "p_du", label = "▲", cond = function(s) return (tonumber(s.dy) or 0) < 0 end },
    { key = "p_dd", label = "▼", cond = function(s) return (tonumber(s.dy) or 0) > 0 end },
    { key = "p_dl", label = "◀", cond = function(s) return (tonumber(s.dx) or 0) < 0 end },
    { key = "p_dr", label = "▶", cond = function(s) return (tonumber(s.dx) or 0) > 0 end },
  },

  facePills = {
    { key = "p_y", label = "△", cond = function(s) return is_on(s.btn_north) end },
    { key = "p_x", label = "□", cond = function(s) return is_on(s.btn_west) end },
    { key = "p_b", label = "○", cond = function(s) return is_on(s.btn_east) end },
    { key = "p_a", label = "✕", cond = function(s) return is_on(s.btn_south) end },
  },

  systemPills = {
    { key = "p_cr", label = "⧉", cond = function(s) return is_on(s.btn_select) end },
    { key = "p_ps", label = "PS", cond = function(s) return is_on(s.btn_home) end },
    { key = "p_op", label = "☰", cond = function(s) return is_on(s.btn_start) end },
    { key = "p_l3", label = "L3", cond = function(s) return is_on(s.btn_l3) end },
    { key = "p_r3", label = "R3", cond = function(s) return is_on(s.btn_r3) end },
  },

  extraPills = {
    { key = "p_tp", label = "PAD", cond = function(s) return is_on(s.lpad_touch) or is_on(s.lpad_click) end },
    { key = "p_mt", label = "MIC", cond = function(s) return is_on(s.btn_misc) end },
  },
}

return spec
