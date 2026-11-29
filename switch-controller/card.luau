--!nonstrict

local body_art_path = nil
local lines_art_path = nil
local l_art_path = nil
local r_art_path = nil
local zl_art_path = nil
local zr_art_path = nil
local last_art_sig = nil
local current_state = nil

local SVG_BASE = [[<svg xmlns="http://www.w3.org/2000/svg viewBox="0 0 128 128" fill="none">
  <path d="M 24.5 16.5 H 35.5 V 31.8 Q 30 30.8 24.5 32.6 Z" fill="__BODY__"/>
  <path d="M 92.5 16.5 H 103.5 V 32.6 Q 98 30.8 92.5 31.8 Z" fill="__BODY__"/>
  <g transform="translate(0, 12)">
    <path d="M 17 31.5 V 28.5 C 17 23.5, 25 19.5, 36.5 19.5 H 91.5 C 103 19.5, 111 23.5, 111 28.5 V 31.5 C 117.5 40, 125 65, 125 84.5 C 125 96.5, 119.5 102.5, 113.5 103.5 C 109.5 104.2, 106.5 101.5, 104 98.5 L 93.5 85.5 C 91 82.8, 88 82, 84.5 82 H 43.5 C 40 82, 37 82.8, 34.5 85.5 L 24 98.5 C 21.5 101.5, 18.5 104.2, 14.5 103.5 C 8.5 102.5, 3 96.5, 3 84.5 C 3 65, 10.5 40, 17 31.5 Z" fill="__BODY__"/>
    <path d="M 10.2 44.5 L 29.5 64.5 L 34.5 85.5 L 24 98.5 C 21.5 101.5, 18.5 104.2, 14.5 103.5 C 8.5 102.5, 3 96.5, 3 84.5 C 3 71, 6.2 56, 10.2 44.5 Z" fill="__GRIP__"/>
    <path d="M 117.8 44.5 L 98.5 64.5 L 93.5 85.5 L 104 98.5 C 106.5 101.5, 109.5 104.2, 113.5 103.5 C 119.5 102.5, 125 96.5, 125 84.5 C 125 71, 121.8 56, 117.8 44.5 Z" fill="__GRIP__"/>
  </g>
</svg>]]

