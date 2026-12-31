-- A KOReader user patch for koreader/emu/shots.sh: opens NoBoredGames, goes through its screens (three phones join
-- the table by curl) and saves a picture of each in $NBG_SHOTS, then quits. Not part of the plugin.
local UIManager = require("ui/uimanager")
local Device = require("device")
local logger = require("logger")

local dir = os.getenv("NBG_SHOTS")
if not dir then return end

UIManager:scheduleIn(2, function()
    local I18n = require("nbg_i18n")
    if os.getenv("NBG_LANG") == "de" then I18n.forced = 2 end
    local Server = require("nbg_server")
    local Screen = require("nbg_screen")
    local plugin = "/opt/lib/koreader/plugins/noboredgames.koplugin"
    local srv = Server.new(plugin, os.getenv("HOME") .. "/nbg")
    local s = Screen:new{ server = srv }
    UIManager:show(s)
    local steps, n = {}, 0
    local function step(name, f) table.insert(steps, { name, f }) end
    local function curl(path, body)
        local p = io.popen(string.format("curl -s -m 3 -d '%s' http://127.0.0.1:8765%s", body, path))
        local out = p:read("*a"); p:close()
        return out
    end
    local ids = {}
    local function join(name)
        local out = curl("/api/join", "name=" .. name .. "&dev=" .. name)
        ids[name] = out:match('"id":"(.-)"')
    end
    local function phone(name, path, body) return curl(path, "id=" .. (ids[name] or "") .. "&" .. body) end

    step("home", function() end)
    step("solo-list", function() s:go("sololist") end)
    step("solo-talk", function() s:pickSolo("talk"); s:chooseLanguage(I18n.lang()) end)
    step("solo-likely", function() s:pickSolo("likely"); s:chooseLanguage(1) end)
    step("solo-rather", function() s:pickSolo("rather"); s:chooseLanguage(2) end)
    step("solo-spy-count", function() s:pickSolo("spy"); s:chooseLanguage(I18n.lang()) end)
    step("solo-spy-pass", function() s.solo:deal(); s:render() end)
    step("solo-spy-look", function() s.solo:look(); s:render() end)
    step("solo-spy-talk", function() for _ = 1, s.solo.players do s.solo:hide() end; s:render() end)
    step("solo-spy-who", function() s.solo:reveal(); s:render() end)
    step("solo-bingo", function()
        s:pickSolo("bingo"); s:chooseLanguage(I18n.lang())
        local b = s.solo
        for _ = 1, 9 do b:draw() end
        local k = 0
        for i = 1, 16 do if k < 3 and b:isDrawn(b.card[i]) then b:tap(i); k = k + 1 end end
        s:render()
    end)
    step("solo-fourrow", function()
        s:pickSolo("fourrow")
        for _, c in ipairs({ 1, 1, 2, 2, 3, 3 }) do s.solo:drop(c) end
        s:render()
    end)
    step("solo-fourrow-won", function() s.solo:drop(4); s:render() end)
    step("lang", function() s:go("sololist"); s:pickSolo("likely") end)
    step("table-empty", function() s:startTable() end)
    step("table-people", function()
        join("Ana"); join("Ben"); join("Cleo")
        phone("Ben", "/api/like", "game=bingo"); phone("Cleo", "/api/like", "game=bingo"); phone("Ana", "/api/like", "game=chess")
    end)
    step("table-bingo-kind", function() s:pickGame("bingo"); s.bkind = 1; s:render() end)
    step("game-bingo-year", function() s:chooseLanguage(I18n.lang()) end)
    step("game-bingo-next", function() s:post("/api/knext", ""); s:post("/api/knext", "") end)
    -- Backspin: the genres, a search, then the other phases as the server would write them (no radio in here)
    local Table = require("nbg_table")
    local function fake(lines) UIManager:unschedule(s.tick); s.t = Table.parse("game backspin\n" .. lines .. "p 1 3 Ana\np 2 2 Ben\np 3 1 Cleo\n"); s.raw = "fake"; s.view = "table"; s.codeView = false; s:render(true) end
    step("table-backspin-kinds", function() s:pickGame("backspin") end)
    step("game-backspin-find", function() s:chooseKind("80s") end)
    step("game-backspin-up", function() fake("round 2 6\nphase 1\nnote ok\nturn 2\nover 0\ncaught 0\n") end)
    step("game-backspin-year", function() fake("round 2 6\nphase 2\nnote ok\nturn 2\nover 0\ncaught 1\nyear 1985\nartist Red 7\ntitle No Sorry\n") end)
    step("game-backspin-genre", function() s.changing = true; s:go("kinds") end)
    step("game-backspin-end", function() s.changing = false; fake("round 9 6\nphase 3\nnote ok\nturn 1\nover 1\ncaught 1\nsong 1985|No Sorry|Red 7\nsong 1993|Sweet Harmony|The Beloved\nsong 2004|Hey Ya!|OutKast\n") end)
    step("game-backspin-off", function() s.raw = nil; UIManager:scheduleIn(1, s.tick); s:post("/api/kstart", "game=none&lang=en") end)
    step("game-talk", function() s:post("/api/kstart", "game=talk&lang=en&deck=4") end)
    step("game-likely", function() s:post("/api/kstart", "game=likely&lang=" .. (I18n.lang() == 2 and "de" or "en")) end)
    step("game-spy", function() s:post("/api/kstart", "game=spy&lang=en") end)
    step("game-fourrow", function()
        s:post("/api/kstart", "game=fourrow&lang=en")
        for _, c in ipairs({ 3, 3, 4, 2 }) do phone(_ % 2 == 1 and "Ana" or "Ben", "/api/move", "col=" .. c) end
    end)
    step("game-chess", function() s:post("/api/kstart", "game=chess&lang=en") end)
    step("game-tilewords", function() s:post("/api/kstart", "game=tilewords&lang=en") end)
    step("table-code", function() s.codeView = true; s:render() end)

    local function quiet()   -- KOReader's own first-run notes (colour rendering) would cover the pictures
        for i = #UIManager._window_stack, 1, -1 do
            local w = UIManager._window_stack[i].widget
            if w ~= s and type(w.text) == "string" then UIManager:close(w) end
        end
    end
    local function run()
        quiet()
        n = n + 1
        if n > 1 then
            UIManager:forceRePaint()
            local f = string.format("%s/%02d-%s.png", dir, n - 1, steps[n - 1][1])
            Device.screen:shot(f)
            logger.info("NBG shot", f)
        end
        if n > #steps then
            if srv:running() then srv:stop() end
            UIManager:quit()
            return
        end
        local ok, err = pcall(steps[n][2])
        if not ok then
            local f = io.open(dir .. "/errors.txt", "a"); f:write(steps[n][1] .. ": " .. tostring(err) .. "\n"); f:close()
        end
        UIManager:scheduleIn(2.5, run)
    end
    run()
end)
