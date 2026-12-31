--[[--
The games played on the reader alone, passed around: no Wi-Fi, no phones. Pure Lua (tested in spec/solo_test.lua);
nbg_screen.lua draws them. The questions are the server's (nbg_questions.lua, made from core/).

  local s = Solo.new("likely", 2)      -- a game key, the language (1 English, 2 German)
  s:text()  s:next()                   -- the question shown, the next one

Talk: s.deck (nil: all decks) and s:nextDeck(). Imposter: s.players, s.step ("count", "pass", "look", "talk", "who"),
s:deal(), s:look(), s:hide(), s:reveal(), s:again(). Bingo: s.card (16 question numbers), s.drawn, s.marks[i],
s:tap(i), s.bingo. Four in a Row: s.board[row][col] (0, 1, 2; row 1 on top), s.turn, s:drop(col), s.winner (0, 1, 2,
or 3 for a full board), s.line (the four winning squares).
--]]--

local Q = require("nbg_questions")

local Solo = {}
Solo.__index = Solo

Solo.GAMES = { "talk", "likely", "rather", "spy", "bingo", "fourrow" }   -- what the reader alone can play, in this order

local function shuffled(n, rand)
    local a = {}
    for i = 1, n do a[i] = i end
    for i = n, 2, -1 do
        local j = rand(i)
        a[i], a[j] = a[j], a[i]
    end
    return a
end

--- A new game. rand(n) gives 1..n (math.random by default).
function Solo.new(game, lang, rand)
    local s = setmetatable({ game = game, lang = lang == 2 and 2 or 1, rand = rand or math.random }, Solo)
    if game == "fourrow" then
        s:clearBoard()
    else
        s:order()
        if game == "spy" then s.players, s.step = 4, "count" end
        if game == "bingo" then s:newCard() end
    end
    return s
end

-- the questions in a fresh order: none comes twice until all have come
function Solo:order()
    local n
    if self.game == "talk" then
        n = self.deck and #Q.talk[self.lang][self.deck] or 4 * #Q.talk[self.lang][1]
    else
        n = #Q[self.game == "bingo" and "year" or self.game][self.lang]
    end
    self.ord, self.no = shuffled(n, self.rand), 1
end

function Solo:next()
    self.no = self.no + 1
    if self.no > #self.ord then self:order() end
end

--- The current question. Talk: the text and its deck's name. Would you rather: both sides. Imposter: the category,
--- the word and the odd word.
function Solo:text()
    local k = self.ord[self.no]
    if self.game == "talk" then
        local per = #Q.talk[self.lang][1]
        local d = self.deck or math.floor((k - 1) / per) + 1
        local c = self.deck and k or (k - 1) % per + 1
        return Q.talk[self.lang][d][c], Q.decks[self.lang][d]
    end
    local t = Q[self.game][self.lang][k]
    if self.game == "rather" then return t:match("^(.-)|(.*)$") end
    if self.game == "spy" then return t:match("^(.-)|(.-)|(.*)$") end
    return t
end

--- Talk: the next deck (all, then each in turn).
function Solo:nextDeck()
    if not self.deck then self.deck = 1 elseif self.deck >= #Q.decks[self.lang] then self.deck = nil else self.deck = self.deck + 1 end
    self:order()
end

function Solo:deckName()
    return self.deck and Q.decks[self.lang][self.deck] or nil
end

-- Imposter: everybody looks at their word in turn, one has another
function Solo:deal()
    self.odd, self.who, self.step = self.rand(self.players), 1, "pass"
end
function Solo:look() self.step = "look" end
function Solo:hide()
    if self.who >= self.players then self.step = "talk" else self.who, self.step = self.who + 1, "pass" end
end
function Solo:reveal() self.step = "who" end
function Solo:again()
    self:next()
    self:deal()
end
--- Imposter: the word the player looking now sees.
function Solo:myWord()
    local _, word, odd = self:text()
    return self.who == self.odd and odd or word
end

-- Bingo, my year: one card for everybody; a drawn question that somebody tells about is ticked
local LINES = { {1,2,3,4}, {5,6,7,8}, {9,10,11,12}, {13,14,15,16}, {1,5,9,13}, {2,6,10,14}, {3,7,11,15}, {4,8,12,16}, {1,6,11,16}, {4,7,10,13} }

function Solo:newCard()
    local k = shuffled(#Q.year[self.lang], self.rand)
    self.card, self.marks, self.drawn, self.bingo = {}, {}, 1, false
    for i = 1, 16 do self.card[i], self.marks[i] = k[i], false end
end
--- Bingo: the question drawn now (its number).
function Solo:current() return self.ord[self.drawn] end
function Solo:isDrawn(q)
    for i = 1, self.drawn do if self.ord[i] == q then return true end end
    return false
end
function Solo:left() return #self.ord - self.drawn end
function Solo:draw()
    if self.drawn < #self.ord then self.drawn = self.drawn + 1 end
end
--- Bingo: tick or untick a square; only a drawn question counts. True when it changed.
function Solo:tap(i)
    if self.bingo or not self:isDrawn(self.card[i]) then return false end
    self.marks[i] = not self.marks[i]
    for _, l in ipairs(LINES) do
        if self.marks[l[1]] and self.marks[l[2]] and self.marks[l[3]] and self.marks[l[4]] then self.bingo, self.line = true, l end
    end
    return true
end
function Solo:yearText(q) return Q.year[self.lang][q] end

-- Four in a Row, two at the reader: solid begins
function Solo:clearBoard()
    self.board, self.turn, self.winner, self.line, self.moves = {}, 1, 0, nil, 0
    for r = 1, 6 do
        self.board[r] = {}
        for c = 1, 7 do self.board[r][c] = 0 end
    end
end
--- Four in a Row: the row a disc in this column falls to, or nil when it is full.
function Solo:landing(c)
    for r = 6, 1, -1 do if self.board[r][c] == 0 then return r end end
    return nil
end
--- Four in a Row: the player to move drops a disc. True when it was a move.
function Solo:drop(c)
    if self.winner ~= 0 then return false end
    local r = self:landing(c)
    if not r then return false end
    self.board[r][c], self.moves = self.turn, self.moves + 1
    for _, d in ipairs({ {0, 1}, {1, 0}, {1, 1}, {1, -1} }) do
        local cells = { {r, c} }
        for _, s in ipairs({ 1, -1 }) do
            local rr, cc = r + s * d[1], c + s * d[2]
            while rr >= 1 and rr <= 6 and cc >= 1 and cc <= 7 and self.board[rr][cc] == self.turn do
                table.insert(cells, { rr, cc })
                rr, cc = rr + s * d[1], cc + s * d[2]
            end
        end
        if #cells >= 4 then self.winner, self.line = self.turn, cells break end
    end
    if self.winner == 0 and self.moves == 42 then self.winner = 3 end
    if self.winner == 0 then self.turn = 3 - self.turn end
    return true
end
function Solo:onLine(r, c)
    for _, p in ipairs(self.line or {}) do if p[1] == r and p[2] == c then return true end end
    return false
end

return Solo
