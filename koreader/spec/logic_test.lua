-- Tests for the plugin's pure Lua: the table file and the games played on the reader alone.
-- Run from the repository: lua koreader/spec/logic_test.lua (Lua 5.1 to 5.4 or LuaJIT, as KOReader has).
package.path = "koreader/noboredgames.koplugin/?.lua;" .. package.path
local Table = require("nbg_table")
local Solo = require("nbg_solo")
local Q = require("nbg_questions")
local I18n = require("nbg_i18n")

local fails, n = 0, 0
local function check(what, ok)
    n = n + 1
    if not ok then fails = fails + 1; print("FAIL " .. what) end
end
local function seq(list) local i = 0; return function(k) i = i + 1; local v = list[(i - 1) % #list + 1]; return (v - 1) % k + 1 end end

-- the table file, as core/games.c's snapshot() writes it
local t = Table.parse(table.concat({
    "game bingo", "turn 2", "over 0", "msg ", "bmode 1", "round 3 24", "prompt Something you fixed", "teller Ben",
    "drawn 1 A thing you learned", "drawn 2 A first", "bgmarks 1 5", "bgmarks 2 0",
    "p 1 2 Ana", "p 2 0 Ben Bauer", "p 0 0 Watcher", "likes 1 0 0 2 0 0 0 0 3", "next 8", "" }, "\n"))
check("game", t.game == "bingo")
check("round", t.round == 3 and t.rounds == 24)
check("prompt", t.prompt == "Something you fixed")
check("teller", t.teller == "Ben")
check("drawn", #t.drawn == 2 and t.drawn[2] == "A first")
check("marks", t.marks[1] == 5 and Table.count(t.marks[1]) == 2 and Table.count(t.marks[2]) == 0)
check("players", #t.players == 3 and t.players[2].name == "Ben Bauer" and #Table.seated(t) == 2)
check("likes", t.likes.fourrow == 1 and t.likes.likely == 2 and t.likes.bingo == 3 and t.likes.chess == 0)
check("next", t.next == "bingo")
check("seat name", Table.seatName(t, 2) == "Ben Bauer" and Table.seatName(t, 4) == "?")
check("playing", Table.playing(t) and not Table.playing(Table.parse("game none")) and not Table.playing(Table.parse("")))
local fr = Table.parse("game fourrow\nturn 1\nover 0\nb 0000000\nb 0000000\nb 0000000\nb 0000000\nb 0000000\nb 0012000\n")
check("board rows", #fr.rows == 6 and fr.rows[6] == "0012000")
check("finished", Table.finished(Table.parse("game likely\nphase 3")) and not Table.finished(Table.parse("game likely\nphase 2")) and Table.finished(Table.parse("game chess\nover 1")))
local sp = Table.parse("game spy\nphase 2\ntally 1 2 0 0\norder Cleo\norder Ana\nodd Cleo\nwords lake | sea\ncaught 1\nhint 2 7,7,a;7,8,b;\n")
check("spy", sp.tally[2] == 2 and #sp.order == 2 and sp.odd == "Cleo" and sp.caught == 1 and sp.words == "lake | sea")
check("hint", sp.hintseat == 2 and sp.hint == "7,7,a;7,8,b;")
check("crlf", Table.parse("game talk\r\ncard Hi there\r\n").card == "Hi there")

-- the questions: the same counts as the server's, both languages
check("questions", #Q.likely[1] == #Q.likely[2] and #Q.rather[1] == 40 and #Q.spy[2] == 30 and #Q.year[1] == 24 and #Q.talk[2][4] == 50)
for _, k in ipairs({ "rather", "spy" }) do
    for l = 1, 2 do for i, s in ipairs(Q[k][l]) do check(k .. " format " .. i, s:find("|", 1, true) ~= nil) end end
end

-- a question does not come twice until all have come
local s = Solo.new("likely", 1)
local seen, dup = {}, false
for _ = 1, #Q.likely[1] do local q = s:text(); if seen[q] then dup = true end; seen[q] = true; s:next() end
check("no repeats", not dup)
s:next(); check("a new round of questions", s:text() ~= nil)

-- Tell me more: all decks, then each in turn
local tk = Solo.new("talk", 2)
local text, deck = tk:text()
check("talk text", type(text) == "string" and type(deck) == "string")
check("talk all", tk:deckName() == nil and #tk.ord == 200)
tk:nextDeck(); check("talk deck 1", tk:deckName() == Q.decks[2][1] and #tk.ord == 50 and select(2, tk:text()) == Q.decks[2][1])
for _ = 1, 4 do tk:nextDeck() end; check("talk back to all", tk:deckName() == nil)

-- Would you rather: two sides
local ra = Solo.new("rather", 1)
local a, b = ra:text(); check("rather sides", a and b and a ~= "" and b ~= "")

-- Imposter: four players, the second has the odd word
local sp2 = Solo.new("spy", 1, seq({ 1, 2, 2, 2 }))
check("spy count", sp2.step == "count" and sp2.players == 4)
sp2:deal(); check("spy deal", sp2.step == "pass" and sp2.who == 1 and sp2.odd >= 1 and sp2.odd <= 4)
local _, word, odd = sp2:text()
local words = {}
for i = 1, 4 do sp2:look(); check("spy look " .. i, sp2.step == "look"); words[i] = sp2:myWord(); sp2:hide() end
check("spy talk", sp2.step == "talk")
local odds = 0
for i = 1, 4 do if words[i] == odd then odds = odds + 1 else check("spy word " .. i, words[i] == word) end end
check("one odd word", odds == 1 and words[sp2.odd] == odd)
sp2:reveal(); check("spy who", sp2.step == "who")
sp2:again(); check("spy again", sp2.step == "pass" and sp2.who == 1)

-- Bingo: only drawn squares can be ticked; four in a line is Bingo
local bg = Solo.new("bingo", 1, function() return 1 end)   -- no shuffling: the card and the order are 1..
check("card", #bg.card == 16 and bg.drawn == 1)
for i = 1, 16 do if bg.card[i] == bg:current() then check("tick drawn", bg:tap(i)) end end
local undrawn
for i = 1, 16 do if not bg:isDrawn(bg.card[i]) then undrawn = i break end end
check("no tick for undrawn", undrawn == nil or not bg:tap(undrawn))
local bg2 = Solo.new("bingo", 1, function(k) return k end)
for _ = 1, 23 do bg2:draw() end
check("all drawn", bg2:left() == 0)
for _, i in ipairs({ 1, 6, 11 }) do bg2:tap(i) end
check("no bingo yet", not bg2.bingo)
bg2:tap(16); check("bingo on the diagonal", bg2.bingo and bg2.line[1] == 1)
check("no tap after bingo", not bg2:tap(2))

-- Four in a Row
local f = Solo.new("fourrow", 1)
for _, c in ipairs({ 1, 1, 2, 2, 3, 3 }) do check("drop", f:drop(c)) end
check("no winner yet", f.winner == 0 and f.turn == 1)
f:drop(4); check("solid wins", f.winner == 1 and #f.line == 4 and f:onLine(6, 4) and not f:onLine(5, 1))
check("no move after the end", not f:drop(5))
local g = Solo.new("fourrow", 1)
for _ = 1, 6 do g:drop(7) end
check("full column", not g:drop(7) and g:landing(7) == nil)
local h = Solo.new("fourrow", 1)   -- a vertical four for ring
for _, c in ipairs({ 1, 2, 1, 2, 1, 2, 3, 2 }) do h:drop(c) end
check("ring wins upright", h.winner == 2)

-- paths: KOReader on a Kindle gives "./noboredgames"; the server needs them absolute
local Server = require("nbg_server")
local here = io.popen("pwd"):read("*l")
check("absolute data", Server.absolute("./noboredgames") == here .. "/noboredgames")
check("absolute plugin", Server.absolute("plugins/x.koplugin") == here .. "/plugins/x.koplugin")
check("absolute stays", Server.absolute("/mnt/us/koreader") == "/mnt/us/koreader")
local srv = Server.new("plugins/x.koplugin", "./noboredgames")
check("server paths", srv.table_path == here .. "/noboredgames/table" and srv.dir == here .. "/plugins/x.koplugin")

-- German
I18n.forced = 2
check("german", I18n.L("Start the table") == "Tisch starten" and I18n.L("unknown text") == "unknown text")
I18n.forced = 1
check("english", I18n.L("Start the table") == "Start the table")

print(string.format("%d checks, %d failed", n, fails))
os.exit(fails == 0 and 0 or 1)
