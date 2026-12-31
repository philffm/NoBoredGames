--[[--
NoBoredGames on the reader's screen: the table (the join code, who is there, the games; the game running, big) and
the games played here alone, passed around. Opened from the main menu (main.lua); closing it stops the table.
The screens follow the Palm app (apps/Games in the Kindle repo) so that both readers look alike.
--]]--

local ConfirmBox = require("ui/widget/confirmbox")
local Device = require("device")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local InfoMessage = require("ui/widget/infomessage")
local InputContainer = require("ui/widget/container/inputcontainer")
local OverlapGroup = require("ui/widget/overlapgroup")
local UIManager = require("ui/uimanager")
local Solo = require("nbg_solo")
local Table = require("nbg_table")
local UI = require("nbg_ui")
local P = require("nbg_pixels")
local I18n = require("nbg_i18n")
local L = I18n.L

local Screen = InputContainer:extend{
    covers_fullscreen = true,
    server = nil,      -- nbg_server
    view = "home",     -- home, table, lang, sololist, sololang, solo
}

-- the games: their names, who plays, and how many must be at the table
local GAME = {
    fourrow   = { name = "Four in a Row", sub = "two players", min = 2, nolang = true },
    tilewords = { name = "Tilewords", sub = "2 to 4 players", min = 2 },
    talk      = { name = "Tell me more", sub = "2 to 4 players", min = 2 },
    likely    = { name = "Most likely to", sub = "2 to 4 players", min = 2 },
    rather    = { name = "Would you rather", sub = "2 to 4 players", min = 2 },
    spy       = { name = "Imposter", sub = "3 to 4 players", min = 3 },
    chess     = { name = "Chess", sub = "two players", min = 2, nolang = true },
    bingo     = { name = "Bingo", sub = "2 to 4 players", min = 2 },
    backspin  = { name = "Backspin", sub = "songs from the radio, 2 to 4 players", min = 2 },
}
-- what Backspin's radio plays (the server's words, core/games.c bk_choose)
local KINDS = { { "any", "Any" }, { "70s", "70s" }, { "80s", "80s" }, { "90s", "90s" }, { "00s", "00s" }, { "10s", "10s" },
    { "rock", "Rock" }, { "pop", "Pop" }, { "hiphop", "Hip-Hop" }, { "schlager", "Schlager" },
    { "de", "Deutsch" }, { "en", "English" }, { "fr", "Français" }, { "es", "Español" } }
local TABLE_GAMES = { "fourrow", "chess", "bingo", "backspin", "tilewords", "talk", "likely", "rather", "spy" }   -- hearts move a game up
local SOLO_SUB = {
    talk = "a question to talk about, pass it on", likely = "everybody points at somebody", rather = "hands up for one side",
    spy = "pass the reader round, find who has another word", bingo = "my year: one card for everybody",
    fourrow = "two at the reader, take turns",
}
local function soloable(g) for _, k in ipairs(Solo.GAMES) do if k == g then return true end end return false end

function Screen:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = UI.W(), h = UI.H() }
    if Device:hasKeys() then self.key_events = { Close = { { Device.input.group.Back } } } end
    self.t = Table.parse("")
    self.bkind = 0   -- Bingo at the table: 0 people, 1 my year
    self.page = 1
    self.tick = function() self:onTick() end
    self:render()
end

---------------------------------------------------------------------------------------------------------------- layout

local M = function() return UI.px(14) end
local BH = function() return UI.px(54) end

-- the bar on top: the title, a small line after it, and the close cross
function Screen:topBar(title, sub)
    local w, h = UI.W(), UI.px(50)
    local cross = UI.button("✕", UI.px(50), UI.px(44), function() self:onClose() end, { size = 18 })
    local head = UI.row({ UI.hspace(M()), UI.line(L(title), 22, true, w * 0.6), sub and UI.hspace(UI.px(10)) or nil,
        sub and UI.line(sub, 16, false, w * 0.4 - UI.px(80), UI.GRAY) or nil })
    return UI.column({
        OverlapGroup:new{ dimen = Geom:new{ w = w, h = h },
            UI.box(w, h, head),
            UI.box(w, h, UI.row({ UI.hspace(w - UI.px(50) - UI.px(6)), cross })),
        },
        UI.rule(w, UI.px(2)),
    })
end

