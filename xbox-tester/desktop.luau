--!strict

local VIEWBOX_W = 160.0
local VIEWBOX_H = 115.0

local state = {
	connected = false,
	device = "",
	buttons = {
		a = false,
		b = false,
		x = false,
		y = false,
		lb = false,
		rb = false,
		view = false,
		menu = false,
		xbox = false,
		l3 = false,
		r3 = false,
	},
	lx = 0.0,
	ly = 0.0,
	rx = 0.0,
	ry = 0.0,
	lt = 0.0,
	rt = 0.0,
	dx = 0,
	dy = 0,
}

local procHandle: any = nil
local currentDeviceIndex: number = -1

local function resolveAccentColor(raw: string): string
	if raw == "" then
		return "primary"
	end
	return raw
end

local function startReader(deviceIndex: number)
	if procHandle ~= nil then
		pcall(function()
			procHandle:kill()
		end)
		procHandle = nil
	end

	local scriptPath = plugin.path .. "/reader.py"
	procHandle = process.spawn({ "python3", "-u", scriptPath, tostring(deviceIndex) }, {
		onStdout = function(line: string)
			local ok, decoded = pcall(json.decode, line)
			if ok and type(decoded) == "table" then
				state.connected = decoded.connected == true
				state.device = decoded.device or ""
				if type(decoded.buttons) == "table" then
					for k, _ in pairs(state.buttons) do
						state.buttons[k] = decoded.buttons[k] == true
					end
				end
				state.lx = tonumber(decoded.lx) or 0.0
				state.ly = tonumber(decoded.ly) or 0.0
				state.rx = tonumber(decoded.rx) or 0.0
				state.ry = tonumber(decoded.ry) or 0.0
				state.lt = tonumber(decoded.lt) or 0.0
				state.rt = tonumber(decoded.rt) or 0.0
				state.dx = tonumber(decoded.dx) or 0
				state.dy = tonumber(decoded.dy) or 0
			end
		end,
	})
end

function init()
	local idx = tonumber(settings.get("device_index")) or 0
	currentDeviceIndex = idx
	startReader(idx)
end

function cleanup()
	if procHandle ~= nil then
		pcall(function()
			procHandle:kill()
		end)
		procHandle = nil
	end
end

