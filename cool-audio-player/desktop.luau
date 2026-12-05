--!strict

-- ── Constantes ───────────────────────────────────────────────────────────────
local CAVA_BANDS = 32
local SILENCE_FRAMES_THRESHOLD = 45 -- ~0.75 segundos a 60 FPS
local MIN_BAR_HEIGHT = 3
local STARTUP_TIMEOUT_MS = 3000
local STALL_TIMEOUT_MS = 5000
local RETRY_COOLDOWN_MS = 5000

local INPUT_CANDIDATES: { string } = { "pipewire", "pulse", "default" }

-- ── Estado interno ───────────────────────────────────────────────────────────
local rawBands: { number } = table.create(CAVA_BANDS, 0)
local silentFrames = 0
local isVisible = true
local lastSensitivity = tonumber(noctalia.getConfig("sensitivity")) or 100

local configPath: string? = nil
local pidPath: string? = nil
local cavaRunning = false
local cavaSessionId = 0
local candidateIdx = 1
local gotFirstFrame = false
local lastStartMs = 0
local lastFrameMs = 0
local lastRetryMs = 0
local needsFallback = false
local notifiedError = false
local lastError: string? = nil

local function boolCfg(key: string, defaultVal: boolean): boolean
  local v = noctalia.getConfig(key)
  if v == nil then
    return defaultVal
  end
  return v == true or tostring(v) == "true" or tonumber(v) == 1
end

local function shellQuote(s: string): string
  local escaped = string.gsub(s, "'", "'\\''")
  return "'" .. escaped .. "'"
end

local function formatMs(ms: number): string
  local totalSec = math.max(0, math.floor(ms / 1000))
  local mins = math.floor(totalSec / 60)
  local secs = totalSec % 60
  return string.format("%02d:%02d", mins, secs)
end

local function sampleBand(index: number, totalHalf: number): number
  if totalHalf <= 1 then
    return rawBands[1] or 0
  end
  local pos = ((index - 1) / (totalHalf - 1)) * (CAVA_BANDS - 1) + 1
  local lowIdx = math.floor(pos)
  local highIdx = math.min(CAVA_BANDS, lowIdx + 1)
  local frac = pos - lowIdx

  local v1 = rawBands[lowIdx] or 0
  local v2 = rawBands[highIdx] or 0
  return v1 + (v2 - v1) * frac
end

