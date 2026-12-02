fire("ADDON_LOADED", "OtherAddon")
MythicPlusRadarDB = { allLanguages = true, debug = true, diag = { x = 1 }, diagVersion = "1.3", blockedTriggers = { wheel = true }, sort = "keyasc" }
fire("ADDON_LOADED", "MythicPlusRadar")
local old = MythicPlusRadarDB
check(old.allLanguages == nil and old.debug == nil and old.diag == nil and old.diagVersion == nil and old.blockedTriggers == nil,
    "settings of the test builds are removed")
check(old.sort == "keyasc", "existing settings are kept")
old.sort = "keydesc"
check(MythicPlusRadarDB and MythicPlusRadarDB.sort == "keydesc" and MythicPlusRadarDB.auto == true, "defaults applied")
check(SLASH_MYTHICPLUSRADAR1 == "/mp" and SLASH_MYTHICPLUSRADAR2 == "/mpr", "slash commands /mp and /mpr")
check(next(hooked) == nil, "no hooks on movement, camera or action buttons")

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
check(textOf("5 shown / 5 groups") ~= nil, "count line: " .. tostring(textOf("shown /")))
check(calls.display > 0, "Blizzard role display used")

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

-- Filters.
local db = MythicPlusRadarDB
db.exclude = "lust, weekly"; tick()
check(column("key") == "+15 | +12 | +7", "exclude words: " .. column("key"))
db.exclude = ""; db.include = "CHEST, eoa"; tick()
check(column("key") == "+15 | +12", "only words (any, case-insensitive): " .. column("key"))
db.include = ""; db.maxAge = 1; tick()
check(column("key") == "+12 | +7", "older than 1 min hidden: " .. column("key"))
db.maxAge = 0; db.tank = true; tick()
check(column("key") == "+15", "needs tank: " .. column("key"))
db.healer = true; tick()
check(column("key") == "+15 | +12 | -", "needs tank or healer: " .. column("key"))
db.tank, db.healer, db.dps = false, false, true; tick()
check(column("key") == "+18 | +12 | +7", "needs dps: " .. column("key"))
db.dps = false

local sort = button("^Sort:")
click(sort)
check(db.sort == "keyasc" and column("key") == "+7 | +12 | +15 | +18 | -", "sort key low first: " .. column("key"))
click(sort)
check(db.sort == "newest" and column("key") == "+7 | +12 | - | +15 | +18", "sort newest first: " .. column("key"))
click(sort)
check(db.sort == "keydesc", "sort cycles back")

db.exclude, db.tank = "x", true
db.hiddenLeaders.alice = true
click(button("^Clear$"))
check(db.exclude == "" and db.tank == false and next(db.hiddenLeaders) == nil and #shownRows() == 5,
    "Clear resets the filters and the hidden leaders")

