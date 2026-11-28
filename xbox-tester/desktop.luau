--!strict

local state = {
	connected = false,
	device = "",
	lastPressed = "Ninguno",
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
	lt = 0.0,
	rt = 0.0,
	dx = 0,
	dy = 0,
}

local procHandle: any = nil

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
				state.device = tostring(decoded.device or "")
				if type(decoded.buttons) == "table" then
					for k, _ in pairs(state.buttons) do
						local now = decoded.buttons[k] == true
						if now and not state.buttons[k] then
							state.lastPressed = string.upper(k)
						end
						state.buttons[k] = now
					end
				end
				state.lt = tonumber(decoded.lt) or 0.0
				state.rt = tonumber(decoded.rt) or 0.0
				state.dx = tonumber(decoded.dx) or 0
				state.dy = tonumber(decoded.dy) or 0
				if state.lt > 0.2 then
					state.lastPressed = "LT (" .. tostring(math.floor(state.lt * 100)) .. "%)"
				elseif state.rt > 0.2 then
					state.lastPressed = "RT (" .. tostring(math.floor(state.rt * 100)) .. "%)"
				elseif state.dy < 0 then
					state.lastPressed = "UP"
				elseif state.dy > 0 then
					state.lastPressed = "DOWN"
				elseif state.dx < 0 then
					state.lastPressed = "LEFT"
				elseif state.dx > 0 then
					state.lastPressed = "RIGHT"
				end
			end
		end,
	})
end

function init()
	local idx = tonumber(settings.get("device_index")) or 0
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

local function pill(label: string, active: boolean)
	return ui.box({
		padding = 8,
		radius = 8,
		background = active and "primary" or "surfaceContainerHighest",
		children = {
			ui.text({
				text = label,
				size = 13,
				color = active and "onPrimary" or "onSurface",
			}),
		},
	})
end

function render()
	local status = state.connected and ("Conectado: " .. state.device) or "Esperando mando Xbox..."

	return ui.box({
		padding = 14,
		radius = 12,
		background = "surfaceContainer",
		children = {
			ui.column({
				gap = 10,
				children = {
					ui.text({
						text = status,
						size = 13,
						color = state.connected and "primary" or "onSurfaceVariant",
					}),
					ui.text({
						text = "Último botón: " .. state.lastPressed,
						size = 15,
						color = "onSurface",
					}),
					ui.row({
						gap = 6,
						children = {
							pill("A", state.buttons.a),
							pill("B", state.buttons.b),
							pill("X", state.buttons.x),
							pill("Y", state.buttons.y),
							pill("LB", state.buttons.lb),
							pill("RB", state.buttons.rb),
						},
					}),
					ui.row({
						gap = 6,
						children = {
							pill("VIEW", state.buttons.view),
							pill("MENU", state.buttons.menu),
							pill("XBOX", state.buttons.xbox),
							pill("L3", state.buttons.l3),
							pill("R3", state.buttons.r3),
						},
					}),
				},
			}),
		},
	})
end