local function buildUi(): UiNode
  local totalWidth = math.max(260, tonumber(noctalia.getConfig("width")) or 460)
  local barMaxHeight = math.max(20, tonumber(noctalia.getConfig("bar_height")) or 48)
  local barWidth = math.clamp(tonumber(noctalia.getConfig("bar_width")) or 5, 2, 20)
  local barGap = math.clamp(tonumber(noctalia.getConfig("bar_gap")) or 4, 1, 16)

  local barColor = tostring(noctalia.getConfig("color") or "primary")
  if barColor == "" then
    barColor = "primary"
  end

  local textColor = tostring(noctalia.getConfig("text_color") or "#ffffff")
  if textColor == "" then
    textColor = "#ffffff"
  end

  local barRadius = math.floor(barWidth / 2)

  -- Información del reproductor activo (MPRIS nativo de Noctalia)
  local player = noctalia.mediaPlayer()
  local trackLine = "♫ " .. noctalia.tr("status_no_media")
  local timeLine = "00:00 / 00:00"
  local statusLine = "■ " .. noctalia.tr("status_stopped")

  if player ~= nil then
    local artist = if #player.artists > 0 then table.concat(player.artists, ", ") else ""
    local title = if player.title ~= "" then player.title else noctalia.tr("status_unknown")
    trackLine = if artist ~= "" then ("♫ " .. artist .. " - " .. title) else ("♫ " .. title)

    local posStr = formatMs(player.positionMs)
    local lenStr = if player.lengthMs > 0 then formatMs(player.lengthMs) else "--:--"
    timeLine = posStr .. " / " .. lenStr

    if player.status == "Playing" then
      statusLine = "▶ " .. noctalia.tr("status_playing")
    elseif player.status == "Paused" then
      statusLine = "❚❚ " .. noctalia.tr("status_paused")
    else
      statusLine = "■ " .. noctalia.tr("status_stopped")
    end
  end

  -- Espectro simétrico (espejo desde el centro)
  local totalBars = math.max(8, math.floor((totalWidth + barGap) / (barWidth + barGap)))
  if totalBars % 2 ~= 0 then
    totalBars -= 1
  end
  local halfBars = math.max(4, math.floor(totalBars / 2))

  local barCols: { UiNode } = {}

  -- Mitad izquierda (de agudos a graves hacia el centro)
  for i = halfBars, 1, -1 do
    local val = sampleBand(i, halfBars)
    local h = math.floor(MIN_BAR_HEIGHT + (val * (barMaxHeight - MIN_BAR_HEIGHT)))
    table.insert(barCols, ui.column({ key = "l_" .. tostring(i), flexGrow = 1 }, {
      ui.spacer({ flexGrow = 1 }),
      ui.box({ height = h, fill = barColor, radius = barRadius }),
    }))
  end

  -- Mitad derecha (de graves a agudos desde el centro)
  for i = 1, halfBars do
    local val = sampleBand(i, halfBars)
    local h = math.floor(MIN_BAR_HEIGHT + (val * (barMaxHeight - MIN_BAR_HEIGHT)))
    table.insert(barCols, ui.column({ key = "r_" .. tostring(i), flexGrow = 1 }, {
      ui.spacer({ flexGrow = 1 }),
      ui.box({ height = h, fill = barColor, radius = barRadius }),
    }))
  end

  return ui.column({
    key = "player_root_transparent",
    width = totalWidth,
    padding = 0,
    gap = 8,
    fill = "#00000000",
    border = "#00000000",
    borderWidth = 0,
  }, {
    -- Fila 1: Canción
    ui.label({
      key = "track_lbl",
      text = trackLine,
      fontSize = 13,
      fontWeight = "semibold",
      color = textColor,
      maxLines = 1,
      shadow = true,
    }),

    -- Fila 2: Tiempo a la izquierda y Estado a la derecha
    ui.row({ key = "meta_row", justify = "space_between", align = "center", fill = "#00000000" }, {
      ui.label({
        key = "time_lbl",
        text = timeLine,
        fontSize = 11,
        color = textColor,
        shadow = true,
      }),
      ui.label({
        key = "status_lbl",
        text = statusLine,
        fontSize = 11,
        fontWeight = "medium",
        color = textColor,
        shadow = true,
      }),
    }),

    -- Fila 3: Visualizador CAVA en la base
    ui.row({
      key = "bars_row",
      height = barMaxHeight,
      gap = barGap,
      align = "end",
      fill = "#00000000",
    }, barCols),
  })
end

local function stopCava()
  cavaRunning = false
  cavaSessionId += 1
  if pidPath ~= nil then
    local pidStr = noctalia.readFile(pidPath)
    if pidStr ~= nil then
      local pid = string.match(pidStr, "%d+")
      if pid ~= nil then
        noctalia.runAsync({ "kill", "-TERM", pid })
      end
    end
    noctalia.removeFile(pidPath)
  end
end

local function buildCavaConfig(sensitivity: number, inputMethod: string): string
  local inputSection = ""
  if inputMethod ~= "default" then
    inputSection = string.format([[
[input]
method = %s
source = auto
]], inputMethod)
  end

  return string.format([[
[general]
framerate = 60
bars = %d
sensitivity = %d
sleep_timer = 0

%s[output]
method = raw
channels = mono
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 1000
bar_delimiter = 59
]], CAVA_BANDS, sensitivity, inputSection)
end

