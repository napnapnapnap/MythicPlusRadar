-- Score: Legion Key History, when that addon is loaded: what timing a group's key would add to the
-- player's score, and the group leader's score.
--
-- LKH scores a key like Tauri Achievements: timed, 50 + 7.5 x level + 12.5 x (1 - time/timer), so
-- a timed key scores between 50 + 7.5 x level (on the buzzer) and 12.5 more. With week types (its
-- leaderboard file's scoreWeeks), a dungeon adds half its best Fortified key and half its best
-- Tyrannical key (LKH's KeyPoints); otherwise its best key.

local ADDON, ns = ...
local L = ns.L

-- Dungeons that count for the score (the 9 of LKH's leaderboard file; Karazhan, Cathedral and
-- Seat add nothing there): LKH's dungeon id and the challenge map ID, by activity.
local LKH_DUNGEONS = {
    [459] = { id = "eoa", map = 197 },
    [460] = { id = "dht", map = 198 },
    [461] = { id = "hov", map = 200 },
    [462] = { id = "nl", map = 206 },
    [463] = { id = "brh", map = 199 },
    [464] = { id = "votw", map = 207 },
    [465] = { id = "mos", map = 208 },
    [466] = { id = "cos", map = 210 },
    [467] = { id = "arc", map = 209 },
}

-- "Fortified" and "Tyrannical" in the game's language (affixes 10 and 9).
local function affixName(id, fallback)
    local name = C_ChallengeMode and C_ChallengeMode.GetAffixInfo and C_ChallengeMode.GetAffixInfo(id)
    return type(name) == "string" and name ~= "" and name or fallback
end
ns.WEEK_NAMES = { fort = affixName(10, L["Fortified"]), tyr = affixName(9, L["Tyrannical"]) }

local function lkh()
    local H = LegionKeyHistory
    if type(H) == "table" and type(H.PersonalScore) == "function" and type(H.KeyPoints) == "function" then
        return H
    end
end

-- This week's type from the game's own affixes, when it says.
local function gameWeek()
    if not (C_ChallengeMode and C_ChallengeMode.GetCurrentAffixes) then
        return nil
    end
    local ok, affixes = pcall(C_ChallengeMode.GetCurrentAffixes)
    if ok and type(affixes) == "table" then
        for _, a in ipairs(affixes) do
            local id = type(a) == "table" and a.id or a
            if id == 10 then
                return "fort"
            elseif id == 9 then
                return "tyr"
            end
        end
    end
end

-- The leaderboard file's weeks ("since:F,since:T,..." per dungeon): the newest one's type, and
-- its start (time()).
local function fileWeek()
    local data = LegionKeyHistoryLeaderboard
    local newest, letter = 0, nil
    for _, spans in ipairs(type(data) == "table" and type(data.weekSpans) == "table" and data.weekSpans or {}) do
        for since, w in tostring(spans):gmatch("(%d+):(%a)") do
            since = tonumber(since)
            if since > newest then
                newest, letter = since, w
            end
        end
    end
    if letter then
        return letter == "T" and "tyr" or "fort", newest
    end
end

-- This week's Fortified/Tyrannical type ("fort" or "tyr") and where it comes from, or nil; the
-- third value is true when the game itself says (the player can't set it then). A week the player
-- set lapses after 7 days, or once the leaderboard file has a newer week.
function ns.CurrentWeek()
    local db = ns.db
    local week = gameWeek()
    if week then
        db.week = "auto"
        return week, L["this week's affixes"], true
    end
    local fromFile, since = fileWeek()
    if db.week == "fort" or db.week == "tyr" then
        local setAt = tonumber(db.weekSetAt) or 0
        if setAt == 0 then
            setAt = time() -- set before 1.1.0: it starts now
            db.weekSetAt = setAt
        end
        if time() - setAt < 7 * 86400 and not (since and since > setAt) then
            return db.week, L["set by you"]
        end
        db.week = "auto"
    end
    if fromFile then
        local source = L["Legion Key History's leaderboard file"]
        if time() - since > 7 * 86400 then
            source = L["Legion Key History's leaderboard file, more than a week old"]
        end
        return fromFile, source
    end
end

-- What rating the groups needs: LKH, the player's score record, the week type, and whether the
-- score has week types. nil without LKH (or when it fails).
function ns.ScoreContext()
    local H = lkh()
    if not H then
        return nil
    end
    local ok, _, _, me = pcall(H.PersonalScore, H)
    if not ok then
        return nil
    end
    local data = LegionKeyHistoryLeaderboard
    local weekly = type(data) == "table" and data.scoreWeeks and true or false
    local week, source, fromGame = ns.CurrentWeek()
    return { H = H, me = me, weekly = weekly, week = week, source = source, weekFromGame = fromGame }
end

-- The player's best run for a dungeon that the score counts against: {score, level, ...} or nil.
local function bestRun(ctx, d)
    local me = ctx.me
    if not me then
        return nil
    end
    if ctx.weekly then
        return me.weekRuns and me.weekRuns[d.id] and me.weekRuns[d.id][ctx.week] or nil
    end
    return me.best and me.best[d.id] or nil
end

-- A run faster than this share of the timer (a +2 chest) is too much to hope for: such a key
-- isn't highlighted.
local HARD_RATIO = 0.8

-- What timing g's key would do for the score: nil when it can't raise it (or we can't tell),
-- else { kind = "will" (any timed run raises it), "can" (only a fast enough one) or "hard" (only
-- a run faster than a +2 chest), minGain, maxGain, ratio (for "can" and "hard": the share of the
-- timer to finish within) }.
function ns.UpgradeFor(ctx, g)
    local d = LKH_DUNGEONS[g.activityID]
    if not d or not g.key or (ctx.weekly and not ctx.week) then
        return nil
    end
    local old = bestRun(ctx, d)
    local oldScore = old and old[1] or 0
    local low = 50 + 7.5 * g.key -- timed on the buzzer
    local high = low + 12.5      -- the best a timed run can score
    if high <= oldScore then
        return nil
    end
    local function points(score)
        return ctx.weekly and ctx.H:KeyPoints(score) or score
    end
    local u = {
        kind = low > oldScore and "will" or "can",
        minGain = math.max(0, points(low) - points(oldScore)),
        maxGain = points(high) - points(oldScore),
    }
    if u.kind == "can" then
        u.ratio = 1 - (oldScore - low) / 12.5
        if u.ratio < HARD_RATIO then
            u.kind = "hard"
        end
    end
    return u
end

-- Calls LKH's method `name`, if it has one; returns its results, or nothing when it fails.
local function call(H, name, ...)
    local method = H[name]
    if type(method) ~= "function" then
        return nil
    end
    local results = { pcall(method, H, ...) }
    if results[1] then
        return unpack(results, 2)
    end
end

-- The group leader's score: the score, its colour code ("|cffrrggbb", LKH's colours), its text in
-- LKH's style and the leaderboard rank (or nil); nil when LKH doesn't know the leader.
function ns.LeaderScore(ctx, leader)
    if not (ctx and leader) then
        return nil
    end
    local H = ctx.H
    local p = call(H, "PlayerScore", leader)
    if type(p) ~= "table" or type(p.score) ~= "number" or p.score <= 0 then
        return nil
    end
    local _, _, _, hex = call(H, "ScoreColor", p.score)
    local text = call(H, "FormatScore", p.score, true)
    local rank = call(H, "PlayerRank", p)
    return p.score,
        type(hex) == "string" and hex or "|cffffffff",
        type(text) == "string" and text or string.format("%.0f", p.score),
        type(rank) == "number" and rank or nil
end

-- The dungeon's timer in seconds, from LKH's leaderboard file.
local function timerOf(map)
    local data = LegionKeyHistoryLeaderboard
    for _, m in ipairs(type(data) == "table" and data.historyMaps or {}) do
        if m.mapID == map then
            return m.timer
        end
    end
end

local function clock(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- Legion Key History adds the leader's score to Blizzard's group tooltip itself (its "hover
-- search" setting), and the radar's tooltip starts with Blizzard's.
local function lkhShowsLeader(H)
    local hooks, settings = H.scoreHooks, H.settings
    return type(hooks) == "table" and hooks.LFGListUtil_SetSearchEntryTooltip and type(settings) == "table"
        and settings.hoverSearch and true or false
end

-- Tooltip lines: the leader's score, the player's best run in g's dungeon, and what timing this
-- key would add.
function ns.AddScoreLines(g, ctx)
    if not ctx then
        return
    end
    local d = LKH_DUNGEONS[g.activityID]
    local score, hex, scoreText, rank
    if not lkhShowsLeader(ctx.H) then
        score, hex, scoreText, rank = ns.LeaderScore(ctx, g.leader)
    end
    if not d and not score then
        return
    end
    local teal, white, grey, green, yellow = { 0.29, 0.86, 0.78 }, { 1, 1, 1 }, { 0.6, 0.6, 0.6 }, { 0.3, 1, 0.3 }, { 1, 0.82, 0 }
    local function line(text, c)
        GameTooltip:AddLine(text, c[1], c[2], c[3], true)
    end
    GameTooltip:AddLine(" ")
    local weekName = d and ctx.weekly and ctx.week and ns.WEEK_NAMES[ctx.week]
    line(weekName and string.format(L["Legion Key History, %s week:"], weekName) or L["Legion Key History:"], teal)
    if score then
        local scoreLine = hex .. scoreText .. "|r"
        if rank then
            scoreLine = scoreLine .. " " .. string.format(L["(rank #%d)"], rank)
        end
        line(string.format(L["Leader's score: %s"], scoreLine), white)
    end
    if not d then
        return
    end
    if ctx.weekly and not ctx.week then
        line(L["This week's affix isn't known. Set it with the week button at the bottom."], grey)
        return
    end
    local old = bestRun(ctx, d)
    if old and weekName then
        line(string.format(L["Your best %s key (%s): +%d (%.1f)."], g.dungeon, weekName, old[2] or 0, old[1] or 0), white)
    elseif old then
        line(string.format(L["Your best %s key: +%d (%.1f)."], g.dungeon, old[2] or 0, old[1] or 0), white)
    elseif weekName then
        line(string.format(L["No %s key (%s) yet."], g.dungeon, weekName), white)
    else
        line(string.format(L["No %s key yet."], g.dungeon), white)
    end
    if not g.key then
        line(L["No key level in the title."], grey)
        return
    end
    local u = g.upgrade
    if not u then
        line(string.format(L["A timed +%d scores %.1f at most: it adds no IO."], g.key, 62.5 + 7.5 * g.key), grey)
    elseif u.kind == "will" then
        line(string.format(L["Timing this +%d adds +%.1f to +%.1f IO."], g.key, u.minGain, u.maxGain), green)
    else
        local c = u.kind == "can" and yellow or grey
        local timer = timerOf(d.map)
        if timer then
            line(string.format(L["Adds up to +%.1f IO, only if timed in %s (timer %s)."], u.maxGain,
                clock(timer * u.ratio), clock(timer)), c)
        else
            line(string.format(L["Adds up to +%.1f IO, only if timed with %d%% of the timer to spare."], u.maxGain,
                math.ceil((1 - u.ratio) * 100)), c)
        end
        if u.kind == "hard" then
            line(L["Faster than a +2 chest: not highlighted."], grey)
        end
    end
end
