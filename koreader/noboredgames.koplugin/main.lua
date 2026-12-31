--[[--
NoBoredGames: party games with the reader as the table. Phones on the same Wi-Fi scan a code and play in the browser
(the same games server as Pocket Pumpkin's Palm OS app); without phones some games are played on the reader itself.

@module koplugin.NoBoredGames
--]]--

local DataStorage = require("datastorage")
local Device = require("device")
local Dispatcher = require("dispatcher")
local UIManager = require("ui/uimanager")
local WidgetContainer = require("ui/widget/container/widgetcontainer")
local _ = require("gettext")

local NoBoredGames = WidgetContainer:extend{
    name = "noboredgames",
    is_doc_only = false,
}

local function pluginDir()
    local src = debug.getinfo(1, "S").source
    return (src:sub(1, 1) == "@" and src:sub(2) or src):match("^(.*)/[^/]*$") or "plugins/noboredgames.koplugin"
end

function NoBoredGames:init()
    math.randomseed(os.time())
    Dispatcher:registerAction("noboredgames_open", { category = "none", event = "OpenNoBoredGames", title = _("NoBoredGames"), general = true })
    self.ui.menu:registerToMainMenu(self)
end

function NoBoredGames:addToMainMenu(menu_items)
    menu_items.noboredgames = {
        text = _("NoBoredGames"),
        sorting_hint = "tools",
        callback = function() self:open() end,
    }
end

function NoBoredGames:onOpenNoBoredGames() self:open() return true end

function NoBoredGames:open()
    local Server = require("nbg_server")
    local Screen = require("nbg_screen")
    local data = DataStorage:getDataDir() .. "/noboredgames"
    self.server = self.server or Server.new(pluginDir(), data, { kindle = Device:isKindle() })
    UIManager:show(Screen:new{ server = self.server })
end

-- KOReader quits or the plugin is unloaded: no table left running
function NoBoredGames:onExit()
    if self.server and self.server:running() then self.server:stop() end
end
NoBoredGames.onCloseWidget = NoBoredGames.onExit

return NoBoredGames
