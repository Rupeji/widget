--!strict

-- ── Constantes ───────────────────────────────────────────────────────────────
local CAVA_BANDS = 64
local SILENCE_FRAMES_THRESHOLD = 45 -- ~0.75 segundos a 60 FPS
local MIN_BAR_HEIGHT = 4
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
local streamGen = 0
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

	return ui.row({
		width = totalWidth,
		height = canvasHeight,
		gap = barGap,
		padding = 0,
	}, children)
end

local function stopCava()
	cavaRunning = false
	streamGen += 1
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
			noctalia.notifyError("Cool Audio Visualizer", "No se encontró el ejecutable 'cava' en PATH")
		end
		return
	end

	streamGen += 1
	local myGen = streamGen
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
		noctalia.notifyError("Cool Audio Visualizer", "Error writeFile: " .. tostring(writeErr))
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
		if myGen ~= streamGen then
			return
		end

		if string.match(line, "^%d+;") then
			gotFirstFrame = true
			notifiedError = false
			lastError = nil
			lastFrameMs = noctalia.nowMs()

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

			local hideWhenIdle = boolCfg("hide_when_idle", true)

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
		else
			local trimmed = noctalia.string.trim(line)
			if trimmed ~= "" then
				lastError = trimmed
				noctalia.log("[cool-audio-visualizer][" .. method .. "] " .. trimmed)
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
		noctalia.notifyError("Cool Audio Visualizer", "No se pudo arrancar el proceso de cava")
	end
end

function update()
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
					"Cool Audio Visualizer",
					lastError or "cava no devolvió datos de audio"
				)
			end
			candidateIdx = 1
			startCava()
		end
		return
	end

	if gotFirstFrame and (now - lastFrameMs) >= STALL_TIMEOUT_MS then
		noctalia.log("[cool-audio-visualizer] Stream detenido, reiniciando cava...")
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
desktopWidget.render(buildUi())
desktopWidget.setWantsSecondTicks(true)

local dataDir, dirErr = noctalia.pluginDataDir()
if not dataDir then
	noctalia.notifyError("Cool Audio Visualizer", "Error pluginDataDir: " .. tostring(dirErr))
	return
end

noctalia.mkdirAll(dataDir)
configPath = dataDir .. "/cava.conf"
pidPath = dataDir .. "/cava.pid"
startCava()
