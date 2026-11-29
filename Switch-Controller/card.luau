--!nonstrict

local body_art_path = nil
local lines_art_path = nil
local l_art_path = nil
local r_art_path = nil
local zl_art_path = nil
local zr_art_path = nil
local last_art_sig = nil
local current_state = nil

local SVG_BASE = [[<svg xmlns="http://w3.org" viewBox="0 0 128 128" fill="none">
  <path d="M 25.5 16.5 H 35.5 V 32.4 Q 30.5 31.9 25.5 33.2 Z" fill="__BODY__"/>
  <path d="M 92.5 16.5 H 102.5 V 33.2 Q 97.5 31.9 92.5 32.4 Z" fill="__BODY__"/>
  <g transform="translate(0, 13)">
    <path d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47 25.5 H 81 L 83.5 23 C 86.5 20, 90.5 18.8, 96 19.5 C 105.5 21, 112 25.5, 112 29.5 V 32.5 C 118 40, 126 67, 126 89 C 126 101.5, 121 107.5, 115.5 108.5 C 112.5 109.2, 110 107, 107.5 104.5 L 95 90.5 C 92 87.5, 89 86.5, 85 86.5 L 43 86.5 C 39 86.5, 36 87.5, 33 90.5 L 20.5 104.5 C 18 107, 15.5 109.2, 12.5 108.5 C 7 107.5, 2 101.5, 2 89 C 2 67, 10 40, 16 32.5 Z" fill="__BODY__"/>
  </g>
</svg>]]

local SVG_LINES = [[<svg xmlns="http://w3.org" viewBox="0 0 128 128" fill="none">
  <path d="M 25.5 16.5 H 35.5 V 32.4 Q 30.5 31.9 25.5 33.2 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <path d="M 92.5 16.5 H 102.5 V 33.2 Q 97.5 31.9 92.5 32.4 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <g transform="translate(0, 13)">
    <path d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47 25.5 H 81 L 83.5 23 C 86.5 20, 90.5 18.8, 96 19.5 C 105.5 21, 112 25.5, 112 29.5 V 32.5 C 118 40, 126 67, 126 89 C 126 101.5, 121 107.5, 115.5 108.5 C 112.5 109.2, 110 107, 107.5 104.5 L 95 90.5 C 92 87.5, 89 86.5, 85 86.5 L 43 86.5 C 39 86.5, 36 87.5, 33 90.5 L 20.5 104.5 C 18 107, 15.5 109.2, 12.5 108.5 C 7 107.5, 2 101.5, 2 89 C 2 67, 10 40, 16 32.5 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
    <path d="M 15.8 33.2 C 21.5 26.5, 32.5 24.5, 43.2 31.2 L 47.0 25.5" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 112.2 33.2 C 106.5 26.5, 95.5 24.5, 84.8 31.2 L 81.0 25.5" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 43.2 31.2 L 48.5 39.5 H 79.5 L 84.8 31.2" stroke="__COLOR__" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"/>
    <circle cx="52" cy="33.0" r="2.7" stroke="__COLOR__" stroke-width="1.8"/>
    <circle cx="76" cy="33.0" r="2.7" stroke="__COLOR__" stroke-width="1.8"/>
    <rect x="55.8" y="42.5" width="4.8" height="4.8" rx="0.8" stroke="__COLOR__" stroke-width="1.7"/>
    <circle cx="69.8" cy="44.9" r="2.7" stroke="__COLOR__" stroke-width="1.7"/>
    <circle cx="29" cy="47" r="10.8" stroke="__COLOR__" stroke-width="2.1"/>
    <circle cx="29" cy="47" r="6.8" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="1.4"/>
    <circle cx="81" cy="69" r="10.8" stroke="__COLOR__" stroke-width="2.1"/>
    <circle cx="81" cy="69" r="6.8" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="1.4"/>
    <path d="M 45 59 H 49 V 65 H 55 V 69 H 49 V 75 H 45 V 69 H 39 V 65 H 45 Z" stroke="__COLOR__" stroke-width="2.0" stroke-linejoin="round"/>
    <circle cx="98" cy="37" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="89" cy="47" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="107" cy="47" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="98" cy="57" r="4.1" stroke="__COLOR__" stroke-width="2.0"/>
    <text x="98" y="38.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">X</text>
    <text x="89" y="48.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">Y</text>
    <text x="107" y="48.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">A</text>
    <text x="98" y="58.5" text-anchor="middle" font-family="sans-serif" font-size="4.4" font-weight="bold" fill="__COLOR__">B</text>
  </g>
</svg>]]

local SVG_L = [[<svg xmlns="http://w3.org" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 13)">
    <path fill="__ACCENT__" d="M 16 32.5 V 29.5 C 16 25.5, 22.5 21, 32 19.5 C 37.5 18.8, 41.5 20, 44.5 23 L 47.0 25.5 L 43.2 31.2 C 32.5 24.5, 21.5 26.5, 15.8 33.2 Z"/>
  </g>
</svg>]]

local SVG_R = [[<svg xmlns="http://w3.org" viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 13)">
    <path fill="__ACCENT__" d="M 112 32.5 V 29.5 C 112 25.5, 105.5 21, 96 19.5 C 90.5 18.8, 86.5 20, 83.5 23 L 81.0 25.5 L 84.8 31.2 C 95.5 24.5, 106.5 26.5, 112.2 33.2 Z"/>
  </g>
</svg>]]

local SVG_ZL = [[<svg xmlns="http://w3.org" viewBox="0 0 128 128" fill="none">
  <path fill="__ACCENT__" d="M 25.5 16.5 H 35.5 V 32.4 Q 30.5 31.9 25.5 33.2 Z"/>
</svg>]]

local SVG_ZR = [[<svg xmlns="http://w3.org" viewBox="0 0 128 128" fill="none">
  <path fill="__ACCENT__" d="M 92.5 16.5 H 102.5 V 33.2 Q 97.5 31.9 92.5 32.4 Z"/>
</svg>]]
