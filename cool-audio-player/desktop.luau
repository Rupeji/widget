--!strict

-- ── Constantes ───────────────────────────────────────────────────────────────
local CAVA_BANDS = 32
local SILENCE_FRAMES_THRESHOLD = 45 -- ~0.75 segundos a 60 FPS
local MIN_BAR_HEIGHT = 3

-- ── Estado interno ───────────────────────────────────────────────────────────
local rawBands: { number } = table.create(CAVA_BANDS, 0)
local silentFrames = 0
local isVisible = true
local lastSensitivity = tonumber(noctalia.getConfig("sensitivity")) or 100
local configPath: string? = nil
local cavaHandle: HttpStreamHandle? = nil

local function boolCfg(key: string, defaultVal: boolean): boolean
	local v = noctalia.getConfig(key)
	if v == nil then
		return defaultVal
	end
	return v == true or tostring(v) == "true" or tonumber(v) == 1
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
	local innerWidth = totalWidth - 24
	local totalBars = math.max(8, math.floor((innerWidth + barGap) / (barWidth + barGap)))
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
		width = totalWidth,
		padding = 12,
		gap = 8,
		fill = "surface_container",
		border = "outline_variant",
		borderWidth = 1,
		radius = 12,
	}, {
		-- Fila 1: Canción
		ui.label({
			text = trackLine,
			fontSize = 13,
			fontWeight = "semibold",
			color = "on_surface",
			maxLines = 1,
		}),

		-- Fila 2: Tiempo a la izquierda y Estado a la derecha
		ui.row({ justify = "space_between", align = "center" }, {
			ui.label({
				text = timeLine,
				fontSize = 11,
				color = "on_surface_variant",
			}),
			ui.label({
				text = statusLine,
				fontSize = 11,
				fontWeight = "medium",
				color = if player and player.status == "Playing" then barColor else "on_surface_variant",
			}),
		}),

		-- Fila 3: Visualizador CAVA en la base
		ui.row({
			height = barMaxHeight,
			gap = barGap,
			align = "end",
		}, barCols),
	})
end

local function stopCava()
	if cavaHandle ~= nil then
		cavaHandle.stop()
		cavaHandle = nil
	end
end

local function startCava()
	stopCava()
	if not configPath then
		return
	end

	local sensitivity = math.floor(tonumber(noctalia.getConfig("sensitivity")) or 100)
	lastSensitivity = sensitivity

	local cfg = string.format([[
[general]
framerate = 60
bars = %d
sensitivity = %d

[output]
method = raw
channels = mono
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 1000
bar_delimiter = 59
]], CAVA_BANDS, sensitivity)

	local ok, writeErr = noctalia.writeFile(configPath, cfg)
	if not ok then
		noctalia.notifyError("Cool Audio Player", "Error writeFile: " .. tostring(writeErr))
		return
	end

	cavaHandle = noctalia.runStream(string.format("cava -p %q", configPath), function(line: string)
		if string.match(line, "^%d+;") then
			local idx = 1
			local hasAudio = false

			for valStr in string.gmatch(line, "([^;]+)") do
				if idx <= CAVA_BANDS then
					local val = math.clamp((tonumber(valStr) or 0) / 1000, 0, 1)
					rawBands[idx] = val
					if val > 0.005 then
						hasAudio = true
					end
					idx += 1
				end
			end

			local hideWhenIdle = boolCfg("hide_when_idle", false)

			if hideWhenIdle then
				if hasAudio then
					silentFrames = 0
					if not isVisible then
						isVisible = true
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
				desktopWidget.setVisible(true)
			end

			if isVisible then
				desktopWidget.render(buildUi())
			end
		end
	end)

	if not cavaHandle then
		noctalia.notifyError("Cool Audio Player", "No se pudo arrancar cava")
	end
end

function onConfigChanged()
	local hideWhenIdle = boolCfg("hide_when_idle", false)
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
desktopWidget.render(buildUi())

local dataDir, dirErr = noctalia.pluginDataDir()
if not dataDir then
	noctalia.notifyError("Cool Audio Player", "Error pluginDataDir: " .. tostring(dirErr))
	return
end

noctalia.mkdirAll(dataDir)
configPath = dataDir .. "/cava.conf"
startCava()
