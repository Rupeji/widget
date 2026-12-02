--!strict

local function is_on(v: any): boolean
  return v == true or tonumber(v) == 1
end

local spec = {
  id = "apex",
  viewBoxW = 160,
  viewBoxH = 115,
  gripFactor = 0.72,

  svgBase = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 115" fill="none">
  <path d="M 26 20 L 27.5 15.5 C 34 11.5, 43 9.2, 50 9.0 L 53 10.5 C 43 11.2, 33 14.8, 26 20 Z" fill="__GRIP__"/>
  <path d="M 134 20 L 132.5 15.5 C 126 11.5, 117 9.2, 110 9.0 L 107 10.5 C 117 11.2, 127 14.8, 134 20 Z" fill="__GRIP__"/>
  <path d="M 53 10.5 L 107 10.5 C 118 11.0, 127 14.5, 134 20.5 C 141 28.0, 146.5 43.0, 149.8 60.0 C 152.5 75.0, 152.5 89.0, 149.5 97.0 C 147.5 102.2, 142.0 105.0, 135.5 104.2 C 131.0 92.0, 121.5 82.5, 108.0 82.5 L 52.0 82.5 C 38.5 82.5, 29.0 92.0, 24.5 104.2 C 18.0 105.0, 12.5 102.2, 10.5 97.0 C 7.5 89.0, 7.5 75.0, 10.2 60.0 C 13.5 43.0, 19.0 28.0, 26.0 20.5 C 33.0 14.5, 42.0 11.0, 53.0 10.5 Z" fill="__BODY__"/>
  <path d="M 54 13.5 L 106 13.5 C 112 13.5, 114.5 18, 110.5 23.5 L 93 45.5 C 90.5 48.5, 88 49.2, 84 49.2 L 76 49.2 C 72 49.2, 69.5 48.5, 67 45.5 L 49.5 23.5 C 45.5 18, 48 13.5, 54 13.5 Z" fill="__GRIP__"/>
  <rect x="68" y="30" width="24" height="12" fill="#3a3637"/>
  <polygon points="80,30 92,30 92,42 68,42" fill="#7c7878"/>
</svg>]],

  svgLines = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 115" fill="none">
  <g fill="none" stroke="__COLOR__" stroke-width="0.45" stroke-linejoin="round" stroke-linecap="round">
    <path d="M 26 20 L 27.5 15.5 C 34 11.5, 43 9.2, 50 9.0 L 53 10.5 C 43 11.2, 33 14.8, 26 20 Z" stroke-width="0.5"/>
    <path d="M 134 20 L 132.5 15.5 C 126 11.5, 117 9.2, 110 9.0 L 107 10.5 C 117 11.2, 127 14.8, 134 20 Z" stroke-width="0.5"/>
    <path d="M 53 10.5 L 107 10.5 C 118 11.0, 127 14.5, 134 20.5 C 141 28.0, 146.5 43.0, 149.8 60.0 C 152.5 75.0, 152.5 89.0, 149.5 97.0 C 147.5 102.2, 142.0 105.0, 135.5 104.2 C 131.0 92.0, 121.5 82.5, 108.0 82.5 L 52.0 82.5 C 38.5 82.5, 29.0 92.0, 24.5 104.2 C 18.0 105.0, 12.5 102.2, 10.5 97.0 C 7.5 89.0, 7.5 75.0, 10.2 60.0 C 13.5 43.0, 19.0 28.0, 26.0 20.5 C 33.0 14.5, 42.0 11.0, 53.0 10.5 Z" stroke-width="0.7"/>
    <path d="M 23.0 103.5 C 27.8 90.0, 38.0 78.5, 52.0 78.5 L 108.0 78.5 C 122.0 78.5, 132.2 90.0, 137.0 103.5" stroke-width="0.4"/>
    <path d="M 54 13.5 L 106 13.5 C 112 13.5, 114.5 18, 110.5 23.5 L 93 45.5 C 90.5 48.5, 88 49.2, 84 49.2 L 76 49.2 C 72 49.2, 69.5 48.5, 67 45.5 L 49.5 23.5 C 45.5 18, 48 13.5, 54 13.5 Z" stroke-width="0.5"/>
    <path d="M 71.2 15.6 L 79.4 19.3 L 79.4 22.0 L 73.2 18.4 Z" fill="__COLOR__" stroke-width="0.25"/>
    <path d="M 74.6 19.8 L 79.4 22.6 L 79.4 27.2 L 76.8 22.4 L 75.3 23.2 Z" fill="__COLOR__" stroke-width="0.25"/>
    <path d="M 88.8 15.6 L 80.6 19.3 L 80.6 22.0 L 86.8 18.4 Z" fill="__COLOR__" stroke-width="0.25"/>
    <path d="M 85.4 19.8 L 80.6 22.6 L 80.6 27.2 L 83.2 22.4 L 84.7 23.2 Z" fill="__COLOR__" stroke-width="0.25"/>
    <rect x="55" y="18" width="10" height="6" rx="3" transform="rotate(38 60 21)"/>
    <rect x="95" y="18" width="10" height="6" rx="3" transform="rotate(-38 100 21)"/>
    <rect x="68" y="30" width="24" height="12" stroke-width="0.35"/>
    <circle cx="38" cy="37" r="10.8" stroke-width="0.6"/>
    <circle cx="38" cy="37" r="6.0" stroke-width="0.35"/>
    <circle cx="103" cy="56" r="10.8" stroke-width="0.6"/>
    <circle cx="103" cy="56" r="6.0" stroke-width="0.35"/>
    <path d="M 56 42.5 C 59 42.5, 69.5 53, 69.5 56 C 69.5 59, 59 69.5, 56 69.5 C 53 69.5, 42.5 59, 42.5 56 C 42.5 53, 53 42.5, 56 42.5 Z" stroke-width="0.5"/>
    <path d="M 52.6 44.0 H 59.4 V 50.5 C 59.4 51.9, 60.1 52.6, 61.5 52.6 H 68.0 V 59.4 H 61.5 C 60.1 59.4, 59.4 60.1, 59.4 61.5 V 68.0 H 52.6 V 61.5 C 52.6 60.1, 51.9 59.4, 50.5 59.4 H 44.0 V 52.6 H 50.5 C 51.9 52.6, 52.6 51.9, 52.6 50.5 Z" fill="#111012" stroke-width="0.4"/>
    <circle cx="121" cy="29.5" r="4.6" stroke-width="0.5"/>
    <circle cx="111.5" cy="39" r="4.6" stroke-width="0.5"/>
    <circle cx="130.5" cy="39" r="4.6" stroke-width="0.5"/>
    <circle cx="121" cy="48.5" r="4.6" stroke-width="0.5"/>
    <text x="121" y="31.2" text-anchor="middle" font-family="sans-serif" font-size="4.6" font-weight="bold" fill="__COLOR__" stroke="none">Y</text>
    <text x="111.5" y="40.7" text-anchor="middle" font-family="sans-serif" font-size="4.6" font-weight="bold" fill="__COLOR__" stroke="none">X</text>
    <text x="130.5" y="40.7" text-anchor="middle" font-family="sans-serif" font-size="4.6" font-weight="bold" fill="__COLOR__" stroke="none">B</text>
    <text x="121" y="50.2" text-anchor="middle" font-family="sans-serif" font-size="4.6" font-weight="bold" fill="__COLOR__" stroke="none">A</text>
    <rect x="13" y="38.5" width="7" height="12" rx="2" transform="rotate(16 17.0 44.5)"/>
    <rect x="140" y="38.5" width="7" height="12" rx="2" transform="rotate(-16 143.0 44.5)"/>
    <rect x="30" y="64.7" width="10" height="4.6" rx="2.3" transform="rotate(-42 35 67)"/>
    <rect x="120" y="64.7" width="10" height="4.6" rx="2.3" transform="rotate(42 125 67)"/>
    <path d="M 10 88 L 22 91.5 L 19.5 98 L 11 95.5 Z"/>
    <path d="M 150 88 L 138 91.5 L 140.5 98 L 149 95.5 Z"/>
  </g>