local function startCava()
  if configPath == nil or pidPath == nil then
    return
  end

  if not noctalia.commandExists("cava") then
    cavaRunning = false
    if not notifiedError then
      notifiedError = true
      noctalia.notifyError("Cool Audio Player", "No se encontró el ejecutable 'cava' en PATH")
    end
    return
  end

  cavaSessionId += 1
  local currentSession = cavaSessionId
  gotFirstFrame = false
  needsFallback = false
  lastError = nil
  lastStartMs = noctalia.nowMs()
  lastRetryMs = lastStartMs

  local sensitivity = math.floor(tonumber(noctalia.getConfig("sensitivity")) or 100)
  lastSensitivity = sensitivity

  local method = INPUT_CANDIDATES[candidateIdx] or "default"
  local cfg = buildCavaConfig(sensitivity, method)

  local ok, writeErr = noctalia.writeFile(configPath, cfg)
  if not ok then
    cavaRunning = false
    noctalia.notifyError("Cool Audio Player", "Error writeFile: " .. tostring(writeErr))
    return
  end

  local qPid = shellQuote(pidPath)
  local qCfg = shellQuote(configPath)
  local cmd = string.format(
    'if [ -f %s ]; then kill "$(cat %s)" 2>/dev/null || true; fi; echo $$ > %s && exec cava -p %s 2>&1',
    qPid,
    qPid,
    qPid,
    qCfg
  )

  local started = noctalia.runStream(cmd, function(line: string)
    if currentSession ~= cavaSessionId then
      return
    end

    if string.match(line, "^%d+;") then
      gotFirstFrame = true
      notifiedError = false
      lastError = nil
      lastFrameMs = noctalia.nowMs()

      local idx = 1
      local hasAudio = false
      local bandsChanged = false

      for valStr in string.gmatch(line, "([^;]+)") do
        if idx <= CAVA_BANDS then
          local val = math.clamp((tonumber(valStr) or 0) / 1000, 0, 1)
          if math.abs(rawBands[idx] - val) > 0.001 then
            bandsChanged = true
          end
          rawBands[idx] = val
          if val > 0.005 then
            hasAudio = true
          end
          idx += 1
        end
      end

      local hideWhenIdle = boolCfg("hide_when_idle", true)
      local becameVisible = false

      if hideWhenIdle then
        if hasAudio then
          silentFrames = 0
          if not isVisible then
            isVisible = true
            becameVisible = true
            desktopWidget.setVisible(true)
          end
        else
          silentFrames += 1
          if silentFrames >= SILENCE_FRAMES_THRESHOLD and isVisible then
            isVisible = false
            desktopWidget.setVisible(false)
            return
          end
        end
      elseif not isVisible then
        isVisible = true
        becameVisible = true
        desktopWidget.setVisible(true)
      end

      if isVisible and (bandsChanged or becameVisible) then
        desktopWidget.render(buildUi())
      end
    else
      local trimmed = noctalia.string.trim(line)
      if trimmed ~= "" then
        lastError = trimmed
        noctalia.log("[cool-audio-player][" .. method .. "] " .. trimmed)
        local lower = string.lower(trimmed)
        if string.find(lower, "error", 1, true)
          or string.find(lower, "could not", 1, true)
          or string.find(lower, "not found", 1, true)
        then
          needsFallback = true
        end
      end
    end
  end)

  cavaRunning = started
  if not started then
    noctalia.notifyError("Cool Audio Player", "No se pudo arrancar el proceso de cava")
  end
end

-- Respaldo cada segundo para tiempo/canción y watchdog de CAVA
function update()
  if isVisible then
    desktopWidget.render(buildUi())
  end

  if configPath == nil or pidPath == nil then
    return
  end

  local now = noctalia.nowMs()

  if not cavaRunning then
    if (now - lastRetryMs) >= RETRY_COOLDOWN_MS then
      startCava()
    end
    return
  end

  if needsFallback or (not gotFirstFrame and (now - lastStartMs) >= STARTUP_TIMEOUT_MS) then
    if candidateIdx < #INPUT_CANDIDATES then
      candidateIdx += 1
      startCava()
    elseif (now - lastRetryMs) >= RETRY_COOLDOWN_MS then
      if not notifiedError then
        notifiedError = true
        noctalia.notifyError(
          "Cool Audio Player",
          lastError or "cava no devolvió datos de audio"
        )
      end
      candidateIdx = 1
      startCava()
    end
    return
  end

  if gotFirstFrame and (now - lastFrameMs) >= STALL_TIMEOUT_MS then
    noctalia.log("[cool-audio-player] Stream detenido, reiniciando cava...")
    startCava()
  end
end

function onConfigChanged()
  local hideWhenIdle = boolCfg("hide_when_idle", true)
  if not hideWhenIdle and not isVisible then
    isVisible = true
    desktopWidget.setVisible(true)
  end
  if isVisible then
    desktopWidget.render(buildUi())
  end

  local currentSens = math.floor(tonumber(noctalia.getConfig("sensitivity")) or 100)
  if currentSens ~= lastSensitivity then
    startCava()
  end
end

function onExit(_signal: number, _reason: string)
  stopCava()
end

-- Arranque inicial
desktopWidget.setWantsSecondTicks(true)
desktopWidget.render(buildUi())

local dataDir, dirErr = noctalia.pluginDataDir()
if not dataDir then
  noctalia.notifyError("Cool Audio Player", "Error pluginDataDir: " .. tostring(dirErr))
  return
end

noctalia.mkdirAll(dataDir)
configPath = dataDir .. "/cava.conf"
pidPath = dataDir .. "/cava.pid"
startCava()
