--!strict

local state = {
	connected = false,
	a = false, b = false, x = false, y = false,
	lb = false, rb = false, view = false, menu = false,
	xbox = false, l3 = false, r3 = false,
	lx = 0.0, ly = 0.0, rx = 0.0, ry = 0.0,
	lt = 0.0, rt = 0.0, dx = 0, dy = 0,
}

local READER_SCRIPT = [[
import glob, os, struct, sys, time

EVENT_FORMAT = "IhBB"
EVENT_SIZE = struct.calcsize(EVENT_FORMAT)
st = [0]*11 + [0.0]*6 + [0, 0]

def find_dev(idx):
    p = f"/dev/input/js{idx}"
    if os.path.exists(p): return p
    devs = sorted(glob.glob("/dev/input/js*"))
    return devs.pop(0) if devs else None

def emit(conn):
    vals = [str(int(conn))] + [str(v) for v in st]
    sys.stdout.write("XB:" + ";".join(vals) + "\n")
    sys.stdout.flush()

pref = int(sys.argv.pop(1)) if len(sys.argv) > 1 else 0
emit(False)

while True:
    dev = find_dev(pref)
    if not dev:
        time.sleep(1.0)
        continue
    try:
        fd = os.open(dev, os.O_RDONLY)
    except OSError:
        time.sleep(1.0)
        continue
    emit(True)
    try:
        while True:
            data = os.read(fd, EVENT_SIZE)
            if len(data) < EVENT_SIZE: break
            _, val, etype, num = struct.unpack(EVENT_FORMAT, data)
            kind = etype & ~0x80
            if kind == 1 and 0 <= num <= 10:
                st[num] = 1 if val != 0 else 0
                emit(True)
            elif kind == 2:
                if num == 0: st[11] = round(max(-1.0, min(1.0, val / 32767.0)), 3)
                elif num == 1: st[12] = round(max(-1.0, min(1.0, val / 32767.0)), 3)
                elif num == 2: st[13] = round(max(0.0, min(1.0, (val + 32767) / 65534.0)), 3)
                elif num == 3: st[14] = round(max(-1.0, min(1.0, val / 32767.0)), 3)
                elif num == 4: st[15] = round(max(-1.0, min(1.0, val / 32767.0)), 3)
                elif num == 5: st[16] = round(max(0.0, min(1.0, (val + 32767) / 65534.0)), 3)
                elif num == 6: st[17] = -1 if val < -16000 else (1 if val > 16000 else 0)
                elif num == 7: st[18] = -1 if val < -16000 else (1 if val > 16000 else 0)
                emit(True)
    except OSError:
        pass
    finally:
        try: os.close(fd)
        except OSError: pass
        st = [0]*11 + [0.0]*6 + [0, 0]
        emit(False)
        time.sleep(0.5)
]]