function render()
	local idx = tonumber(settings.get("device_index")) or 0
	if idx ~= currentDeviceIndex then
		currentDeviceIndex = idx
		startReader(idx)
	end

	local hideDisconnected = settings.get("hide_disconnected") == true
	if hideDisconnected and not state.connected then
		return nil
	end

	local width = tonumber(settings.get("width")) or 420
	local scale = width / VIEWBOX_W
	local height = math.floor(VIEWBOX_H * scale)
	local accent = resolveAccentColor(tostring(settings.get("accent_color") or "primary"))
	local showBg = settings.get("show_background") ~= false

	local function px(vx: number): number
		return math.floor(vx * scale + 0.5)
	end

	local function py(vy: number): number
		return math.floor(vy * scale + 0.5)
	end

	local overlays = {}

	-- SVG base del mando (con prefijo file:// para QML/Noctalia)
	table.insert(
		overlays,
		ui.image({
			path = "file://" .. plugin.path .. "/assets/xbox_controller.svg",
			width = width,
			height = height,
			x = 0,
			y = 0,
		})
	)

	-- Gatillos analógicos LT / RT (marco base + relleno proporcional)
	for _, trig in ipairs({
		{ x = 28, y = 4, w = 26, h = 8, val = state.lt },
		{ x = 106, y = 4, w = 26, h = 8, val = state.rt },
	}) do
		table.insert(
			overlays,
			ui.box({
				x = px(trig.x),
				y = py(trig.y),
				width = px(trig.w),
				height = py(trig.h),
				radius = px(2.5),
				borderWidth = 1,
				borderColor = "outlineVariant",
			})
		)
		if trig.val > 0.02 then
			local fillW = math.max(px(2), px(trig.w) * trig.val)
			table.insert(
				overlays,
				ui.box({
					x = px(trig.x),
					y = py(trig.y),
					width = fillW,
					height = py(trig.h),
					radius = px(2.5),
					background = accent,
				})
			)
		end
	end

	-- Bumpers LB / RB
	table.insert(
		overlays,
		ui.box({
			x = px(25),
			y = py(14),
			width = px(32),
			height = py(6),
			radius = px(3),
			background = state.buttons.lb and accent or "transparent",
			borderWidth = 1,
			borderColor = state.buttons.lb and accent or "outlineVariant",
		})
	)
	table.insert(
		overlays,
		ui.box({
			x = px(103),
			y = py(14),
			width = px(32),
			height = py(6),
			radius = px(3),
			background = state.buttons.rb and accent or "transparent",
			borderWidth = 1,
			borderColor = state.buttons.rb and accent or "outlineVariant",
		})
	)

	-- Botón Xbox, View y Menu
	local systemButtons = {
		{ active = state.buttons.xbox, cx = 80, cy = 26, r = 5.5 },
		{ active = state.buttons.view, cx = 66, cy = 39, r = 3.2 },
		{ active = state.buttons.menu, cx = 94, cy = 39, r = 3.2 },
	}
	for _, btn in ipairs(systemButtons) do
		table.insert(
			overlays,
			ui.box({
				x = px(btn.cx - btn.r),
				y = py(btn.cy - btn.r),
				width = px(btn.r * 2),
				height = py(btn.r * 2),
				radius = px(btn.r),
				background = btn.active and accent or "transparent",
				borderWidth = 1,
				borderColor = btn.active and accent or "outlineVariant",
			})
		)
	end

	-- Cruceta (D-Pad)
	local dpadDirs = {
		{ active = state.dy < 0, cx = 59, cy = 54.5 },
		{ active = state.dy > 0, cx = 59, cy = 65.5 },
		{ active = state.dx < 0, cx = 53.5, cy = 60 },
		{ active = state.dx > 0, cx = 64.5, cy = 60 },
	}
	for _, dp in ipairs(dpadDirs) do
		table.insert(
			overlays,
			ui.box({
				x = px(dp.cx - 2.3),
				y = py(dp.cy - 2.3),
				width = px(4.6),
				height = py(4.6),
				radius = px(1.2),
				background = dp.active and accent or "transparent",
				borderWidth = 1,
				borderColor = dp.active and accent or "outlineVariant",
			})
		)
	end

	-- Botones frontales Y, X, B, A
	local faceButtons = {
		{ active = state.buttons.y, cx = 118, cy = 29, label = "Y" },
		{ active = state.buttons.x, cx = 108.5, cy = 38.5, label = "X" },
		{ active = state.buttons.b, cx = 127.5, cy = 38.5, label = "B" },
		{ active = state.buttons.a, cx = 118, cy = 48, label = "A" },
	}
	for _, fb in ipairs(faceButtons) do
		local r = 4.6
		table.insert(
			overlays,
			ui.box({
				x = px(fb.cx - r),
				y = py(fb.cy - r),
				width = px(r * 2),
				height = py(r * 2),
				radius = px(r),
				background = fb.active and accent or "transparent",
				borderWidth = 1,
				borderColor = fb.active and accent or "outline",
			})
		)
		table.insert(
			overlays,
			ui.text({
				text = fb.label,
				x = px(fb.cx - 2.4),
				y = py(fb.cy - 3.1),
				size = math.max(9, math.floor(4.5 * scale)),
				weight = "bold",
				color = fb.active and "onPrimary" or "onSurface",
			})
		)
	end

	-- Joysticks analógicos (LS / RS) + pulsación L3 / R3
	local sticks = {
		{ cx = 43, cy = 39, x = state.lx, y = state.ly, pressed = state.buttons.l3 },
		{ cx = 99, cy = 60, x = state.rx, y = state.ry, pressed = state.buttons.r3 },
	}
	for _, st in ipairs(sticks) do
		local ringR = 11.5
		table.insert(
			overlays,
			ui.box({
				x = px(st.cx - ringR),
				y = py(st.cy - ringR),
				width = px(ringR * 2),
				height = py(ringR * 2),
				radius = px(ringR),
				borderWidth = st.pressed and 2 or 1,
				borderColor = st.pressed and accent or "outline",
			})
		)
		local maxOffset = 6.2
		local dotR = 2.8
		local dotX = st.cx + st.x * maxOffset
		local dotY = st.cy + st.y * maxOffset
		table.insert(
			overlays,
			ui.box({
				x = px(dotX - dotR),
				y = py(dotY - dotR),
				width = px(dotR * 2),
				height = py(dotR * 2),
				radius = px(dotR),
				background = (math.abs(st.x) > 0.08 or math.abs(st.y) > 0.08 or st.pressed) and accent or "onSurface",
			})
		)
	end

	local statusText = state.connected and ("Xbox conectado (" .. state.device .. ")") or "Esperando mando Xbox..."

	return ui.box({
		padding = showBg and 14 or 0,
		radius = showBg and 14 or 0,
		background = showBg and "surfaceContainer" or "transparent",
		borderWidth = showBg and 1 or 0,
		borderColor = showBg and "outlineVariant" or "transparent",
		children = {
			ui.column({
				gap = 6,
				children = {
					ui.row({
						gap = 8,
						children = {
							ui.box({
								width = 8,
								height = 8,
								radius = 4,
								background = state.connected and accent or "outline",
							}),
							ui.text({
								text = statusText,
								size = 12,
								color = state.connected and "onSurface" or "onSurfaceVariant",
							}),
						},
					}),
					ui.box({
						width = width,
						height = height,
						children = overlays,
					}),
				},
			}),
		},
	})
end
