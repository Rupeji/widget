--!nonstrict

local day_font_family = nil
local body_font_family = nil
local fonts_loaded = false

local DAYS_EN = { "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY" }
local MONTHS_EN = { "JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER" }

local DAYS_ES = { "DOMINGO", "LUNES", "MARTES", "MIERCOLES", "JUEVES", "VIERNES", "SABADO" }
local MONTHS_ES = { "ENERO", "FEBRERO", "MARZO", "ABRIL", "MAYO", "JUNIO", "JULIO", "AGOSTO", "SEPTIEMBRE", "OCTUBRE", "NOVIEMBRE", "DICIEMBRE" }

local function bool_cfg(key, default_val)
  local v = noctalia.getConfig(key)
  if v == nil then return default_val end
  return v == true or tostring(v) == "true" or tonumber(v) == 1
end

local function color_cfg(key, fallback)
  local v = noctalia.getConfig(key)
  if v == nil or tostring(v) == "" then return fallback end
  return tostring(v)
end

local function space_chars(str, spaces)
  local pad = string.rep(" ", spaces)
  local out = {}
  for i = 1, #str do
    table.insert(out, string.sub(str, i, i))
  end
  return table.concat(out, pad)
end

local function try_load_font(candidates)
  if type(noctalia.loadFont) ~= "function" then return nil end
  for _, rel in ipairs(candidates) do
    local fam = noctalia.loadFont(rel)
    if type(fam) == "string" and fam ~= "" then
      return fam
    end
  end
  return nil
end

local function ensure_fonts()
  if fonts_loaded then return end
  fonts_loaded = true
  day_font_family = try_load_font({ "assets/Anurati.otf", "assets/Anurati-Regular.otf" })
  body_font_family = try_load_font({ "assets/Quicksand.ttf", "assets/Quicksand-Regular.ttf" })
end

local function render()
  ensure_fonts()

  local use_24h = bool_cfg("use_24h", true)
  local show_seconds = bool_cfg("show_seconds", false)
  local use_en = bool_cfg("uppercase_english", true)
  local shadow = bool_cfg("text_shadow", true)

  local scale_pct = math.max(60, math.min(200, tonumber(noctalia.getConfig("scale")) or 100))
  local mult = scale_pct / 100.0

  local day_color = color_cfg("day_color", "on_surface")
  local date_color = color_cfg("date_color", "primary")
  local time_color = color_cfg("time_color", "on_surface")

  local now = os.date("*t")
  local wday = now.wday or 1
  local month = now.month or 1
  local day_num = now.day or 1
  local year = now.year or 2026
  local hour = now.hour or 0
  local min = now.min or 0
  local sec = now.sec or 0

  local day_raw = use_en and DAYS_EN[wday] or DAYS_ES[wday]
  local month_raw = use_en and MONTHS_EN[month] or MONTHS_ES[month]

  local day_text = space_chars(day_raw, 2)
  local date_text = string.format("%d  %s ,  %d", day_num, space_chars(month_raw, 1), year)

  local time_text
  if use_24h then
    if show_seconds then
      time_text = string.format("- %02d : %02d : %02d -", hour, min, sec)
    else
      time_text = string.format("- %02d : %02d -", hour, min)
    end
  else
    local suffix = hour >= 12 and "PM" or "AM"
    local h12 = hour % 12
    if h12 == 0 then h12 = 12 end
    if show_seconds then
      time_text = string.format("- %02d : %02d : %02d %s -", h12, min, sec, suffix)
    else
      time_text = string.format("- %02d : %02d %s -", h12, min, suffix)
    end
  end

  local day_props = {
    key = "mond-day",
    text = day_text,
    fontSize = math.floor(42 * mult + 0.5),
    color = day_color,
    textAlign = "center",
    shadow = shadow,
  }
  if day_font_family then
    day_props.fontFamily = day_font_family
  end

  local date_props = {
    key = "mond-date",
    text = date_text,
    fontSize = math.floor(14 * mult + 0.5),
    fontWeight = "medium",
    color = date_color,
    textAlign = "center",
    shadow = shadow,
  }
  if body_font_family then
    date_props.fontFamily = body_font_family
  end

  local time_props = {
    key = "mond-time",
    text = time_text,
    fontSize = math.floor(18 * mult + 0.5),
    fontWeight = "normal",
    color = time_color,
    textAlign = "center",
    shadow = shadow,
  }
  if body_font_family then
    time_props.fontFamily = body_font_family
  end

  desktopWidget.render(ui.column({
    key = "mond-clock-card",
    gap = math.floor(8 * mult + 0.5),
    padding = math.floor(12 * mult + 0.5),
    align = "center",
    justify = "center",
  }, {
    ui.label(day_props),
    ui.label(date_props),
    ui.label(time_props),
  }))
end

function update()
  render()
end

desktopWidget.setWantsSecondTicks(true)
render()
