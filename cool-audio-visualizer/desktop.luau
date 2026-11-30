--!strict

-- ── Constantes ───────────────────────────────────────────────────────────────
local CAVA_BANDS = 64
local SILENCE_FRAMES_THRESHOLD = 45 -- ~0.75 segundos a 60 FPS
local MIN_BAR_HEIGHT = 4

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

-- Interpola las 64 bandas de CAVA a cualquier cantidad de barras visibles
local function sampleBand(index: number, totalVisible: number): number
	if totalVisible <= 1 then
		return rawBands[1] or 0
	end
	local pos = ((index - 1) / (totalVisible - 1)) * (CAVA_BANDS - 1) + 1
	local lowIdx = math.floor(pos)
	local highIdx = math.min(CAVA_BANDS, lowIdx + 1)
	local frac = pos - lowIdx

	local v1 = rawBands[lowIdx] or 0
	local v2 = rawBands[highIdx] or 0
	return v1 + (v2 - v1) * frac
end

local function buildUi(): UiNode
	local totalWidth = math.max(200, tonumber(noctalia.getConfig("width")) or 1920)
	local barMaxHeight = math.max(30, tonumber(noctalia.getConfig("bar_height")) or 180)
	local canvasHeight = math.max(barMaxHeight, tonumber(noctalia.getConfig("canvas_height")) or 600)
	local growUpwards = boolCfg("grow_upwards", true)

	local barWidth = math.clamp(tonumber(noctalia.getConfig("bar_width")) or 6, 2, 40)
	local barGap = math.clamp(tonumber(noctalia.getConfig("bar_gap")) or 3, 1, 20)
	local barColor = tostring(noctalia.getConfig("color") or "primary")
	if barColor == "" then
		barColor = "primary"
	end
	local barRadius = math.floor(barWidth / 2)

	local visibleBars = math.max(4, math.floor((totalWidth + barGap) / (barWidth + barGap)))

	local children: { UiNode } = {}
	for i = 1, visibleBars do
		local val = sampleBand(i, visibleBars)
		local currentBarH = math.floor(MIN_BAR_HEIGHT + (val * (barMaxHeight - MIN_BAR_HEIGHT)))

		local barNode = ui.box({
			key = "bar_" .. tostring(i),
			height = currentBarH,
			fill = barColor,
			radius = barRadius,
		})

		local spacerNode = ui.spacer({
			flexGrow = 1,
		})

		local colChildren = if growUpwards then { spacerNode, barNode } else { barNode, spacerNode }

		table.insert(children, ui.column({
			key = "col_" .. tostring(i),
			flexGrow = 1,
		}, colChildren))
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
			color = "on_surface",
			maxLines = 1,
			shadow = true,
		}),

		-- Fila 2: Tiempo a la izquierda y Estado a la derecha
		ui.row({ key = "meta_row", justify = "space_between", align = "center", fill = "#00000000" }, {
			ui.label({
				key = "time_lbl",
				text = timeLine,
				fontSize = 11,
				color = "on_surface_variant",
				shadow = true,
			}),
			ui.label({
				key = "status_lbl",
				text = statusLine,
				fontSize = 11,
				fontWeight = "medium",
				color = if player and player.status == "Playing" then barColor else "on_surface_variant",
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
