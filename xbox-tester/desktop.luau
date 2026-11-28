--!strict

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
	local s = width / 420.0
	local accent = resolveAccentColor(tostring(settings.get("accent_color") or "primary"))
	local showBg = settings.get("show_background") ~= false

	local function sz(v: number): number
		return math.max(1, math.floor(v * s + 0.5))
	end

	-- Barra de gatillo analógico (LT o RT)
	local function triggerBar(label: string, val: number)
		local barW = sz(88)
		local barH = sz(14)
		local fillW = math.floor(barW * math.max(0.0, math.min(1.0, val)))
		local children = {}
		if fillW > 0 then
			table.insert(
				children,
				ui.box({
					width = fillW,
					height = barH,
					radius = sz(4),
					background = accent,
				})
			)
		end
		return ui.column({
			gap = sz(3),
			children = {
				ui.text({
					text = string.format("%s  %d%%", label, math.floor(val * 100 + 0.5)),
					size = math.max(9, sz(10)),
					color = val > 0.05 and accent or "onSurfaceVariant",
				}),
				ui.box({
					width = barW,
					height = barH,
					radius = sz(4),
					background = "surfaceContainerHighest",
					borderWidth = 1,
					borderColor = val > 0.05 and accent or "outlineVariant",
					children = children,
				}),
			},
		})
	end

	-- Botón Bumper (LB / RB)
	local function bumperBtn(label: string, active: boolean)
		return ui.box({
			width = sz(88),
			height = sz(22),
			radius = sz(6),
			background = active and accent or "surfaceContainerHigh",
			borderWidth = 1,
			borderColor = active and accent or "outlineVariant",
			padding = sz(2),
			children = {
				ui.text({
					text = label,
					size = math.max(10, sz(11)),
					weight = "bold",
					color = active and "onPrimary" or "onSurface",
				}),
			},
		})
	end

	-- Botón redondo (A, B, X, Y, View, Menu, Xbox)
	local function circleBtn(label: string, active: boolean, diameter: number)
		return ui.box({
			width = diameter,
			height = diameter,
			radius = math.floor(diameter / 2),
			background = active and accent or "surfaceContainerHigh",
			borderWidth = 1,
			borderColor = active and accent or "outline",
			children = {
				ui.row({
					width = diameter,
					height = diameter,
					justify = "center",
					align = "center",
					children = {
						ui.text({
							text = label,
							size = math.max(9, math.floor(diameter * 0.44)),
							weight = "bold",
							color = active and "onPrimary" or "onSurface",
						}),
					},
				}),
			},
		})
	end

	-- Stick analógico con indicador móvil
	local function stickWidget(label: string, vx: number, vy: number, pressed: boolean)
		local boxSize = sz(74)
		local dotSize = sz(16)
		local travel = math.floor((boxSize - dotSize) * 0.42)
		local padLeft = math.floor((boxSize - dotSize) / 2 + vx * travel)
		local padTop = math.floor((boxSize - dotSize) / 2 + vy * travel)
		local moved = math.abs(vx) > 0.08 or math.abs(vy) > 0.08 or pressed

		return ui.column({
			gap = sz(4),
			align = "center",
			children = {
				ui.box({
					width = boxSize,
					height = boxSize,
					radius = math.floor(boxSize / 2),
					background = "surfaceContainerHigh",
					borderWidth = pressed and 2 or 1,
					borderColor = pressed and accent or "outline",
					padding = { left = math.max(0, padLeft), top = math.max(0, padTop) },
					children = {
						ui.box({
							width = dotSize,
							height = dotSize,
							radius = math.floor(dotSize / 2),
							background = moved and accent or "onSurface",
						}),
					},
				}),
				ui.text({
					text = pressed and (label .. " (CLICK)") or label,
					size = math.max(9, sz(10)),
					color = pressed and accent or "onSurfaceVariant",
				}),
			},
		})
	end

	-- Cruceta D-Pad
	local function dpadWidget()
		local cell = sz(22)
		local function cellBox(txt: string, active: boolean)
			return ui.box({
				width = cell,
				height = cell,
				radius = sz(4),
				background = active and accent or "surfaceContainerHigh",
				borderWidth = 1,
				borderColor = active and accent or "outlineVariant",
				children = {
					ui.row({
						width = cell,
						height = cell,
						justify = "center",
						align = "center",
						children = {
							ui.text({
								text = txt,
								size = math.max(9, sz(10)),
								weight = "bold",
								color = active and "onPrimary" or "onSurfaceVariant",
							}),
						},
					}),
				},
			})
		end

		local empty = ui.box({ width = cell, height = cell })

		return ui.column({
			gap = sz(2),
			children = {
				ui.row({ gap = sz(2), children = { empty, cellBox("▲", state.dy < 0), empty } }),
				ui.row({
					gap = sz(2),
					children = {
						cellBox("◀", state.dx < 0),
						ui.box({
							width = cell,
							height = cell,
							radius = sz(4),
							background = "surfaceContainerHighest",
						}),
						cellBox("▶", state.dx > 0),
					},
				}),
				ui.row({ gap = sz(2), children = { empty, cellBox("▼", state.dy > 0), empty } }),
			},
		})
	end

	-- Diamante de botones ABXY
	local function abxyWidget()
		local btnD = sz(28)
		local spacer = ui.box({ width = btnD, height = btnD })
		return ui.column({
			gap = sz(2),
			children = {
				ui.row({ gap = sz(2), children = { spacer, circleBtn("Y", state.buttons.y, btnD), spacer } }),
				ui.row({
					gap = sz(2),
					children = {
						circleBtn("X", state.buttons.x, btnD),
						spacer,
						circleBtn("B", state.buttons.b, btnD),
					},
				}),
				ui.row({ gap = sz(2), children = { spacer, circleBtn("A", state.buttons.a, btnD), spacer } }),
			},
		})
	end

	local statusText = state.connected and ("Xbox conectado (" .. state.device .. ")") or "Esperando mando Xbox..."

	return ui.box({
		padding = showBg and sz(16) or 0,
		radius = showBg and sz(16) or 0,
		background = showBg and "surfaceContainer" or "transparent",
		borderWidth = showBg and 1 or 0,
		borderColor = showBg and "outlineVariant" or "transparent",
		children = {
			ui.column({
				gap = sz(12),
				children = {
					-- Cabecera de estado
					ui.row({
						gap = sz(8),
						align = "center",
						children = {
							ui.box({
								width = sz(8),
								height = sz(8),
								radius = sz(4),
								background = state.connected and accent or "outline",
							}),
							ui.text({
								text = statusText,
								size = math.max(11, sz(12)),
								weight = "medium",
								color = state.connected and "onSurface" or "onSurfaceVariant",
							}),
						},
					}),

					-- Fila superior: Gatillos LT / RT + Botón Xbox
					ui.row({
						gap = sz(20),
						align = "center",
						children = {
							triggerBar("LT", state.lt),
							circleBtn("X", state.buttons.xbox, sz(32)),
							triggerBar("RT", state.rt),
						},
					}),

					-- Fila de Bumpers: LB + View / Menu + RB
					ui.row({
						gap = sz(12),
						align = "center",
						children = {
							bumperBtn("LB", state.buttons.lb),
							circleBtn("⧉", state.buttons.view, sz(24)),
							circleBtn("☰", state.buttons.menu, sz(24)),
							bumperBtn("RB", state.buttons.rb),
						},
					}),

					-- Zona principal: Stick Izquierdo | Cruceta | Stick Derecho | ABXY
					ui.row({
						gap = sz(18),
						align = "center",
						children = {
							stickWidget("LS", state.lx, state.ly, state.buttons.l3),
							dpadWidget(),
							stickWidget("RS", state.rx, state.ry, state.buttons.r3),
							abxyWidget(),
						},
					}),
				},
			}),
		},
	})
end