-- the buttons at the bottom: { {text, callback, opts}, ... } side by side
function Screen:bottom(buttons)
    local w, gap = UI.W() - 2 * M(), UI.px(12)
    local bw = math.floor((w - gap * (#buttons - 1)) / #buttons)
    local r = { UI.hspace(M()) }
    for i, b in ipairs(buttons) do
        table.insert(r, UI.button(L(b[1]), bw, BH(), b[2], b[3]))
        if i < #buttons then table.insert(r, UI.hspace(gap)) end
    end
    return UI.row(r)
end

-- a whole screen: the top bar, the content (made for the space between) and the bottom buttons
function Screen:page_(title, sub, content, buttons)
    local top = self:topBar(title, sub)
    local bot = buttons and #buttons > 0 and self:bottom(buttons) or nil
    local ch = UI.H() - top:getSize().h - (bot and (BH() + 2 * M()) or M()) - M()
    local body = content(UI.W() - 2 * M(), ch)
    local used = body:getSize().h
    return FrameContainer:new{ bordersize = 0, padding = 0, margin = 0, background = UI.WHITE,
        dimen = Geom:new{ w = UI.W(), h = UI.H() },
        UI.column({ top, UI.vspace(M()), UI.row({ UI.hspace(M()), body }), UI.vspace(math.max(0, ch - used)),
            bot and UI.vspace(M()) or nil, bot, UI.vspace(M()) }),
    }
end

-- a framed question: a small head line and the text, big
function Screen:framed(head, text, w, size)
    local pad = UI.px(14)
    local inner = w - 2 * pad - UI.px(6)
    local list = {}   -- no holes: a list that starts with nil draws nothing
    if head then list[#list + 1] = UI.line(head, 16, false, inner, UI.GRAY); list[#list + 1] = UI.vspace(UI.px(6)) end
    list[#list + 1] = UI.text(text, size or 26, true, inner)
    return FrameContainer:new{ bordersize = UI.px(3), padding = pad, margin = 0, radius = UI.px(6), background = UI.WHITE,
        UI.column(list),
    }
end

-- one game in a list: its icon, name and a small line, and a button
function Screen:gameRow(g, sub, w, h, label, cb, opts)
    local u = math.max(2, math.floor(h / 22))
    local bw = UI.px(110)
    local tw = w - 11 * u - UI.px(12) - bw - UI.px(8)
    return UI.column({
        UI.row({
            UI.center(11 * u, h, UI.pixels(P.icons[g], u)), UI.hspace(UI.px(12)),
            UI.box(tw, h, UI.column({ UI.line(L(GAME[g].name), 20, true, tw), sub ~= "" and UI.line(sub, 16, false, tw, UI.GRAY) or nil })),
            UI.hspace(UI.px(8)),
            UI.button(L(label), bw, h - UI.px(10), cb, opts),
        }),
        UI.rule(w),
    })
end

------------------------------------------------------------------------------------------------------------------ draw

function Screen:render(flash)
    local v = self.view
    local w
    if v == "solo" then w = self:drawSolo()
    elseif v == "sololist" then w = self:drawSoloList()
    elseif v == "sololang" or v == "lang" then w = self:drawLanguage()
    elseif v == "kinds" then w = self:drawKinds()
    elseif v == "table" then
        if Table.playing(self.t) and not self.codeView then w = self:drawGame() else w = self:drawLobby() end
    else w = self:drawHome() end
    self[1] = w
    UIManager:setDirty(self, flash and "flashui" or "ui")
end

function Screen:drawHome()
    return self:page_("NoBoredGames", nil, function(cw, ch)
        local u = math.max(3, math.floor(cw / 60))
        return UI.center(cw, ch, UI.column({
            UI.pixels(P.word1, u), UI.vspace(2 * u), UI.pixels(P.word2, u), UI.vspace(4 * u),
            UI.pixels(P.faces.bored, u), UI.vspace(4 * u),
            UI.line(L("Play with other people"), 22, true, cw),
            UI.vspace(UI.px(8)),
            UI.text(L("This reader is the table. Phones on the same Wi-Fi scan a code and play."), 18, false, cw * 0.85, { align = "center" }),
            self.note and UI.vspace(UI.px(14)) or nil,
            self.note and UI.text(self.note, 18, true, cw * 0.85, { align = "center" }) or nil,
        }, "center"))
    end, { { "On this reader", function() self:go("sololist") end }, { "Start the table", function() self:startTable() end, { primary = true } } })
end

function Screen:people()
    local names = {}
    for _, p in ipairs(self.t.players) do names[#names + 1] = p.name end
    return names
end

function Screen:drawLobby()
    local t = self.t
    local running = Table.playing(t)
    local npers = #t.players
    return self:page_("NoBoredGames", L("table is on"), function(cw, ch)
        local wide = UI.W() > UI.H()
        local side = wide and math.min(math.floor(cw * 0.38), ch - UI.px(70)) or math.min(cw, math.floor(ch * 0.29))
        local url = self.url or ""
        local code = UI.column({
            UI.text(L("Scan to join"), 18, true, side, { align = "center" }),
            UI.vspace(UI.px(6)),
            UI.qr(url, side),
            UI.vspace(UI.px(4)),
            UI.line((url:gsub("^http://", "")), 16, false, side),
        }, "center")
        local lw = wide and cw - side - UI.px(24) or cw
        local list = { UI.row({ UI.pixels(npers > 0 and P.faces.awake or P.faces.bored, UI.px(2)), UI.hspace(UI.px(10)), UI.line(L("At the table"), 18, true, lw - UI.px(40)) }),
            UI.vspace(UI.px(4)),
            npers > 0 and UI.text(table.concat(self:people(), ", "), 20, false, lw, { height = UI.px(56) }) or UI.line(L("Nobody yet. Scan the code."), 18, false, lw),
            UI.vspace(UI.px(12)) }
        local used = 0
        for _, x in ipairs(list) do used = used + x:getSize().h end
        local rest = (wide and ch or ch - side - UI.px(60)) - used
        if running then
            table.insert(list, UI.line(L("A game is running."), 18, false, lw))
            table.insert(list, UI.vspace(UI.px(8)))
            table.insert(list, UI.button(L("Back to the board"), lw, BH(), function() self.codeView = false; self:render(true) end, { primary = true }))
        else
            local ord = {}
            for i, g in ipairs(TABLE_GAMES) do ord[i] = g end
            table.sort(ord, function(a, b)   -- the most hearts first; else the order above
                local la, lb = t.likes[a] or 0, t.likes[b] or 0
                if la ~= lb then return la > lb end
                local ia, ib
                for i, g in ipairs(TABLE_GAMES) do if g == a then ia = i end if g == b then ib = i end end
                return ia < ib
            end)
            local rh = UI.px(52)
            table.insert(list, UI.line(L("Most wanted first"), 18, true, lw))
            rest = rest - UI.px(30)
            local fit = math.max(1, math.floor(rest / rh))
            local pages = 1
            if fit < #ord then fit = math.max(1, math.floor((rest - UI.px(56)) / rh)); pages = math.ceil(#ord / fit) end
            if self.page > pages then self.page = pages end
            for i = (self.page - 1) * fit + 1, math.min(#ord, self.page * fit) do
                local g = ord[i]
                local few = npers < GAME[g].min
                local sub = L(GAME[g].sub)
                if (t.likes[g] or 0) > 0 then sub = sub .. ", " .. string.format(L(t.likes[g] == 1 and "%d vote" or "%d votes"), t.likes[g]) end
                table.insert(list, self:gameRow(g, sub, lw, rh, few and soloable(g) and "Here" or "Start", function() self:pickGame(g) end,
                    { primary = i == 1 and not few, disabled = few and not soloable(g) }))
            end
            if pages > 1 then
                table.insert(list, UI.vspace(UI.px(8)))
                table.insert(list, UI.row({
                    UI.button("<", UI.px(90), UI.px(46), function() self.page = self.page - 1; self:render() end, { disabled = self.page == 1, size = 22 }),
                    UI.center(lw - UI.px(180), UI.px(46), UI.line(string.format(L("%d of %d"), self.page, pages), 18, true)),
                    UI.button(">", UI.px(90), UI.px(46), function() self.page = self.page + 1; self:render() end, { disabled = self.page == pages, size = 22 }),
                }))
            else
                table.insert(list, UI.vspace(UI.px(8)))
                table.insert(list, UI.text(L(npers < 2 and "Too few phones: Here plays on this reader." or "Phones heart what they want to play."), 16, false, lw))
            end
        end
        if wide then return UI.row({ UI.center(side, ch, code), UI.hspace(UI.px(24)), UI.column(list) }, "top") end
        return UI.column({ UI.center(cw, side + UI.px(56), code), UI.vspace(UI.px(4)), UI.column(list) })
    end, { { "Stop the table", function() self:stopTable() end } })
end

function Screen:drawLanguage()
    local solo = self.view == "sololang"
    local g = self.pick
    local buttons = {}
    return self:page_(solo and "On this reader" or GAME[g].name, solo and L(GAME[g].name) or nil, function(cw, ch)
        local bh = UI.px(72)
        local col = {
            UI.line(L("Which language?"), 24, true, cw),
            UI.vspace(UI.px(8)),
            UI.text(L(solo and "The questions are in it." or "The phones show the letters and words in it."), 18, false, cw),
            UI.vspace(UI.px(24)),
            UI.button("English", cw, bh, function() self:chooseLanguage(1) end, { size = 24, primary = I18n.lang() ~= 2 }),
            UI.vspace(UI.px(14)),
            UI.button("Deutsch", cw, bh, function() self:chooseLanguage(2) end, { size = 24, primary = I18n.lang() == 2 }),
        }
        if g == "bingo" and not solo then   -- which Bingo: find people, or my year (the phones' cards)
            local hw = math.floor((cw - UI.px(12)) / 2)
            table.insert(col, UI.vspace(UI.px(28)))
            table.insert(col, UI.line(L("Which Bingo?"), 20, true, cw))
            table.insert(col, UI.vspace(UI.px(10)))
            table.insert(col, UI.row({
                UI.button(L("People"), hw, UI.px(56), function() self.bkind = 0; self:render() end, { primary = self.bkind == 0 }),
                UI.hspace(UI.px(12)),
                UI.button(L("My year"), hw, UI.px(56), function() self.bkind = 1; self:render() end, { primary = self.bkind == 1 }),
            }))
            table.insert(col, UI.vspace(UI.px(8)))
            table.insert(col, UI.text(L(self.bkind == 0 and "Find somebody for every square." or "A question is drawn; who has a story ticks it."), 16, false, cw))
        end
        return UI.column(col)
    end, { { "Back", function() self:go(solo and "sololist" or "table") end } })
end

-- Backspin: what shall the radio play? On starting it, and during the game (Genre)
function Screen:drawKinds()
    local changing = self.changing
    return self:page_("Backspin", changing and L("another genre") or nil, function(cw)
        local per, gap, bh = 3, UI.px(10), UI.px(58)
        local bw = math.floor((cw - (per - 1) * gap) / per)
        local col = { UI.line(L("What shall the radio play?"), 24, true, cw), UI.vspace(UI.px(6)),
            UI.text(L("Every round a song from a radio station; the phones play it, nobody sees it."), 16, false, cw),
            UI.vspace(UI.px(16)) }
        for i = 1, #KINDS, per do
            local r = {}
            for j = i, math.min(i + per - 1, #KINDS) do
                local k = KINDS[j]
                if j > i then r[#r + 1] = UI.hspace(gap) end
                r[#r + 1] = UI.button(L(k[2]), bw, bh, function() self:chooseKind(k[1]) end, { size = 20, primary = k[1] == (self.kind or "any") })
            end
            col[#col + 1] = UI.row(r)
            col[#col + 1] = UI.vspace(gap)
        end
        return UI.column(col)
    end, { { changing and "Back to the game" or "Back", function() self.changing = false; self:go("table") end } })
end

function Screen:chooseKind(k)
    self.kind = k
    local body = "game=backspin&lang=" .. (self.changing and ("to-" .. k) or k) .. "&deck=4"
    local was = self.changing
    self.changing = false
    if not self:post("/api/kstart", body) then
        if not was then self.codeView = false end
    end
    self.view = "table"
    self:render(true)
end

------------------------------------------------------------------------------------------------------- the game running

function Screen:scores(w, size)
    local parts = {}
    for _, p in ipairs(Table.seated(self.t)) do parts[#parts + 1] = p.name .. " " .. p.score end
    return UI.text(table.concat(parts, "     "), size or 22, false, w)
end

function Screen:gameButtons(extra)
    local t = self.t
    local done = Table.finished(t)
    local b = { { "Join code", function() self.codeView = true; self:render(true) end },
        { done and "Back to the games" or "End game", function() self:endGame(done) end, { primary = done } } }
    if extra then table.insert(b, 2, extra) end
    return b
end

function Screen:drawGame()
    local t = self.t
    local g = t.game
    local name = GAME[g] and GAME[g].name or g
    if g == "talk" then
        return self:page_(name, string.format(L("%s is up"), Table.seatName(t, t.turn)), function(cw)
            local marks = {}
            for _, p in ipairs(Table.seated(t)) do marks[#marks + 1] = (p.seat == t.turn and "▶ " or "") .. p.name end
            return UI.column({
                UI.line(string.format(L("%s, this one is for you"), Table.seatName(t, t.turn)), 20, true, cw),
                UI.vspace(UI.px(14)),
                self:framed(t.deck and string.format(L("%s - card %d"), t.deck, t.cardno or 0) or nil, t.card or "", cw, 28),
                UI.vspace(UI.px(14)),
                UI.text(L("Answer, then everybody may ask one more thing."), 18, false, cw),
                UI.vspace(UI.px(18)),
                UI.text(table.concat(marks, "     "), 20, true, cw),
                UI.vspace(UI.px(18)),
                UI.text(t.msg ~= "" and t.msg or L("The phones hold the buttons: Next person, Swap."), 16, false, cw, { align = "center" }),
            })
        end, self:gameButtons())
    elseif g == "likely" or g == "rather" or g == "spy" then
        return self:page_(name, string.format(L("round %d of %d"), t.round or 0, t.rounds or 0), function(cw)
            local col = {}
            local phase = t.phase or 0
            if phase < 2 then
                if g == "likely" then table.insert(col, self:framed(L("Most likely to ..."), t.prompt or "", cw))
                elseif g == "rather" then
                    table.insert(col, self:framed(L("Would you rather ..."), "A  " .. (t.opta or ""), cw))
                    table.insert(col, UI.vspace(UI.px(8)))
                    table.insert(col, self:framed(L("or"), "B  " .. (t.optb or ""), cw))
                else table.insert(col, self:framed(L("Category"), t.cat or "", cw)) end
                table.insert(col, UI.vspace(UI.px(16)))
                if phase == 0 and g == "spy" then
                    table.insert(col, UI.line(L("Everyone says one word that fits."), 20, true, cw))
                    if #t.order > 0 then table.insert(col, UI.text(L("Order: ") .. table.concat(t.order, ", "), 18, false, cw)) end
                    table.insert(col, UI.text(L("The first player moves on to the vote."), 18, false, cw))
                else
                    table.insert(col, UI.line(string.format(L("%d of %d answered"), t.done or 0, t.of or 0), 22, true, cw))
                    table.insert(col, UI.text(L("Answers are private until the reveal."), 18, false, cw))
                end
            elseif phase == 2 then
                if g == "likely" then
                    table.insert(col, UI.line(L("Who got the most points"), 20, true, cw))
                    for _, p in ipairs(Table.seated(t)) do
                        if p.seat <= 4 then table.insert(col, UI.line(p.name .. "   " .. (t.tally[p.seat] or 0), 24, false, cw)) end
                    end
                elseif g == "rather" then
                    table.insert(col, UI.line("A: " .. (t.tally[1] or 0), 28, true, cw))
                    table.insert(col, UI.line("B: " .. (t.tally[2] or 0), 28, true, cw))
                    table.insert(col, UI.text(L("Closest guess gets the point."), 18, false, cw))
                else
                    table.insert(col, UI.line(L(t.caught == 1 and "Caught!" or "Got away!"), 30, true, cw))
                    table.insert(col, UI.line(L("Imposter: ") .. (t.odd or ""), 22, true, cw))
                    table.insert(col, UI.line(t.words or "", 22, false, cw))
                end
            else
                table.insert(col, UI.line(L("That was the last round."), 26, true, cw))
            end
            table.insert(col, UI.vspace(UI.px(16)))
            table.insert(col, UI.rule(cw))
            table.insert(col, UI.vspace(UI.px(8)))
            table.insert(col, UI.line(L("Scores"), 18, true, cw))
            table.insert(col, self:scores(cw))
            table.insert(col, UI.vspace(UI.px(12)))
            table.insert(col, UI.text(t.msg ~= "" and t.msg or L("The phones hold the buttons."), 16, false, cw, { align = "center" }))
            return UI.column(col)
        end, self:gameButtons())
    elseif g == "bingo" then
        local year = (t.bmode or 0) == 1
        return self:page_("Bingo", year and string.format(L("my year, question %d"), t.round or 0) or L("people"), function(cw)
            local col = {}
            if year and t.prompt then
                table.insert(col, self:framed(L("Drawn"), t.prompt, cw, 30))
                table.insert(col, UI.vspace(UI.px(12)))
                table.insert(col, t.teller and UI.line(string.format(L("%s tells first."), t.teller), 24, true, cw)
                    or UI.text(L("On your card and something to tell? Tick it."), 20, true, cw))
            elseif not year then
                table.insert(col, UI.line(L("Find somebody for every square."), 24, true, cw))
                table.insert(col, UI.text(L("They say yes on their own phone. Nobody more than twice on a card."), 18, false, cw))
            end
            table.insert(col, UI.vspace(UI.px(16)))
            table.insert(col, UI.rule(cw))
            table.insert(col, UI.vspace(UI.px(8)))
            table.insert(col, UI.line(L("Squares filled, four in a line win"), 18, true, cw))
            local parts = {}
            for _, p in ipairs(Table.seated(t)) do
                if p.seat <= 4 then parts[#parts + 1] = p.name .. " " .. (t.marks[p.seat] and Table.count(t.marks[p.seat]) or p.score) end
            end
            table.insert(col, UI.text(table.concat(parts, "     "), 24, false, cw))
            if year and #t.drawn > 0 then
                table.insert(col, UI.vspace(UI.px(12)))
                table.insert(col, UI.line(L("Drawn before"), 16, true, cw, UI.GRAY))
                for i = #t.drawn, math.max(1, #t.drawn - 2), -1 do table.insert(col, UI.line(t.drawn[i], 16, false, cw, UI.GRAY)) end
            end
            table.insert(col, UI.vspace(UI.px(12)))
            table.insert(col, UI.text(t.msg ~= "" and t.msg or L("The phones hold the cards."), (t.over or 0) ~= 0 and 22 or 16, (t.over or 0) ~= 0, cw, { align = "center" }))
            return UI.column(col)
        end, self:gameButtons(year and (t.over or 0) == 0 and { "Next question", function() self:post("/api/knext", "") end, { primary = true } } or nil))
    end
    if g == "backspin" then return self:drawBackspin() end
    -- the boards: Four in a Row, Chess, Tilewords
    local over = (t.over or 0) ~= 0
    local sub = over and L("game over") or string.format(L("%s to move"), Table.seatName(t, t.turn))
    return self:page_(name, sub, function(cw, ch)
        local marks = {}
        for _, p in ipairs(Table.seated(t)) do
            if g == "tilewords" or p.seat <= 2 then
                marks[#marks + 1] = (p.seat == t.turn and not over and "▶ " or "") .. p.name .. (g == "tilewords" and ("  " .. p.score) or "")
            end
        end
        local col = { UI.text(table.concat(marks, "     "), 20, true, cw) }
        if g == "fourrow" then table.insert(col, UI.line(string.format(L("Solid: %s     Ring: %s"), Table.seatName(t, 1), Table.seatName(t, 2)), 16, false, cw, UI.GRAY)) end
        if g == "chess" then table.insert(col, UI.line(string.format(L("White: %s     Black: %s"), Table.seatName(t, 1), Table.seatName(t, 2)), 16, false, cw, UI.GRAY)) end
        table.insert(col, UI.vspace(UI.px(10)))
        local used = 0
        for _, x in ipairs(col) do used = used + x:getSize().h end
        local side = math.min(cw, ch - used - UI.px(50))
        local board
        if g == "fourrow" then board = self:fourBoard(t.rows, side, cw)
        elseif g == "chess" then board = self:chessBoard(t, side)
        else board = self:wordBoard(t, side) end
        table.insert(col, UI.center(cw, board:getSize().h, board))
        table.insert(col, UI.vspace(UI.px(10)))
        local line
        if t.hint and t.hint ~= "" and not over then line = string.format(L("%s is laying letters ..."), Table.seatName(t, t.hintseat))
        elseif over then line = t.msg ~= "" and t.msg or L("Game over")
        else line = t.msg ~= "" and t.msg or ((t.check or 0) ~= 0 and L("Check") or L("Waiting for the next move")) end
        table.insert(col, UI.text(line, (t.check or 0) ~= 0 and not over and 22 or 18, (t.check or 0) ~= 0, cw, { align = "center" }))
        return UI.column(col)
    end, self:gameButtons())
end

-- Four in a Row: rows of "0", "1" (solid), "2" (ring), top row first; tap: a column (for the game played here)
-- Backspin on the table: who is up, the song once it is guessed, and the standings; sound and choosing are on the phones
function Screen:drawBackspin()
    local t = self.t
    local phase = t.phase or 0
    if phase == 3 then   -- the end: the winner, the table, the last songs
        local win
        for _, p in ipairs(Table.seated(t)) do if not win or p.score > win.score then win = p end end
        return self:page_("Backspin", L("game over"), function(cw)
            local col = { self:framed(nil, string.format(L("%s wins"), win and win.name or "?"), cw, 30), UI.vspace(UI.px(14)),
                self:scores(cw, 24), UI.vspace(UI.px(18)) }
            if #t.songs > 0 then
                col[#col + 1] = UI.line(L("Songs tonight"), 18, true, cw)
                col[#col + 1] = UI.vspace(UI.px(6))
                for i = #t.songs, 1, -1 do
                    local yr, title, artist = t.songs[i]:match("^(%d*)|([^|]*)|?(.*)$")
                    col[#col + 1] = UI.line((yr or "") .. "   " .. (title or t.songs[i]) .. ((artist or "") ~= "" and (" - " .. artist) or ""), 18, false, cw)
                    col[#col + 1] = UI.rule(cw)
                    col[#col + 1] = UI.vspace(UI.px(6))
                end
            end
            return UI.column(col)
        end, { { "Play again", function() self:post("/api/kstart", "game=backspin&lang=again&deck=4") end, { primary = true } },
               { "End game", function() self:endGame() end } })
    end
    local head
    if phase == 0 then head = L("Finding a song")
    elseif phase == 1 then head = string.format(L("%s is up"), Table.seatName(t, t.turn))
    else head = (t.caught or 0) ~= 0 and L("Right place") or L("Not there") end
    local sub = (t.round or 0) > 0 and string.format(L("round %d, %d years win"), t.round, t.rounds or 6) or string.format(L("%d years win"), t.rounds or 6)
    return self:page_("Backspin", sub, function(cw, ch)
        local col = { UI.line(head, 28, true, cw), UI.vspace(UI.px(10)) }
        if phase == 0 then
            col[#col + 1] = UI.text(L(t.note ~= "" and t.note or "Asking the radio"), 20, false, cw)
            col[#col + 1] = UI.vspace(UI.px(16))
        end
        if phase == 2 then
            col[#col + 1] = UI.line(tostring(t.year or ""), 64, true, cw)
            col[#col + 1] = UI.text(t.title or "", 26, true, cw)
            col[#col + 1] = UI.text(t.artist or "", 22, false, cw)
            col[#col + 1] = UI.vspace(UI.px(18))
        else   -- the record: the song is hidden
            local r = math.min(UI.px(90), math.floor(ch / 6))
            col[#col + 1] = UI.center(cw, 2 * r + UI.px(8), UI.canvas(2 * r + 2, 2 * r + 2, function(bb, x, y)
                local cx, cy = x + r + 1, y + r + 1
                UI.disc(bb, cx, cy, r, UI.BLACK)
                for i, f in ipairs({ 0.75, 0.72, 0.55, 0.52 }) do UI.disc(bb, cx, cy, math.floor(r * f), i % 2 == 1 and UI.WHITE or UI.BLACK) end
                UI.disc(bb, cx, cy, math.floor(r * 0.36), UI.accent())
                UI.disc(bb, cx, cy, math.max(2, math.floor(r * 0.06)), UI.WHITE)
            end))
            col[#col + 1] = UI.vspace(UI.px(8))
            col[#col + 1] = UI.text(L("The song plays on your phones."), 20, false, cw, { align = "center" })
            col[#col + 1] = UI.vspace(UI.px(16))
        end
        col[#col + 1] = UI.rule(cw)
        col[#col + 1] = UI.vspace(UI.px(8))
        col[#col + 1] = self:scores(cw, 24)
        if t.msg ~= "" then col[#col + 1] = UI.vspace(UI.px(10)); col[#col + 1] = UI.text(t.msg, 16, false, cw, { align = "center" }) end
        return UI.column(col)
    end, self:gameButtons({ "Genre", function() self.changing = true; self:go("kinds") end }))
end

function Screen:fourBoard(rows, side, cw, tap, line)
    local cell = math.floor(math.min(cw - UI.px(8), side * 7 / 6) / 7)
    local w, h = cell * 7, cell * 6
    local c = UI.canvas(w + UI.px(8), h + UI.px(8), function(bb, x, y)
        local o = UI.px(4)
        UI.frame(bb, x, y, w + 2 * o, h + 2 * o, UI.px(3))
        for r = 1, 6 do
            local row = rows[r] or ""
            for k = 1, 7 do
                local v = row:sub(k, k)
                local cx, cy, rad = x + o + (k - 1) * cell + math.floor(cell / 2), y + o + (r - 1) * cell + math.floor(cell / 2), math.floor(cell * 0.4)
                if v == "1" then UI.disc(bb, cx, cy, rad, UI.BLACK)
                elseif v == "2" then UI.disc(bb, cx, cy, rad, UI.BLACK); UI.disc(bb, cx, cy, rad - math.max(3, math.floor(cell / 7)), UI.WHITE)
                else bb:paintRect(cx - 2, cy - 2, 4, 4, UI.BLACK) end
                if line and line(r, k) then UI.frame(bb, cx - rad - 3, cy - rad - 3, 2 * rad + 7, 2 * rad + 7, 2) end
            end
        end
    end)
    if not tap then return c end
    return UI.Tap:new{ width = w + UI.px(8), height = h + UI.px(8), callback = function(ges, me)
        local k = math.floor((ges.pos.x - me.dimen.x - UI.px(4)) / cell) + 1
        if k >= 1 and k <= 7 then tap(k) end
    end, c }
end

-- Chess: the pieces as the Palm app draws them (white an outline, black solid); dark squares grey
local PIECES = {
    p = { "...........", "...........", "....###....", "...#####...", "...#####...", "....###....", "....###....", "...#####...", "..#######..", "..#######..", "..........." },
    n = { "...........", "...##......", "...#####...", "..##.####..", ".#########.", ".###.#####.", "....######.", "...######..", "..########.", "..########.", "..........." },
    b = { "...........", ".....#.....", "....##.....", "...##..#...", "...#..##...", "...#####...", "....###....", "....###....", "..#######..", "..#######..", "..........." },
    r = { "...........", "..##.#.##..", "..#######..", "...#####...", "...#####...", "...#####...", "...#####...", "..#######..", ".#########.", ".#########.", "..........." },
    q = { "...........", ".#...#...#.", ".##.###.##.", ".##.###.##.", ".#########.", "..#######..", "...#####...", "...#####...", "..#######..", ".#########.", "..........." },
    k = { "...........", ".....#.....", "....###....", ".....#.....", "..##.#.##..", ".#########.", ".#########.", "..#######..", "...#####...", "..#######..", "..........." },
}
local function piece(bb, m, white, x, y, u)
    local function on(r, c) return r >= 1 and r <= 11 and c >= 1 and c <= 11 and m[r]:sub(c, c) == "#" end
    for r = 1, 11 do
        for c = 1, 11 do
            local here, near, inner = on(r, c), false, on(r, c)
            for dr = -1, 1 do
                for dc = -1, 1 do
                    local p = on(r + dr, c + dc)
                    if p then near = true end
                    if not p and not (dr ~= 0 and dc ~= 0) then inner = false end
                end
            end
            if near then bb:paintRect(x + (c - 1) * u, y + (r - 1) * u, u, u, (here and (not white or not inner)) and UI.BLACK or UI.WHITE) end
        end
    end
end
function Screen:chessBoard(t, side)
    local cell = math.floor(side / 8)
    local u = math.max(1, math.floor(cell / 11))
    return UI.canvas(cell * 8 + 6, cell * 8 + 6, function(bb, x, y)
        UI.frame(bb, x, y, cell * 8 + 6, cell * 8 + 6, 3)
        for r = 1, 8 do
            local row = t.rows[r] or ""
            for c = 1, 8 do
                local cx, cy = x + 3 + (c - 1) * cell, y + 3 + (r - 1) * cell
                if (r + c) % 2 == 1 then bb:paintRect(cx, cy, cell, cell, UI.LIGHT) end
                local i = (r - 1) * 8 + (c - 1)
                if t.last and (t.last[1] == i or t.last[2] == i) then UI.frame(bb, cx + 1, cy + 1, cell - 2, cell - 2, 2) end
                local v = row:sub(c, c)
                local m = v ~= "." and v ~= "" and PIECES[v:lower()]
                if m then piece(bb, m, v:match("%u") ~= nil, cx + math.floor((cell - 11 * u) / 2), cy + math.floor((cell - 11 * u) / 2), u) end
            end
        end
    end)
end

-- Tilewords: 15 x 15, the letters in squares; premium squares as on the server (a dot for a letter, 2 or 3 for a word)
local PREM = { "W..l...W", ".D...t..", "..D...l.", "l..D...l", "....D...", ".t...t..", "..l...l.", "W..l...D" }
local function prem(r, c)   -- 1-based
    r, c = r - 1, c - 1
    local rr, cc = r > 7 and 14 - r or r, c > 7 and 14 - c or c
    return PREM[rr + 1]:sub(cc + 1, cc + 1)
end
function Screen:wordBoard(t, side)
    local cell = math.floor(side / 15)
    local hint = {}
    for r, c, ch in (t.hint or ""):gmatch("(%d+),(%d+),([^;]+)") do hint[(tonumber(r) + 1) .. "," .. (tonumber(c) + 1)] = ch end
    local rows = {}
    for r = 1, 15 do
        local cells = {}
        for c = 1, 15 do
            local v = (t.rows[r] or ""):sub(c, c)
            local h = hint[r .. "," .. c]
            local letter = (v ~= "." and v ~= "") and v or h
            local mark = ""
            if not letter then
                local p = prem(r, c)
                mark = (r == 8 and c == 8) and "★" or p == "D" and "2" or p == "W" and "3" or p == "l" and "·" or p == "t" and "•" or ""
            end
            table.insert(cells, FrameContainer:new{ bordersize = letter and (h and UI.px(3) or UI.px(1)) or 0, padding = 0, margin = 0,
                color = UI.BLACK, background = UI.WHITE,
                UI.center(cell - (letter and (h and 2 * UI.px(3) or 2 * UI.px(1)) or 0), cell - (letter and (h and 2 * UI.px(3) or 2 * UI.px(1)) or 0),
                    UI.line(letter and letter:upper() or mark, letter and math.max(8, math.floor(cell / UI.px(2))) or 12, letter ~= nil, cell)) })
        end
        table.insert(rows, UI.row(cells))
    end
    return FrameContainer:new{ bordersize = UI.px(2), padding = 0, margin = 0, color = UI.BLACK, background = UI.WHITE, UI.column(rows) }
end

------------------------------------------------------------------------------------------------- the games played here

function Screen:drawSoloList()
    return self:page_("On this reader", nil, function(cw, ch)
        local col = { UI.text(self.note or L("No phones? Play here, passed around."), 20, true, cw), UI.vspace(UI.px(12)) }
        local rh = math.min(UI.px(66), math.floor((ch - UI.px(50)) / #Solo.GAMES))
        for _, g in ipairs(Solo.GAMES) do
            table.insert(col, self:gameRow(g, L(SOLO_SUB[g]), cw, rh, "Start", function() self:pickSolo(g) end))
        end
        return UI.column(col)
    end, { { "Back", function() self.note = nil; self:go(self.server and self.server:running() and "table" or "home") end } })
end

function Screen:soloButtons(go, cb, off)
    return { { "End", function() self:go("sololist") end }, { go, cb, { primary = not off, disabled = off } } }
end

function Screen:drawSolo()
    local s = self.solo
    local g = s.game
    local here = L("on this reader")
    local redraw = function() self:render() end
    if g == "talk" then
        local text, deck = s:text()
        return self:page_("Tell me more", here, function(cw, ch)
            local col = { self:framed(deck, text, cw, 28), UI.vspace(UI.px(14)), UI.text(L("Read it out and answer. Then pass the reader on."), 18, false, cw) }
            local used = 0
            for _, x in ipairs(col) do used = used + x:getSize().h end
            table.insert(col, UI.vspace(math.max(UI.px(10), ch - used - BH())))
            table.insert(col, UI.button(string.format(L("Deck: %s"), s:deckName() or L("all")), cw, BH(), function() s:nextDeck(); redraw() end))
            return UI.column(col)
        end, self:soloButtons("Next card", function() s:next(); redraw() end))
    elseif g == "likely" then
        return self:page_("Most likely to", here, function(cw)
            return UI.column({ self:framed(L("Who is most likely to …"), s:text(), cw, 28), UI.vspace(UI.px(16)),
                UI.text(L("On three, everybody points at somebody."), 20, true, cw), UI.vspace(UI.px(6)),
                UI.text(L("Whoever gets the most fingers says why not."), 18, false, cw) })
        end, self:soloButtons("Next question", function() s:next(); redraw() end))
    elseif g == "rather" then
        local a, b = s:text()
        return self:page_("Would you rather", here, function(cw)
            return UI.column({ self:framed(L("Would you rather"), a, cw, 26), UI.vspace(UI.px(10)), self:framed(L("or"), b, cw, 26), UI.vspace(UI.px(16)),
                UI.text(L("Hands up for the first, then for the second."), 18, false, cw) })
        end, self:soloButtons("Next question", function() s:next(); redraw() end))
    elseif g == "spy" then
        local cat, word, odd = s:text()
        if s.step == "count" then
            return self:page_("Imposter", here, function(cw)
                local bw, gap = math.floor((cw - 2 * UI.px(12)) / 3), UI.px(12)
                local col = { UI.line(L("How many play?"), 26, true, cw), UI.vspace(UI.px(6)),
                    UI.text(L("Everybody gets the same word, except one."), 18, false, cw), UI.vspace(UI.px(20)) }
                for r = 0, 1 do
                    local row = {}
                    for k = 0, 2 do
                        local n = 3 + r * 3 + k
                        table.insert(row, UI.button(tostring(n), bw, UI.px(70), function() s.players = n; redraw() end, { size = 28, primary = n == s.players }))
                        if k < 2 then table.insert(row, UI.hspace(gap)) end
                    end
                    table.insert(col, UI.row(row))
                    table.insert(col, UI.vspace(gap))
                end
                return UI.column(col)
            end, self:soloButtons("Deal the words", function() s:deal(); self:render(true) end))
        elseif s.step == "pass" then
            return self:page_("Imposter", here, function(cw, ch)
                return UI.center(cw, ch, UI.column({ UI.line(string.format(L("Player %d of %d"), s.who, s.players), 30, true, cw), UI.vspace(UI.px(14)),
                    UI.text(L("Take the reader. Nobody else looks."), 20, false, cw, { align = "center" }), UI.vspace(UI.px(30)),
                    UI.button(L("Show my word"), cw, UI.px(76), function() s:look(); self:render(true) end, { primary = true, size = 24 }) }, "center"))
            end, { { "End", function() self:go("sololist") end } })
        elseif s.step == "look" then
            return self:page_("Imposter", here, function(cw)
                return UI.column({ UI.line(string.format(L("Player %d"), s.who), 22, true, cw), UI.vspace(UI.px(12)),
                    self:framed(cat, s:myWord(), cw, 34), UI.vspace(UI.px(14)), UI.text(L("Remember it, then hide it."), 18, false, cw) })
            end, { { s.who < s.players and "Hide and pass on" or "Hide: everybody has one", function() s:hide(); self:render(true) end, { primary = true } } })
        elseif s.step == "talk" then
            return self:page_("Imposter", here, function(cw)
                return UI.column({ UI.line(L("Everybody has a word."), 26, true, cw), UI.vspace(UI.px(14)),
                    UI.text(L("Player 1 begins: in turn, say one word that fits. Not too clear: one of you has another word and should not notice."), 20, false, cw),
                    UI.vspace(UI.px(14)), UI.text(L("Then, on three, point at the imposter."), 20, true, cw) })
            end, { { "End", function() self:go("sololist") end }, { "Show the imposter", function() s:reveal(); self:render(true) end, { primary = true } } })
        else
            return self:page_("Imposter", here, function(cw)
                return UI.column({ self:framed(L("The imposter was"), string.format(L("Player %d"), s.odd), cw, 34), UI.vspace(UI.px(16)),
                    UI.line(L("Everybody: ") .. word, 24, false, cw), UI.vspace(UI.px(6)), UI.line(L("Imposter: ") .. odd, 24, false, cw) })
            end, self:soloButtons("New round", function() s:again(); self:render(true) end))
        end
    elseif g == "bingo" then
        local cur = s:current()
        return self:page_("Bingo", string.format(L("question %d of %d"), s.drawn, #s.ord), function(cw, ch)
            local head = UI.text(s:yearText(cur), 24, true, cw, { height = UI.px(70) })
            local status = UI.text(s.bingo and L("Bingo! Four in a line.") or L("On the card? Who has a story tells it, then tap it."), s.bingo and 22 or 16, s.bingo, cw)
            local gh = ch - head:getSize().h - status:getSize().h - UI.px(20)
            local gap = UI.px(6)
            local cwid, chei = math.floor((cw - 3 * gap) / 4), math.floor((gh - 3 * gap) / 4)
            local rows = {}
            for r = 0, 3 do
                local cells = {}
                for c = 0, 3 do
                    local i = r * 4 + c + 1
                    local q = s.card[i]
                    local on, open = s.marks[i], s:isDrawn(q)
                    local b = (q == cur and not on) and UI.px(4) or open and UI.px(2) or UI.px(1)
                    local fg, bg = on and UI.WHITE or (open and UI.BLACK or UI.GRAY), on and UI.BLACK or UI.WHITE
                    local box = FrameContainer:new{ bordersize = b, padding = 0, margin = 0, radius = UI.px(4), color = UI.BLACK, background = bg,
                        UI.center(cwid - 2 * b, chei - 2 * b, UI.text(s:yearText(q), 14, on or q == cur, cwid - 2 * b - UI.px(8),
                            { align = "center", fg = fg, bg = bg, height = chei - 2 * b - UI.px(6) })) }
                    table.insert(cells, UI.Tap:new{ width = cwid, height = chei, callback = function() if s:tap(i) then redraw() end end, box })
                    if c < 3 then table.insert(cells, UI.hspace(gap)) end
                end
                table.insert(rows, UI.row(cells))
                if r < 3 then table.insert(rows, UI.vspace(gap)) end
            end
            return UI.column({ head, UI.vspace(UI.px(6)), status, UI.vspace(UI.px(14)), UI.column(rows) })
        end, self:soloButtons(s:left() > 0 and "Next question" or "No questions left", function() s:draw(); redraw() end, s:left() <= 0 or s.bingo))
    elseif g == "fourrow" then
        local sub = s.winner == 3 and L("a draw") or s.winner > 0 and (s.winner == 1 and L("Solid wins!") or L("Ring wins!"))
            or (s.turn == 1 and L("Solid to move") or L("Ring to move"))
        return self:page_("Four in a Row", sub, function(cw, ch)
            local rows = {}
            for r = 1, 6 do
                local t = {}
                for c = 1, 7 do t[c] = tostring(s.board[r][c]) end
                rows[r] = table.concat(t)
            end
            local info = UI.text(s.winner > 0 and sub or L("Tap a column to drop a disc. Then pass the reader."), s.winner > 0 and 24 or 18, s.winner > 0, cw, { align = "center" })
            local board = self:fourBoard(rows, ch - info:getSize().h - UI.px(20), cw, function(k) if s:drop(k) then redraw() end end,
                function(r, c) return s:onLine(r, c) end)
            return UI.column({ UI.center(cw, board:getSize().h, board), UI.vspace(UI.px(14)), info }, "center")
        end, self:soloButtons("New game", function() s:clearBoard(); self:render(true) end, s.moves == 0))
    end
end

----------------------------------------------------------------------------------------------------------------- doing

function Screen:go(view)
    self.view = view
    self:render(true)
end

function Screen:notice(text)
    UIManager:show(InfoMessage:new{ text = text, timeout = 4 })
end

function Screen:startTable()
    if not self.server then return end
    local NetworkMgr = require("ui/network/manager")
    local go = function()
        local ok, why, detail = self.server:start()
        if not ok then
            self.note = why == "no-server" and string.format(L("This reader (%s) has no games server in the plugin."), detail or "?")
                or L("The table did not start.") .. (detail and ("\n" .. detail:sub(1, 200)) or "")
            self:render()
            return
        end
        self.note, self.url = nil, self.server:url()
        if not self.url then
            self.server:stop()
            self.note = L("No Wi-Fi: the phones need the same network.")
            self:render()
            return
        end
        self:keepAwake(true)
        self.t = Table.parse(self.server:text() or "")
        self.raw = nil
        self.page = 1
        self:go("table")
        UIManager:scheduleIn(1, self.tick)
    end
    if NetworkMgr.runWhenConnected then NetworkMgr:runWhenConnected(go) else go() end
end

function Screen:stopTable()
    UIManager:unschedule(self.tick)
    if self.server then self.server:stop() end
    self:keepAwake(false)
    self.t, self.codeView = Table.parse(""), false
    self:go("home")
end

-- while the table is on the reader stays awake (the phones talk to it)
function Screen:keepAwake(on)
    local PluginShare = require("pluginshare")
    if on and not self.awake then
        UIManager:preventStandby()
        self.prev_pause, PluginShare.pause_auto_suspend = PluginShare.pause_auto_suspend, true
        self.awake = true
    elseif not on and self.awake then
        UIManager:allowStandby()
        PluginShare.pause_auto_suspend = self.prev_pause
        self.awake = false
    end
end

function Screen:onTick()
    if not (self.server and self.server:running()) then
        self:keepAwake(false)
        self.t = Table.parse("")
        if self.view == "table" or self.view == "lang" or self.view == "kinds" then self.note = L("The table stopped."); self:go("home") end
        return
    end
    if self.server.started and os.time() - self.server.started > 3 * 3600 then   -- three hours: somebody forgot it
        self:stopTable()
        return
    end
    if Device:isKindle() and Device.powerd and Device.powerd.resetT1Timeout then   -- the Kindle's own screensaver ignores KOReader's pause
        if not self.last_wake or os.time() - self.last_wake > 60 then self.last_wake = os.time(); Device.powerd:resetT1Timeout() end
    end
    local raw = self.server:text()
    if raw and raw ~= self.raw then
        local was = self.t.game
        self.raw, self.t = raw, Table.parse(raw)
        if self.view == "table" then
            if was ~= self.t.game then self.codeView = false end
            self:render(was ~= self.t.game)
        end
    end
    UIManager:scheduleIn(1, self.tick)
end

function Screen:post(path, body)
    local err = self.server and self.server:post(path, body)
    if err then self:notice(L(err)) end
    return err
end

function Screen:pickGame(g)
    local few = #self.t.players < GAME[g].min
    if few and soloable(g) then return self:pickSolo(g) end
    if few then return end
    if g == "backspin" then self.changing = false; return self:go("kinds") end
    if GAME[g].nolang then
        if not self:post("/api/kstart", "game=" .. g .. "&lang=en&deck=4") then self.codeView = false end
        return
    end
    self.pick = g
    self:go("lang")
end

function Screen:pickSolo(g)
    self.pick = g
    if g == "fourrow" then self.solo = Solo.new("fourrow", 1); return self:go("solo") end
    self:go("sololang")
end

function Screen:chooseLanguage(lang)
    local g = self.pick
    if self.view == "sololang" then
        self.solo = Solo.new(g, lang)
        return self:go("solo")
    end
    local body = "game=" .. g .. "&lang=" .. (lang == 2 and "de" or "en") .. "&deck=4" .. (g == "bingo" and ("&mode=" .. self.bkind) or "")
    if not self:post("/api/kstart", body) then
        self.codeView = false
        self.view = "table"
        self:render(true)
    end
end

function Screen:endGame()
    self:post("/api/kstart", "game=none&lang=en")
end

function Screen:onClose()
    if self.server and self.server:running() then
        UIManager:show(ConfirmBox:new{ text = L("Stop the table and close NoBoredGames?"), ok_text = L("Stop"), ok_callback = function()
            self:stopTable()
            UIManager:close(self)
        end })
        return true
    end
    UIManager:close(self)
    return true
end

function Screen:onCloseWidget()
    UIManager:unschedule(self.tick)
    if self.server and self.server:running() then self.server:stop() end
    self:keepAwake(false)
    UIManager:setDirty(nil, "full")
end

return Screen
