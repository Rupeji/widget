--!strict

local function is_on(v: any): boolean
  return v == true or tonumber(v) == 1
end

local spec = {
  id = "switch",
  gripFactor = 0.55,

  svgBase = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path d="M 27.5 16.5 H 36.5 V 30.2 H 27.5 Z" fill="__BODY__"/>
  <path d="M 91.5 16.5 H 100.5 V 30.2 H 91.5 Z" fill="__BODY__"/>
  <g transform="translate(0, 12)">
    <path d="M 8.2 51.0 C 12.2 34.5, 18.0 19.0, 28.5 18.2 H 39.0 L 43.0 21.5 H 85.0 L 89.0 18.2 H 99.5 C 110.0 19.0, 115.8 34.5, 119.8 51.0 C 123.5 66.0, 125 76.0, 125 84.5 C 125 96.5, 119.5 102.5, 113.5 103.5 C 109.5 104.2, 106.5 101.5, 104 98.5 L 93.5 85.5 C 91 82.8, 88 82, 84.5 82 H 43.5 C 40 82, 37 82.8, 34.5 85.5 L 24 98.5 C 21.5 101.5, 18.5 104.2, 14.5 103.5 C 8.5 102.5, 3 96.5, 3 84.5 C 3 76.0, 4.5 66.0, 8.2 51.0 Z" fill="__BODY__"/>
    <path d="M 8.2 51.0 L 34.5 85.5 L 24 98.5 C 21.5 101.5, 18.5 104.2, 14.5 103.5 C 8.5 102.5, 3 96.5, 3 84.5 C 3 76.0, 4.5 66.0, 8.2 51.0 Z" fill="__GRIP__"/>
    <path d="M 119.8 51.0 L 93.5 85.5 L 104 98.5 C 106.5 101.5, 109.5 104.2, 113.5 103.5 C 119.5 102.5, 125 96.5, 125 84.5 C 125 76.0, 123.5 66.0, 119.8 51.0 Z" fill="__GRIP__"/>
  </g>
</svg>]],

  svgLines = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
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
</svg>]],

  svgParts = {
    l = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 12)">
    <path fill="__ACCENT__" d="M 13.2 35.5 C 16.2 24.5, 20.8 18.6, 28.5 18.2 H 39.0 L 43.0 21.5 C 27.8 21.8, 18.2 25.2, 13.2 35.5 Z"/>
  </g>
</svg>]],
    r = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 12)">
    <path fill="__ACCENT__" d="M 114.8 35.5 C 111.8 24.5, 107.2 18.6, 99.5 18.2 H 89.0 L 85.0 21.5 C 100.2 21.8, 109.8 25.2, 114.8 35.5 Z"/>
  </g>
</svg>]],
    zl = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path fill="__ACCENT__" d="M 27.5 16.5 H 36.5 V 30.2 H 27.5 Z"/>
</svg>]],
    zr = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path fill="__ACCENT__" d="M 91.5 16.5 H 100.5 V 30.2 H 91.5 Z"/>
</svg>]],
  },

  activeParts = {
    { flag = "btn_zl", part = "zl" },
    { flag = "btn_zr", part = "zr" },
    { flag = "btn_l", part = "l" },
    { flag = "btn_r", part = "r" },
  },

  triggers = nil,

  rects = {
    { key = "ov_du", cond = function(s) return (tonumber(s.dy) or 0) < 0 end, x1 = 45.5, y1 = 67.5, x2 = 49.5, y2 = 73.5 },
    { key = "ov_dd", cond = function(s) return (tonumber(s.dy) or 0) > 0 end, x1 = 45.5, y1 = 77.5, x2 = 49.5, y2 = 83.5 },
    { key = "ov_dl", cond = function(s) return (tonumber(s.dx) or 0) < 0 end, x1 = 39.5, y1 = 73.5, x2 = 45.5, y2 = 77.5 },
    { key = "ov_dr", cond = function(s) return (tonumber(s.dx) or 0) > 0 end, x1 = 49.5, y1 = 73.5, x2 = 55.5, y2 = 77.5 },
    { key = "ov_cap", cond = function(s) return is_on(s.btn_misc) end, x1 = 54.4, y1 = 55.1, x2 = 58.2, y2 = 58.9 },
  },

  dots = {
    { key = "ov_mn", flag = "btn_select", cx = 51.5, cy = 46.5, r = 2.2 },
    { key = "ov_pl", flag = "btn_start", cx = 76.5, cy = 46.5, r = 2.2 },
    { key = "ov_hm", flag = "btn_home", cx = 71.7, cy = 57.0, r = 2.2 },
    { key = "ov_bx", flag = "btn_north", cx = 96.5, cy = 46.5, r = 3.1 },
    { key = "ov_by", flag = "btn_west", cx = 87.8, cy = 55.5, r = 3.1 },
    { key = "ov_ba", flag = "btn_east", cx = 105.2, cy = 55.5, r = 3.1 },
    { key = "ov_bb", flag = "btn_south", cx = 96.5, cy = 64.5, r = 3.1 },
  },

  sticks = {
    lx = 30.0, ly = 55.5, lRadius = 6.2, lClickFlag = "btn_l3",
    rx = 80.5, ry = 76.5, rRadius = 6.2, rClickFlag = "btn_r3",
  },

  pillsRow1 = {
  shoulderLeft = {
    trigger = { label = "ZL", flag = "btn_zl", digital = true },
    bumper = { key = "p_l", label = "L", cond = function(s) return is_on(s.btn_l) end },
  },
  shoulderRight = {
    bumper = { key = "p_r", label = "R", cond = function(s) return is_on(s.btn_r) end },
    trigger = { label = "ZR", flag = "btn_zr", digital = true },
  },

  dpadPills = {
    { key = "p_du", label = "▲", cond = function(s) return (tonumber(s.dy) or 0) < 0 end },
    { key = "p_dd", label = "▼", cond = function(s) return (tonumber(s.dy) or 0) > 0 end },
    { key = "p_dl", label = "◀", cond = function(s) return (tonumber(s.dx) or 0) < 0 end },
    { key = "p_dr", label = "▶", cond = function(s) return (tonumber(s.dx) or 0) > 0 end },
  },

  facePills = {
    { key = "p_x", label = "X", cond = function(s) return is_on(s.btn_north) end },
    { key = "p_y", label = "Y", cond = function(s) return is_on(s.btn_west) end },
    { key = "p_a", label = "A", cond = function(s) return is_on(s.btn_east) end },
    { key = "p_b", label = "B", cond = function(s) return is_on(s.btn_south) end },
  },

  systemPills = {
    { key = "p_mn", label = "−", cond = function(s) return is_on(s.btn_select) end },
    { key = "p_hm", label = "⌂", cond = function(s) return is_on(s.btn_home) end },
    { key = "p_pl", label = "+", cond = function(s) return is_on(s.btn_start) end },
    { key = "p_l3", label = "L3", cond = function(s) return is_on(s.btn_l3) end },
    { key = "p_r3", label = "R3", cond = function(s) return is_on(s.btn_r3) end },
  },

  extraPills = {
    { key = "p_cap", label = "CAP", cond = function(s) return is_on(s.btn_misc) end },
  },
}

return spec
