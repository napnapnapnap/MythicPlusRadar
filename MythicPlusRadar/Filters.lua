-- Filters: which groups the window shows, and in which order.

local ADDON, ns = ...

ns.visible = {}   -- groups that pass the filters, sorted
ns.listed = 0     -- groups still listed, or that we applied to
ns.scoreCtx = nil -- ns.ScoreContext() of the last refilter; nil without Legion Key History

-- "a, b c, d" -> { "a", "b c", "d" }, lower case.
local function words(text)
    local list = {}
    for w in (text or ""):gmatch("[^,]+") do
        w = strtrim(w):lower()
        if w ~= "" then
            list[#list + 1] = w
        end
    end
    return list
end

local function anyWord(text, list)
    for _, w in ipairs(list) do
        if text:find(w, 1, true) then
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

local function passes(g, db, exclude, include, maxAge)
    if g.app then
        return true -- our applications always show, as in the Group Finder
    end
    if g.delisted then
        return false
    end
    if g.leader and db.hiddenLeaders[g.leader:lower()] then
        return false -- hidden with the right-click menu
    end
    if #exclude > 0 and anyWord(g.text, exclude) then
        return false
    end
    if #include > 0 and not anyWord(g.text, include) then
        return false
    end
    if maxAge > 0 and ns.LiveAge(g) > maxAge then
        return false
    end
    if db.tank or db.healer or db.dps then
        local c = g.counts
        if not ((db.tank and ns.Remaining(c, "TANK") > 0)
            or (db.healer and ns.Remaining(c, "HEALER") > 0)
            or (db.dps and ns.Remaining(c, "DAMAGER") > 0)) then
            return false
        end
    end
    if db.upgradesOnly and ns.scoreCtx and not g.upgrade then
        return false
    end
    return true
end

local sortMode -- db.sort, for compare

local function compare(a, b)
    if (a.app ~= nil) ~= (b.app ~= nil) then
        return a.app ~= nil -- our applications first, as in the Group Finder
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

-- Rates every group for the score, then fills ns.visible with the ones that pass, sorted.
function ns.Refilter()
    local db, visible = ns.db, ns.visible
    wipe(visible)
    ns.listed = 0
    local exclude, include = words(db.exclude), words(db.include)
    local maxAge = (tonumber(db.maxAge) or 0) * 60
    ns.scoreCtx = ns.ScoreContext()
    for _, g in ipairs(ns.groups) do
        g.upgrade = ns.scoreCtx and ns.UpgradeFor(ns.scoreCtx, g) or nil
        if g.app or not g.delisted then
            ns.listed = ns.listed + 1
        end
        if passes(g, db, exclude, include, maxAge) then
            visible[#visible + 1] = g
        end
    end
    sortMode = db.sort
    table.sort(visible, compare)
end
