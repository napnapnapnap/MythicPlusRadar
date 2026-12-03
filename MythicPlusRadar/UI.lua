-- UI: the window. Its rows show the filtered groups (ns.visible). Hovering one shows Blizzard's
-- group tooltip plus its composition and, with Legion Key History, the leader's score and what
-- the key adds to the player's; clicking one opens Blizzard's sign-up dialog; right-clicking one
-- opens a small menu (whisper or hide the leader, cancel the application). The Group Finder's
-- Dungeons list (Find a Group, or the Group Finder opening on it) closes the Group Finder and
-- opens the window in its place.
--
-- The list is filtered and sorted again (ns.Redraw) when results arrive or a filter changes. In
-- between (the 1-second ticker, a group's update), rows keep their groups and only their texts
-- change (ns.Repaint), so the row under the mouse doesn't move.

local ADDON, ns = ...
local L = ns.L

local NUM_ROWS = 14
local ROW_HEIGHT = 24
local WIDTH, HEIGHT = 880, 506
local LIST_TOP = -138 -- top of the first row, from the window's top
local CLICK_GUARD = 0.5 -- seconds a row ignores left clicks after its group changed under the mouse

-- Columns: x from the row's left edge, and width.
local COLUMNS = {
    key     = { x = 4,   w = 34,  label = L["Key"] },
    gain    = { x = 40,  w = 44,  label = L["IO"] }, -- Legion Key History gain; empty without it
    dungeon = { x = 86,  w = 140, label = L["Dungeon"] },
    title   = { x = 230, w = 264, label = L["Title / comment"] },
    group   = { x = 496, w = 125, label = L["Group"], header = 520 }, -- the icons sit right in the box
    ilvl    = { x = 628, w = 36,  label = L["iLvl"] },
    leader  = { x = 668, w = 120, label = L["Leader"] },
    age     = { x = 792, w = 40,  label = L["Age"] },
}

local SORTS = { "keydesc", "keyasc", "newest", "gain" } -- "gain" needs Legion Key History
local SORT_LABELS = {
    keydesc = L["Sort: key, high first"],
    keyasc = L["Sort: key, low first"],
    newest = L["Sort: newest first"],
    gain = L["Sort: IO gain first"],
}

-- Role order of the Group Finder's role icons.
local ROLE_ORDER = { "TANK", "HEALER", "DAMAGER" }
local ROLE_LABELS = { TANK = TANK or "Tank", HEALER = HEALER or "Healer", DAMAGER = DAMAGER or "Damage" }

-- Row tints: green when timing the key raises the Legion Key History score, yellow when only a
-- fast enough run does. None when only a run faster than a +2 chest would ("hard").
local UPGRADE_TINTS = { will = { 0.1, 0.9, 0.2, 0.16 }, can = { 1, 0.8, 0, 0.12 } }

local frame, scroll, rows, statusText, countText, emptyText, menu, sortButton, hiddenButton
local upgradesBox, weekButton, gainHeader -- Legion Key History widgets
local ticker
local redrawQueued, fullRedrawQueued
local scrolling -- the player is scrolling the list: rows change under the mouse on purpose
local openTrigger = "open" -- ns.TrySearch trigger when the window opens (see ns.Toggle)
local openGroupFinder      -- the Group Finder button's action, defined with the takeover below

function ns.IsOpen()
    return frame ~= nil and frame:IsShown()
end

-- ---------------------------------------------------------------------------
-- Text
-- ---------------------------------------------------------------------------

local function formatAge(seconds)
    seconds = math.max(0, math.floor(seconds))
    if seconds < 60 then
        return seconds .. "s"
    elseif seconds < 3600 then
        return math.floor(seconds / 60) .. "m"
    end
    return string.format("%dh%02d", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
end

local function escape(text)
    return (text:gsub("|", "||"):gsub("[\r\n]+", " "))
end

local function statusLine()
    local state, now, parts = ns.state, GetTime(), {}
    if UnitLevel("player") < ns.MIN_LEVEL then
        parts[#parts + 1] = "|cffff8040" .. string.format(L["Mythic+ groups only show to level %d characters."], ns.MIN_LEVEL) .. "|r"
    end
    if state.searching then
        parts[#parts + 1] = L["Searching..."]
    elseif state.failure then
        parts[#parts + 1] = "|cffff4040" .. string.format(L["Search failed (%s)"], state.failure) .. "|r"
    end
    if not ns.db.auto then
        parts[#parts + 1] = L["Auto-refresh off"]
    elseif not state.searching then
        local paused = ns.PausedReason()
        local wait = math.ceil(state.nextAt - now)
        if paused then
            parts[#parts + 1] = string.format(L["Paused: %s"], paused)
        elseif wait > 0 then
            parts[#parts + 1] = string.format(L["Next refresh in %d s"], wait)
        else
            parts[#parts + 1] = "|cffffd100" .. L["Click or scroll this window to refresh"] .. "|r"
        end
    end
    if state.receivedAt then
        parts[#parts + 1] = string.format(L["updated %s ago"], formatAge(now - state.receivedAt))
    end
    return table.concat(parts, "  -  ")
end

local function classColored(class, name)
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c and c.colorStr then
        return "|c" .. c.colorStr .. name .. "|r"
    end
    return name
end

-- ---------------------------------------------------------------------------
-- Rows and tooltip
-- ---------------------------------------------------------------------------

-- "Tank: Paladin", "Healer: open", "Damage: Mage x2, 1 open": who is in the group, by role and
-- class.
local function addCompositionLines(g)
    GameTooltip:AddLine(" ")
    local listedRoles = {}
    for _, role in ipairs(ROLE_ORDER) do
        listedRoles[role] = true
        local counts, order = {}, {}
        for _, m in ipairs(g.members) do
            if m.role == role then
                if not counts[m.class] then
                    order[#order + 1] = m
                end
                counts[m.class] = (counts[m.class] or 0) + 1
            end
        end
        local parts, known = {}, 0
        for _, m in ipairs(order) do
            local n = counts[m.class]
            known = known + n
            parts[#parts + 1] = classColored(m.class, m.name) .. (n > 1 and (" x" .. n) or "")
        end
        -- Members the role counts show but whose class hasn't arrived yet.
        local unknown = (g.counts[role] or 0) - known
        if unknown > 0 then
            parts[#parts + 1] = "|cff808080" .. (unknown > 1 and string.format(L["%d unknown"], unknown) or L["unknown"]) .. "|r"
        end
        local open = ns.Remaining(g.counts, role)
        if open > 0 then
            parts[#parts + 1] = "|cff808080" .. (#parts > 0 and string.format(L["%d open"], open) or L["open"]) .. "|r"
        end
        GameTooltip:AddLine(ROLE_LABELS[role] .. ": " .. table.concat(parts, ", "), 1, 0.82, 0)
    end
    -- Members whose role the server didn't say.
    local others = {}
    for _, m in ipairs(g.members) do
        if not listedRoles[m.role] then
            others[#others + 1] = classColored(m.class, m.name)
        end
    end
    if #others > 0 then
        GameTooltip:AddLine(string.format(L["Other: %s"], table.concat(others, ", ")), 1, 0.82, 0)
    end
end

-- A class-coloured bar under each of Blizzard's role icons. The Group Finder fills its icons from
-- the last one backwards: tanks, then healers, then damage dealers
-- (LFGListGroupDataDisplayEnumerate_Update), so the members are taken in that order.
local function paintClassBars(row, g)
    for _, bar in ipairs(row.bars) do
        bar:Hide()
    end
    local enumerate = row.display.Enumerate
    local icons = enumerate and enumerate:IsShown() and enumerate.Icons
    if not icons then
        return
    end
    local slot, n = math.min(g.maxPlayers, #icons), 0
    for _, role in ipairs(ROLE_ORDER) do
        for _, m in ipairs(g.members) do
            if m.role == role and slot >= 1 and n < #row.bars then
                local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[m.class]
                n = n + 1
                if c then
                    local bar = row.bars[n]
                    bar:ClearAllPoints()
                    bar:SetPoint("TOP", icons[slot], "BOTTOM", 0, 1)
                    bar:SetColorTexture(c.r, c.g, c.b, 1)
                    bar:Show()
                end
                slot = slot - 1
            end
        end
    end
end

local function showTooltip(row)
    if not row.resultID then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    if not pcall(LFGListUtil_SetSearchEntryTooltip, GameTooltip, row.resultID) then
        GameTooltip:SetText(row.title:GetText() or "", 1, 1, 1, true)
    end
    local g = ns.byId[row.resultID]
    if g then
        if g.new then
            GameTooltip:AddLine(L["New since the last refresh."], 0.3, 1, 0.3)
        end
        if ns.IsIgnored(g.leader) then
            GameTooltip:AddLine(string.format(L["%s is on your ignore list."], escape(g.leader)), 1, 0.25, 0.25)
        end
        addCompositionLines(g)
        ns.AddScoreLines(g, ns.scoreCtx)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Click: sign up. Right-click: options."], 0.4, 0.8, 1, true)
    GameTooltip:Show()
end

-- `equipped`: the player's equipped item level, or nil.
local function fillRow(row, g, equipped)
    local changed = row.resultID ~= g.id
    row.resultID = g.id
    if changed and not scrolling and MouseIsOver(row) then
        -- Another group moved under the mouse (not by the player's scrolling): a click aimed at
        -- the old one shouldn't sign up.
        row.changedAt = GetTime()
    end
    row.key:SetText(g.key and ("+" .. g.key) or "-")
    row.dungeon:SetText(g.dungeon)

    -- Gone since the last refresh: greyed out until the next one takes it away.
    local gone = g.delisted and not g.app
    row:SetAlpha(gone and 0.4 or 1)

    -- Tags before the title: our application (or delisted), an ignored leader, friends in the
    -- group, auto-accept.
    local ignored = ns.IsIgnored(g.leader)
    local tags = {}
    local status = g.app and ns.APP_TAGS[g.app] or (gone and ns.DELISTED_TAG)
    if status then
        tags[#tags + 1] = status
    end
    if ignored then
        tags[#tags + 1] = ns.IGNORED_TAG
    end
    if g.friends > 0 then
        tags[#tags + 1] = ns.FRIEND_TAG
    end
    if g.autoAccept and not status then
        tags[#tags + 1] = "|cff66ccff[" .. L["auto"] .. "]|r"
    end
    tags[#tags + 1] = escape(g.title)
    local title = table.concat(tags, " ")
    if g.comment ~= "" then
        title = title .. "  |cff999999" .. escape(g.comment) .. "|r"
    end
    row.title:SetText(title)

    if pcall(LFGListGroupDataDisplay_Update, row.display, g.activityID, g.counts, false) then
        row.display:Show()
        paintClassBars(row, g)
    else
        row.display:Hide()
    end
    row.ilvl:SetText(g.ilvl > 0 and math.floor(g.ilvl) or "")
    if equipped and g.ilvl > equipped then
        row.ilvl:SetTextColor(1, 0.25, 0.25) -- more than the player has equipped
    else
        row.ilvl:SetTextColor(1, 1, 1)
    end

    -- The leader (in red when ignored), after their Legion Key History score when it knows them.
    local leader = g.leader and escape(g.leader) or "|cff808080?|r"
    if ignored then
        leader = "|cffff4040" .. leader .. "|r"
    end
    local score, hex, scoreText = ns.LeaderScore(ns.scoreCtx, g.leader)
    row.leader:SetText(score and (hex .. scoreText .. "|r " .. leader) or leader)

    -- New since the previous refresh: the age in green.
    row.age:SetText(formatAge(ns.LiveAge(g)))
    if g.new then
        row.age:SetTextColor(0.3, 1, 0.3)
    else
        row.age:SetTextColor(1, 1, 1)
    end

    local u = g.upgrade
    local t = u and UPGRADE_TINTS[u.kind]
    if t then
        row.tint:SetColorTexture(t[1], t[2], t[3], t[4])
        row.tint:Show()
        if u.kind == "will" then
            row.gain:SetFormattedText("|cff4dff4d+%.1f|r", u.minGain)
        else
            row.gain:SetFormattedText("|cffffd100(+%.1f)|r", u.maxGain) -- at most, if fast enough
        end
    else
        row.tint:Hide()
        row.gain:SetText("")
    end

    if changed and GameTooltip:GetOwner() == row and GameTooltip:IsShown() then
        showTooltip(row)
    end
end

local function updateRows()
    local visible = ns.visible
    local n = #visible
    FauxScrollFrame_Update(scroll, n, NUM_ROWS, ROW_HEIGHT)
    local offset = math.min(FauxScrollFrame_GetOffset(scroll) or 0, math.max(0, n - NUM_ROWS))
    local _, equipped = GetAverageItemLevel()
    for i = 1, NUM_ROWS do
        local row, g = rows[i], visible[offset + i]
        if g then
            fillRow(row, g, tonumber(equipped))
            row:Show()
        else
            if GameTooltip:GetOwner() == row then
                GameTooltip:Hide()
            end
            row.resultID = nil
            row:Hide()
        end
    end

    if n > 0 then
        emptyText:Hide()
    else
        if ns.listed > 0 then
            emptyText:SetText(L["No group matches your filters."])
        elseif ns.state.receivedAt then
            emptyText:SetText(L["No Mythic+ group is listed right now."])
        else
            emptyText:SetText(L["Searching the Group Finder..."])
        end
        emptyText:Show()
    end
end

-- The widgets that depend on Legion Key History (shown only when that addon is loaded), the sort
-- button and the Hidden leaders button.
local function updateWidgets()
    if not (upgradesBox and weekButton and gainHeader and sortButton and hiddenButton) then
        return -- the window is still being built
    end
    local ctx = ns.scoreCtx
    upgradesBox:SetShown(ctx ~= nil)
    gainHeader:SetShown(ctx ~= nil)
    weekButton:SetShown(ctx ~= nil and ctx.weekly)
    if ctx and ctx.weekly then
        local name = ctx.week and string.format(L["%s week"], ns.WEEK_NAMES[ctx.week]) or L["Week unknown"]
        weekButton:SetText(ns.db.week == "auto" and name or string.format(L["%s (set)"], name))
        -- The game says which week it is: nothing to set.
        if ctx.weekFromGame then
            weekButton:Disable()
        else
            weekButton:Enable()
        end
    end
    sortButton:SetText(SORT_LABELS[ns.SortMode()] or SORT_LABELS.keydesc)

    local hidden = 0
    for _ in pairs(ns.db.hiddenLeaders) do
        hidden = hidden + 1
    end
    hiddenButton:SetText(string.format(L["Hidden leaders (%d)"], hidden))
    if hidden > 0 then
        hiddenButton:Enable()
    else
        hiddenButton:Disable()
    end
end

local function paint()
    updateRows()
    updateWidgets()
    statusText:SetText(statusLine())
    countText:SetText(string.format(L["%d shown / %d groups"], #ns.visible, ns.listed))
end

-- Filters and sorts the list again, then shows it.
function ns.Redraw()
    if not ns.IsOpen() then
        return
    end
    ns.Refilter()
    paint()
end

-- Shows the same groups in the same rows, with their latest details (ages, members, scores,
-- delisting).
function ns.Repaint()
    if not ns.IsOpen() then
        return
    end
    if ns.IsStale() then
        ns.Redraw() -- the groups were read again: the rows' groups are gone
        return
    end
    ns.Rescore()
    paint()
end

-- One repaint at the next frame, however many updates arrive before it; a redraw if `full`
-- (the list itself changed).
function ns.QueueRedraw(full)
    fullRedrawQueued = fullRedrawQueued or full
    if not redrawQueued then
        redrawQueued = true
        C_Timer.After(0, function()
            redrawQueued = false
            local redraw = fullRedrawQueued
            fullRedrawQueued = false
            if redraw then
                ns.Redraw()
            else
                ns.Repaint()
            end
        end)
    end
end

local function signUp(id)
    local g = id and ns.byId[id]
    if not g or g.delisted then
        ns.say(L["that group isn't listed anymore."])
        return
    end
    if C_LFGList.GetActiveEntryInfo() then
        ns.say(L["your group is listed, so it can't sign up for another one."])
        return
    end
    if IsInGroup() and not UnitIsGroupLeader("player") then
        ns.say(L["only your group leader can sign up."])
        return
    end
    if g.app == "applied" or g.app == "invited" or g.app == "inviteaccepted" then
        ns.say(L["you've already applied to that group."])
        return
    end
    -- Blizzard's own role and note dialog, as the Group Finder's Sign Up button opens it.
    LFGListApplicationDialog_Show(LFGListApplicationDialog, id)
end

-- Every second while the window is open: ages and the countdown move. It never searches (the
-- game blocks searches from a timer) and never moves rows.
local function tick()
    ns.CheckTimeout()
    ns.Repaint()
end

-- ---------------------------------------------------------------------------
-- Menus: a group's right-click menu, and the hidden leaders
-- ---------------------------------------------------------------------------

local MENU_WIDTH, ITEM_HEIGHT = 220, 18
local MAX_HIDDEN_ITEMS = 20 -- hidden leaders listed in their menu ("Show all" shows the rest)

local function hideMenu()
    if menu then
        menu:Hide()
    end
end

local function createMenu()
    local m = CreateFrame("Frame", "MythicPlusRadarMenu", UIParent)
    m:SetFrameStrata("DIALOG")
    m:SetClampedToScreen(true)
    m:EnableMouse(true)
    m:SetBackdrop({
        bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    m:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
    m:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    m.title = m:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    m.title:SetPoint("TOPLEFT", 10, -8)
    m.title:SetPoint("RIGHT", -10, 0)
    m.title:SetJustifyH("LEFT")

    -- It closes on its own a moment after the mouse leaves it.
    local function closeSoon()
        if m.timer then
            m.timer:Cancel()
        end
        m.timer = C_Timer.NewTimer(1.5, function()
            m.timer = nil
            if m:IsShown() and not MouseIsOver(m) then
                m:Hide()
            end
        end)
    end
    m:SetScript("OnLeave", closeSoon)
    m:SetScript("OnHide", function()
        if m.timer then
            m.timer:Cancel()
            m.timer = nil
        end
    end)
    m.CloseSoon = closeSoon
    m.items = {}
    tinsert(UISpecialFrames, "MythicPlusRadarMenu") -- Escape closes it
    m:Hide()
    return m
end

-- The menu's i-th item, made the first time it is needed.
local function menuItem(i)
    local b = menu.items[i]
    if b then
        return b
    end
    b = CreateFrame("Button", nil, menu)
    b:SetSize(MENU_WIDTH - 12, ITEM_HEIGHT)
    b:SetPoint("TOPLEFT", 6, -24 - (i - 1) * ITEM_HEIGHT)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", 6, 0)
    b:SetScript("OnClick", function(self)
        menu:Hide()
        if self.action then
            self.action()
        end
    end)
    b:SetScript("OnLeave", menu.CloseSoon)
    menu.items[i] = b
    return b
end

-- Opens the menu at the mouse. `entries`: { text, action (nil: just closes), disabled }.
local function showMenu(title, entries)
    menu = menu or createMenu()
    menu.title:SetText(title)
    for i, e in ipairs(entries) do
        local b = menuItem(i)
        b.text:SetText(e.text)
        b.action = e.action or false
        if e.disabled then
            b:Disable()
            b.text:SetTextColor(0.5, 0.5, 0.5)
        else
            b:Enable()
            b.text:SetTextColor(1, 1, 1)
        end
        b:Show()
    end
    for i = #entries + 1, #menu.items do
        menu.items[i]:Hide()
    end
    menu:SetSize(MENU_WIDTH, 24 + #entries * ITEM_HEIGHT + 8)
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale - 8, y / scale + 8)
    menu:Show()
    menu.CloseSoon()
end

local function hideLeader(leader)
    ns.db.hiddenLeaders[leader:lower()] = leader
    ns.say(string.format(L["%s's groups are hidden. The Hidden leaders button shows them again."], leader))
    ns.Redraw()
end

-- A group's right-click menu: whisper or hide its leader, cancel our application.
local function groupMenu(row)
    local g = row.resultID and ns.byId[row.resultID]
    if not g then
        return
    end
    local leader = g.leader
    local name = leader and escape(leader) or "?"
    local entries = {
        { text = string.format(L["Whisper %s"], name), disabled = not leader, action = function()
            ChatFrame_OpenChat("/w " .. leader .. " ")
        end },
        { text = string.format(L["Hide %s's groups"], name), disabled = not leader, action = function()
            hideLeader(leader)
        end },
    }
    if g.app == "applied" then
        local id = g.id
        entries[#entries + 1] = { text = L["Cancel my application"], action = function()
            ns.CancelApplication(id)
        end }
    end
    entries[#entries + 1] = { text = L["Close"] }
    showMenu(g.dungeon .. (g.key and (" +" .. g.key) or ""), entries)
end

-- The Hidden leaders button's menu: show one leader's groups again, or everyone's.
local function hiddenMenu()
    local db, names = ns.db, {}
    for key, name in pairs(db.hiddenLeaders) do
        names[#names + 1] = type(name) == "string" and name or key -- before 1.1.0: true
    end
    if #names == 0 then
        return
    end
    table.sort(names, function(a, b)
        return a:lower() < b:lower()
    end)
    local entries = {}
    for i = 1, math.min(#names, MAX_HIDDEN_ITEMS) do
        local name = names[i]
        entries[i] = { text = string.format(L["Show %s's groups"], escape(name)), action = function()
            db.hiddenLeaders[name:lower()] = nil
            ns.Redraw()
        end }
    end
    entries[#entries + 1] = { text = L["Show all"], action = function()
        wipe(db.hiddenLeaders)
        ns.Redraw()
    end }
    entries[#entries + 1] = { text = L["Close"] }
    showMenu(L["Hidden leaders"], entries)
end

-- ---------------------------------------------------------------------------
-- Widgets
-- ---------------------------------------------------------------------------

local function tooltipOn(widget, text)
    widget:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave", GameTooltip_Hide)
end

local function label(parent, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetText(text)
    return fs
end

-- An edit box bound to the setting `key`, placed after `anchor`. Numeric ones take up to
-- `maxLetters` digits (default 4).
local function editBox(parent, anchor, width, key, numeric, help, maxLetters)
    local db = ns.db
    local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    e:SetSize(width, 20)
    e:SetPoint("LEFT", anchor, "RIGHT", 10, 0)
    e:SetAutoFocus(false)
    if numeric then
        e:SetNumeric(true)
        e:SetMaxLetters(maxLetters or 4)
        e:SetText((tonumber(db[key]) or 0) > 0 and tostring(db[key]) or "")
    else
        e:SetMaxLetters(200)
        e:SetText(db[key] or "")
    end
    e:SetCursorPosition(0)
    e:SetScript("OnEnterPressed", EditBox_ClearFocus)
    e:SetScript("OnTextChanged", function(self)
        if numeric then
            db[key] = tonumber(self:GetText()) or 0
        else
            db[key] = self:GetText()
        end
        ns.Redraw()
    end)
    tooltipOn(e, help)
    return e
end

-- A check box bound to `store[key]` (store: the settings, by default), placed after `anchor`.
local function checkBox(parent, anchor, gap, text, key, help, onClick, store)
    store = store or ns.db
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
    cb.text:SetText(text)
    cb:SetChecked(store[key])
    cb:SetScript("OnClick", function(self)
        store[key] = self:GetChecked() and true or false
        if onClick then
            onClick(store[key])
        end
        ns.Redraw()
    end)
    tooltipOn(cb, help)
    return cb
end

local function createRow(parent, i)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(WIDTH - 46, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 12, LIST_TOP - (i - 1) * ROW_HEIGHT)
    row:SetFrameLevel(scroll:GetFrameLevel() + 2)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    if i % 2 == 0 then
        local stripe = row:CreateTexture(nil, "BACKGROUND")
        stripe:SetAllPoints()
        stripe:SetColorTexture(1, 1, 1, 0.04)
    end
    -- Legion Key History upgrade tint, above the stripe.
    row.tint = row:CreateTexture(nil, "BORDER")
    row.tint:SetAllPoints()
    row.tint:Hide()

    local function cell(column, font)
        local fs = row:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
        fs:SetPoint("LEFT", COLUMNS[column].x, 0)
        fs:SetWidth(COLUMNS[column].w)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        row[column] = fs
    end
    cell("key", "GameFontNormal")
    cell("gain")
    cell("dungeon")
    cell("title")
    cell("ilvl")
    cell("leader")
    cell("age")

    -- Blizzard's role icons, as in the Group Finder's own list, with class colours under them.
    row.display = CreateFrame("Frame", nil, row, "LFGListGroupDataDisplayTemplate")
    row.display:SetPoint("LEFT", COLUMNS.group.x, 0)
    row.bars = {}
    for b = 1, 5 do
        local bar = row.display:CreateTexture(nil, "OVERLAY")
        bar:SetSize(14, 3)
        bar:Hide()
        row.bars[b] = bar
    end

    row.changedAt = 0 -- GetTime() when another group took this row under the mouse
    row:SetScript("OnEnter", showTooltip)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            groupMenu(self)
        else
            hideMenu()
            if GetTime() - self.changedAt >= CLICK_GUARD then
                signUp(self.resultID)
            end
        end
    end)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", function(_, delta)
        if scroll:IsShown() then
            ScrollFrameTemplate_OnMouseWheel(scroll, delta)
        end
        ns.TrySearch("wheel")
    end)
    row:Hide()
    return row
end

-- ---------------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------------

local function createWindow()
    local db = ns.db
    local f = CreateFrame("Frame", "MythicPlusRadarFrame", UIParent, "BasicFrameTemplateWithInset")
    frame = f
    f:SetSize(WIDTH, HEIGHT)
    f:SetFrameStrata("MEDIUM")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f.TitleText:SetText("Mythic+ Radar")
    local pos = db.pos
    if pos then
        f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        f:SetPoint("CENTER")
    end

    -- Drag the window by its title bar.
    local drag = CreateFrame("Frame", nil, f)
    drag:SetPoint("TOPLEFT", 0, 0)
    drag:SetPoint("TOPRIGHT", -28, 0)
    drag:SetHeight(22)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function()
        f:StartMoving()
    end)
    drag:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local point, _, relativePoint, x, y = f:GetPoint()
        db.pos = { point, relativePoint, x, y }
    end)

    -- In the title bar: opens Blizzard's Group Finder, which the radar replaces on its Dungeons list.
    local finderButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    finderButton:SetNormalFontObject("GameFontNormalSmall")
    finderButton:SetHighlightFontObject("GameFontHighlightSmall")
    finderButton:SetText(L["Group Finder"])
    local finderText = finderButton:GetFontString()
    finderButton:SetSize((finderText and finderText:GetStringWidth() or 80) + 20, 18)
    finderButton:SetPoint("TOPLEFT", 6, -3)
    finderButton:SetFrameLevel(drag:GetFrameLevel() + 1)
    finderButton:SetScript("OnClick", function()
        openGroupFinder()
    end)
    tooltipOn(finderButton, L["Open the Group Finder."])

    -- A click anywhere on the window lets a due search run.
    local function onClick()
        hideMenu()
        ns.TrySearch("window")
    end
    f:SetScript("OnMouseDown", onClick)
    drag:SetScript("OnMouseDown", onClick)

    -- First filter row: words and age.
    local excludeLabel = label(f, L["Exclude words:"])
    excludeLabel:SetPoint("TOPLEFT", 16, -38)
    local exclude = editBox(f, excludeLabel, 170, "exclude", false,
        L["Hide groups with any of these words. Separate them with commas or spaces."])
    local includeLabel = label(f, L["Only with:"])
    includeLabel:SetPoint("LEFT", exclude, "RIGHT", 18, 0)
    local include = editBox(f, includeLabel, 170, "include", false,
        L["Show only groups with one of these words, like cos or brh."])
    local ageLabel = label(f, L["Hide older than"])
    ageLabel:SetPoint("LEFT", include, "RIGHT", 18, 0)
    local age = editBox(f, ageLabel, 34, "maxAge", true,
        L["Hide groups listed more than this many minutes ago."])
    local minLabel = label(f, L["min"])
    minLabel:SetPoint("LEFT", age, "RIGHT", 6, 0)

    local clear = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    clear:SetSize(80, 22)
    clear:SetPoint("TOPRIGHT", -16, -36)
    clear:SetText(L["Clear"])
    tooltipOn(clear, L["Clear the filters and the roles."])

    -- Second filter row: roles, sort, auto-refresh, upgrades, refresh.
    local needsLabel = label(f, L["Needs:"])
    needsLabel:SetPoint("TOPLEFT", 16, -68)
    local roleHelp = L["Show only groups with a free spot for a ticked role. Saved per character."]
    local roles = ns.Roles()
    local tank = checkBox(f, needsLabel, 6, L["Tank"], "TANK", roleHelp, nil, roles)
    local healer = checkBox(f, tank.text, 10, L["Healer"], "HEALER", roleHelp, nil, roles)
    local dps = checkBox(f, healer.text, 10, L["DPS"], "DAMAGER", roleHelp, nil, roles)

    sortButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    sortButton:SetSize(150, 22)
    sortButton:SetPoint("LEFT", dps.text, "RIGHT", 18, 0)
    sortButton:SetText(SORT_LABELS[db.sort] or SORT_LABELS.keydesc)
    sortButton:SetScript("OnClick", function()
        -- The next sort; sorting by gain needs Legion Key History.
        local current, nextSort = ns.SortMode(), SORTS[1]
        for i, s in ipairs(SORTS) do
            if s == current then
                nextSort = SORTS[i % #SORTS + 1]
            end
        end
        if nextSort == "gain" and not ns.scoreCtx then
            nextSort = SORTS[1]
        end
        db.sort = nextSort
        ns.Redraw()
    end)
    tooltipOn(sortButton, L["Click to change the order."])

    local autoBox = checkBox(f, sortButton, 14, string.format(L["Auto-refresh (%d s)"], ns.INTERVAL), "auto",
        string.format(L["Refresh every %d s, at your next click or scroll on this window."], ns.INTERVAL),
        function(on)
            if on then
                ns.ClearBlockedTriggers()
            end
        end)

    -- Legion Key History: shown only when that addon is loaded (see updateWidgets).
    upgradesBox = checkBox(f, autoBox.text, 14, L["Upgrades only"], "upgradesOnly",
        L["Show only keys that can raise your Legion Key History score."])

    local refresh = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    refresh:SetSize(80, 22)
    refresh:SetPoint("TOPRIGHT", -16, -66)
    refresh:SetText(L["Refresh"])
    refresh:SetScript("OnClick", function()
        ns.Search("button")
        ns.Redraw()
    end)

    -- Third row: key levels, the Group Finder takeover, the minimap button, hidden leaders.
    local keysLabel = label(f, L["Keys from"])
    keysLabel:SetPoint("TOPLEFT", 16, -98)
    local keyHelp = L["Show only keys in this range. Either box can stay empty."]
    local minKey = editBox(f, keysLabel, 28, "minKey", true, keyHelp, 2)
    local toLabel = label(f, L["to"])
    toLabel:SetPoint("LEFT", minKey, "RIGHT", 6, 0)
    local maxKey = editBox(f, toLabel, 28, "maxKey", true, keyHelp, 2)

    -- The radar opens instead of the Group Finder's Dungeons list (see the takeover below).
    local replaceBox = checkBox(f, maxKey, 24, L["Replace Group Finder"], "replaceFinder",
        L["Open this window instead of the Group Finder's Dungeons list."])
    checkBox(f, replaceBox.text, 14, L["Minimap button"], "minimapButton", L["Show a minimap button that opens this window."],
        function()
            ns.UpdateMinimapButton()
        end)

    hiddenButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    hiddenButton:SetSize(150, 22)
    hiddenButton:SetPoint("TOPRIGHT", -16, -96)
    hiddenButton:SetMotionScriptsWhileDisabled(true)
    hiddenButton:SetScript("OnClick", hiddenMenu)
    tooltipOn(hiddenButton, L["Show the hidden leaders' groups again."])

    clear:SetScript("OnClick", function()
        for _, box in ipairs({ exclude, include, age, minKey, maxKey }) do
            box:SetText("")
        end
        for _, cb in ipairs({ tank, healer, dps }) do
            cb:SetChecked(false)
        end
        db.exclude, db.include, db.maxAge, db.minKey, db.maxKey = "", "", 0, 0, 0
        roles.TANK, roles.HEALER, roles.DAMAGER = false, false, false
        ns.Redraw()
    end)

    -- Column headers.
    for name, column in pairs(COLUMNS) do
        local header = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        header:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 12 + (column.header or column.x), LIST_TOP + 4)
        header:SetText(column.label)
        if name == "gain" then
            gainHeader = header
        end
    end

    -- The list: rows over a FauxScrollFrame that only provides the scroll bar.
    scroll = CreateFrame("ScrollFrame", "MythicPlusRadarScroll", f, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, LIST_TOP)
    scroll:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", WIDTH - 34, LIST_TOP - NUM_ROWS * ROW_HEIGHT)
    scroll.ScrollBar.scrollStep = ROW_HEIGHT * 3
    scroll:SetScript("OnVerticalScroll", function(self, offset)
        scrolling = true
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, updateRows)
        scrolling = false
    end)
    rows = {}
    for i = 1, NUM_ROWS do
        rows[i] = createRow(f, i)
    end

    emptyText = f:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    emptyText:SetPoint("TOP", f, "TOP", 0, LIST_TOP - 40)

    statusText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusText:SetPoint("BOTTOMLEFT", 16, 12)
    statusText:SetWidth(WIDTH - 380)
    statusText:SetJustifyH("LEFT")
    statusText:SetWordWrap(false)
    countText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    countText:SetPoint("BOTTOMRIGHT", -18, 12)

    -- The Fortified / Tyrannical week the Legion Key History score is rated for: automatic, or set.
    weekButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    weekButton:SetSize(160, 20)
    weekButton:SetPoint("BOTTOMRIGHT", -190, 8)
    weekButton:SetMotionScriptsWhileDisabled(true) -- its tooltip still shows when the game says
    local function weekTooltip(self)
        local week, source, fromGame = ns.CurrentWeek()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Week for the Legion Key History score"], 1, 1, 1)
        GameTooltip:AddLine(week and (ns.WEEK_NAMES[week] .. ", " .. source .. ".") or L["Unknown: the game and Legion Key History don't say."], 1, 0.82, 0, true)
        if not fromGame then
            GameTooltip:AddLine(L["A week you set lasts up to 7 days."], 0.8, 0.8, 0.8, true)
            GameTooltip:AddLine(L["Click to switch: automatic, Fortified, Tyrannical."], 0.4, 0.8, 1, true)
        end
        GameTooltip:Show()
    end
    weekButton:SetScript("OnClick", function(self)
        db.week = (db.week == "auto" and "fort") or (db.week == "fort" and "tyr") or "auto"
        db.weekSetAt = time()
        ns.Redraw()
        weekTooltip(self)
    end)
    weekButton:SetScript("OnEnter", weekTooltip)
    weekButton:SetScript("OnLeave", GameTooltip_Hide)

    f:SetScript("OnShow", function()
        ns.Rebuild()
        ticker = C_Timer.NewTicker(1, tick)
        -- /mp is typed with Enter, the Group Finder opens on a key press or click: a due search
        -- may run right away.
        ns.TrySearch(openTrigger)
        ns.Redraw()
    end)
    f:SetScript("OnHide", function()
        if ticker then
            ticker:Cancel()
            ticker = nil
        end
        hideMenu()
        local owner = GameTooltip:GetOwner()
        if owner and (owner == f or owner:GetParent() == f) then
            GameTooltip:Hide()
        end
    end)
    tinsert(UISpecialFrames, "MythicPlusRadarFrame") -- Escape closes it
    f:Hide()
end

-- Opens or closes the window. `trigger`: the ns.TrySearch trigger of the search it may run when
-- it opens, "open" (/mp and its key binding) by default.
function ns.Toggle(trigger)
    if not frame then
        createWindow()
    end
    if frame:IsShown() then
        frame:Hide()
    else
        openTrigger = trigger or "open"
        frame:Show()
        openTrigger = "open"
    end
end

-- /mp refresh and its key binding: a key press, so it may search now. Opens the window first
-- (which searches by itself when one is due).
function ns.Refresh()
    if not ns.IsOpen() then
        ns.Toggle()
        if ns.state.searching then
            return
        end
    end
    ns.Search("key")
    ns.Redraw()
end

-- ---------------------------------------------------------------------------
-- Group Finder: the radar replaces its Premade Groups list of Dungeons groups
-- ---------------------------------------------------------------------------
-- Two post-hooks, and nothing written to Blizzard's frames (taint):
--   LFGListCategorySelection_StartFindGroup: Find a Group, after Blizzard has searched.
--   GroupFinderFrame_ShowGroupFrame: the Group Finder shows a page. Every way it opens on Premade
--     Groups ends there (its key, its micro button, its tabs, the Premade Groups button, the queue
--     eye: PVEFrame_ShowFrame -> GroupFinderFrame_Update), after PVEFrame is shown.
-- Both close the Group Finder and show the radar when the page is the Dungeons list. Otherwise
-- that list gets a Mythic+ Radar button (a child frame of Blizzard's search panel, shown from a
-- HookScript on its OnShow).

local bypass = false -- the Group Finder button opened it: left alone until it closes
local finderShownAt  -- GetTime() when the Group Finder last opened

-- Blizzard's search panel is set to the radar's own search: the Dungeons category, no search
-- words, the usual filters (LFGListSearchPanel_DoSearch then calls C_LFGList.Search as ns.Search
-- does).
local function isDungeonSearch(panel)
    local box = panel.SearchBox
    return panel.categoryID == ns.CATEGORY_DUNGEONS
        and (panel.filters or 0) == 0
        and panel.preferredFilters == LE_LFG_LIST_FILTER_PVE
        and box ~= nil and strtrim(box:GetText() or "") == ""
end

-- Premade Groups is on its Dungeons list, and the player wants the radar there.
local function replacing()
    local db, lfg = ns.db, LFGListFrame
    local panel = lfg and lfg.SearchPanel
    return db ~= nil and db.replaceFinder and UnitLevel("player") >= ns.MIN_LEVEL
        and panel ~= nil and lfg.activePanel == panel and isDungeonSearch(panel)
end

-- Closes the Group Finder and shows the radar, which searches if one is due (it is a key press
-- or a click; after Find a Group, Blizzard's search is already pending).
local function showInstead()
    if PVEFrame and PVEFrame:IsShown() then
        HideUIPanel(PVEFrame)
    end
    if ns.IsOpen() then
        frame:Raise()
        ns.Rebuild()
        ns.TrySearch("finder")
        ns.Redraw()
    else
        ns.Toggle("finder")
    end
end

-- The first time the radar opens in the Group Finder's place, a chat line says why.
local function noticeOnce()
    if not ns.db.finderNotice then
        ns.db.finderNotice = true
        ns.say(L["opens in place of the Group Finder's Dungeons list. Its Group Finder button, at the top left, opens the Group Finder; untick \"Replace Group Finder\" to keep the Group Finder's own list."])
    end
end

-- After LFGListCategorySelection_StartFindGroup(self, searchText, questID): Blizzard has cleared
-- the results, searched and shown its search panel, all in the player's click. That search counts
-- as ours; searching again would be a second search in the same click.
local function onFindGroup(_, _, questID)
    if questID or not replacing() then
        return
    end
    ns.AdoptSearch()
    noticeOnce()
    showInstead()
end

-- After GroupFinderFrame_ShowGroupFrame(frame): the Group Finder shows its page.
local function onGroupFrameShown()
    if bypass or not replacing() or not (PVEFrame and PVEFrame:IsShown() and GroupFinderFrame
        and GroupFinderFrame.selection == LFGListPVEStub and LFGListFrame.SearchPanel:IsVisible()) then
        return
    end
    -- The Group Finder has just opened (its key, micro button or the queue eye toggle it) while
    -- the radar is open: they close the radar, as they would close the Group Finder.
    if finderShownAt == GetTime() and ns.IsOpen() then
        HideUIPanel(PVEFrame)
        frame:Hide()
        return
    end
    noticeOnce()
    showInstead()
end

-- On the Group Finder's own Dungeons list (the setting off, or opened with the Group Finder
-- button): a Mythic+ Radar button after the category name, which opens the radar in its place.
-- PremadeGroupsFilter puts its checkbox just left of the Refresh button.
local radarButton

local function updateRadarButton(panel)
    if not (UnitLevel("player") >= ns.MIN_LEVEL and panel.categoryID == ns.CATEGORY_DUNGEONS
        and panel.preferredFilters == LE_LFG_LIST_FILTER_PVE) then
        if radarButton then
            radarButton:Hide()
        end
        return
    end
    if not radarButton then
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetNormalFontObject("GameFontNormalSmall")
        b:SetHighlightFontObject("GameFontHighlightSmall")
        b:SetText("Mythic+ Radar")
        local text = b:GetFontString()
        b:SetSize((text and text:GetStringWidth() or 70) + 20, 20)
        b:SetScript("OnClick", showInstead)
        tooltipOn(b, L["Show these groups in Mythic+ Radar."])
        radarButton = b
    end
    local name = panel.CategoryName
    radarButton:ClearAllPoints()
    radarButton:SetPoint("LEFT", name, "LEFT", (name and name:GetStringWidth() or 70) + 12, 0)
    radarButton:Show()
end

-- The Group Finder button: Blizzard's own window, left alone until it closes.
function openGroupFinder()
    frame:Hide()
    if PVEFrame and not PVEFrame:IsShown() and PVEFrame_ToggleFrame then
        bypass = true
        PVEFrame_ToggleFrame()
        bypass = PVEFrame:IsShown() -- it doesn't open for low-level characters
    end
end

if PVEFrame then
    PVEFrame:HookScript("OnShow", function()
        finderShownAt = GetTime()
    end)
    PVEFrame:HookScript("OnHide", function()
        bypass = false
    end)
end
if LFGListFrame and LFGListFrame.SearchPanel then
    LFGListFrame.SearchPanel:HookScript("OnShow", updateRadarButton)
end
if type(LFGListCategorySelection_StartFindGroup) == "function" then
    hooksecurefunc("LFGListCategorySelection_StartFindGroup", onFindGroup)
end
if type(GroupFinderFrame_ShowGroupFrame) == "function" then
    hooksecurefunc("GroupFinderFrame_ShowGroupFrame", onGroupFrameShown)
end

-- ---------------------------------------------------------------------------
-- Minimap button: opens or closes the window; drag it around the minimap
-- ---------------------------------------------------------------------------
-- Built and placed like LibDBIcon's buttons, without the library: on the minimap's edge, round
-- or square (GetMinimapShape, which minimap addons define). Its OnUpdate only runs while it is
-- dragged. Named, so minimap button collectors find it.

-- For each quarter of the minimap (bottom right, bottom left, top right, top left): round?
local MINIMAP_SHAPES = {
    ["ROUND"] = { true, true, true, true },
    ["SQUARE"] = { false, false, false, false },
    ["CORNER-TOPLEFT"] = { false, false, false, true },
    ["CORNER-TOPRIGHT"] = { false, false, true, false },
    ["CORNER-BOTTOMLEFT"] = { false, true, false, false },
    ["CORNER-BOTTOMRIGHT"] = { true, false, false, false },
    ["SIDE-LEFT"] = { false, true, false, true },
    ["SIDE-RIGHT"] = { true, false, true, false },
    ["SIDE-TOP"] = { false, false, true, true },
    ["SIDE-BOTTOM"] = { true, true, false, false },
    ["TRICORNER-TOPLEFT"] = { false, true, true, true },
    ["TRICORNER-TOPRIGHT"] = { true, false, true, true },
    ["TRICORNER-BOTTOMLEFT"] = { true, true, false, true },
    ["TRICORNER-BOTTOMRIGHT"] = { true, true, true, false },
}

local KEYSTONE_ITEM = 138019 -- Mythic Keystone
local minimapButton

-- Puts the button on the minimap's edge at the saved angle (degrees, 0 = right).
local function placeMinimapButton()
    local angle = math.rad(tonumber(ns.db.minimapAngle) or 225)
    local x, y, quarter = math.cos(angle), math.sin(angle), 1
    if x < 0 then
        quarter = quarter + 1
    end
    if y > 0 then
        quarter = quarter + 2
    end
    local shape = MINIMAP_SHAPES[GetMinimapShape and GetMinimapShape() or "ROUND"] or MINIMAP_SHAPES.ROUND
    local radius = (Minimap:GetWidth() or 140) / 2 + 10
    if shape[quarter] then
        x, y = x * radius, y * radius
    else
        local diagonal = math.sqrt(2 * radius * radius) - 10
        x = math.max(-radius, math.min(x * diagonal, radius))
        y = math.max(-radius, math.min(y * diagonal, radius))
    end
    minimapButton:ClearAllPoints()
    minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

-- While dragging: the angle from the minimap's centre to the cursor.
local function followCursor()
    local mx, my = Minimap:GetCenter()
    local px, py = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    if mx and my then
        ns.db.minimapAngle = math.deg(math.atan2(py / scale - my, px / scale - mx)) % 360
        placeMinimapButton()
    end
end

local function createMinimapButton()
    local b = CreateFrame("Button", "MythicPlusRadarMinimapButton", Minimap)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:SetSize(31, 31)
    b:RegisterForClicks("LeftButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")
    local background = b:CreateTexture(nil, "BACKGROUND")
    background:SetSize(20, 20)
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetPoint("TOPLEFT", 7, -5)
    -- The Mythic Keystone's icon, as the game itself gives it; a spyglass if it doesn't.
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(17, 17)
    icon:SetTexture(GetItemIcon and GetItemIcon(KEYSTONE_ITEM) or "Interface\\Icons\\INV_Misc_Spyglass_03")
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    icon:SetPoint("TOPLEFT", 7, -6)
    b.icon = icon

    -- A click: it may search when the window opens, under its own trigger.
    b:SetScript("OnClick", function()
        GameTooltip:Hide()
        ns.Toggle("minimap")
    end)
    b:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:LockHighlight()
        self:SetScript("OnUpdate", followCursor)
    end)
    b:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:UnlockHighlight()
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText("Mythic+ Radar", 1, 1, 1)
        GameTooltip:AddLine(L["Click: open or close. Drag: move."], 0.4, 0.8, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    minimapButton = b
end

-- Shows or hides the minimap button, as the setting says.
function ns.UpdateMinimapButton()
    if not ns.db.minimapButton then
        if minimapButton then
            minimapButton:Hide()
        end
        return
    end
    if not Minimap then
        return
    end
    if not minimapButton then
        createMinimapButton()
    end
    placeMinimapButton()
    minimapButton:Show()
end

ns.On("PLAYER_LOGIN", ns.UpdateMinimapButton)
