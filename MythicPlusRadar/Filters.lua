-- Filters: which groups the window shows, and in which order. The list is filtered and sorted
-- again (ns.Refilter) when new results arrive or a filter changes; in between, the same groups
-- keep their rows and only their details change (ns.Rescore).

local ADDON, ns = ...

ns.visible = {}   -- groups that pass the filters, sorted
ns.listed = 0     -- groups still listed, or that we applied to
ns.scoreCtx = nil -- ns.ScoreContext() of the last rating; nil without Legion Key History

local filteredRebuild -- ns.rebuilds when ns.visible was last filled

-- "a, b c" -> { "a", "b", "c" }, lower case: commas or spaces separate the words.
local function words(text)
    local list = {}
    for w in (text or ""):lower():gmatch("[^,%s]+") do
        list[#list + 1] = w
    end
    return list
end

-- A word matches the start of a word of the text: "cos" finds "cos" and "+15 cos", not "across".
-- Words that don't start with a letter or digit ("+15") are found anywhere.
local function patternOf(w)
    if not w:find("^%w") then
        return nil
    end
    return "%f[%w]" .. w:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
end

local function anyWord(text, list)
    for _, w in ipairs(list) do
        local pattern = patternOf(w)
        if (pattern and text:find(pattern)) or (not pattern and text:find(w, 1, true)) then
            return true
        end
    end
    return false
end

-- Free slots for a role ("TANK", "HEALER" or "DAMAGER").
function ns.Remaining(counts, role)
    local r = counts[role .. "_REMAINING"]
    if type(r) == "number" then
        return r
    end
    return math.max(0, ns.ROLE_SLOTS[role] - (counts[role] or 0))
end

-- Seconds since the group was listed.
function ns.LiveAge(g)
    return GetTime() - g.listedAt
end

local function passes(g, db, f)
    if g.app then
        return true -- our applications always show, as in the Group Finder
    end
    if g.delisted then
        return false
    end
    if g.leader and db.hiddenLeaders[g.leader:lower()] then
        return false -- hidden with the right-click menu
    end
    if #f.exclude > 0 and anyWord(g.text, f.exclude) then
        return false
    end
    if #f.include > 0 and not anyWord(g.text, f.include) then
        return false
    end
    if f.minKey > 0 or f.maxKey > 0 then
        if not g.key or (f.minKey > 0 and g.key < f.minKey) or (f.maxKey > 0 and g.key > f.maxKey) then
            return false -- groups without a key level can't be in the range
        end
    end
    if f.maxAge > 0 and ns.LiveAge(g) > f.maxAge then
        return false
    end
    local roles = f.roles
    if roles.TANK or roles.HEALER or roles.DAMAGER then
        local c = g.counts
        if not ((roles.TANK and ns.Remaining(c, "TANK") > 0)
            or (roles.HEALER and ns.Remaining(c, "HEALER") > 0)
            or (roles.DAMAGER and ns.Remaining(c, "DAMAGER") > 0)) then
            return false
        end
    end
    if db.upgradesOnly and ns.scoreCtx and not (g.upgrade and g.upgrade.kind ~= "hard") then
        return false
    end
    return true
end

-- For the "gain" sort: green groups, then yellow ones, each by their gain.
local GAIN_RANK = { will = 2, can = 1 }
local function gainOf(g)
    local u = g.upgrade
    local rank = u and GAIN_RANK[u.kind]
    if not rank then
        return 0, 0
    end
    return rank, u.kind == "will" and u.minGain or u.maxGain
end

local sortMode -- the sort in use, for compare

local function compare(a, b)
    if (a.app ~= nil) ~= (b.app ~= nil) then
        return a.app ~= nil -- our applications first, as in the Group Finder
    end
    if sortMode == "gain" then
        local rankA, gainA = gainOf(a)
        local rankB, gainB = gainOf(b)
        if rankA ~= rankB then
            return rankA > rankB
        elseif gainA ~= gainB then
            return gainA > gainB
        end
    end
    if sortMode ~= "newest" then
        if a.key and b.key then
            if a.key ~= b.key then
                if sortMode == "keyasc" then
                    return a.key < b.key
                end
                return a.key > b.key
            end
        elseif a.key or b.key then
            return a.key ~= nil -- groups without a key level go last
        end
    end
    if a.listedAt ~= b.listedAt then
        return a.listedAt > b.listedAt -- newest first
    end
    return a.id < b.id
end

-- The sort in use: db.sort, but sorting by gain needs Legion Key History.
function ns.SortMode()
    local mode = ns.db.sort
    if mode == "gain" and not ns.scoreCtx then
        return "keydesc"
    end
    return mode
end

-- Rates every group for the score, and counts the groups still listed.
function ns.Rescore()
    ns.scoreCtx = ns.ScoreContext()
    ns.listed = 0
    for _, g in ipairs(ns.groups) do
        g.upgrade = ns.scoreCtx and ns.UpgradeFor(ns.scoreCtx, g) or nil
        if g.app or not g.delisted then
            ns.listed = ns.listed + 1
        end
    end
end

-- The groups were read again (ns.Rebuild) since ns.visible was filled: it needs ns.Refilter.
function ns.IsStale()
    return filteredRebuild ~= ns.rebuilds
end

-- Rates every group, then fills ns.visible with the ones that pass, sorted.
function ns.Refilter()
    local db, visible = ns.db, ns.visible
    wipe(visible)
    filteredRebuild = ns.rebuilds
    ns.Rescore()
    local f = {
        exclude = words(db.exclude),
        include = words(db.include),
        minKey = tonumber(db.minKey) or 0,
        maxKey = tonumber(db.maxKey) or 0,
        maxAge = (tonumber(db.maxAge) or 0) * 60,
        roles = ns.Roles(),
    }
    for _, g in ipairs(ns.groups) do
        if passes(g, db, f) then
            visible[#visible + 1] = g
        end
    end
    sortMode = ns.SortMode()
    table.sort(visible, compare)
end