local SVG_LINES = [[<svg xmlns="http://www.w3.org/2000/svg viewBox="0 0 128 128" fill="none">
  <path d="M 24.5 16.5 H 35.5 V 31.8 Q 30 30.8 24.5 32.6 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <path d="M 92.5 16.5 H 103.5 V 32.6 Q 98 30.8 92.5 31.8 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
  <g transform="translate(0, 12)">
    <path d="M 17 31.5 V 28.5 C 17 23.5, 25 19.5, 36.5 19.5 H 91.5 C 103 19.5, 111 23.5, 111 28.5 V 31.5 C 117.5 40, 125 65, 125 84.5 C 125 96.5, 119.5 102.5, 113.5 103.5 C 109.5 104.2, 106.5 101.5, 104 98.5 L 93.5 85.5 C 91 82.8, 88 82, 84.5 82 H 43.5 C 40 82, 37 82.8, 34.5 85.5 L 24 98.5 C 21.5 101.5, 18.5 104.2, 14.5 103.5 C 8.5 102.5, 3 96.5, 3 84.5 C 3 65, 10.5 40, 17 31.5 Z" stroke="__COLOR__" stroke-width="2.1" stroke-linejoin="round"/>
    <path d="M 16.8 32.0 C 23 25.5, 33.5 23.8, 44.5 27.5 L 46.5 19.8" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 111.2 32.0 C 105 25.5, 94.5 23.8, 83.5 27.5 L 81.5 19.8" stroke="__COLOR__" stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 10.2 44.5 L 29.5 64.5 L 34.5 85.5" stroke="__COLOR__" stroke-width="1.6" stroke-opacity="0.65" stroke-linecap="round" stroke-linejoin="round"/>
    <path d="M 117.8 44.5 L 98.5 64.5 L 93.5 85.5" stroke="__COLOR__" stroke-width="1.6" stroke-opacity="0.65" stroke-linecap="round" stroke-linejoin="round"/>
    <circle cx="51.5" cy="34.5" r="2.7" stroke="__COLOR__" stroke-width="1.8"/>
    <circle cx="76.5" cy="34.5" r="2.7" stroke="__COLOR__" stroke-width="1.8"/>
    <rect x="53.8" y="42.5" width="5.0" height="5.0" rx="0.9" stroke="__COLOR__" stroke-width="1.8"/>
    <circle cx="71.7" cy="45.0" r="2.8" stroke="__COLOR__" stroke-width="1.8"/>
    <circle cx="29.5" cy="43.5" r="10.4" stroke="__COLOR__" stroke-width="2.1"/>
    <circle cx="29.5" cy="43.5" r="6.6" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="1.4"/>
    <circle cx="80.5" cy="64.5" r="10.4" stroke="__COLOR__" stroke-width="2.1"/>
    <circle cx="80.5" cy="64.5" r="6.6" stroke="__COLOR__" stroke-opacity="0.55" stroke-width="1.4"/>
    <path d="M 45.5 55.5 H 49.5 V 61.5 H 55.5 V 65.5 H 49.5 V 71.5 H 45.5 V 65.5 H 39.5 V 61.5 H 45.5 Z" stroke="__COLOR__" stroke-width="2.0" stroke-linejoin="round"/>
    <circle cx="97.5" cy="35.5" r="4.0" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="88.5" cy="45.0" r="4.0" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="106.5" cy="45.0" r="4.0" stroke="__COLOR__" stroke-width="2.0"/>
    <circle cx="97.5" cy="54.5" r="4.0" stroke="__COLOR__" stroke-width="2.0"/>
    <text x="97.5" y="37.0" text-anchor="middle" font-family="sans-serif" font-size="4.3" font-weight="bold" fill="__COLOR__">X</text>
    <text x="88.5" y="46.5" text-anchor="middle" font-family="sans-serif" font-size="4.3" font-weight="bold" fill="__COLOR__">Y</text>
    <text x="106.5" y="46.5" text-anchor="middle" font-family="sans-serif" font-size="4.3" font-weight="bold" fill="__COLOR__">A</text>
    <text x="97.5" y="56.0" text-anchor="middle" font-family="sans-serif" font-size="4.3" font-weight="bold" fill="__COLOR__">B</text>
  </g>
</svg>]]

local SVG_L = [[<svg xmlns="http://www.w3.org/2000/svg viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 12)">
    <path fill="__ACCENT__" d="M 17 31.5 V 28.5 C 17 23.5, 25 19.5, 36.5 19.5 H 46.5 L 44.5 27.5 C 33.5 23.8, 23 25.5, 16.8 32.0 Z"/>
  </g>
</svg>]]

local SVG_R = [[<svg xmlns="http://www.w3.org/2000/svg viewBox="0 0 128 128" fill="none">
  <g transform="translate(0, 12)">
    <path fill="__ACCENT__" d="M 111 31.5 V 28.5 C 111 23.5, 103 19.5, 91.5 19.5 H 81.5 L 83.5 27.5 C 94.5 23.8, 105 25.5, 111.2 32.0 Z"/>
  </g>
</svg>]]

local SVG_ZL = [[<svg xmlns="http://www.w3.org/2000/svg viewBox="0 0 128 128" fill="none">
  <path fill="__ACCENT__" d="M 24.5 16.5 H 35.5 V 31.8 Q 30 30.8 24.5 32.6 Z"/>
</svg>]]

local SVG_ZR = [[<svg xmlns="http://www.w3.org/2000/svg viewBox="0 0 128 128" fill="none">
  <path fill="__ACCENT__" d="M 92.5 16.5 H 103.5 V 32.6 Q 98 30.8 92.5 31.8 Z"/>
</svg>]]
