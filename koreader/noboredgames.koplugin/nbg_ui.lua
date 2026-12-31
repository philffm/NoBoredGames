--[[--
The small set of pieces NoBoredGames' screens are made of, on top of KOReader's widgets: black on white, a thick
frame for the one thing to do next (a filled button), pixel art from nbg_pixels.lua, and boards drawn by hand.
--]]--

local Blitbuffer = require("ffi/blitbuffer")
local CenterContainer = require("ui/widget/container/centercontainer")
local Device = require("device")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geom = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local InputContainer = require("ui/widget/container/inputcontainer")
local LeftContainer = require("ui/widget/container/leftcontainer")
local LineWidget = require("ui/widget/linewidget")
local TextBoxWidget = require("ui/widget/textboxwidget")
local TextWidget = require("ui/widget/textwidget")
local VerticalGroup = require("ui/widget/verticalgroup")
local VerticalSpan = require("ui/widget/verticalspan")
local Widget = require("ui/widget/widget")
local Screen = Device.screen

local UI = {}

UI.BLACK, UI.WHITE = Blitbuffer.COLOR_BLACK, Blitbuffer.COLOR_WHITE
UI.GRAY, UI.LIGHT = Blitbuffer.COLOR_DARK_GRAY, Blitbuffer.COLOR_LIGHT_GRAY

--- The accent of the pixel art: pumpkin orange on a colour screen, else dark grey.
function UI.accent()
    if Screen.isColorEnabled and Screen:isColorEnabled() and Blitbuffer.ColorRGB32 then
        return Blitbuffer.ColorRGB32(0xb4, 0x46, 0x1c, 0xff)
    end
    return Blitbuffer.COLOR_DARK_GRAY
end

function UI.px(n) return Screen:scaleBySize(n) end
function UI.W() return Screen:getWidth() end
function UI.H() return Screen:getHeight() end

local faces = {}
--- A font: size in KOReader's points (it scales them to the screen), bold or not.
function UI.face(size, bold)
    local k = size .. (bold and "b" or "")
    if not faces[k] then faces[k] = Font:getFace(bold and "smalltfont" or "cfont", size) end
    return faces[k]
end

--- One line of text, cut to the width.
function UI.line(text, size, bold, width, color)
    return TextWidget:new{ text = text or "", face = UI.face(size, bold), max_width = width, fgcolor = color or UI.BLACK }
end

--- Wrapped text; height: cut to it (an ellipsis shows what was left out).
function UI.text(text, size, bold, width, opts)
    opts = opts or {}
    return TextBoxWidget:new{ text = text or "", face = UI.face(size, bold), width = width, alignment = opts.align or "left",
        height = opts.height, height_overflow_show_ellipsis = opts.height ~= nil, fgcolor = opts.fg or UI.BLACK, bgcolor = opts.bg or UI.WHITE }
end

function UI.vspace(h) return VerticalSpan:new{ width = h } end
function UI.hspace(w) return HorizontalSpan:new{ width = w } end
function UI.rule(w, thick) return LineWidget:new{ dimen = Geom:new{ w = w, h = thick or UI.px(1) }, background = UI.BLACK } end

--- A column of widgets, left-aligned; nil entries are skipped.
function UI.column(list, align)
    local g = VerticalGroup:new{ align = align or "left" }
    for _, w in ipairs(list) do if w then table.insert(g, w) end end
    return g
end
function UI.row(list, align)
    local g = HorizontalGroup:new{ align = align or "center" }
    for _, w in ipairs(list) do if w then table.insert(g, w) end end
    return g
end

--- A widget at a fixed size, left and vertically centred.
function UI.box(w, h, child)
    return LeftContainer:new{ dimen = Geom:new{ w = w, h = h }, child }
end
function UI.center(w, h, child)
    return CenterContainer:new{ dimen = Geom:new{ w = w, h = h }, child }
end

-- Something that answers a tap: its callback gets the gesture (ges.pos) and the widget (its dimen has where it is).
local Tap = InputContainer:extend{ width = 0, height = 0, callback = nil }
function Tap:init()
    self.dimen = Geom:new{ x = 0, y = 0, w = self.width, h = self.height }
    self.ges_events = { TapSelect = { GestureRange:new{ ges = "tap", range = self.dimen } } }
end
function Tap:onTapSelect(_, ges)
    if self.callback then self.callback(ges, self) end
    return true
end
UI.Tap = Tap

--- A button. opts: primary (filled black), disabled, size (font), bold (default true), align.
function UI.button(text, w, h, callback, opts)
    opts = opts or {}
    local b = opts.primary and UI.px(3) or UI.px(2)
    local fg = opts.primary and UI.WHITE or (opts.disabled and UI.GRAY or UI.BLACK)
    local bg = opts.primary and UI.BLACK or UI.WHITE
    local label = UI.text(text, opts.size or 20, opts.bold ~= false, w - 2 * b - UI.px(12), { align = "center", fg = fg, bg = bg })
    local frame = FrameContainer:new{
        bordersize = b, color = opts.disabled and UI.GRAY or UI.BLACK, background = bg, radius = UI.px(8), padding = 0, margin = 0,
        UI.center(w - 2 * b, h - 2 * b, label),
    }
    return Tap:new{ width = w, height = h, callback = (not opts.disabled) and callback or nil, frame }
end

-- Drawn by hand: a function paints into the screen buffer at x, y.
local Canvas = Widget:extend{ width = 0, height = 0, draw = nil }
function Canvas:init() self.dimen = Geom:new{ w = self.width, h = self.height } end
function Canvas:getSize() return self.dimen end
function Canvas:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y = x, y
    if self.draw then self.draw(bb, x, y) end
end
function UI.canvas(w, h, draw) return Canvas:new{ width = w, height = h, draw = draw } end

--- Pixel art ("#" ink, "o" accent, "." nothing) at u screen pixels per cell.
function UI.paintPixels(bb, rows, x, y, u)
    local acc = UI.accent()
    for j, r in ipairs(rows) do
        for i = 1, #r do
            local c = r:sub(i, i)
            if c ~= "." then bb:paintRect(x + (i - 1) * u, y + (j - 1) * u, u, u, c == "#" and UI.BLACK or acc) end
        end
    end
end
function UI.pixels(rows, u)
    return UI.canvas(#rows[1] * u, #rows * u, function(bb, x, y) UI.paintPixels(bb, rows, x, y, u) end)
end

--- A filled circle (by lines, as the Palm app draws it).
function UI.disc(bb, cx, cy, r, color)
    local x = r
    for y = 0, r do
        while x * x + y * y > r * r + r do x = x - 1 end
        bb:paintRect(cx - x, cy - y, 2 * x + 1, 1, color)
        bb:paintRect(cx - x, cy + y, 2 * x + 1, 1, color)
    end
end

--- A frame of thickness t.
function UI.frame(bb, x, y, w, h, t, color)
    color = color or UI.BLACK
    bb:paintRect(x, y, w, t, color); bb:paintRect(x, y + h - t, w, t, color)
    bb:paintRect(x, y, t, h, color); bb:paintRect(x + w - t, y, t, h, color)
end

--- The QR code of a text, as big as fits in a square of this side (black on white, also in night mode).
function UI.qr(text, side)
    local ok, QRWidget = pcall(require, "ui/widget/qrwidget")
    if ok and text then
        local q = QRWidget:new{ text = text, width = side, height = side }
        if q.image or q._bb or q.file then return UI.center(side, side, q) end
    end
    return UI.center(side, side, UI.text(text or "", 18, true, side, { align = "center" }))
end

return UI
