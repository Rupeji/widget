--!strict

local function is_on(v: any): boolean
  return v == true or tonumber(v) == 1
end

local spec = {
  id = "steam",
  viewBoxW = 120,
  viewBoxH = 90,
  gripFactor = 0.68,

  svgBase = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 90" fill="none">
  <rect x="17.5" y="1.2" width="8.2" height="4.8" rx="1.6" fill="__GRIP__"/>
  <rect x="94.3" y="1.2" width="8.2" height="4.8" rx="1.6" fill="__GRIP__"/>
  <path d="M 22 4.5 H 35 L 40 7.5 H 80 L 85 4.5 H 98 C 107 5.5, 113 14, 115.5 29 C 118 44, 118.5 64, 114.5 76 C 111.5 84, 105 87.5, 99 86.5 C 93.5 85.5, 89 77, 85 66 C 82 59, 77 56, 60 56 C 43 56, 38 59, 35 66 C 31 77, 26.5 85.5, 21 86.5 C 15 87.5, 8.5 84, 5.5 76 C 1.5 64, 2 44, 4.5 29 C 7 14, 13 5.5, 22 4.5 Z" fill="__BODY__"/>
  <rect x="24" y="34" width="16.5" height="16.5" rx="3.2" transform="rotate(-12 32.25 42.25)" fill="__GRIP__"/>
  <rect x="79.5" y="34" width="16.5" height="16.5" rx="3.2" transform="rotate(12 87.75 42.25)" fill="__GRIP__"/>
</svg>]],

  svgLines = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 90" fill="none">
  <g stroke="__COLOR__" fill="none" stroke-linejoin="round" stroke-linecap="round">
    <rect x="17.5" y="1.2" width="8.2" height="4.8" rx="1.6" stroke-width="1.0"/>
    <rect x="94.3" y="1.2" width="8.2" height="4.8" rx="1.6" stroke-width="1.0"/>
    <path d="M 22 4.5 H 35 L 40 7.5 H 80 L 85 4.5 H 98 C 107 5.5, 113 14, 115.5 29 C 118 44, 118.5 64, 114.5 76 C 111.5 84, 105 87.5, 99 86.5 C 93.5 85.5, 89 77, 85 66 C 82 59, 77 56, 60 56 C 43 56, 38 59, 35 66 C 31 77, 26.5 85.5, 21 86.5 C 15 87.5, 8.5 84, 5.5 76 C 1.5 64, 2 44, 4.5 29 C 7 14, 13 5.5, 22 4.5 Z" stroke-width="1.4"/>
    <path d="M 15.5 9.2 C 21 6.2, 29 5.5, 36.5 8.5" stroke-width="1.1"/>
    <path d="M 104.5 9.2 C 99 6.2, 91 5.5, 83.5 8.5" stroke-width="1.1"/>
    <path d="M 24.5 15.2 H 27.7 V 19.6 H 32.1 V 22.8 H 27.7 V 27.2 H 24.5 V 22.8 H 20.1 V 19.6 H 24.5 Z" stroke-width="0.9"/>
    <circle cx="92.6" cy="15.1" r="2.7" stroke-width="0.9"/>
    <circle cx="87.2" cy="21.5" r="2.7" stroke-width="0.9"/>
    <circle cx="98.2" cy="21.5" r="2.7" stroke-width="0.9"/>
    <circle cx="92.6" cy="27.2" r="2.7" stroke-width="0.9"/>
    <text x="92.6" y="16.3" text-anchor="middle" font-family="sans-serif" font-size="3.1" font-weight="bold" fill="__COLOR__" stroke="none">Y</text>
    <text x="87.2" y="22.7" text-anchor="middle" font-family="sans-serif" font-size="3.1" font-weight="bold" fill="__COLOR__" stroke="none">X</text>
    <text x="98.2" y="22.7" text-anchor="middle" font-family="sans-serif" font-size="3.1" font-weight="bold" fill="__COLOR__" stroke="none">B</text>
    <text x="92.6" y="28.4" text-anchor="middle" font-family="sans-serif" font-size="3.1" font-weight="bold" fill="__COLOR__" stroke="none">A</text>
    <circle cx="60.0" cy="19.6" r="3.4" stroke-width="1.0"/>
    <circle cx="44.3" cy="14.0" r="2.0" stroke-width="0.9"/>
    <circle cx="75.7" cy="14.0" r="2.0" stroke-width="0.9"/>
    <circle cx="60.0" cy="50.2" r="2.5" stroke-width="0.9"/>
    <circle cx="44.3" cy="26.9" r="6.8" stroke-width="1.05"/>
    <circle cx="44.3" cy="26.9" r="4.2" stroke-opacity="0.5" stroke-width="0.7"/>
    <circle cx="75.7" cy="26.9" r="6.8" stroke-width="1.05"/>
    <circle cx="75.7" cy="26.9" r="4.2" stroke-opacity="0.5" stroke-width="0.7"/>
    <rect x="24" y="34" width="16.5" height="16.5" rx="3.2" transform="rotate(-12 32.25 42.25)" stroke-width="1.0"/>
    <rect x="79.5" y="34" width="16.5" height="16.5" rx="3.2" transform="rotate(12 87.75 42.25)" stroke-width="1.0"/>
  </g>