local function buildUi(): UiNode
	local totalWidth = math.max(260, tonumber(noctalia.getConfig("width")) or 420)
	local s = totalWidth / 420.0
	local accent = tostring(noctalia.getConfig("color") or "primary")
	if accent == "" then accent = "primary" end

	local function sz(v: number): number
		return math.max(1, math.floor(v * s + 0.5))
	end

	local function btnBox(key: string, w: number, h: number, r: number, active: boolean): UiNode
		return ui.box({
			key = key,
			width = w,
			height = h,
			radius = r,
			fill = active and accent or "surfaceContainerHighest",
		})
	end

	local function trigBar(key: string, val: number): UiNode
		local w = sz(110)
		local h = sz(12)
		local fw = math.floor(w * math.clamp(val, 0, 1))
		local inner: { UiNode } = {}
		if fw > 0 then
			table.insert(inner, ui.box({ key = key .. "_f", width = fw, height = h, radius = sz(4), fill = accent }))
		end
		table.insert(inner, ui.spacer({ flexGrow = 1 }))
		return ui.row({ key = key, width = w, height = h, radius = sz(4), fill = "surfaceContainerHighest" }, inner)
	end

	local function stickPad(key: string, vx: number, vy: number, pressed: boolean): UiNode
		local boxS = sz(72)
		local dotS = sz(16)
		local travel = math.floor((boxS - dotS) * 0.42)
		local leftS = math.max(0, math.floor((boxS - dotS) / 2 + vx * travel))
		local topS = math.max(0, math.floor((boxS - dotS) / 2 + vy * travel))
		local active = math.abs(vx) > 0.08 or math.abs(vy) > 0.08 or pressed

		return ui.box({
			key = key,
			width = boxS,
			height = boxS,
			radius = math.floor(boxS / 2),
			fill = pressed and "secondaryContainer" or "surfaceContainerHighest",
		}, {
			ui.column({ width = boxS, height = boxS }, {
				ui.box({ height = topS }),
				ui.row({}, {
					ui.box({ width = leftS }),
					ui.box({
						width = dotS,
						height = dotS,
						radius = math.floor(dotS / 2),
						fill = active and accent or "onSurface",
					}),
				}),
			}),
		})
	end

	local cell = sz(20)
	local bD = sz(26)
	local bR = math.floor(bD / 2)

	return ui.box({
		width = totalWidth,
		padding = sz(16),
		radius = sz(16),
		fill = "surfaceContainer",
	}, {
		ui.column({ gap = sz(12) }, {
			-- Estado conexión (barra superior fina)
			ui.box({
				width = sz(40),
				height = sz(6),
				radius = sz(3),
				fill = state.connected and accent or "outline",
			}),
			-- Gatillos LT / Xbox / RT
			ui.row({ gap = sz(12) }, {
				trigBar("lt", state.lt),
				ui.spacer({ flexGrow = 1 }),
				btnBox("xb", sz(30), sz(30), sz(15), state.xbox),
				ui.spacer({ flexGrow = 1 }),
				trigBar("rt", state.rt),
			}),
			-- Bumpers LB / View / Menu / RB
			ui.row({ gap = sz(10) }, {
				btnBox("lb", sz(110), sz(20), sz(6), state.lb),
				ui.spacer({ flexGrow = 1 }),
				btnBox("vw", sz(22), sz(22), sz(11), state.view),
				btnBox("mn", sz(22), sz(22), sz(11), state.menu),
				ui.spacer({ flexGrow = 1 }),
				btnBox("rb", sz(110), sz(20), sz(6), state.rb),
			}),
			-- Sticks + Cruceta + ABXY
			ui.row({ gap = sz(10) }, {
				stickPad("ls", state.lx, state.ly, state.l3),
				ui.spacer({ flexGrow = 1 }),
				ui.column({ gap = sz(2) }, {
					ui.row({ gap = sz(2) }, { ui.box({ width = cell, height = cell }), btnBox("du", cell, cell, sz(4), state.dy < 0), ui.box({ width = cell, height = cell }) }),
					ui.row({ gap = sz(2) }, { btnBox("dl", cell, cell, sz(4), state.dx < 0), btnBox("dc", cell, cell, sz(4), false), btnBox("dr", cell, cell, sz(4), state.dx > 0) }),
					ui.row({ gap = sz(2) }, { ui.box({ width = cell, height = cell }), btnBox("dd", cell, cell, sz(4), state.dy > 0), ui.box({ width = cell, height = cell }) }),
				}),
				ui.spacer({ flexGrow = 1 }),
				stickPad("rs", state.rx, state.ry, state.r3),
				ui.spacer({ flexGrow = 1 }),
				ui.column({ gap = sz(2) }, {
					ui.row({ gap = sz(2) }, { ui.box({ width = bD, height = bD }), btnBox("by", bD, bD, bR, state.y), ui.box({ width = bD, height = bD }) }),
					ui.row({ gap = sz(2) }, { btnBox("bx", bD, bD, bR, state.x), ui.box({ width = bD, height = bD }), btnBox("bb", bD, bD, bR, state.b) }),
					ui.row({ gap = sz(2) }, { ui.box({ width = bD, height = bD }), btnBox("ba", bD, bD, bR, state.a), ui.box({ width = bD, height = bD }) }),
				}),
			}),
		}),
	})
end

desktopWidget.render(buildUi())

local dataDir = noctalia.pluginDataDir()
if dataDir then
	local scriptPath = dataDir .. "/reader.py"
	local devIdx = math.floor(tonumber(noctalia.getConfig("device_index")) or 0)
	noctalia.writeFile(scriptPath, READER_SCRIPT)
	noctalia.runStream(string.format("python3 -u %q %d 2>&1", scriptPath, devIdx), function(line: string)
		if string.sub(line, 1, 3) == "XB:" then
			local parts: { string } = {}
			for p in string.gmatch(string.sub(line, 4), "([^;]+)") do
				table.insert(parts, p)
			end
			if #parts >= 20 then
				state.connected = parts[1] == "1"
				state.a = parts[2] == "1"
				state.b = parts[3] == "1"
				state.x = parts[4] == "1"
				state.y = parts[5] == "1"
				state.lb = parts[6] == "1"
				state.rb = parts[7] == "1"
				state.view = parts[8] == "1"
				state.menu = parts[9] == "1"
				state.xbox = parts[10] == "1"
				state.l3 = parts[11] == "1"
				state.r3 = parts[12] == "1"
				state.lx = tonumber(parts[13]) or 0.0
				state.ly = tonumber(parts[14]) or 0.0
				state.rx = tonumber(parts[15]) or 0.0
				state.ry = tonumber(parts[16]) or 0.0
				state.lt = tonumber(parts[17]) or 0.0
				state.rt = tonumber(parts[18]) or 0.0
				state.dx = tonumber(parts[19]) or 0
				state.dy = tonumber(parts[20]) or 0
				desktopWidget.render(buildUi())
			end
		end
	end)
end
