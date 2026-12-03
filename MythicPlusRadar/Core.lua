-- Mythic+ Radar: every Mythic+ group from the Group Finder in one window, with filters.
-- /mp or /mpr opens it, and so does the Group Finder on its Dungeons list. Legion 7.3.5
-- (interface 70300).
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
    minKey = 0,           -- key level range; 0: no limit
    maxKey = 0,
    maxAge = 0,
    roles = {},           -- ["Name-Realm"] = { TANK, HEALER, DAMAGER }: Needs, for each character
    sort = "keydesc",     -- "keydesc", "keyasc", "newest" or "gain"
    auto = true,
    upgradesOnly = false, -- only groups that can raise the Legion Key History score
    week = "auto",        -- "auto", "fort" or "tyr": the week type for that score
    weekSetAt = 0,        -- time() when the player set the week; it lapses a week later
    hiddenLeaders = {},   -- [lower-case leader name] = leader name, hidden with the right-click menu
    replaceFinder = true, -- the Group Finder's Dungeons list opens this window instead
    finderNotice = false, -- the chat line explaining that has been shown
    minimapButton = true, -- the minimap button that opens this window
    minimapAngle = 225,   -- where it sits on the minimap's edge, in degrees (0: right)
}

-- Settings saved by older versions and test builds that this version no longer uses. The roles
-- were one setting for all characters before 1.1.0.
local OBSOLETE = { "allLanguages", "debug", "diag", "diagVersion", "blockedTriggers", "alert", "tank", "healer", "dps" }

function ns.say(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffMythic+ Radar|r: " .. msg)
end

-- The roles ticked under Needs for this character. The first time: its specialization's role.
function ns.Roles()
    local db = ns.db
    local who = (UnitName("player") or "?") .. "-" .. (GetRealmName() or "?")
    local roles = db.roles[who]
    if type(roles) ~= "table" then
        roles = { TANK = false, HEALER = false, DAMAGER = false }
        local spec = GetSpecialization and GetSpecialization()
        local role = spec and GetSpecializationRole and GetSpecializationRole(spec)
        if role and roles[role] ~= nil then
            roles[role] = true
        end
        db.roles[who] = roles
    end
    return roles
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
