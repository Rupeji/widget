--!strict

-- ── Estado del mando ─────────────────────────────────────────────────────────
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

local isVisible = true
local lastDeviceIndex = tonumber(noctalia.getConfig("device_index")) or 0

-- ── Script lector en Python (usa /dev/input/jsN del kernel Linux) ────────────
local READER_SCRIPT = [[
import glob
import json
import os
import struct
import sys
import time

JS_EVENT_BUTTON = 0x01
JS_EVENT_AXIS = 0x02
JS_EVENT_INIT = 0x80
EVENT_FORMAT = "IhBB"
EVENT_SIZE = struct.calcsize(EVENT_FORMAT)

BUTTON_NAMES = {
    0: "a",
    1: "b",
    2: "x",
    3: "y",
    4: "lb",
    5: "rb",
    6: "view",
    7: "menu",
    8: "xbox",
    9: "l3",
    10: "r3",
}


def find_device(preferred_index):
    preferred = f"/dev/input/js{preferred_index}"
    if os.path.exists(preferred):
        return preferred
    devices = sorted(glob.glob("/dev/input/js*"))
    return devices[0] if devices else None


def emit(st):
    sys.stdout.write(json.dumps(st, separators=(",", ":")) + "\n")
    sys.stdout.flush()


def new_state(connected, device=""):
    return {
        "connected": connected,
        "device": device,
        "buttons": {name: False for name in BUTTON_NAMES.values()},
        "lx": 0.0,
        "ly": 0.0,
        "rx": 0.0,
        "ry": 0.0,
        "lt": 0.0,
        "rt": 0.0,
        "dx": 0,
        "dy": 0,
    }


def main():
    preferred = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    emit(new_state(False))

    while True:
        dev_path = find_device(preferred)
        if not dev_path:
            time.sleep(1.0)
            continue

        try:
            fd = os.open(dev_path, os.O_RDONLY)
        except OSError:
            time.sleep(1.0)
            continue

        st = new_state(True, os.path.basename(dev_path))
        emit(st)

        try:
            while True:
                data = os.read(fd, EVENT_SIZE)
                if len(data) < EVENT_SIZE:
                    break
                _, value, ev_type, number = struct.unpack(EVENT_FORMAT, data)
                kind = ev_type & ~JS_EVENT_INIT
                dirty = False

                if kind == JS_EVENT_BUTTON:
                    name = BUTTON_NAMES.get(number)
                    if name is not None:
                        pressed = value != 0
                        if st["buttons"][name] != pressed:
                            st["buttons"][name] = pressed
                            dirty = True
                elif kind == JS_EVENT_AXIS:
                    if number == 0:
                        st["lx"] = round(max(-1.0, min(1.0, value / 32767.0)), 3)
                        dirty = True
                    elif number == 1:
                        st["ly"] = round(max(-1.0, min(1.0, value / 32767.0)), 3)
                        dirty = True
                    elif number == 2:
                        st["lt"] = round(max(0.0, min(1.0, (value + 32767) / 65534.0)), 3)
                        dirty = True
                    elif number == 3:
                        st["rx"] = round(max(-1.0, min(1.0, value / 32767.0)), 3)
                        dirty = True
                    elif number == 4:
                        st["ry"] = round(max(-1.0, min(1.0, value / 32767.0)), 3)
                        dirty = True
                    elif number == 5:
                        st["rt"] = round(max(0.0, min(1.0, (value + 32767) / 65534.0)), 3)
                        dirty = True
                    elif number == 6:
                        st["dx"] = -1 if value < -16000 else (1 if value > 16000 else 0)
                        dirty = True
                    elif number == 7:
                        st["dy"] = -1 if value < -16000 else (1 if value > 16000 else 0)
                        dirty = True

                if dirty:
                    emit(st)
        except OSError:
            pass
        finally:
            try:
                os.close(fd)
            except OSError:
                pass
            emit(new_state(False))
            time.sleep(0.5)


if __name__ == "__main__":
    main()
]]
-- ── Construcción de la interfaz ──────────────────────────────────────────────
local function buildUi(): UiNode
	local totalWidth = math.max(260, tonumber(noctalia.getConfig("width")) or 420)
	local s = totalWidth / 420.0
	local accent = tostring(noctalia.getConfig("color") or "primary")
	if accent == "" then
		accent = "primary"
	end

	local showBgCfg = noctalia.getConfig("show_background")
	local showBg = (showBgCfg == nil or showBgCfg == true)

	local function sz(v: number): number
		return math.max(1, math.floor(v * s + 0.5))
	end

	-- Barra analógica de gatillo (LT / RT)
	local function triggerWidget(key: string, label: string, val: number): UiNode
		local barW = sz(110)
		local barH = sz(12)
		local clamped = math.clamp(val, 0, 1)
		local fillW = math.floor(barW * clamped)
		local pct = math.floor(clamped * 100 + 0.5)

		local trackChildren: { UiNode } = {}
		if fillW > 0 then
			table.insert(trackChildren, ui.box({
				key = key .. "_fill",
				width = fillW,
				height = barH,
				fill = accent,
				radius = sz(4),
			}))
		end

		return ui.column({
			key = key,
			gap = sz(4),
		}, {
			ui.text({
				text = string.format("%s  %d%%", label, pct),
				size = math.max(10, sz(11)),
				color = clamped > 0.05 and accent or "onSurfaceVariant",
			}),
			ui.row({
				width = barW,
				height = barH,
				fill = "surfaceContainerHighest",
				radius = sz(4),
			}, trackChildren),
		})
	end

	-- Bumper (LB / RB)
	local function bumperWidget(key: string, label: string, active: boolean): UiNode
		return ui.box({
			key = key,
			width = sz(110),
			height = sz(24),
			fill = active and accent or "surfaceContainerHigh",
			radius = sz(6),
			padding = sz(4),
		}, {
			ui.text({
				text = label,
				size = math.max(10, sz(11)),
				weight = "bold",
				color = active and "onPrimary" or "onSurface",
			}),
		})
	end

	-- Botón circular (A, B, X, Y, View, Menu, Xbox)
	local function circleBtn(key: string, label: string, active: boolean, diameter: number): UiNode
		return ui.box({
			key = key,
			width = diameter,
			height = diameter,
			fill = active and accent or "surfaceContainerHigh",
			radius = math.floor(diameter / 2),
		}, {
			ui.row({
				width = diameter,
				height = diameter,
				justify = "center",
				align = "center",
			}, {
				ui.text({
					text = label,
					size = math.max(9, math.floor(diameter * 0.44)),
					weight = "bold",
					color = active and "onPrimary" or "onSurface",
				}),
			}),
		})
	end

	-- Stick analógico con punto móvil + L3/R3
	local function stickWidget(key: string, label: string, vx: number, vy: number, pressed: boolean): UiNode
		local boxSize = sz(74)
		local dotSize = sz(16)
		local travel = math.floor((boxSize - dotSize) * 0.42)
		local leftSpace = math.max(0, math.floor((boxSize - dotSize) / 2 + vx * travel))
		local topSpace = math.max(0, math.floor((boxSize - dotSize) / 2 + vy * travel))
		local moved = math.abs(vx) > 0.08 or math.abs(vy) > 0.08 or pressed

		return ui.column({
			key = key,
			gap = sz(4),
			align = "center",
		}, {
			ui.box({
				width = boxSize,
				height = boxSize,
				fill = pressed and "surfaceContainerHighest" or "surfaceContainerHigh",
				radius = math.floor(boxSize / 2),
			}, {
				ui.column({
					width = boxSize,
					height = boxSize,
				}, {
					ui.box({ height = topSpace }),
					ui.row({}, {
						ui.box({ width = leftSpace }),
						ui.box({
							width = dotSize,
							height = dotSize,
							fill = moved and accent or "onSurface",
							radius = math.floor(dotSize / 2),
						}),
					}),
				}),
			}),
			ui.text({
				text = pressed and (label .. " ●") or label,
				size = math.max(9, sz(10)),
				color = pressed and accent or "onSurfaceVariant",
			}),
		})
	end

	-- Cruceta (D-Pad)
	local function dpadWidget(): UiNode
		local cell = sz(22)
		local function cellBox(k: string, txt: string, active: boolean): UiNode
			return ui.box({
				key = k,
				width = cell,
				height = cell,
				fill = active and accent or "surfaceContainerHigh",
				radius = sz(4),
			}, {
				ui.row({
					width = cell,
					height = cell,
					justify = "center",
					align = "center",
				}, {
					ui.text({
						text = txt,
						size = math.max(9, sz(10)),
						weight = "bold",
						color = active and "onPrimary" or "onSurfaceVariant",
					}),
				}),
			})
		end

		return ui.column({
			key = "dpad",
			gap = sz(2),
		}, {
			ui.row({ gap = sz(2) }, {
				ui.box({ width = cell, height = cell }),
				cellBox("dp_u", "▲", state.dy < 0),
				ui.box({ width = cell, height = cell }),
			}),
			ui.row({ gap = sz(2) }, {
				cellBox("dp_l", "◀", state.dx < 0),
				ui.box({ width = cell, height = cell, fill = "surfaceContainerHighest", radius = sz(4) }),
				cellBox("dp_r", "▶", state.dx > 0),
			}),
			ui.row({ gap = sz(2) }, {
				ui.box({ width = cell, height = cell }),
				cellBox("dp_d", "▼", state.dy > 0),
				ui.box({ width = cell, height = cell }),
			}),
		})
	end

	-- Diamante de botones ABXY
	local function abxyWidget(): UiNode
		local btnD = sz(28)
		return ui.column({
			key = "abxy",
			gap = sz(2),
		}, {
			ui.row({ gap = sz(2) }, {
				ui.box({ width = btnD, height = btnD }),
				circleBtn("btn_y", "Y", state.buttons.y, btnD),
				ui.box({ width = btnD, height = btnD }),
			}),
			ui.row({ gap = sz(2) }, {
				circleBtn("btn_x", "X", state.buttons.x, btnD),
				ui.box({ width = btnD, height = btnD }),
				circleBtn("btn_b", "B", state.buttons.b, btnD),
			}),
			ui.row({ gap = sz(2) }, {
				ui.box({ width = btnD, height = btnD }),
				circleBtn("btn_a", "A", state.buttons.a, btnD),
				ui.box({ width = btnD, height = btnD }),
			}),
		})
	end

	local statusText = if state.connected
		then ("Xbox conectado (" .. state.device .. ")")
		else "Esperando mando Xbox..."

	return ui.box({
		width = totalWidth,
		padding = showBg and sz(16) or 0,
		fill = showBg and "surfaceContainer" or "transparent",
		radius = showBg and sz(16) or 0,
	}, {
		ui.column({
			gap = sz(12),
		}, {
			-- Cabecera de estado
			ui.row({
				gap = sz(8),
				align = "center",
			}, {
				ui.box({
					width = sz(8),
					height = sz(8),
					fill = state.connected and accent or "outline",
					radius = sz(4),
				}),
				ui.text({
					text = statusText,
					size = math.max(11, sz(12)),
					color = state.connected and "onSurface" or "onSurfaceVariant",
				}),
			}),

			-- Gatillos LT / Botón Xbox / Gatillo RT
			ui.row({
				gap = sz(16),
				align = "center",
			}, {
				triggerWidget("lt", "LT", state.lt),
				ui.spacer({ flexGrow = 1 }),
				circleBtn("btn_xbox", "X", state.buttons.xbox, sz(32)),
				ui.spacer({ flexGrow = 1 }),
				triggerWidget("rt", "RT", state.rt),
			}),

			-- Bumpers LB / View / Menu / RB
			ui.row({
				gap = sz(10),
				align = "center",
			}, {
				bumperWidget("lb", "LB", state.buttons.lb),
				ui.spacer({ flexGrow = 1 }),
				circleBtn("btn_view", "⧉", state.buttons.view, sz(24)),
				circleBtn("btn_menu", "☰", state.buttons.menu, sz(24)),
				ui.spacer({ flexGrow = 1 }),
				bumperWidget("rb", "RB", state.buttons.rb),
			}),

			-- Sticks, Cruceta y Botones ABXY
			ui.row({
				gap = sz(12),
				align = "center",
			}, {
				stickWidget("ls", "LS", state.lx, state.ly, state.buttons.l3),
				ui.spacer({ flexGrow = 1 }),
				dpadWidget(),
				ui.spacer({ flexGrow = 1 }),
				stickWidget("rs", "RS", state.rx, state.ry, state.buttons.r3),
				ui.spacer({ flexGrow = 1 }),
				abxyWidget(),
			}),
		}),
	})
