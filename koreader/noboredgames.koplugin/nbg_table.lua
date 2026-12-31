--[[--
The table file: after every change the games server (pumpkin-games, out=FILE) writes what the reader shows, one
"key value" per line (core/games.c, snapshot()). Pure Lua, tested in spec/table_test.lua.

  local t = Table.parse(text)   -- t.game ("none", "fourrow", ...), t.players, t.likes, t.rows, ...
--]]--

local Table = {}

-- the games in the server's order: "likes" and "next" count from 0 in it
Table.KEYS = { "fourrow", "tilewords", "talk", "likely", "rather", "spy", "backspin", "chess", "bingo" }

local function nums(s)
    local t = {}
    for n in s:gmatch("%-?%d+") do t[#t + 1] = tonumber(n) end
    return t
end

function Table.parse(text)
    local t = { game = "none", turn = 0, over = 0, msg = "", players = {}, likes = {}, rows = {}, order = {}, tally = {},
                drawn = {}, marks = {}, songs = {} }
    for raw in (text or ""):gmatch("[^\n]+") do
        local line = raw:gsub("\r$", "")
        local k, v = line:match("^(%S+) ?(.*)$")
        if k == "p" then
            local seat, score, name = v:match("^(%-?%d+) (%-?%d+) ?(.*)$")
            if seat then table.insert(t.players, { seat = tonumber(seat), score = tonumber(score), name = name }) end
        elseif k == "b" then table.insert(t.rows, v)
        elseif k == "likes" then
            local n = nums(v)
            for i = 1, #Table.KEYS do t.likes[Table.KEYS[i]] = n[i] or 0 end
        elseif k == "next" then t.next = Table.KEYS[(tonumber(v) or -1) + 1]
        elseif k == "round" then local n = nums(v); t.round, t.rounds = n[1], n[2]
        elseif k == "done" then local n = nums(v); t.done, t.of = n[1], n[2]
        elseif k == "tally" then t.tally = nums(v)
        elseif k == "last" then t.last = nums(v)
        elseif k == "order" then table.insert(t.order, v)
        elseif k == "drawn" then local _, q = v:match("^(%d+) (.*)$"); if q then table.insert(t.drawn, q) end
        elseif k == "bgmarks" then local n = nums(v); if n[1] then t.marks[n[1]] = n[2] or 0 end
        elseif k == "hint" then local s, h = v:match("^(%d+) ?(.*)$"); t.hintseat, t.hint = tonumber(s), h
        elseif k == "song" then table.insert(t.songs, v)
        elseif k == "turn" or k == "over" or k == "phase" or k == "caught" or k == "bmode" or k == "cardno" or k == "check" or k == "year" then
            t[k] = tonumber(v) or 0
        elseif k then t[k] = v   -- game, msg, prompt, opta, optb, cat, odd, words, teller, card, deck, note, artist, title
        end
    end
    return t
end

--- The name at a seat, or "?".
function Table.seatName(t, seat)
    for _, p in ipairs(t.players) do if p.seat == seat then return p.name end end
    return "?"
end

--- The players with a seat (watchers have seat 0).
function Table.seated(t)
    local r = {}
    for _, p in ipairs(t.players) do if p.seat > 0 then r[#r + 1] = p end end
    return r
end

--- How many squares a Bingo mask has ticked.
function Table.count(mask)
    local n = 0
    mask = mask or 0
    while mask > 0 do
        if mask % 2 == 1 then n = n + 1 end
        mask = math.floor(mask / 2)
    end
    return n
end

--- Is a game running (not the lobby)?
function Table.playing(t)
    return t.game ~= nil and t.game ~= "" and t.game ~= "none"
end

--- Is the game shown finished (the button says "Back to the games")?
function Table.finished(t)
    if t.game == "likely" or t.game == "rather" or t.game == "spy" then return t.phase == 3 end
    if t.game == "talk" then return false end
    return (t.over or 0) ~= 0
end

return Table
