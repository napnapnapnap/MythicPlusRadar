-- Groups: reads the Group Finder's search results into tables, and runs the searches.
--
-- 7.3.5 API (Blizzard's FrameXML/LFGList.lua):
--   C_LFGList.Search(categoryID, searchTerms, filter, preferredFilters, languages)
--   C_LFGList.GetSearchResultInfo(id) -> id, activityID, name, comment, voiceChat, iLvl,
--     honorLevel, age, numBNetFriends, numCharFriends, numGuildMates, isDelisted, leaderName,
--     numMembers, isAutoAccept
--   C_LFGList.GetSearchResultMemberCounts(id) -> { TANK, HEALER, DAMAGER, NOROLE,
--     TANK_REMAINING, HEALER_REMAINING, DAMAGER_REMAINING }
--   C_LFGList.GetSearchResultMemberInfo(id, i) -> role, class, classLocalized
--
-- The game only lets an addon search during a click or key press on the addon's own frames: a
-- timer, or a hook on movement, camera clicks or action buttons, is blocked. So a due search runs
-- when the window opens (/mp, typed with Enter) or on a click or scroll on it, and the Refresh
-- button searches any time.

local ADDON, ns = ...
local L = ns.L

-- Mythic Keystone GroupFinderActivity IDs, with the English short names players type: the word
-- filters find them, like the dungeon's own name. Any other activity whose name ends in the same
-- "(Mythic Keystone)" as Eye of Azshara's counts too (see isKeystone).
local KEYSTONE_ACTIVITIES = {
    [459] = "eoa",              -- Eye of Azshara
    [460] = "dht",              -- Darkheart Thicket
    [461] = "hov",              -- Halls of Valor
    [462] = "nl",               -- Neltharion's Lair
    [463] = "brh",              -- Black Rook Hold
    [464] = "votw vault",       -- Vault of the Wardens
    [465] = "mos maw",          -- Maw of Souls
    [466] = "cos",              -- Court of Stars
    [467] = "arc arcway",       -- The Arcway
    [471] = "kara lkara lower", -- Lower Karazhan
    [473] = "kara ukara upper", -- Upper Karazhan
    [476] = "cath coen",        -- Cathedral of Eternal Night
    [486] = "seat sott",        -- Seat of the Triumvirate
}

-- Tag shown in front of a group's title for each application status.
local function tag(color, text)
    return "|cff" .. color .. "[" .. text .. "]|r"
end
ns.APP_TAGS = {
    applied = tag("00ff00", L["applied"]),
    invited = tag("00ff00", L["invited"]),
    inviteaccepted = tag("00ff00", L["joined"]),
    declined = tag("ff4040", L["declined"]),
    declined_full = tag("ff4040", L["full"]),
    declined_delisted = tag("ff4040", L["delisted"]),
    invitedeclined = tag("999999", L["invite declined"]),
    timedout = tag("999999", L["expired"]),
    cancelled = tag("999999", L["cancelled"]),
    failed = tag("ff4040", L["failed"]),
}
ns.DELISTED_TAG = tag("999999", L["delisted"]) -- gone since the last refresh
ns.FRIEND_TAG = tag("82c5ff", L["friend"])     -- friends or guild mates in the group
ns.IGNORED_TAG = tag("ff4040", L["ignored"])   -- the leader is on the player's ignore list

-- The leader `name` is on the player's ignore list.
function ns.IsIgnored(name)
    return name ~= nil and type(IsIgnored) == "function" and IsIgnored(name) and true or false
end

ns.groups = {}   -- keystone groups of the current results, and the groups we applied to
ns.byId = {}     -- [resultID] = group
ns.rebuilds = 0  -- how many times ns.groups was read again

-- Search state, shown in the window's status line.
local state = {
    searching = false, -- our search waits for its answer
    startedAt = 0,
    nextAt = 0,        -- when the next automatic search is due (GetTime())
    failure = nil,     -- why the last search failed
    receivedAt = nil,  -- GetTime() when the current results arrived
    newSince = nil,    -- groups listed after this (the previous results) are new; nil: none
}
ns.state = state

-- ---------------------------------------------------------------------------
-- Reading the results
-- ---------------------------------------------------------------------------

-- "Mythic Keystone" (or its translation): the bracketed end of a keystone activity's name.
local keystoneSuffix

local function nameSuffix(name)
    return name and name:match("%(([^()]+)%)%s*$")
end

local function isKeystone(activityID, fullName)
    if KEYSTONE_ACTIVITIES[activityID] then
        return true
    end
    if keystoneSuffix == nil then
        keystoneSuffix = nameSuffix(C_LFGList.GetActivityInfo(459)) or false
    end
    return keystoneSuffix and nameSuffix(fullName) == keystoneSuffix or false
end

-- "Court of Stars (Mythic Keystone)" -> "Court of Stars".
local function dungeonName(fullName, activityID)
    if not fullName then
        return "#" .. activityID
    end
    local short = fullName:gsub("%s*%([^()]+%)%s*$", "")
    return short ~= "" and short or fullName
end

-- Words that make a one-digit number before them a count, not a key level: "2 dps", "1 heal",
-- "2 chest" (but "15 chest" is a key level).
local COUNT_WORDS = { "dps", "dd", "heal", "tank", "chest", "coffre", "soin", "member", "more", "people", "spot",
    "place" }

-- The key level players write: the number after a "+" (2 to 99). Otherwise, unless `plusOnly`,
-- the first number from 2 to 99 (item levels like 940 are skipped) that isn't a count: "LF2M",
-- "2/5", "x2", "2x", "2 dps", "1 heal", "2 chest".
local function keyLevel(text, plusOnly)
    for number in text:gmatch("%+%s*(%d+)") do
        local plus = tonumber(number)
        if plus and plus >= 2 and plus < 100 then
            return plus
        end
    end
    if plusOnly then
        return nil
    end
    text = text:lower():gsub("%f[%w]lf%s*%d+%s*m%f[%W]", " ")
    text = text:gsub("%d+%s*/%s*%d+", " "):gsub("%f[%w]x%s*%d%f[%D]", " "):gsub("%f[%d]%d%s*x%f[%W]", " ")
    for _, word in ipairs(COUNT_WORDS) do
        text = text:gsub("%f[%d]%d%s*" .. word, " ")
    end
    for number in text:gmatch("%d+") do
        local n = tonumber(number)
        if n and n >= 2 and n < 100 then
            return n
        end
    end
end

-- A group's members: { role = "TANK"/"HEALER"/"DAMAGER" (or something else when unknown),
-- class = "PALADIN", name = "Paladin" }. The server may send them a little after the listing; a
-- LFG_LIST_SEARCH_RESULT_UPDATED then re-reads the group.
local function readMembers(id, numMembers)
    local members = {}
    for i = 1, numMembers or 0 do
        local role, class, classLocalized = C_LFGList.GetSearchResultMemberInfo(id, i)
        if class then
            members[#members + 1] = { role = role, class = class, name = classLocalized or class }
        end
    end
    return members
end

-- A group as a table: keystone groups only, unless `anyActivity` (for our applications).
local function readGroup(id, anyActivity)
    local _, activityID, name, comment, _, iLvl, _, age, bnetFriends, charFriends, guildMates,
        isDelisted, leaderName, numMembers, isAutoAccept = C_LFGList.GetSearchResultInfo(id)
    if not activityID then
        return nil
    end
    local fullName, _, _, _, _, _, _, maxPlayers = C_LFGList.GetActivityInfo(activityID)
    local keystone = isKeystone(activityID, fullName)
    if not keystone and not anyActivity then
        return nil
    end
    name, comment = name or "", comment or ""
    local _, appStatus, pendingStatus = C_LFGList.GetApplicationInfo(id)
    local status = pendingStatus or appStatus
    local dungeon = keystone and dungeonName(fullName, activityID) or fullName or ("#" .. activityID)
    local shortNames = KEYSTONE_ACTIVITIES[activityID] or ""
    return {
        id = id,
        activityID = activityID,
        dungeon = dungeon,
        title = name,
        comment = comment,
        ilvl = iLvl or 0,
        age = age or 0,
        leader = leaderName,
        autoAccept = isAutoAccept,
        friends = (bnetFriends or 0) + (charFriends or 0) + (guildMates or 0),
        delisted = isDelisted,
        counts = C_LFGList.GetSearchResultMemberCounts(id) or {},
        members = readMembers(id, numMembers),
        maxPlayers = maxPlayers or 5,
        -- From the title; when it has none, a "+15" in the comment.
        key = keyLevel(name) or keyLevel(comment, true),
        -- What the word filters search: the title, the comment, the dungeon and its short names.
        text = (name .. " " .. comment .. " " .. dungeon .. " " .. shortNames):lower(),
        app = ns.APP_TAGS[status] and status or nil, -- our application to it, if any
    }
end

-- Reads every keystone group of the current search results, plus the groups we applied to: the
-- server leaves those out of the results and the Group Finder lists them separately
-- (C_LFGList.GetApplications), as we do.
function ns.Rebuild()
    local old, groups, byId = ns.byId, ns.groups, {}
    wipe(groups)
    ns.byId = byId
    ns.rebuilds = ns.rebuilds + 1
    local _, ids = C_LFGList.GetSearchResults()
    local base = state.receivedAt or GetTime()
    for _, id in ipairs(ids or {}) do
        local g = readGroup(id)
        if g then
            g.listedAt = base - g.age
            -- Listed since our previous results (a second's margin: ages are whole seconds).
            g.new = state.newSince ~= nil and g.listedAt > state.newSince + 1
            groups[#groups + 1] = g
            byId[id] = g
        end
    end
    for _, id in ipairs(C_LFGList.GetApplications() or {}) do
        if not byId[id] then
            local g = readGroup(id, true)
            if g then
                -- Its age comes from an older search: keep the time we worked out then.
                g.listedAt = old[id] and old[id].listedAt or (base - g.age)
                groups[#groups + 1] = g
                byId[id] = g
            end
        end
    end
end

-- Re-reads one group after the server changed it (late leader name, members, delisting).
function ns.UpdateGroup(id)
    local old = ns.byId[id]
    if not old then
        return
    end
    local g = readGroup(id)
    if not g then
        old.delisted = true
        return
    end
    for k, v in pairs(g) do
        if k ~= "age" then -- keep the time it was listed
            old[k] = v
        end
    end
end

-- ---------------------------------------------------------------------------
-- Searching
-- ---------------------------------------------------------------------------

local blockedTriggers = {} -- triggers the game blocked a search from, this session
local inSearch, searchWasBlocked
local inCancel, cancelWasBlocked

-- Why an automatic search has to wait, if it does.
function ns.PausedReason()
    if PVEFrame and PVEFrame:IsShown() then
        -- A search now would replace what the player is browsing there.
        return L["Group Finder open"]
    end
    if LFGListApplicationDialog and LFGListApplicationDialog:IsShown() then
        -- New results close Blizzard's sign-up dialog.
        return L["sign-up open"]
    end
end

-- Waits for the answer to a search that has just started. Called by ns.Search, and when the Group
-- Finder's Find a Group has just run our very search for us: its results then count as ours (new
-- groups are marked) and no second search runs.
function ns.AdoptSearch()
    state.searching, state.startedAt = true, GetTime()
    state.nextAt = state.startedAt + ns.INTERVAL
    state.failure = nil
end

-- Searches the Dungeons category with the call the Group Finder makes for an empty search box
-- (LFGListSearchPanel_DoSearch), so both see the same groups. Only call it from a click, scroll
-- or key press handler. `trigger`: "open", "button" (Refresh), "key" (/mp refresh or its key
-- binding), "window" or "wheel".
function ns.Search(trigger)
    ns.AdoptSearch()
    -- A blocked call fires ADDON_ACTION_BLOCKED while it runs; onBlocked sets the flag.
    inSearch, searchWasBlocked = true, false
    C_LFGList.Search(ns.CATEGORY_DUNGEONS, {}, 0, LE_LFG_LIST_FILTER_PVE or 0, C_LFGList.GetLanguageSearchFilter())
    inSearch = false
    if not searchWasBlocked then
        return
    end
    state.searching = false
    state.failure = L["blocked by the game"]
    if trigger == "button" or trigger == "key" then
        ns.say(L["the game blocked the search."])
        return
    end
    -- Skip this trigger for the rest of the session, and let another one search at once.
    blockedTriggers[trigger] = true
    state.nextAt = 0
end

function ns.ClearBlockedTriggers()
    wipe(blockedTriggers)
end

-- The automatic search, if one is due. Only call it from a click, scroll or key press handler.
function ns.TrySearch(trigger)
    if not ns.IsOpen() or not ns.db.auto or blockedTriggers[trigger] then
        return
    end
    local now = GetTime()
    if (state.searching and now - state.startedAt <= ns.SEARCH_TIMEOUT) or now < state.nextAt or ns.PausedReason() then
        return
    end
    ns.Search(trigger)
    ns.QueueRedraw()
end

-- Withdraws our application to group `id`, as the Group Finder's Cancel button does. Only call
-- it from a click.
function ns.CancelApplication(id)
    inCancel, cancelWasBlocked = true, false
    C_LFGList.CancelApplication(id)
    inCancel = false
    if cancelWasBlocked then
        ns.say(L["the game blocked cancelling the application. Cancel it in the Group Finder."])
    end
end

-- Gives up on a search still unanswered after SEARCH_TIMEOUT.
function ns.CheckTimeout()
    if state.searching and GetTime() - state.startedAt > ns.SEARCH_TIMEOUT then
        state.searching = false
        state.failure = L["no answer"]
    end
end

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

ns.On("LFG_LIST_SEARCH_RESULTS_RECEIVED", function()
    -- These may answer someone else's search (the Group Finder, another addon): show them anyway,
    -- since the IDs of older results are no longer valid, and search again ourselves as soon as
    -- we may.
    local ours = state.searching
    if not ours then
        state.nextAt = 0
    end
    state.searching = false
    -- Groups listed since our previous results are new; someone else's results mark none.
    state.newSince = ours and state.receivedAt or nil
    state.receivedAt = GetTime()
    if ns.IsOpen() then
        ns.Rebuild()
        ns.Redraw()
    end
end)

-- A group changed (late leader name, members, delisting): its row changes in place. Rows only
-- move or go at the next refresh, so the one under the mouse stays put.
ns.On("LFG_LIST_SEARCH_RESULT_UPDATED", function(id)
    if ns.IsOpen() and ns.byId[id] then
        ns.UpdateGroup(id)
        ns.QueueRedraw()
    end
end)

-- An application started, changed or ended: the list of our applications changed too.
ns.On("LFG_LIST_APPLICATION_STATUS_UPDATED", function()
    if ns.IsOpen() then
        ns.Rebuild()
        ns.QueueRedraw(true)
    end
end)

ns.On("LFG_LIST_SEARCH_FAILED", function(reason)
    if state.searching then
        state.searching = false
        state.failure = tostring(reason or L["unknown reason"])
        ns.QueueRedraw()
    end
end)

local function onBlocked(addon, func)
    if addon ~= ADDON then
        return
    end
    if inSearch then
        searchWasBlocked = true -- C_LFGList.Search itself; ns.Search handles it
    elseif inCancel then
        cancelWasBlocked = true -- ns.CancelApplication says so
    else
        -- Most likely the sign-up: Blizzard's dialog opened from an addon.
        ns.say(string.format(L["the game blocked %s. If you were signing up, use the Group Finder for that group."], tostring(func)))
    end
end
ns.On("ADDON_ACTION_BLOCKED", onBlocked)
ns.On("ADDON_ACTION_FORBIDDEN", onBlocked)
