--!strict

export type OverlayDot = {
  key: string,
  flag: string,
  cx: number,
  cy: number,
  r: number,
}

export type OverlayRect = {
  key: string,
  cond: (s: { [string]: any }) -> boolean,
  x1: number,
  y1: number,
  x2: number,
  y2: number,
}

export type PillDef = {
  key: string,
  label: string,
  cond: (s: { [string]: any }) -> boolean,
}

export type ControllerSpec = {
  id: string,
  gripFactor: number?,
  svgBase: string,
  svgLines: string,
  svgParts: { [string]: string },
  activeParts: { { flag: string, part: string } },
  triggers: {
    leftFlag: string,
    rightFlag: string,
    leftX: number,
    rightX: number,
    topY: number,
    width: number,
    bottomY: number,
  }?,
  rects: { OverlayRect },
  dots: { OverlayDot },
  sticks: {
    lx: number, ly: number, lRadius: number, lClickFlag: string,
    rx: number, ry: number, rRadius: number, rClickFlag: string,
  },
  pillsRow1: { PillDef },
  pillsRow2: { PillDef },
}

local function is_on(v: any): boolean
  return v == true or tonumber(v) == 1
end

local spec: ControllerSpec = {
  id = "xbox",
  gripFactor = nil,

  svgBase = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path d="M 26.5 16.5 H 35.5 V 32.4 Q 31 31.9 26.5 33.2 Z" fill="__BODY__"/>
  <path d="M 92.5 16.5 H 101.5 V 33.2 Q 97 31.9 92.5 32.4 Z" fill="__BODY__"/>
  <g transform="translate(0, 13)">
    <path d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47 25.5 H 81 L 83.5 23 C 86.5 20, 90.5 18.8, 96 19.5 C 105.5 21, 112 25.5, 112 29.5 V 32.5 C 118 40, 126 67, 126 89 C 126 101.5, 121 107.5, 115.5 108.5 C 112.5 109.2, 110 107, 107.5 104.5 L 95 90.5 C 92 87.5, 89 86.5, 85 86.5 L 43 86.5 C 39 86.5, 36 87.5, 33 90.5 L 20.5 104.5 C 18 107, 15.5 109.2, 12.5 108.5 C 7 107.5, 2 101.5, 2 89 C 2 67, 10 40, 16 32.5 Z" fill="__BODY__"/>
  </g>
</svg>]],

  svgLines = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <path d="M 26.5 16.5 H 35.5 V 32.4 Q 31 31.9 26.5 33.2 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <path d="M 92.5 16.5 H 101.5 V 33.2 Q 97 31.9 92.5 32.4 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <g transform="translate(0, 13)">
    <path d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47 25.5 H 81 L 83.5 23 C 86.5 20, 90.5 18.8, 96 19.5 C 105.5 21, 112 25.5, 112 29.5 V 32.5 C 118 40, 126 67, 126 89 C 126 101.5, 121 107.5, 115.5 108.5 C 112.5 109.2, 110 107, 107.5 104.5 L 95 90.5 C 92 87.5, 89 86.5, 85 86.5 L 43 86.5 C 39 86.5, 36 87.5, 33 90.5 L 20.5 104.5 C 18 107, 15.5 109.2, 12.5 108.5 C 7 107.5, 2 101.5, 2 89 C 2 67, 10 40, 16 32.5 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
    <path d="M 15.8 33.2 C 21.5 26.5, 32.5 24.5, 43.2 31.2 L 47.0 25.5" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 112.2 33.2 C 106.5 26.5, 95.5 24.5, 84.8 31.2 L 81.0 25.5" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 43.2 31.2 L 49.5 38.2 C 51 39.8, 52.8 40.5, 55 40.5 H 73 C 75.2 40.5, 77 39.8, 78.5 38.2 L 84.8 31.2" stroke="__COLOR__" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/>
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
</svg>]],

  svgParts = {
    lb = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 13)">
    <path fill="__ACCENT__" d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47.0 25.5 L 43.2 31.2 C 32.5 24.5, 21.5 26.5, 15.8 33.2 Z"/>
  </g>
</svg>]],
    rb = [[<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 13)">
    <path fill="__ACCENT__" d="M 112 32.5 V 29.5 C 112 25.5, 105.5 21, 96 19.5 C 90.5 18.8, 86.5 20, 83.5 23 L 81.0 25.5 L 84.8 31.2 C 95.5 24.5, 106.5 26.5, 112.2 33.2 Z"/>
  </g>
</svg>]],
  },

  activeParts = {
    { flag = "btn_l", part = "lb" },
    { flag = "btn_r", part = "rb" },
  },

  triggers = {
    leftFlag = "lt",
    rightFlag = "rt",
    leftX = 27.2,
    rightX = 93.2,
    topY = 16.8,
    width = 7.6,
    bottomY = 31.8,
  },

  rects = {
    { key = "ov_du", cond = function(s) return (tonumber(s.dy) or 0) < 0 end, x1 = 45, y1 = 72, x2 = 49, y2 = 78 },
    { key = "ov_dd", cond = function(s) return (tonumber(s.dy) or 0) > 0 end, x1 = 45, y1 = 82, x2 = 49, y2 = 88 },
    { key = "ov_dl", cond = function(s) return (tonumber(s.dx) or 0) < 0 end, x1 = 39, y1 = 78, x2 = 45, y2 = 82 },
    { key = "ov_dr", cond = function(s) return (tonumber(s.dx) or 0) > 0 end, x1 = 49, y1 = 78, x2 = 55, y2 = 82 },
  },

  dots = {
    { key = "ov_xb", flag = "btn_home", cx = 64, cy = 46.0, r = 3.7 },
    { key = "ov_vw", flag = "btn_select", cx = 55, cy = 62, r = 2.2 },
    { key = "ov_mn", flag = "btn_start", cx = 73, cy = 62, r = 2.2 },
    { key = "ov_by", flag = "btn_north", cx = 98, cy = 50, r = 3.3 },
    { key = "ov_bx", flag = "btn_west", cx = 89, cy = 60, r = 3.3 },
    { key = "ov_bb", flag = "btn_east", cx = 107, cy = 60, r = 3.3 },
    { key = "ov_ba", flag = "btn_south", cx = 98, cy = 70, r = 3.3 },
  },

  sticks = {
    lx = 29, ly = 60, lRadius = 6.5, lClickFlag = "btn_l3",
    rx = 81, ry = 82, rRadius = 6.5, rClickFlag = "btn_r3",
  },

  pillsRow1 = {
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
    { key = "p_xb", label = "XBOX", cond = function(s) return is_on(s.btn_home) end },
    { key = "p_mn", label = "☰", cond = function(s) return is_on(s.btn_start) end },
    { key = "p_l3", label = "L3", cond = function(s) return is_on(s.btn_l3) end },
    { key = "p_r3", label = "R3", cond = function(s) return is_on(s.btn_r3) end },
  },

  extraPills = nil,
}

return spec
