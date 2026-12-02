-- Mythic+ Radar: every Mythic+ group from the Group Finder in one window, with filters.
-- /mp or /mpr opens it. Legion 7.3.5 (interface 70300).
--
-- Files, in load order; they share the addon's private table `ns`:
--   Locale.lua   the window's texts and their translations
--   Core.lua     constants, saved settings, events, slash commands, key bindings
--   Groups.lua   reading the search results, searching
--   Score.lua    Legion Key History score, when that addon is loaded
--   Filters.lua  filters and sorting
--   UI.lua       the window and its right-click menu
-- Bindings.xml (loaded by the game on its own) adds two key bindings.

local ADDON, ns = ...
local L = ns.L

ns.CATEGORY_DUNGEONS = 2 -- the Group Finder's Dungeons category
ns.INTERVAL = 10         -- seconds between automatic searches
ns.SEARCH_TIMEOUT = 15   -- a search still unanswered after this long is given up
ns.MIN_LEVEL = 110       -- Tauri only returns Mythic+ groups to level-110 characters
ns.ROLE_SLOTS = { TANK = 1, HEALER = 1, DAMAGER = 3 } -- in a dungeon group

local DEFAULTS = {
    exclude = "",
    include = "",
    maxAge = 0,
    tank = false,
    healer = false,
    dps = false,
    sort = "keydesc",
    auto = true,
    alert = true,         -- sound and taskbar flash when a refresh finds new matching groups
    upgradesOnly = false, -- only groups that can raise the Legion Key History score
    week = "auto",        -- "auto", "fort" or "tyr": the week type for that score
    hiddenLeaders = {},   -- [lower-case leader name] = true, hidden with the right-click menu
}

-- Settings saved by test builds that this version no longer uses.
local OBSOLETE = { "allLanguages", "debug", "diag", "diagVersion", "blockedTriggers" }

function ns.say(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffMythic+ Radar|r: " .. msg)
end

-- ns.On(event, handler): handler(...) runs for that event once the settings are loaded.
local handlers = {}
local events = CreateFrame("Frame")

function ns.On(event, handler)
    handlers[event] = handler
    events:RegisterEvent(event)
end

events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... == ADDON then
            MythicPlusRadarDB = MythicPlusRadarDB or {}
            local db = MythicPlusRadarDB
            for k, v in pairs(DEFAULTS) do
                if db[k] == nil then
                    db[k] = type(v) == "table" and {} or v
                end
            end
            for _, k in ipairs(OBSOLETE) do
                db[k] = nil
            end
            ns.db = db
            events:UnregisterEvent("ADDON_LOADED")
        end
        return
    end
    local handler = handlers[event]
    if handler and ns.db then
        handler(...)
    end
end)
events:RegisterEvent("ADDON_LOADED")

-- /mp (or /mpr) opens or closes the window; /mp refresh searches now (and opens it if needed).
SLASH_MYTHICPLUSRADAR1 = "/mp"
SLASH_MYTHICPLUSRADAR2 = "/mpr"
SlashCmdList.MYTHICPLUSRADAR = function(msg)
    if not ns.db then
        return
    end
    if strtrim(msg or ""):lower() == "refresh" then
        ns.Refresh()
    else
        ns.Toggle()
    end
end

-- Key bindings (Bindings.xml): Key Bindings > AddOns > Mythic+ Radar.
BINDING_HEADER_MYTHICPLUSRADAR = "Mythic+ Radar"
BINDING_NAME_MYTHICPLUSRADAR_TOGGLE = L["Open or close the window"]
BINDING_NAME_MYTHICPLUSRADAR_REFRESH = L["Refresh the list"]
