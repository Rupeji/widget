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

  local show_date = bool_cfg("show_date", true)
  local show_time = bool_cfg("show_time", true)
  local use_24h = bool_cfg("use_24h", false)
  local show_seconds = bool_cfg("show_seconds", false)
  local lang = tostring(noctalia.getConfig("language") or "en")
  local use_es = (lang == "es")
  local shadow = bool_cfg("text_shadow", true)

  local scale_pct = math.max(60, math.min(200, tonumber(noctalia.getConfig("scale")) or 100))
  local mult = scale_pct / 100.0

  local day_color = color_cfg("day_color", "#ffffff")
  local date_color = color_cfg("date_color", "#ffffff")
  local time_color = color_cfg("time_color", "#ffffff")

  local now = os.date("*t")
  local wday = now.wday or 1
  local month = now.month or 1
  local day_num = now.day or 1
  local year = now.year or 2026
  local hour = now.hour or 0
  local min = now.min or 0
  local sec = now.sec or 0

  local day_raw = use_es and DAYS_ES[wday] or DAYS_EN[wday]
  local month_raw = use_es and MONTHS_ES[month] or MONTHS_EN[month]

  local day_text = space_chars(day_raw, 1)
  local date_text = string.format("%02d  %s  %d", day_num, month_raw, year)

  local time_text
  if use_24h then
    if show_seconds then
      time_text = string.format("- %02d:%02d:%02d -", hour, min, sec)
    else
      time_text = string.format("- %02d:%02d -", hour, min)
    end
  else
    local suffix = hour >= 12 and "PM" or "AM"
    local h12 = hour % 12
    if h12 == 0 then h12 = 12 end
    if show_seconds then
      time_text = string.format("- %02d:%02d:%02d %s -", h12, min, sec, suffix)
    else
      time_text = string.format("- %02d:%02d %s -", h12, min, suffix)
    end
  end

  local day_props = {
    key = "mond-day",
    text = day_text,
    fontSize = math.floor(46 * mult + 0.5),
    color = day_color,
    textAlign = "center",
    shadow = shadow,
  }
  if day_font_family then
    day_props.fontFamily = day_font_family
  end

  local children = {
    ui.label(day_props),
  }

  if show_date then
    local date_props = {
      key = "mond-date",
      text = date_text,
      fontSize = math.floor(15 * mult + 0.5),
      fontWeight = "medium",
      color = date_color,
      textAlign = "center",
      shadow = shadow,
    }
    if body_font_family then
      date_props.fontFamily = body_font_family
    end
    table.insert(children, ui.label(date_props))
  end

  if show_time then
    local time_props = {
      key = "mond-time",
      text = time_text,
      fontSize = math.floor(16 * mult + 0.5),
      fontWeight = "normal",
      color = time_color,
      textAlign = "center",
      shadow = shadow,
    }
    if body_font_family then
      time_props.fontFamily = body_font_family
    end
    table.insert(children, ui.label(time_props))
  end

  desktopWidget.render(ui.column({
    key = "mond-clock-card",
    gap = math.floor(8 * mult + 0.5),
    padding = math.floor(12 * mult + 0.5),
    align = "center",
    justify = "center",
  }, children))
end

function update()
  render()
end

desktopWidget.setWantsSecondTicks(true)
render()