</svg>]],

  svgParts = {
    lb = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 115" fill="none">
  <path fill="__ACCENT__" d="M 26 20 L 27.5 15.5 C 34 11.5, 43 9.2, 50 9.0 L 53 10.5 C 43 11.2, 33 14.8, 26 20 Z"/>
</svg>]],
    rb = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 160 115" fill="none">
  <path fill="__ACCENT__" d="M 134 20 L 132.5 15.5 C 126 11.5, 117 9.2, 110 9.0 L 107 10.5 C 117 11.2, 127 14.8, 134 20 Z"/>
</svg>]],
  },

  activeParts = {
    { flag = "btn_l", part = "lb" },
    { flag = "btn_r", part = "rb" },
  },

  triggers = {
    leftFlag = "lt",
    rightFlag = "rt",
    leftX = 27.5,
    rightX = 110.0,
    topY = 3.5,
    width = 22.5,
    bottomY = 8.2,
  },

  rects = {
    { key = "ov_du", cond = function(s) return (tonumber(s.dy) or 0) < 0 end, x1 = 53.0, y1 = 44.5, x2 = 59.0, y2 = 52.5 },
    { key = "ov_dd", cond = function(s) return (tonumber(s.dy) or 0) > 0 end, x1 = 53.0, y1 = 59.5, x2 = 59.0, y2 = 67.5 },
    { key = "ov_dl", cond = function(s) return (tonumber(s.dx) or 0) < 0 end, x1 = 44.5, y1 = 53.0, x2 = 52.5, y2 = 59.0 },
    { key = "ov_dr", cond = function(s) return (tonumber(s.dx) or 0) > 0 end, x1 = 59.5, y1 = 53.0, x2 = 67.5, y2 = 59.0 },
  },

  dots = {
    { key = "ov_gd", flag = "btn_home", cx = 80.0, cy = 20.5, r = 4.2 },
    { key = "ov_vw", flag = "btn_select", cx = 60.0, cy = 21.0, r = 3.0 },
    { key = "ov_mn", flag = "btn_start", cx = 100.0, cy = 21.0, r = 3.0 },
    { key = "ov_by", flag = "btn_north", cx = 121.0, cy = 29.5, r = 4.0 },
    { key = "ov_bx", flag = "btn_west", cx = 111.5, cy = 39.0, r = 4.0 },
    { key = "ov_bb", flag = "btn_east", cx = 130.5, cy = 39.0, r = 4.0 },
    { key = "ov_ba", flag = "btn_south", cx = 121.0, cy = 48.5, r = 4.0 },
    { key = "ov_lm", flag = "btn_lm", cx = 17.0, cy = 44.5, r = 3.4 },
    { key = "ov_rm", flag = "btn_rm", cx = 143.0, cy = 44.5, r = 3.4 },
    { key = "ov_m1", flag = "btn_m1", cx = 35.0, cy = 67.0, r = 3.2 },
    { key = "ov_m3", flag = "btn_m3", cx = 125.0, cy = 67.0, r = 3.2 },
    { key = "ov_m2", flag = "btn_m2", cx = 16.0, cy = 93.0, r = 3.4 },
    { key = "ov_m4", flag = "btn_m4", cx = 144.0, cy = 93.0, r = 3.4 },
  },

  sticks = {
    lx = 38.0, ly = 37.0, lRadius = 6.2, lClickFlag = "btn_l3",
    rx = 103.0, ry = 56.0, rRadius = 6.2, rClickFlag = "btn_r3",
  },

  shoulderLeft = {
    trigger = { label = "LT", flag = "lt", digital = false },
    bumper = { key = "p_lb", label = "LB", cond = function(s) return is_on(s.btn_l) end },
  },
  shoulderRight = {
    bumper = { key = "p_rb", label = "RB", cond = function(s) return is_on(s.btn_r) end },
    trigger = { label = "RT", flag = "rt", digital = false },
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
    { key = "p_gd", label = "✦", cond = function(s) return is_on(s.btn_home) end },
    { key = "p_mn", label = "☰", cond = function(s) return is_on(s.btn_start) end },
    { key = "p_l3", label = "L3", cond = function(s) return is_on(s.btn_l3) end },
    { key = "p_r3", label = "R3", cond = function(s) return is_on(s.btn_r3) end },
  },

  extraPills = {
    { key = "p_lm", label = "LM", cond = function(s) return is_on(s.btn_lm) end },
    { key = "p_m1", label = "M1", cond = function(s) return is_on(s.btn_m1) end },
    { key = "p_m2", label = "M2", cond = function(s) return is_on(s.btn_m2) end },
    { key = "p_m3", label = "M3", cond = function(s) return is_on(s.btn_m3) end },
    { key = "p_m4", label = "M4", cond = function(s) return is_on(s.btn_m4) end },
    { key = "p_rm", label = "RM", cond = function(s) return is_on(s.btn_rm) end },
  },
}

return spec