</svg>]],

  svgParts = {
    l1 = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 90" fill="none">
  <path fill="__ACCENT__" d="M 15.5 9.2 C 21 6.2, 29 5.5, 36.5 8.5 L 35 4.5 H 22 C 18.5 5.0, 16.5 6.8, 15.5 9.2 Z"/>
</svg>]],
    r1 = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 90" fill="none">
  <path fill="__ACCENT__" d="M 104.5 9.2 C 99 6.2, 91 5.5, 83.5 8.5 L 85 4.5 H 98 C 101.5 5.0, 103.5 6.8, 104.5 9.2 Z"/>
</svg>]],
    lpad = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 90" fill="none">
  <rect x="24" y="34" width="16.5" height="16.5" rx="3.2" transform="rotate(-12 32.25 42.25)" fill="__ACCENT__" fill-opacity="0.42"/>
</svg>]],
    rpad = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 90" fill="none">
  <rect x="79.5" y="34" width="16.5" height="16.5" rx="3.2" transform="rotate(12 87.75 42.25)" fill="__ACCENT__" fill-opacity="0.42"/>
</svg>]],
  },

  activeParts = {
    { flag = "btn_l", part = "l1" },
    { flag = "btn_r", part = "r1" },
    { flag = "lpad_click", part = "lpad" },
    { flag = "rpad_click", part = "rpad" },
  },

  triggers = {
    leftFlag = "lt",
    rightFlag = "rt",
    leftX = 18.0,
    rightX = 94.8,
    topY = 1.5,
    width = 7.2,
    bottomY = 5.7,
  },

  rects = {
    { key = "ov_du", cond = function(s) return (tonumber(s.dy) or 0) < 0 end, x1 = 24.5, y1 = 15.2, x2 = 27.7, y2 = 19.6 },
    { key = "ov_dd", cond = function(s) return (tonumber(s.dy) or 0) > 0 end, x1 = 24.5, y1 = 22.8, x2 = 27.7, y2 = 27.2 },
    { key = "ov_dl", cond = function(s) return (tonumber(s.dx) or 0) < 0 end, x1 = 20.1, y1 = 19.6, x2 = 24.5, y2 = 22.8 },
    { key = "ov_dr", cond = function(s) return (tonumber(s.dx) or 0) > 0 end, x1 = 27.7, y1 = 19.6, x2 = 32.1, y2 = 22.8 },
  },

  dots = {
    { key = "ov_stm", flag = "btn_home", cx = 60.0, cy = 19.6, r = 3.0 },
    { key = "ov_vw", flag = "btn_select", cx = 44.3, cy = 14.0, r = 1.7 },
    { key = "ov_mn", flag = "btn_start", cx = 75.7, cy = 14.0, r = 1.7 },
    { key = "ov_qam", flag = "btn_qam", cx = 60.0, cy = 50.2, r = 2.1 },
    { key = "ov_by", flag = "btn_north", cx = 92.6, cy = 15.1, r = 2.3 },
    { key = "ov_bx", flag = "btn_west", cx = 87.2, cy = 21.5, r = 2.3 },
    { key = "ov_bb", flag = "btn_east", cx = 98.2, cy = 21.5, r = 2.3 },
    { key = "ov_ba", flag = "btn_south", cx = 92.6, cy = 27.2, r = 2.3 },
  },

  sticks = {
    lx = 44.3, ly = 26.9, lRadius = 4.2, lClickFlag = "btn_l3",
    rx = 75.7, ry = 26.9, rRadius = 4.2, rClickFlag = "btn_r3",
  },

  touchpads = {
    lx = 32.25, ly = 42.25, lRadius = 5.6, lTouchFlag = "lpad_touch", lClickFlag = "lpad_click", lxKey = "lpad_x", lyKey = "lpad_y",
    rx = 87.75, ry = 42.25, rRadius = 5.6, rTouchFlag = "rpad_touch", rClickFlag = "rpad_click", rxKey = "rpad_x", ryKey = "rpad_y",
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
    { key = "p_y", label = "Y", cond = function(s) return is_on(s.btn_north) end },
    { key = "p_x", label = "X", cond = function(s) return is_on(s.btn_west) end },
    { key = "p_b", label = "B", cond = function(s) return is_on(s.btn_east) end },
    { key = "p_a", label = "A", cond = function(s) return is_on(s.btn_south) end },
  },

  systemPills = {
    { key = "p_vw", label = "⧉", cond = function(s) return is_on(s.btn_select) end },
    { key = "p_stm", label = "STEAM", cond = function(s) return is_on(s.btn_home) end },
    { key = "p_mn", label = "☰", cond = function(s) return is_on(s.btn_start) end },
    { key = "p_l3", label = "L3", cond = function(s) return is_on(s.btn_l3) end },
    { key = "p_r3", label = "R3", cond = function(s) return is_on(s.btn_r3) end },
  },

  extraPills = {
    { key = "p_lp", label = "LPAD", cond = function(s) return is_on(s.lpad_touch) or is_on(s.lpad_click) end },
    { key = "p_l4", label = "L4", cond = function(s) return is_on(s.btn_l4) end },
    { key = "p_l5", label = "L5", cond = function(s) return is_on(s.btn_l5) end },
    { key = "p_qam", label = "•••", cond = function(s) return is_on(s.btn_qam) end },
    { key = "p_r5", label = "R5", cond = function(s) return is_on(s.btn_r5) end },
    { key = "p_r4", label = "R4", cond = function(s) return is_on(s.btn_r4) end },
    { key = "p_rp", label = "RPAD", cond = function(s) return is_on(s.rpad_touch) or is_on(s.rpad_click) end },
  },
}

return spec
