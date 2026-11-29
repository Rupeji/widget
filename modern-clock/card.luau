--!nonstrict

local day_font_family = nil
local body_font_family = nil
local fonts_loaded = false

local DAYS_EN = { "SUNDAY", "MONDAY", "TUESDAY", "WEDNESDAY", "THURSDAY", "FRIDAY", "SATURDAY" }
local MONTHS_EN = { "JANUARY", "FEBRUARY", "MARCH", "APRIL", "MAY", "JUNE", "JULY", "AUGUST", "SEPTEMBER", "OCTOBER", "NOVEMBER", "DECEMBER" }
local MONTHS_EN_SHORT = { "JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC" }

local DAYS_ES = { "DOMINGO", "LUNES", "MARTES", "MIERCOLES", "JUEVES", "VIERNES", "SABADO" }
local MONTHS_ES = { "ENERO", "FEBRERO", "MARZO", "ABRIL", "MAYO", "JUNIO", "JULIO", "AGOSTO", "SEPTIEMBRE", "OCTUBRE", "NOVIEMBRE", "DICIEMBRE" }
local MONTHS_ES_SHORT = { "ENE", "FEB", "MAR", "ABR", "MAY", "JUN", "JUL", "AGO", "SEP", "OCT", "NOV", "DIC" }

local function bool_cfg(key, default_val)
  local v = noctalia.getConfig(key)
  if v == nil then return default_val end
  return v == true or tostring(v) == "true" or tonumber(v) == 1
end

local function num_cfg(key, default_val, min_v, max_v)
  local n = tonumber(noctalia.getConfig(key))
  if n == nil then n = default_val end
  if min_v and n < min_v then n = min_v end
  if max_v and n > max_v then n = max_v end
  return math.floor(n + 0.5)
end

local function str_cfg(key, default_val)
  local v = noctalia.getConfig(key)
  if v == nil then return default_val end
  return tostring(v)
end

local function space_chars(str, spaces)
  if spaces <= 0 then return str end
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
  body_font_family = try_load_font({ "assets/Poppins.ttf", "assets/Quicksand.ttf", "assets/Quicksand-Regular.ttf" })
end

local function format_localized_date(fmt, now, use_en)
  local wday = now.wday or 1
  local month = now.month or 1
  local res = fmt
  res = string.gsub(res, "%%A", use_en and DAYS_EN[wday] or DAYS_ES[wday])
  res = string.gsub(res, "%%B", use_en and MONTHS_EN[month] or MONTHS_ES[month])
  res = string.gsub(res, "%%b", use_en and MONTHS_EN_SHORT[month] or MONTHS_ES_SHORT[month])
  return string.upper(os.date(res, os.time(now)))
end

local function render()
  ensure_fonts()

  local use_en = bool_cfg("english_language", true)
  local show_day = bool_cfg("show_day", true)
  local show_date = bool_cfg("show_date", true)
  local show_time = bool_cfg("show_time", true)
  local use_24h = bool_cfg("use_24_hour_format", false)
  local show_seconds = bool_cfg("show_seconds", false)
  local shadow = bool_cfg("text_shadow", true)

  local day_size = num_cfg("day_font_size", 72, 16, 200)
  local day_spacing = num_cfg("day_letter_spacing", 2, 0, 10)
  local day_color = str_cfg("day_font_color", "#FFFFFF")
  if day_color == "" then day_color = "#FFFFFF" end

  local date_size = num_cfg("date_font_size", 19, 8, 100)
  local date_spacing = num_cfg("date_letter_spacing", 1, 0, 10)
  local date_fmt = str_cfg("date_format", "%d %B %Y")
  if date_fmt == "" then date_fmt = "%d %B %Y" end
  local date_color = str_cfg("date_font_color", "#FFFFFF")
  if date_color == "" then date_color = "#FFFFFF" end

  local time_size = num_cfg("time_font_size", 19, 8, 100)
  local time_spacing = num_cfg("time_letter_spacing", 0, 0, 10)
  local time_char = str_cfg("time_character", "-")
  local time_color = str_cfg("time_font_color", "#FFFFFF")
  if time_color == "" then time_color = "#FFFFFF" end

  local now = os.date("*t")
  local wday = now.wday or 1
  local hour = now.hour or 0
  local min = now.min or 0
  local sec = now.sec or 0

  local children = {}

  if show_day then
    local day_raw = use_en and DAYS_EN[wday] or DAYS_ES[wday]
    local day_props = {
      key = "mond-day",
      text = space_chars(day_raw, day_spacing),
      fontSize = day_size,
      color = day_color,
      textAlign = "center",
      shadow = shadow,
    }
    if day_font_family then
      day_props.fontFamily = day_font_family
    end
    table.insert(children, ui.label(day_props))
  end

  if show_date then
    local date_raw = format_localized_date(date_fmt, now, use_en)
    local date_props = {
      key = "mond-date",
      text = space_chars(date_raw, date_spacing),
      fontSize = date_size,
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
    local core_time
    if use_24h then
      if show_seconds then
        core_time = string.format("%02d:%02d:%02d", hour, min, sec)
      else
        core_time = string.format("%02d:%02d", hour, min)
      end
    else
      local suffix = hour >= 12 and "PM" or "AM"
      local h12 = hour % 12
      if h12 == 0 then h12 = 12 end
      if show_seconds then
        core_time = string.format("%02d:%02d:%02d %s", h12, min, sec, suffix)
      else
        core_time = string.format("%02d:%02d %s", h12, min, suffix)
      end
    end

    local full_time
    if time_char ~= "" then
      full_time = time_char .. " " .. core_time .. " " .. time_char
    else
      full_time = core_time
    end

    local time_props = {
      key = "mond-time",
      text = space_chars(full_time, time_spacing),
      fontSize = time_size,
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
    gap = 6,
    padding = 12,
    align = "center",
    justify = "center",
  }, children))
end

function update()
  render()
end

desktopWidget.setWantsSecondTicks(true)
render()