end

-- ── Arranque y lectura en tiempo real ────────────────────────────────────────
desktopWidget.render(buildUi())

local dataDir, dirErr = noctalia.pluginDataDir()
if not dataDir then
	noctalia.notifyError("Xbox Tester", "Error pluginDataDir: " .. tostring(dirErr))
	return
end

local scriptPath = dataDir .. "/reader.py"

local function startReader()
	local devIdx = math.floor(tonumber(noctalia.getConfig("device_index")) or 0)
	lastDeviceIndex = devIdx

	local ok, writeErr = noctalia.writeFile(scriptPath, READER_SCRIPT)
	if not ok then
		noctalia.notifyError("Xbox Tester", "Error writeFile: " .. tostring(writeErr))
		return
	end

	local started = noctalia.runStream(string.format("python3 -u %q %d 2>&1", scriptPath, devIdx), function(line: string)
		local currentIdx = math.floor(tonumber(noctalia.getConfig("device_index")) or 0)
		if currentIdx ~= lastDeviceIndex then
			noctalia.runAsync({ "pkill", "-f", "xbox-tester/reader.py" })
			startReader()
			return
		end

		if string.sub(line, 1, 1) == "{" then
			local okJson, decoded = pcall(noctalia.jsonDecode, line)
			if not okJson then
				okJson, decoded = pcall(json.decode, line)
			end
			if okJson and type(decoded) == "table" then
				state.connected = decoded.connected == true
				state.device = tostring(decoded.device or "")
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

				local hideDisconnected = noctalia.getConfig("hide_when_disconnected") == true
				if hideDisconnected and not state.connected then
					if isVisible then
						isVisible = false
						desktopWidget.setVisible(false)
					end
					return
				elseif not isVisible then
					isVisible = true
					desktopWidget.setVisible(true)
				end

				desktopWidget.render(buildUi())
			end
		end
	end)

	if not started then
		noctalia.notifyError("Xbox Tester", "No se pudo arrancar reader.py")
	end
end

startReader()
