--!nonstrict

local last_line = 0
local last_restart = 0
local RESTART_AFTER = 15

local function shell_quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function daemon_path()
  local dir = noctalia.pluginDir()
  if not dir then
    return nil
  end
  return dir .. "/code/xbox_daemon.py"
end

local function on_line(line)
  if line == nil or line == "" then
    return
  end
  last_line = os.time()
  local decoded = noctalia.json.decode(line)
  if type(decoded) == "table" then
    noctalia.state.set("xbox", decoded)
  end
end

local function start_stream()
  last_line = os.time()
  local path = daemon_path()
  if not path or not noctalia.fileExists(path) then
    return false
  end
  local idx = math.floor(tonumber(noctalia.getConfig("device_index")) or 0)
  return noctalia.runStream(
    "python3 -u " .. shell_quote(path) .. " " .. tostring(idx),
    on_line
  )
end

function update()
  if last_line > 0 and os.time() - last_line > RESTART_AFTER then
    local now = os.time()
    if now - last_restart >= RESTART_AFTER then
      last_restart = now
      start_stream()
    end
  end
end

noctalia.setUpdateInterval(3000)
noctalia.runAsync({ "pkill", "-f", "xbox_daemon.py" })
start_stream()