-- Late leader name.
results[2].leader = "Bob"
fire("LFG_LIST_SEARCH_RESULT_UPDATED", 2)
check(column("leader"):find("Bob", 1, true), "leader name arriving late is shown")
results[2].delisted = true
fire("LFG_LIST_SEARCH_RESULT_UPDATED", 2)
check(column("key") == "+18 | +15 | +7 | -", "delisted group disappears")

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
first._scripts.OnEnter(first)
check(calls.tooltip == 1, "hover shows Blizzard's tooltip")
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
check(column("title"):find("[applied]|r +18 no lust", 1, true), "the group we applied to is tagged")
click(shownRows()[1])
check(#calls.apply == 1 and chat[#chat]:find("already applied", 1, true), "no second sign-up for it")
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

db.exclude, db.include, db.maxAge, db.tank, db.healer, db.dps = "", "", 0, false, false, false
tick()
local upgradesBox = checkBoxNamed("Upgrades only")
check(upgradesBox and not upgradesBox._shown, "no Upgrades only box without Legion Key History")
check(headerShown("IO") == false, "no IO column without Legion Key History")
db.upgradesOnly = true; tick()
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
check(tip:find("Adds up to +6.3 IO, only if timed in under 35:00 (timer 35:00).", 1, true), "tooltip for a can group:\n" .. tip)
tip = hover("+10")
check(tip:find("A timed +10 scores 137.5 at most: it adds no IO.", 1, true), "tooltip for no gain:\n" .. tip)
tip = hover("+20")
check(not tip:find("Legion Key History", 1, true), "no score lines for Seat")
tip = hover("+5")
check(tip:find("No Neltharion's Lair key (Tyrannical) yet.", 1, true), "tooltip without a run:\n" .. tip)

db.upgradesOnly = true; tick()
check(column("key") == "+15 | +12 | +5", "Upgrades only: " .. column("key"))
db.upgradesOnly = false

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
LegionKeyHistory.PlayerScore = function() error("boom") end
tick()
check(rawget(rowByKey("+15"), "leader")._text == "A", "an LKH error leaves the plain name")
LegionKeyHistory.PlayerScore, LegionKeyHistory.ScoreColor, LegionKeyHistory.FormatScore, LegionKeyHistory.PlayerRank = nil, nil, nil, nil

-- The week button: automatic, Fortified, Tyrannical.
click(wb)
check(db.week == "fort" and wb._text == "Fortified week (set)", "set to Fortified")
check(gainOf("+15") == "+81.3", "no Fortified CoS: the whole half: " .. gainOf("+15"))
tip = hover("+12")
check(gainOf("+12") == "(+1.3)" and tip:find("only if timed in under 7:00 (timer 35:00)", 1, true), "Fortified EoA +13 (150.0):\n" .. tip)
click(wb)
check(db.week == "tyr" and wb._text == "Tyrannical week (set)", "set to Tyrannical")
click(wb)
check(db.week == "auto" and wb._text == "Tyrannical week", "back to automatic")

-- The game's own affixes come first.
C_ChallengeMode = { GetCurrentAffixes = function() return { 4, 10 } end }
tick()
check(wb._text == "Fortified week", "this week's affixes say Fortified")
C_ChallengeMode = nil

-- Unknown week: no rating, and the tooltip says how to set it.
LegionKeyHistoryLeaderboard.weekSpans = {}
tick()
check(wb._text == "Week unknown" and gainOf("+15") == "", "unknown week: no rating")
tip = hover("+15")
check(tip:find("affix isn't known", 1, true), "tooltip says the week is unknown")

-- A file without week types: the best key per dungeon counts in full.
LegionKeyHistoryLeaderboard.scoreWeeks = nil
me.best = { cos = { 170.0, 16, 1500, 0 } }
tick()
check(not wb._shown, "no week button without week types")
check(gainOf("+15") == "(+5.0)", "+15 CoS against a 170.0 best: up to 5.0: " .. gainOf("+15"))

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

-- New groups since our previous results: green age, a sound and a taskbar flash.
db.alert = true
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
check(#calls.sounds == 1 and calls.flashes == 1, "a sound and a flash for new groups")
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED") -- someone else's results: nothing is new
check(ageColor("+12")[1] == 1 and #calls.sounds == 1, "someone else's search marks nothing new")
db.alert = false
now = now + 20
click(refresh)
setResults({
    { id = 43, activity = 466, title = "+13 fresh", age = 1, counts = counts(1, 1, 2), leader = "Fresh" },
})
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(ageColor("+13")[2] == 1 and #calls.sounds == 1 and calls.flashes == 1, "Alert unticked: green age, but no sound")
db.alert = true
now = now + 20
click(refresh)
db.exclude = "fresh"
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(#calls.sounds == 1, "no alert for new groups the filters hide")
db.exclude = ""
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
check(rawget(menuFrame.whisper, "text")._text == "Whisper Fresh" and rawget(menuFrame.hide, "text")._text == "Hide Fresh's groups",
    "menu items name the leader")
click(menuFrame.whisper)
check(calls.chatOpened[#calls.chatOpened] == "/w Fresh " and not menuFrame._shown, "whisper opens the chat box; the menu closes")
click(rowByKey("+12"), "RightButton")
click(menuFrame.hide)
check(db.hiddenLeaders.fresh and not rowByKey("+12") and rowByKey("+11"), "hiding a leader removes their groups")
check(textOf("1 leaders hidden") ~= nil, "the count line says leaders are hidden")
click(button("^Clear$"))
check(next(db.hiddenLeaders) == nil and rowByKey("+12"), "Clear shows them again")
click(rowByKey("+14"), "RightButton")
check(menuFrame.whisper._disabled and menuFrame.hide._disabled, "no leader name yet: whisper and hide are off")
click(menuFrame.cancel)
check(not menuFrame._shown, "Cancel closes the menu")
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

local expected = { MythicPlusRadarDB = true, MythicPlusRadarFrame = true, MythicPlusRadarScroll = true,
    MythicPlusRadarScrollScrollBar = true, MythicPlusRadarMenu = true, SLASH_MYTHICPLUSRADAR1 = true,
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
