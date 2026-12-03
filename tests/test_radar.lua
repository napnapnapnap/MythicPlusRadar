fire("ADDON_LOADED", "OtherAddon")
MythicPlusRadarDB = { allLanguages = true, debug = true, diag = { x = 1 }, diagVersion = "1.3", blockedTriggers = { wheel = true },
    alert = true, sort = "keyasc", tank = true, healer = false, dps = true }
fire("ADDON_LOADED", "MythicPlusRadar")
local old = MythicPlusRadarDB
check(old.allLanguages == nil and old.debug == nil and old.diag == nil and old.diagVersion == nil and old.blockedTriggers == nil
    and old.alert == nil, "settings of the test builds are removed")
check(old.tank == nil and old.healer == nil and old.dps == nil and type(old.roles) == "table",
    "1.0.0's roles for all characters are removed: they are saved for each character now")
check(old.sort == "keyasc", "existing settings are kept")
old.sort = "keydesc"
check(MythicPlusRadarDB and MythicPlusRadarDB.sort == "keydesc" and MythicPlusRadarDB.auto == true, "defaults applied")
check(SLASH_MYTHICPLUSRADAR1 == "/mp" and SLASH_MYTHICPLUSRADAR2 == "/mpr", "slash commands /mp and /mpr")
local hookedInput = false
for _, name in ipairs(INPUTS) do hookedInput = hookedInput or hooked[name] ~= nil end
check(not hookedInput, "no hooks on movement, camera or action buttons")
local hookNames = {}
for name in pairs(hooked) do hookNames[#hookNames + 1] = name end
check(#hookNames == 2 and hooked.LFGListCategorySelection_StartFindGroup and hooked.GroupFinderFrame_ShowGroupFrame,
    "the only hooks are the Group Finder's Find a Group and its page display")
fire("PLAYER_LOGIN")
local minimapButton = MythicPlusRadarMinimapButton
check(minimapButton and minimapButton._shown and minimapButton._parent == Minimap and minimapButton._point[2] == Minimap,
    "a minimap button at login")
check(rawget(minimapButton, "icon")._texture == 525134, "its icon is the Mythic Keystone's, from the game")

press(SlashCmdList.MYTHICPLUSRADAR, "") -- typed with Enter
window = MythicPlusRadarFrame
check(window and window._shown, "/mp opens the window")
check(UISpecialFrames[1] == "MythicPlusRadarFrame", "Escape closes the window")
check(#calls.search == 1 and calls.blocked == 0, "opening searches at once, inside the Enter key press")
local s = calls.search[1]
check(s.cat == 2 and type(s.terms) == "table" and next(s.terms) == nil and s.filter == 0 and s.preferred == 4,
    "search shape: category 2, empty terms, filter 0, PvE")
check(s.langs.enUS and not s.langs.frFR, "the Group Finder's own language setting is passed")
local languageBox = false
for _, f in ipairs(frames) do
    local t = rawget(f, "text")
    if f._kind == "CheckButton" and t and type(t._text) == "string" and t._text:find("language") then languageBox = true end
end
check(not languageBox, "no language checkbox")
check(textOf("Searching") ~= nil, "status says Searching")

setResults({
    { id = 1, activity = 466, title = "+15 chest", comment = "need tank", age = 120, counts = counts(0, 1, 3), leader = "Alice", ilvl = 940 },
    { id = 2, activity = 459, title = "LF2M EoA 12", age = 30, counts = counts(1, 0, 2), leader = nil },
    { id = 3, activity = 453, title = "+20 mythic not key", age = 10, counts = counts(1, 1, 1) },
    { id = 4, activity = 486, title = "+18 no lust", age = 3000, counts = counts(1, 1, 1), guild = 1 },
    { id = 5, activity = 999, title = "+7 easy|cffff0000red", age = 5, counts = counts(1, 1, 2) },
    { id = 6, activity = 460, title = "+25 dead", age = 1, counts = counts(1, 1, 1), delisted = true },
    { id = 7, activity = 461, title = "HoV weekly", age = 60, counts = counts(1, 0, 3), auto = true },
})
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(column("key") == "+18 | +15 | +12 | +7 | -", "keystone groups only, key high first, no key last: " .. column("key"))
check(column("dungeon") == "Seat of the Triumvirate | Court of Stars | Eye of Azshara | Brand New Dungeon | Halls of Valor",
    "dungeon names without the suffix; unknown keystone activity found by name")
check(column("leader"):find("Alice") and column("leader"):find("?", 1, true), "leader shown, unknown leader as ?")
check(column("age") == "50m | 2m | 30s | 5s | 1m", "ages: " .. column("age"))
check(column("title"):find("+7 easy||cffff0000red", 1, true), "pipe in a title is escaped")
check(column("title"):find("need tank", 1, true), "comment shown after the title")
check(column("title"):find("[auto]", 1, true), "auto-accept marked")
check(column("title"):find("[friend]|r +18 no lust", 1, true), "a group with friends or guild mates is tagged")
check(textOf("5 shown / 5 groups") ~= nil, "count line: " .. tostring(textOf("shown /")))
check(calls.display > 0, "Blizzard role display used")
local aliceRow = shownRows()[2]
check(rawget(aliceRow, "ilvl")._text == 940 and rawget(aliceRow, "ilvl")._color[2] == 1, "an item level the player has: white")
player.ilvl = 930; tick()
check(rawget(aliceRow, "ilvl")._color[1] == 1 and rawget(aliceRow, "ilvl")._color[2] == 0.25,
    "an item level above the player's equipped one: red")
player.ilvl = 940; tick()
ignoredNames.Alice = true; tick()
check(rawget(aliceRow, "title")._text:find("[ignored]|r +15 chest", 1, true) and rawget(aliceRow, "leader")._text == "|cffff4040Alice|r",
    "an ignored leader: tagged, name in red")
local ignoreTip = {}
GameTooltip.AddLine = function(_, t) ignoreTip[#ignoreTip + 1] = tostring(t) end
aliceRow._scripts.OnEnter(aliceRow)
GameTooltip.AddLine = nil
check(table.concat(ignoreTip, "\n"):find("Alice is on your ignore list.", 1, true), "and the tooltip says so")
ignoredNames.Alice = nil; tick()
check(not rawget(aliceRow, "title")._text:find("[ignored]", 1, true) and rawget(aliceRow, "leader")._text == "Alice",
    "not ignored anymore: no tag")

-- The timer and key presses never search; a click or scroll on the window after 10 s does.
local n = #calls.search
now = now + 5; tick()
press(window._scripts.OnMouseDown, window)
check(#calls.search == n, "no search before 10 s, even on a click")
check(textOf("Next refresh in 5 s") ~= nil, "countdown shown")
now = now + 35; tick(); tick()
for _, name in ipairs(INPUTS) do press(_G[name]) end
check(#calls.search == n and calls.blocked == 0, "neither the timer nor key presses search (nothing to block)")
check(textOf("Click or scroll this window to refresh") ~= nil, "status asks for a click or scroll")
check(column("age"):find("50m", 1, true) and column("age"):find("1m", 1, true), "ages keep moving: " .. column("age"))
press(window._scripts.OnMouseDown, window)
check(#calls.search == n + 1 and calls.blocked == 0, "a click on the window runs the due search")
press(window._scripts.OnMouseDown, window)
check(#calls.search == n + 1, "only one search per 10 s")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
now = now + 11
press(rows()[1]._scripts.OnMouseWheel, rows()[1], -1)
check(#calls.search == n + 2, "scrolling the list runs the due search")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
now = now + 3

-- Filters. (Every filter widget redraws; the ticker only repaints the same rows.)
local db = MythicPlusRadarDB
db.exclude = "lust, weekly"; tick()
check(column("key") == "+18 | +15 | +12 | +7 | -", "the ticker doesn't refilter: " .. column("key"))
ns.Redraw()
check(column("key") == "+15 | +12 | +7", "exclude words: " .. column("key"))
db.exclude = ""; db.include = "CHEST, eoa"; ns.Redraw()
check(column("key") == "+15 | +12", "only words (any, case-insensitive): " .. column("key"))
db.include = "cos weekly"; ns.Redraw()
check(column("key") == "+15 | -", "words separated by spaces; dungeon short names (cos): " .. column("key"))
db.include = "court"; ns.Redraw()
check(column("key") == "+15", "the dungeon's name counts: " .. column("key"))
db.include = "est"; ns.Redraw()
check(column("key") == "", "words match the start of a word only (not chEST): " .. column("key"))
db.include = "ch, +18"; ns.Redraw()
check(column("key") == "+18 | +15", "a word's start (ch); \"+18\" anywhere: " .. column("key"))
db.include = ""; db.minKey = 12; ns.Redraw()
check(column("key") == "+18 | +15 | +12", "keys from 12: " .. column("key"))
db.minKey, db.maxKey = 0, 15; ns.Redraw()
check(column("key") == "+15 | +12 | +7", "keys up to 15, groups without a key level hidden: " .. column("key"))
db.maxKey = 0; db.maxAge = 1; ns.Redraw()
check(column("key") == "+12 | +7", "older than 1 min hidden: " .. column("key"))
local roles = ns.Roles()
check(db.roles["Me-Tauri"] == roles and not roles.TANK and not roles.HEALER and not roles.DAMAGER,
    "roles saved for this character; none ticked when its specialization isn't known")
db.maxAge = 0; roles.TANK = true; ns.Redraw()
check(column("key") == "+15", "needs tank: " .. column("key"))
roles.HEALER = true; ns.Redraw()
check(column("key") == "+15 | +12 | -", "needs tank or healer: " .. column("key"))
roles.TANK, roles.HEALER, roles.DAMAGER = false, false, true; ns.Redraw()
check(column("key") == "+18 | +12 | +7", "needs dps: " .. column("key"))
roles.DAMAGER = false
player.name, player.spec, player.role = "Healz", 2, "HEALER"
local healz = ns.Roles()
check(healz ~= roles and healz.HEALER and not healz.TANK and not healz.DAMAGER and db.roles["Healz-Tauri"] == healz,
    "another character starts with its specialization's role")
player.name, player.spec = "Me", nil
ns.Redraw()

local sort = button("^Sort:")
click(sort)
check(db.sort == "keyasc" and column("key") == "+7 | +12 | +15 | +18 | -", "sort key low first: " .. column("key"))
click(sort)
check(db.sort == "newest" and column("key") == "+7 | +12 | - | +15 | +18", "sort newest first: " .. column("key"))
click(sort)
check(db.sort == "keydesc", "sort cycles back")

db.exclude, db.minKey, db.maxAge, roles.TANK = "x", 5, 3, true
db.hiddenLeaders.alice = "Alice"
click(button("^Clear$"))
check(db.exclude == "" and db.minKey == 0 and db.maxAge == 0 and roles.TANK == false and db.hiddenLeaders.alice == "Alice"
    and #shownRows() == 4, "Clear resets the filters, not the hidden leaders")
db.hiddenLeaders.alice = nil; ns.Redraw()
check(#shownRows() == 5, "all groups back")

-- Late leader name.
results[2].leader = "Bob"
fire("LFG_LIST_SEARCH_RESULT_UPDATED", 2)
check(column("leader"):find("Bob", 1, true), "leader name arriving late is shown")
results[2].delisted = true
fire("LFG_LIST_SEARCH_RESULT_UPDATED", 2)
local goneRow = shownRows()[3]
check(column("key") == "+18 | +15 | +12 | +7 | -" and rawget(goneRow, "title")._text:find("[delisted]", 1, true)
    and goneRow._alpha == 0.4, "a delisted group stays in its row, greyed, until the list is redrawn")
now = now + 1; tick()
check(column("key") == "+18 | +15 | +12 | +7 | -", "the ticker keeps it there")
ns.Redraw()
check(column("key") == "+18 | +15 | +7 | -" and goneRow._alpha == 1, "the next redraw takes it away")

-- A row whose group changed under the mouse ignores left clicks for a moment.
local firstRow = shownRows()[1]
mouseOver[firstRow] = true
click(button("^Sort:")) -- key, low first: another group moves under the mouse
local appliesBefore = #calls.apply
click(firstRow)
check(#calls.apply == appliesBefore, "a click right after another group took the row doesn't sign up")
now = now + 1
click(firstRow)
check(#calls.apply == appliesBefore + 1 and calls.apply[#calls.apply] == 5, "a moment later it does")
mouseOver[firstRow] = nil
click(button("^Sort:")); click(button("^Sort:")) -- back to key, high first
calls.apply = {}

-- Pauses.
n = #calls.search
now = now + 20
PVEFrame._shown = true; press(window._scripts.OnMouseDown, window); tick()
check(#calls.search == n and textOf("Paused: Group Finder open") ~= nil, "no search while the Group Finder is open")
PVEFrame._shown = false
LFGListApplicationDialog._shown = true; press(window._scripts.OnMouseDown, window)
check(#calls.search == n, "no search while the sign-up dialog is open")
LFGListApplicationDialog._shown = false; press(window._scripts.OnMouseDown, window)
check(#calls.search == n + 1, "searches again when nothing is open")

-- Search timeout and failure.
now = now + 16; tick()
check(textOf("no answer") ~= nil, "a search with no answer is given up after 15 s")
press(window._scripts.OnMouseDown, window)
check(#calls.search == n + 2, "and the next click searches again")
fire("LFG_LIST_SEARCH_FAILED", "throttled")
check(textOf("Search failed %(throttled%)") ~= nil, "failure reason shown")

-- Someone else's search.
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
n = #calls.search
press(window._scripts.OnMouseDown, window)
check(#calls.search == n + 1, "after someone else's search, the next click searches at once")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- Sign up.
local first = shownRows()[1]
n = #calls.search
click(first)
check(calls.apply[1] == 4 and #calls.search == n, "click opens Blizzard's sign-up dialog for that group, no search")
local tooltipsBefore = calls.tooltip
first._scripts.OnEnter(first)
check(calls.tooltip == tooltipsBefore + 1, "hover shows Blizzard's tooltip")
listed = true
click(first)
check(#calls.apply == 1 and chat[#chat]:find("listed"), "no sign-up while our group is listed")
listed = false; inGroup = true
click(first)
check(#calls.apply == 1 and chat[#chat]:find("leader"), "no sign-up for a non-leader")
inGroup = false
fire("ADDON_ACTION_BLOCKED", "MythicPlusRadar", "UNKNOWN()")
check(chat[#chat]:find("If you were signing up", 1, true), "a block outside a search isn't taken for a search block")

-- Applied groups: tagged, then kept (first, unfiltered) after the server leaves them out.
results[4].app = "applied"
fire("LFG_LIST_APPLICATION_STATUS_UPDATED", 4, "applied", "none")
check(column("title"):find("[applied]|r |cff82c5ff[friend]|r +18 no lust", 1, true), "the group we applied to is tagged, before its other tags")
click(shownRows()[1])
check(#calls.apply == 1 and chat[#chat]:find("already applied", 1, true), "no second sign-up for it")
click(shownRows()[2], "RightButton")
check(MythicPlusRadarMenu._shown and menuItem("^Close$") and not menuItem("^Cancel my application$"),
    "no Cancel my application for a group we didn't apply to")
click(shownRows()[1], "RightButton")
local cancelItem = menuItem("^Cancel my application$")
check(cancelItem ~= nil and menuItem("^Close$") ~= nil, "the menu of a group we applied to can cancel the application")
blockAll = true
click(cancelItem)
check(#calls.cancel == 0 and chat[#chat]:find("the game blocked cancelling the application", 1, true),
    "a blocked cancel says so")
blockAll = false
click(shownRows()[1], "RightButton")
click(menuItem("^Cancel my application$"))
check(calls.cancel[1] == 4 and not MythicPlusRadarMenu._shown, "Cancel my application withdraws it; the menu closes")
db.exclude = "lust"; db.maxAge = 1
setResults({
    { id = 11, activity = 466, title = "+16 fresh", age = 5, counts = counts(0, 1, 2), leader = "Carl" },
    { id = 12, activity = 459, title = "+9 eoa", age = 20, counts = counts(1, 1, 1) },
})
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(column("key") == "+18 | +16 | +9", "after a refresh the applied group is still there, first: " .. column("key"))
check(column("age"):find("^50m"), "its age doesn't restart: " .. column("age"))
db.exclude = ""; db.maxAge = 0
results[4].app = "invited"
fire("LFG_LIST_APPLICATION_STATUS_UPDATED", 4, "invited", "applied")
check(column("title"):find("[invited]", 1, true), "invitation shown")
results[4].app = "declined"
fire("LFG_LIST_APPLICATION_STATUS_UPDATED", 4, "declined", "invited")
check(column("title"):find("[declined]", 1, true), "declined shown")
results[4].app = nil
fire("LFG_LIST_APPLICATION_STATUS_UPDATED", 4, "none", "declined")
check(column("key") == "+16 | +9", "gone once the application is over: " .. column("key"))
results[8] = { id = 8, activity = 453, title = "M0 CoS", age = 100, counts = counts(1, 1, 1), app = "applied" }
fire("LFG_LIST_APPLICATION_STATUS_UPDATED", 8, "applied", "none")
check(column("dungeon"):find("Court of Stars (Mythic)", 1, true), "applications to other activities show with their full name")
results[8].app = nil
fire("LFG_LIST_APPLICATION_STATUS_UPDATED", 8, "none", "applied")

-- Problem 2: our group is listed, the list still refreshes.
listed = true
n = #calls.search
now = now + 11; press(window._scripts.OnMouseDown, window)
check(#calls.search == n + 1, "searches while our own group is listed")
listed = false
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- A blocked click: that trigger is switched off; Refresh never is.
blockAll = true
local blockedBefore = calls.blocked
now = now + 11; press(rows()[1]._scripts.OnMouseWheel, rows()[1], -1)
check(calls.blocked == blockedBefore + 1, "a blocked scroll")
press(window._scripts.OnMouseDown, window)
check(calls.blocked == blockedBefore + 2, "another trigger is tried at once")
press(rows()[1]._scripts.OnMouseWheel, rows()[1], -1)
press(window._scripts.OnMouseDown, window)
check(calls.blocked == blockedBefore + 2, "switched-off triggers aren't tried again")
local refresh = button("^Refresh$")
click(refresh)
check(chat[#chat]:find("the game blocked the search.", 1, true), "blocked Refresh: says so")
check(MythicPlusRadarDB.blockedTriggers == nil, "blocked triggers aren't saved")
blockAll = false
n = #calls.search
click(refresh)
check(#calls.search == n + 1, "Refresh searches when allowed")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- Slash commands: anything after /mp just toggles the window.
press(SlashCmdList.MYTHICPLUSRADAR, "stats")
check(not window._shown, "/mp stats just closes the window")
press(SlashCmdList.MYTHICPLUSRADAR, "debug")
check(window._shown and MythicPlusRadarDB.debug == nil, "/mp debug just opens it, no debug mode")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- Legion Key History.
time = os.time
local tipLines = {}
GameTooltip.AddLine = function(_, t) table.insert(tipLines, tostring(t)) end
local function plain(t) return (tostring(t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function headerShown(text)
    for _, f in ipairs(frames) do
        if f._kind == "FontString" and f._text == text and f._parent == window then return f._shown end
    end
end
local function checkBoxNamed(text)
    for _, f in ipairs(frames) do
        local t = rawget(f, "text")
        if f._kind == "CheckButton" and t and t._text == text then return f end
    end
end
local function rowByKey(key)
    for _, r in ipairs(shownRows()) do
        if rawget(r, "key")._text == key then return r end
    end
end
local function gainOf(key) return plain(rawget(rowByKey(key), "gain")._text) end
local function hover(key)
    tipLines = {}
    local r = rowByKey(key)
    r._scripts.OnEnter(r)
    return table.concat(tipLines, "\n")
end
local function weekButton()
    for _, f in ipairs(frames) do
        if f._kind == "Button" and type(f._text) == "string" and f._text:lower():find("week") then return f end
    end
end

db.exclude, db.include, db.maxAge = "", "", 0
roles.TANK, roles.HEALER, roles.DAMAGER = false, false, false

-- Key levels: the number after a "+", else the title's first number that isn't a count, else a
-- "+" number in the comment.
setResults({
    { id = 61, activity = 466, title = "LF1M 2/5 need 1 heal 15", age = 1, counts = counts(1, 0, 2) },
    { id = 62, activity = 466, title = "+1 dps for 14 cos", age = 2, counts = counts(1, 1, 1) },
    { id = 63, activity = 466, title = "x2 chest run 16", age = 3, counts = counts(1, 1, 1) },
    { id = 64, activity = 466, title = "15 chest", age = 4, counts = counts(1, 1, 1) },
    { id = 65, activity = 466, title = "cos run", comment = "key +17, 2 dps", age = 5, counts = counts(1, 1, 1) },
    { id = 66, activity = 466, title = "chill run", comment = "need 2 more, 940 ilvl 16", age = 6, counts = counts(1, 1, 1) },
    { id = 67, activity = 466, title = "2 chest 12", age = 7, counts = counts(1, 1, 1) },
})
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(column("key") == "+17 | +16 | +15 | +15 | +14 | +12 | -", "key levels, not counts: " .. column("key"))

-- Scrolling moves other groups under the mouse on purpose: a click right after it signs up.
local many = {}
for i = 1, 16 do
    many[i] = { id = 100 + i, activity = 466, title = "+" .. (i + 1) .. " many", age = i, counts = counts(1, 1, 1) }
end
setResults(many)
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
local topRow = shownRows()[1]
mouseOver[topRow] = true
MythicPlusRadarScroll._scripts.OnVerticalScroll(MythicPlusRadarScroll, 2 * 24)
local appliesNow = #calls.apply
click(topRow)
check(rawget(topRow, "key")._text == "+15" and #calls.apply == appliesNow + 1, "a click right after scrolling signs up")
mouseOver[topRow] = nil
MythicPlusRadarScroll._scripts.OnVerticalScroll(MythicPlusRadarScroll, 0)

ns.Redraw()
local upgradesBox = checkBoxNamed("Upgrades only")
check(upgradesBox and not upgradesBox._shown, "no Upgrades only box without Legion Key History")
check(headerShown("IO") == false, "no IO column without Legion Key History")
db.upgradesOnly = true; ns.Redraw()
check(#shownRows() > 0, "Upgrades only is ignored without Legion Key History")
db.upgradesOnly = false

local me = { score = 1000, best = {}, weekRuns = {
    cos = { tyr = { 155.0, 14, 1500, 0 } },
    eoa = { tyr = { 140.0, 12, 1800, 0 }, fort = { 150.0, 13, 1900, 0 } },
} }
LegionKeyHistory = {
    PersonalScore = function() return me.score, {}, me end,
    KeyPoints = function(_, score) return math.ceil(math.floor(score * 10 + 0.5) / 2) / 10 end,
}
LegionKeyHistoryLeaderboard = {
    scoreWeeks = 1,
    weekSpans = { "0:T,100:F," .. (os.time() - 86400) .. ":T", "0:F,50:T" },
    historyMaps = { { mapID = 210, timer = 1800 }, { mapID = 197, timer = 2100 } },
}
setResults({
    { id = 21, activity = 466, title = "+15 CoS", age = 30, counts = counts(1, 1, 2), leader = "A" },
    { id = 22, activity = 459, title = "EoA +12", age = 40, counts = counts(1, 1, 2) },
    { id = 23, activity = 459, title = "+10 eoa", age = 50, counts = counts(1, 1, 2) },
    { id = 24, activity = 486, title = "+20 seat", age = 60, counts = counts(1, 1, 2) },
    { id = 25, activity = 462, title = "+5 NL", age = 70, counts = counts(1, 1, 2) },
})
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(upgradesBox._shown and headerShown("IO") == true, "Upgrades only box and IO column with Legion Key History")
local wb = weekButton()
check(wb and wb._shown and wb._text == "Tyrannical week", "week from the leaderboard file's newest span: " .. tostring(wb and wb._text))
check(gainOf("+15") == "+3.8" and rawget(rowByKey("+15"), "tint")._shown, "will: +15 CoS over a +14 (155.0) adds at least 3.8: " .. gainOf("+15"))
check(gainOf("+12") == "(+6.3)" and rawget(rowByKey("+12"), "tint")._shown, "can: +12 EoA equal to the best, up to 6.3: " .. gainOf("+12"))
check(gainOf("+10") == "" and not rawget(rowByKey("+10"), "tint")._shown, "no gain: +10 EoA under a 140.0 best")
check(gainOf("+20") == "" and not rawget(rowByKey("+20"), "tint")._shown, "unscored dungeon (Seat): nothing")
check(gainOf("+5") == "+43.8", "no run there yet: half the key's score: " .. gainOf("+5"))

local tip = hover("+15")
check(tip:find("Legion Key History, Tyrannical week:", 1, true) and tip:find("Your best Court of Stars key (Tyrannical): +14 (155.0).", 1, true)
    and tip:find("Timing this +15 adds +3.8 to +10.0 IO.", 1, true), "tooltip for a will group:\n" .. tip)
tip = hover("+12")
check(tip:find("Adds up to +6.3 IO, only if timed in 35:00 (timer 35:00).", 1, true), "tooltip for a can group:\n" .. tip)
tip = hover("+10")
check(tip:find("A timed +10 scores 137.5 at most: it adds no IO.", 1, true), "tooltip for no gain:\n" .. tip)
tip = hover("+20")
check(not tip:find("Legion Key History", 1, true), "no score lines for Seat")
tip = hover("+5")
check(tip:find("No Neltharion's Lair key (Tyrannical) yet.", 1, true), "tooltip without a run:\n" .. tip)

db.upgradesOnly = true; ns.Redraw()
check(column("key") == "+15 | +12 | +5", "Upgrades only: " .. column("key"))
db.upgradesOnly = false; ns.Redraw()

-- Sorting by gain: green groups by their gain, then yellow ones, then the others by key.
local sortButton = button("^Sort:")
click(sortButton); click(sortButton); click(sortButton)
check(db.sort == "gain" and sortButton._text == "Sort: IO gain first" and column("key") == "+5 | +15 | +12 | +20 | +10",
    "sort by IO gain: " .. column("key"))
click(sortButton)
check(db.sort == "keydesc", "and back to key, high first")

-- The leader's score, before their name and in the tooltip.
LegionKeyHistory.PlayerScore = function(_, name) if name == "A" then return { score = 2150.4 } end end
LegionKeyHistory.ScoreColor = function() return 0.64, 0.21, 0.93, "|cffa335ee" end
LegionKeyHistory.FormatScore = function(_, score) return string.format("%.0f", score) end
LegionKeyHistory.PlayerRank = function() return 12 end
tick()
check(rawget(rowByKey("+15"), "leader")._text == "|cffa335ee2150|r A", "leader cell: LKH score before the name: " .. tostring(rawget(rowByKey("+15"), "leader")._text))
check(rawget(rowByKey("+12"), "leader")._text == "|cff808080?|r", "unknown leader: no score")
tip = hover("+15")
check(tip:find("Leader's score: |cffa335ee2150|r (rank #12)", 1, true), "tooltip shows the leader's score and rank:\n" .. tip)
LegionKeyHistory.scoreHooks = { LFGListUtil_SetSearchEntryTooltip = function() end }
LegionKeyHistory.settings = { hoverSearch = true }
tip = hover("+15")
check(not tip:find("Leader's score", 1, true) and tip:find("Your best Court of Stars key", 1, true)
    and rawget(rowByKey("+15"), "leader")._text == "|cffa335ee2150|r A",
    "Legion Key History adds the leader's score to the tooltip itself: not twice")
LegionKeyHistory.settings.hoverSearch = false
check(hover("+15"):find("Leader's score", 1, true), "with its hover setting off, the radar adds it")
LegionKeyHistory.scoreHooks, LegionKeyHistory.settings = nil, nil
LegionKeyHistory.PlayerScore = function() error("boom") end
tick()
check(rawget(rowByKey("+15"), "leader")._text == "A", "an LKH error leaves the plain name")
LegionKeyHistory.PlayerScore, LegionKeyHistory.ScoreColor, LegionKeyHistory.FormatScore, LegionKeyHistory.PlayerRank = nil, nil, nil, nil

-- The week button: automatic, Fortified, Tyrannical.
click(wb)
check(db.week == "fort" and wb._text == "Fortified week (set)", "set to Fortified")
check(gainOf("+15") == "+81.3", "no Fortified CoS: the whole half: " .. gainOf("+15"))
tip = hover("+12")
check(gainOf("+12") == "" and not rawget(rowByKey("+12"), "tint")._shown
    and tip:find("only if timed in 7:00 (timer 35:00)", 1, true) and tip:find("Faster than a +2 chest: not highlighted.", 1, true),
    "Fortified EoA +12 against a +13 (150.0): only a run faster than a +2 chest, not highlighted:\n" .. tip)
db.upgradesOnly = true; ns.Redraw()
check(not rowByKey("+12") and rowByKey("+15"), "Upgrades only leaves it out")
db.upgradesOnly = false; ns.Redraw()
click(wb)
check(db.week == "tyr" and wb._text == "Tyrannical week (set)", "set to Tyrannical")
click(wb)
check(db.week == "auto" and wb._text == "Tyrannical week", "back to automatic")

-- A week set by hand lapses after 7 days, or once Legion Key History's file has a newer week.
click(wb)
check(db.week == "fort" and math.abs(db.weekSetAt - time()) <= 1, "setting the week remembers when")
db.weekSetAt = time() - 8 * 86400; tick()
check(db.week == "auto" and wb._text == "Tyrannical week", "a week set more than 7 days ago lapses")
click(wb)
local spans = LegionKeyHistoryLeaderboard.weekSpans
spans[3] = (time() + 10) .. ":F"
tick()
check(db.week == "auto" and wb._text == "Fortified week", "so does one older than the file's newest week")
spans[3] = nil; tick()

-- The game's own affixes come first: the button can't change the week then.
db.week, db.weekSetAt = "tyr", time()
C_ChallengeMode = { GetCurrentAffixes = function() return { 4, 10 } end }
tick()
check(wb._text == "Fortified week" and db.week == "auto" and wb._disabled, "this week's affixes say Fortified; the button is off")
C_ChallengeMode = nil
tick()
check(not wb._disabled and wb._text == "Tyrannical week", "without them, the button is back")

-- Unknown week: no rating, and the tooltip says how to set it.
LegionKeyHistoryLeaderboard.weekSpans = {}
tick()
check(wb._text == "Week unknown" and gainOf("+15") == "", "unknown week: no rating")
tip = hover("+15")
check(tip:find("affix isn't known", 1, true), "tooltip says the week is unknown")

-- A file without week types: the best key per dungeon counts in full.
LegionKeyHistoryLeaderboard.scoreWeeks = nil
me.best = { cos = { 164.0, 15, 1500, 0 } }
tick()
check(not wb._shown, "no week button without week types")
check(gainOf("+15") == "(+11.0)", "+15 CoS against a 164.0 best: up to 11.0: " .. gainOf("+15"))

-- An error inside Legion Key History doesn't break the list.
LegionKeyHistory.PersonalScore = function() error("boom") end
tick()
check(not upgradesBox._shown and #shownRows() == 5, "LKH error: its widgets hide, the list stays")
LegionKeyHistory, LegionKeyHistoryLeaderboard = nil, nil
tick()

-- Group composition: by role and class, in the tooltip and as bars under the role icons.
setResults({
    { id = 31, activity = 466, title = "+14 comp", age = 10, counts = counts(1, 0, 2), leader = "P",
        members = { { "DAMAGER", "MAGE", "Mage" }, { "TANK", "PALADIN", "Paladin" }, { "DAMAGER", "MAGE", "Mage" }, { nil, "ROGUE", "Rogue" } } },
})
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
local compRow = rowByKey("+14")
local bars, icons = rawget(compRow, "bars"), rawget(compRow, "display").Enumerate.Icons
check(bars[1]._shown and bars[1]._point[2] == icons[5], "tank bar under the first (leftmost) role icon")
check(bars[2]._shown and bars[2]._point[2] == icons[4] and bars[3]._shown and bars[3]._point[2] == icons[3],
    "damage bars under the next icons")
check(not bars[4]._shown and not bars[5]._shown, "no bars for open slots or members without a role")
tip = plain(hover("+14"))
check(tip:find("Tank: Paladin", 1, true) and tip:find("Healer: open", 1, true) and tip:find("Damage: Mage x2, 1 open", 1, true)
    and tip:find("Other: Rogue", 1, true), "composition in the tooltip: " .. tip)
check(hover("+14"):find("|cfff58cbaPaladin|r", 1, true), "class names in class colours")
rawget(compRow, "display").Enumerate._shown = false
tick()
check(not bars[1]._shown, "no bars when Blizzard shows role counts instead of icons")
rawget(compRow, "display").Enumerate._shown = true
results[31].members = nil
fire("LFG_LIST_SEARCH_RESULT_UPDATED", 31)
tip = plain(hover("+14"))
check(tip:find("Tank: unknown", 1, true) and tip:find("Damage: 2 unknown, 1 open", 1, true), "members not arrived yet: unknown, from the role counts: " .. tip)

-- New groups since our previous results: green age, and a line in the tooltip. No sound.
calls.sounds, calls.flashes = {}, 0
now = now + 20
n = #calls.search
click(refresh) -- window clicks and scrolls are switched off since the blocked-trigger test
check(#calls.search == n + 1, "our search")
setResults({
    { id = 41, activity = 466, title = "+11 old", age = 300, counts = counts(1, 1, 2), leader = "Old" },
    { id = 42, activity = 466, title = "+12 fresh", age = 2, counts = counts(1, 1, 2), leader = "Fresh" },
})
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
local function ageColor(key) return rawget(rowByKey(key), "age")._color end
check(ageColor("+12")[1] == 0.3 and ageColor("+12")[2] == 1, "a new group's age is green")
check(ageColor("+11")[1] == 1, "an older group's age stays white")
check(hover("+12"):find("New since the last refresh.", 1, true) and not hover("+11"):find("New since", 1, true),
    "the tooltip says a group is new")
check(#calls.sounds == 0 and calls.flashes == 0, "no sound and no flash")
check(db.alert == nil and not checkBoxNamed("Alert"), "no Alert setting or box")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED") -- someone else's results: nothing is new
check(ageColor("+12")[1] == 1, "someone else's search marks nothing new")
setResults({
    { id = 41, activity = 466, title = "+11 old", age = 300, counts = counts(1, 1, 2), leader = "Old" },
    { id = 42, activity = 466, title = "+12 fresh", age = 2, counts = counts(1, 1, 2), leader = "Fresh" },
    { id = 44, activity = 466, title = "+14 nobody", age = 2, counts = counts(1, 1, 2) },
})
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- Right-click menu: whisper or hide the leader.
local applies = #calls.apply
click(rowByKey("+12"), "RightButton")
local menuFrame = MythicPlusRadarMenu
check(menuFrame and menuFrame._shown and #calls.apply == applies, "right-click opens the menu, no sign-up")
check(menuItem("^Whisper Fresh$") and menuItem("^Hide Fresh's groups$") and menuItem("^Close$"), "menu items name the leader")
click(menuItem("^Whisper Fresh$"))
check(calls.chatOpened[#calls.chatOpened] == "/w Fresh " and not menuFrame._shown, "whisper opens the chat box; the menu closes")
local hiddenButton = button("^Hidden leaders")
check(hiddenButton and hiddenButton._text == "Hidden leaders (0)" and hiddenButton._disabled, "Hidden leaders button, off with nobody hidden")
click(rowByKey("+12"), "RightButton")
click(menuItem("^Hide Fresh's groups$"))
check(db.hiddenLeaders.fresh == "Fresh" and not rowByKey("+12") and rowByKey("+11"), "hiding a leader removes their groups")
check(hiddenButton._text == "Hidden leaders (1)" and not hiddenButton._disabled and chat[#chat]:find("Hidden leaders button", 1, true),
    "the Hidden leaders button counts them; the chat line points to it")
click(button("^Clear$"))
check(db.hiddenLeaders.fresh and not rowByKey("+12"), "Clear doesn't show them again")
click(hiddenButton)
check(menuFrame._shown and menuItem("^Show Fresh's groups$") and menuItem("^Show all$") and menuItem("^Close$")
    and not menuItem("^Whisper"), "the Hidden leaders menu lists them")
click(menuItem("^Show Fresh's groups$"))
check(next(db.hiddenLeaders) == nil and rowByKey("+12") and hiddenButton._text == "Hidden leaders (0)" and hiddenButton._disabled,
    "showing a leader's groups again")
db.hiddenLeaders.old = true -- saved by 1.0.0
db.hiddenLeaders.fresh = "Fresh"
ns.Redraw()
click(hiddenButton)
check(menuItem("^Show old's groups$") and menuItem("^Show Fresh's groups$"), "leaders hidden by 1.0.0 are listed too")
click(menuItem("^Show all$"))
check(next(db.hiddenLeaders) == nil and rowByKey("+11") and rowByKey("+12"), "Show all shows everyone again")
click(rowByKey("+14"), "RightButton")
check(menuItem("^Whisper %?$")._disabled and menuItem("^Hide %?'s groups$")._disabled, "no leader name yet: whisper and hide are off")
click(menuItem("^Close$"))
check(not menuFrame._shown, "Close closes the menu")
click(rowByKey("+12"), "RightButton")
mouseOver[menuFrame] = true
runTimers()
check(menuFrame._shown, "the menu stays open while the mouse is on it")
mouseOver[menuFrame] = nil
menuFrame._scripts.OnLeave(menuFrame)
runTimers()
check(not menuFrame._shown, "and closes on its own once the mouse leaves")
click(rowByKey("+12"), "RightButton")
press(SlashCmdList.MYTHICPLUSRADAR, "")
check(not menuFrame._shown, "closing the window closes the menu")
press(SlashCmdList.MYTHICPLUSRADAR, "")

-- /mp refresh and its key binding search at once, even before the 10 s.
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
n = #calls.search
press(SlashCmdList.MYTHICPLUSRADAR, "refresh")
check(#calls.search == n + 1, "/mp refresh searches now")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
press(SlashCmdList.MYTHICPLUSRADAR, "")
now = now + 1
n = #calls.search
press(SlashCmdList.MYTHICPLUSRADAR, "refresh")
check(window._shown and #calls.search == n + 1, "/mp refresh opens a closed window and searches once")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(BINDING_HEADER_MYTHICPLUSRADAR == "Mythic+ Radar" and BINDING_NAME_MYTHICPLUSRADAR_TOGGLE == "Open or close the window"
    and BINDING_NAME_MYTHICPLUSRADAR_REFRESH == "Refresh the list", "key binding names")
local bindings = assert(io.open(ADDON_PATH .. "/Bindings.xml", "rb")):read("*a")
check(bindings:find('name="MYTHICPLUSRADAR_TOGGLE"', 1, true) and bindings:find('name="MYTHICPLUSRADAR_REFRESH"', 1, true)
    and bindings:find('SlashCmdList.MYTHICPLUSRADAR("refresh")', 1, true), "Bindings.xml has both bindings")

-- Low level.
level = 100; tick()
check(textOf("level 110") ~= nil, "level note under 110")
level = 110

-- Closing stops everything.
press(SlashCmdList.MYTHICPLUSRADAR, "")
check(not window._shown, "/mp closes the window")
local active = 0
for _, t in ipairs(tickers) do if not t.cancelled then active = active + 1 end end
check(active == 0, "no timer while closed")
n = #calls.search
now = now + 60
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(#calls.search == n, "no search while closed")

press(SlashCmdList.MYTHICPLUSRADAR, "")
check(window._shown, "reopens")


-- The Auto checkbox: ticking it again brings switched-off triggers back; unticked, no auto search.
local auto
for _, f in ipairs(frames) do
    local t = rawget(f, "text")
    if f._kind == "CheckButton" and t and type(t._text) == "string" and t._text:find("Auto%-refresh") then auto = f end
end
check(auto ~= nil and auto._checked, "Auto checkbox found, ticked")
auto._checked = false; click(auto)
auto._checked = true; click(auto)
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
n = #calls.search
now = now + 60; press(rows()[1]._scripts.OnMouseWheel, rows()[1], -1)
check(#calls.search == n + 1, "scrolling searches again")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
auto._checked = false; click(auto)
n = #calls.search
now = now + 60; press(window._scripts.OnMouseDown, window); tick()
check(#calls.search == n and db.auto == false and textOf("Auto%-refresh off") ~= nil, "auto-refresh off")

-- Find a Group on the Group Finder's Dungeons: the Group Finder closes and the radar opens in its
-- place. Blizzard's search in that click counts as ours: no second search.
auto._checked = true; click(auto)
local finderBox = checkBoxNamed("Replace Group Finder")
check(finderBox and finderBox._checked and db.replaceFinder == true, "Replace Group Finder box, ticked by default")
local categories = LFGListFrame.CategorySelection
local function findGroup(category, searchText, questID)
    categories.selectedCategory = category
    PVEFrame._shown = true
    press(LFGListCategorySelection_StartFindGroup, categories, searchText, questID)
end
press(SlashCmdList.MYTHICPLUSRADAR, "")
check(not window._shown, "window closed before Find a Group")
now = now + 60
n = #calls.search
local blockedBefore = calls.blocked
findGroup(2)
check(window._shown and not PVEFrame._shown, "Find a Group on Dungeons closes the Group Finder and opens the radar")
check(#calls.search == n + 1 and calls.blocked == blockedBefore, "only Blizzard's search runs, nothing is blocked")
check(textOf("^Searching%.%.%.") ~= nil, "the radar waits for that search: " .. tostring(textOf("Search")))
check(db.finderNotice and chat[#chat]:find("opens in place of the Group Finder's Dungeons list", 1, true),
    "the first time, a chat line says why the radar opened")
local chatLines = #chat
setResults({ { id = 51, activity = 462, title = "+16 nl", age = 4, counts = counts(1, 1, 2), leader = "Neo" } })
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(rowByKey("+16") ~= nil, "Blizzard's results fill the list")
check(ageColor("+16")[1] == 0.3, "they count as the radar's search: the new group is marked")
n = #calls.search
now = now + 5; press(window._scripts.OnMouseDown, window)
check(#calls.search == n, "no automatic search right after it")
now = now + 6; press(window._scripts.OnMouseDown, window)
check(#calls.search == n + 1, "the next automatic search comes 10 s after Blizzard's")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- With the radar already open: it stays open, is rebuilt from the cleared results, no second search.
now = now + 60
n = #calls.search
findGroup(2)
check(window._shown and not PVEFrame._shown and #calls.search == n + 1 and not rowByKey("+16"),
    "radar already open: Group Finder closed, list rebuilt, no second search")
check(#chat == chatLines, "the chat line comes only once")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- Everything else keeps the Group Finder.
press(SlashCmdList.MYTHICPLUSRADAR, "")
local function keepsFinder(msg)
    check(not window._shown and PVEFrame._shown, msg)
    fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    PVEFrame._shown = false
end
findGroup(3); keepsFinder("another category keeps the Group Finder")
findGroup(2, "court"); keepsFinder("a search with words keeps the Group Finder")
findGroup(2, nil, 12345); keepsFinder("a quest's group search keeps the Group Finder")
level = 100; findGroup(2); keepsFinder("under level 110, the Group Finder stays"); level = 110
LFGListFrame.baseFilters = 8; findGroup(2); keepsFinder("the PvP tab's Group Finder stays")
LFGListFrame.baseFilters = LE_LFG_LIST_FILTER_PVE
finderBox._checked = false; click(finderBox)
check(db.replaceFinder == false, "unticking the box turns it off")
findGroup(2); keepsFinder("unticked: Find a Group shows the Group Finder's own list")
finderBox._checked = true; click(finderBox)
findGroup(2)
check(window._shown and not PVEFrame._shown, "ticked again: the radar takes over again")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- Opening the Group Finder on its Dungeons list (its key or micro button, which toggle it) opens
-- the radar instead, and searches if one is due: it is a key press or a click.
press(SlashCmdList.MYTHICPLUSRADAR, "")
check(not window._shown and GroupFinderFrame.selection == LFGListPVEStub and LFGListFrame.activePanel == LFGListFrame.SearchPanel,
    "Group Finder left on Premade Groups, Dungeons list")
now = now + 60
n = #calls.search
blockedBefore = calls.blocked
press(PVEFrame_ToggleFrame)
check(window._shown and not PVEFrame._shown, "the Group Finder key opens the radar instead")
check(#calls.search == n + 1 and calls.blocked == blockedBefore, "and the due search runs in that key press")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
now = now + 1
press(PVEFrame_ToggleFrame)
check(not window._shown and not PVEFrame._shown, "with the radar open, the Group Finder key closes it")

-- Clicking Premade Groups in an open Group Finder: the radar replaces it too.
GroupFinderFrame.selection = LFDParentFrame
press(PVEFrame_ToggleFrame)
check(PVEFrame._shown and not window._shown, "other pages (Dungeon Finder) open as usual")
now = now + 1
press(GroupFinderFrame_ShowGroupFrame, LFGListPVEStub)
check(window._shown and not PVEFrame._shown, "Premade Groups on the Dungeons list opens the radar")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- The Group Finder button opens Blizzard's window, left alone until it closes.
n = #calls.search
click(button("^Group Finder$"))
check(PVEFrame._shown and not window._shown and #calls.search == n, "the Group Finder button opens the Group Finder, the radar closes")
now = now + 1
press(GroupFinderFrame_ShowGroupFrame, LFGListPVEStub)
check(PVEFrame._shown and not window._shown, "it stays while it is open")
press(PVEFrame_ToggleFrame)
check(not PVEFrame._shown, "closed with its key")
now = now + 1
press(PVEFrame_ToggleFrame)
check(window._shown and not PVEFrame._shown, "once closed, its key opens the radar again")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
press(SlashCmdList.MYTHICPLUSRADAR, "")

-- Not replaced: another Premade Groups page, the setting off, a character under level 110.
local function keyKeepsFinder(msg)
    now = now + 1
    press(PVEFrame_ToggleFrame)
    check(PVEFrame._shown and not window._shown, msg)
    press(PVEFrame_ToggleFrame)
end
LFGListFrame.activePanel = LFGListFrame.CategorySelection
keyKeepsFinder("the category list keeps the Group Finder")
LFGListFrame.activePanel = LFGListFrame.SearchPanel
finderBox._checked = false; click(finderBox)
keyKeepsFinder("unticked: the Group Finder key opens the Group Finder")
finderBox._checked = true; click(finderBox)
level = 100; keyKeepsFinder("under level 110: the Group Finder"); level = 110

-- The Group Finder's own Dungeons list has a Mythic+ Radar button that opens the radar in its place.
finderBox._checked = false; click(finderBox)
findGroup(2)
local radarButton = button("^Mythic%+ Radar$")
check(PVEFrame._shown and not window._shown and radarButton ~= nil and radarButton._shown
    and radarButton._parent == LFGListFrame.SearchPanel, "unticked: the Dungeons list has a Mythic+ Radar button")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
now = now + 60
n = #calls.search
blockedBefore = calls.blocked
click(radarButton)
check(window._shown and not PVEFrame._shown, "it closes the Group Finder and opens the radar")
check(#calls.search == n + 1 and calls.blocked == blockedBefore, "which searches in that click, if a search is due")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
press(SlashCmdList.MYTHICPLUSRADAR, "")
findGroup(3)
check(PVEFrame._shown and not radarButton._shown, "no button on other categories")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
level = 100; findGroup(2)
check(not radarButton._shown, "nor under level 110")
level = 110
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
HideUIPanel(PVEFrame)
finderBox._checked = true; click(finderBox)
-- Ticked, the list only shows through the Group Finder button: the Mythic+ Radar button leads back.
press(PVEFrame_ToggleFrame)
check(window._shown and not PVEFrame._shown, "ticked: the Group Finder key opens the radar")
click(button("^Group Finder$"))
LFGListFrame.SearchPanel:Hide(); LFGListFrame.SearchPanel:Show()
check(PVEFrame._shown and radarButton._shown, "after the Group Finder button, the list has the Mythic+ Radar button")
click(radarButton)
check(window._shown and not PVEFrame._shown, "and it leads back to the radar")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")

-- The minimap button: a click opens or closes the window (and may search, under its own
-- trigger); drag it around the minimap's edge.
check(window._shown, "window open before the minimap button")
click(minimapButton)
check(not window._shown, "a click on the minimap button closes the window")
now = now + 60
n = #calls.search
blockedBefore = calls.blocked
click(minimapButton)
check(window._shown and #calls.search == n + 1 and calls.blocked == blockedBefore, "a click opens it, and the due search runs")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
tipLines = {}
minimapButton._scripts.OnEnter(minimapButton)
check(table.concat(tipLines, "\n"):find("Click: open or close. Drag: move.", 1, true), "its tooltip")
minimapButton._scripts.OnDragStart(minimapButton)
check(minimapButton._scripts.OnUpdate ~= nil, "dragging it follows the cursor")
local cursor = GetCursorPosition
GetCursorPosition = function() return 500, 500 end -- straight above the minimap's centre (500, 400)
minimapButton._scripts.OnUpdate(minimapButton, 0.01)
check(math.abs(db.minimapAngle - 90) < 1e-6 and math.abs(minimapButton._point[4]) < 1e-6 and math.abs(minimapButton._point[5] - 80) < 1e-6,
    "dragged to the top of the minimap: " .. db.minimapAngle)
GetCursorPosition = cursor
minimapButton._scripts.OnDragStop(minimapButton)
check(minimapButton._scripts.OnUpdate == nil, "no OnUpdate once dropped")
db.minimapAngle = 45
GetMinimapShape = function() return "SQUARE" end
ns.UpdateMinimapButton()
check(minimapButton._point[4] > 70 and minimapButton._point[4] <= 80, "a square minimap: towards its corner: " .. minimapButton._point[4])
GetMinimapShape = nil
ns.UpdateMinimapButton()
check(math.abs(minimapButton._point[4] - 80 * math.cos(math.rad(45))) < 1e-6, "a round one: on the circle")
local minimapBox = checkBoxNamed("Minimap button")
check(minimapBox and minimapBox._checked and db.minimapButton == true, "Minimap button box, ticked by default")
minimapBox._checked = false; click(minimapBox)
check(db.minimapButton == false and not minimapButton._shown, "unticked: the button hides")
minimapBox._checked = true; click(minimapBox)
check(db.minimapButton == true and minimapButton._shown, "ticked: it shows again")

local expected = { MythicPlusRadarDB = true, MythicPlusRadarFrame = true, MythicPlusRadarScroll = true,
    MythicPlusRadarScrollScrollBar = true, MythicPlusRadarMenu = true, MythicPlusRadarMinimapButton = true, SLASH_MYTHICPLUSRADAR1 = true,
    SLASH_MYTHICPLUSRADAR2 = true, BINDING_HEADER_MYTHICPLUSRADAR = true, BINDING_NAME_MYTHICPLUSRADAR_TOGGLE = true,
    BINDING_NAME_MYTHICPLUSRADAR_REFRESH = true }
local harnessSet = { LegionKeyHistory = true, LegionKeyHistoryLeaderboard = true, C_ChallengeMode = true, time = true }
local leaked = {}
for k in pairs(_G) do
    if not globalsBefore[k] and not expected[k] and not harnessSet[k] then leaked[#leaked + 1] = tostring(k) end
end
table.sort(leaked)
check(#leaked == 0, "no leaked globals: " .. table.concat(leaked, ", "))
print("ALL CHECKS PASSED")
