--[[--
The games server on this reader: the same pumpkin-games as on the Kindle with Palm OS (built from core/ by
koreader/build.sh, one file per processor in bin/). Phones on the same Wi-Fi open http://ADDRESS:PORT/ and play there;
this reader is the table.

  local Server = require("nbg_server")
  local srv = Server.new(plugin_dir, data_dir)
  srv:start()   -- true, or nil and why not
  srv:text()    -- the table file's text (nil when there is none yet)
  srv:post("/api/kstart", "game=talk&lang=en&deck=4")   -- the table's own requests, from 127.0.0.1
  srv:stop()
--]]--

local Server = {}
Server.__index = Server

Server.PORT = 8765

local function sh(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end

local function readFile(path, mode)
    local f = io.open(path, mode or "r")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return s
end

local function run(cmd)   -- os.execute: true when it went well (LuaJIT gives 0, Lua 5.2+ gives true)
    local r = os.execute(cmd)
    return r == true or r == 0
end

local function exists(path)
    local f = io.open(path, "r")
    if f then f:close() return true end
    return false
end

-- KOReader may give paths relative to where it runs (on a Kindle its data folder is "."): the start command changes
-- into the data folder, so every path has to be absolute
local function absolute(path)
    if path:sub(1, 1) == "/" then return path end
    local ok, lfs = pcall(require, "libs/libkoreader-lfs")
    local here = ok and lfs.currentdir and lfs.currentdir() or os.getenv("PWD")
    if not here then local p = io.popen("pwd"); here = p and p:read("*l"); if p then p:close() end end
    path = path:gsub("^%./", "")
    if path == "." or path == "" then return here end
    return (here or ".") .. "/" .. path
end
Server.absolute = absolute

--- plugin_dir: where bin/ is; data_dir: where the table file, the log and the pid go.
function Server.new(plugin_dir, data_dir, opts)
    opts = opts or {}
    plugin_dir, data_dir = absolute(plugin_dir), absolute(data_dir)
    local s = setmetatable({ dir = plugin_dir, data = data_dir, port = opts.port or Server.PORT, kindle = opts.kindle }, Server)
    s.table_path = data_dir .. "/table"
    s.pid_path = data_dir .. "/pid"
    s.log_path = data_dir .. "/log"
    s.radio_dir = data_dir .. "/radio"
    return s
end

--- The server for this processor (bin/pumpkin-games-arm, -arm64 or -x86_64), or nil.
function Server:binary()
    local p = io.popen("uname -m 2>/dev/null")
    local m = p and p:read("*l") or ""
    if p then p:close() end
    local arch = (m:match("^aarch64") or m:match("^arm64")) and "arm64" or m:match("^arm") and "arm" or (m:match("x86_64") or m:match("amd64")) and "x86_64" or nil
    if not arch then return nil, m end
    local bin = self.dir .. "/bin/pumpkin-games-" .. arch
    if not exists(bin) and arch == "arm64" then bin = self.dir .. "/bin/pumpkin-games-arm" end   -- a 64-bit reader often runs 32-bit programs too
    if not exists(bin) then return nil, m end
    return bin
end

function Server:pid()
    local pid = tonumber(readFile(self.pid_path) or "")
    if not pid then return nil end
    local cmd = readFile("/proc/" .. pid .. "/cmdline", "rb")
    if cmd and cmd:find("pumpkin-games", 1, true) then return pid end
    if not cmd and not exists("/proc/self") and run("kill -0 " .. pid .. " 2>/dev/null") then return pid end   -- no /proc (a Mac): ask the system
    return nil
end

function Server:running() return self:pid() ~= nil end

-- the Kindle's firewall drops incoming connections: a hole for the port while the table is on (as the SSH plugin does)
function Server:door(open)
    if not self.kindle then return end
    local p = self.port
    os.execute(string.format("while iptables -D INPUT -p tcp --dport %d -j ACCEPT 2>/dev/null; do :; done", p))
    os.execute(string.format("while iptables -D OUTPUT -p tcp --sport %d -j ACCEPT 2>/dev/null; do :; done", p))
    if open then
        os.execute(string.format("iptables -I INPUT -p tcp --dport %d -j ACCEPT 2>/dev/null", p))
        os.execute(string.format("iptables -I OUTPUT -p tcp --sport %d -j ACCEPT 2>/dev/null", p))
    end
end

--- Start the table. True, or nil and why not ("no-server": no program for this reader; "failed": it did not stay up).
function Server:start()
    if self:running() then return true end
    local bin, arch = self:binary()
    if not bin then return nil, "no-server", arch end
    os.execute("mkdir -p " .. sh(self.data))
    os.execute("chmod 755 " .. sh(bin) .. " 2>/dev/null")   -- a zip may lose the mode
    os.remove(self.table_path)
    -- words for Tilewords: one per line in words.txt next to the table file; without it every word counts
    local words = exists(self.data .. "/words.txt") and (" " .. sh(self.data .. "/words.txt")) or ""
    -- Backspin: the radio helper (radio/radio.sh) finds the songs; the server asks it through files in radio_dir
    local radio = ""
    if self:startRadio() then radio = " radio=" .. sh(self.radio_dir) end
    os.execute(string.format("cd %s && (%s %d%s%s out=%s > %s 2>&1 & echo $! > %s)",
        sh(self.data), sh(bin), self.port, words, radio, sh(self.table_path), sh(self.log_path), sh(self.pid_path)))
    self:door(true)
    self.started = os.time()
    for _ = 1, 10 do   -- a moment for it to come up (or to fail, a port in use)
        if exists(self.table_path) then return true end
        if not self:running() then break end   -- it ended at once (the port in use): say so now
        os.execute("sleep 0.1 2>/dev/null || sleep 1")
    end
    if self:running() then return true end
    self:door(false)
    self:stopRadio()
    return nil, "failed", readFile(self.log_path)
end

-- a Lua 5.1 for the radio helper's text work: KOReader's own luajit (next to reader.lua), else one on PATH
function Server:lua()
    for _, p in ipairs({ absolute("luajit"), absolute("../luajit") }) do if exists(p) then return p end end
    for _, n in ipairs({ "luajit", "lua5.1", "lua" }) do
        if run("command -v " .. n .. " >/dev/null 2>&1") then return n end
    end
end

function Server:radioPid()
    local f = io.open(self.radio_dir .. "/pid", "r")
    local pid = f and tonumber(f:read("*l") or "")
    if f then f:close() end
    if pid and exists("/proc/" .. pid) then return pid end
end

--- Start Backspin's radio helper, if the plugin has it and there is curl and a Lua. True when it runs.
function Server:startRadio()
    if self:radioPid() then return true end
    local script, lua = self.dir .. "/radio/radio.sh", self:lua()
    if not (exists(script) and lua and run("command -v curl >/dev/null 2>&1")) then return false end
    os.execute("mkdir -p " .. sh(self.radio_dir))
    -- in a session of its own (setsid, where there is one): it outlives a closed terminal and KOReader's own restarts
    local setsid = run("command -v setsid >/dev/null 2>&1") and "setsid " or ""
    os.execute(string.format("(TMPDIR=/tmp %ssh %s %s %s > /dev/null 2>&1 & echo $! > %s)",
        setsid, sh(script), sh(self.radio_dir), sh(lua), sh(self.radio_dir .. "/pid")))
    return self:radioPid() ~= nil
end

function Server:stopRadio()
    local pid = self:radioPid()
    if pid then os.execute("kill " .. pid .. " 2>/dev/null") end
    os.remove(self.radio_dir .. "/pid")
    os.execute("rm -f /tmp/backspin-*.mp3 2>/dev/null")   -- the recordings: they stay on no reader
end

function Server:stop()
    self:stopRadio()
    local pid = self:pid()
    if pid then os.execute("kill " .. pid .. " 2>/dev/null") end
    os.remove(self.pid_path)
    os.remove(self.table_path)
    self:door(false)
    self.started = nil
end

function Server:text() return readFile(self.table_path) end

--- This reader's own address on the current network (no packet is sent), or nil.
function Server.address()
    local ok, socket = pcall(require, "socket")
    if not ok then return nil end
    local ok2, ip = pcall(function()
        local s = socket.udp()
        s:setpeername("192.0.2.1", 9)   -- only picks the route
        local addr = s:getsockname()
        s:close()
        return addr
    end)
    if ok2 and ip and ip ~= "0.0.0.0" then return ip end
    return nil
end

--- The page the phones open, or nil without Wi-Fi.
function Server:url()
    local ip = Server.address()
    return ip and string.format("http://%s:%d/", ip, self.port) or nil
end

--- A request from the table itself (only 127.0.0.1 may). The answer's error text, or nil when it went through.
function Server:post(path, body)
    local http = require("socket.http")
    local ltn12 = require("ltn12")
    local out = {}
    local old = http.TIMEOUT
    http.TIMEOUT = 4
    local ok, _, code = pcall(http.request, {
        url = string.format("http://127.0.0.1:%d%s", self.port, path),
        method = "POST",
        headers = { ["Content-Type"] = "application/x-www-form-urlencoded", ["Content-Length"] = tostring(#body) },
        source = ltn12.source.string(body),
        sink = ltn12.sink.table(out),
    })
    http.TIMEOUT = old
    if not ok or code ~= 200 then return "the table does not answer" end
    local err = table.concat(out):match('"error":"(.-)"')
    return err
end

return Server
