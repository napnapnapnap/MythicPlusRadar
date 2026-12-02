-- UI: the window. Its rows show the filtered groups (ns.visible). Hovering one shows Blizzard's
-- group tooltip plus its composition and, with Legion Key History, the leader's score and what
-- the key adds to the player's; clicking one opens Blizzard's sign-up dialog; right-clicking one
-- opens a small menu (whisper or hide the leader).

local ADDON, ns = ...
local L = ns.L

local NUM_ROWS = 14
local ROW_HEIGHT = 24
local WIDTH, HEIGHT = 880, 476
local LIST_TOP = -108 -- top of the first row, from the window's top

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

local SORTS = { "keydesc", "keyasc", "newest" }
local SORT_LABELS = {
    keydesc = L["Sort: key, high first"],
    keyasc = L["Sort: key, low first"],
    newest = L["Sort: newest first"],
}

-- Role order of the Group Finder's role icons.
local ROLE_ORDER = { "TANK", "HEALER", "DAMAGER" }
local ROLE_LABELS = { TANK = TANK or "Tank", HEALER = HEALER or "Healer", DAMAGER = DAMAGER or "Damage" }

-- Row tints: green when timing the key raises the Legion Key History score, yellow when only a
-- fast enough run does.
local UPGRADE_TINTS = { will = { 0.1, 0.9, 0.2, 0.16 }, can = { 1, 0.8, 0, 0.12 } }

local frame, scroll, rows, statusText, countText, emptyText, menu
local upgradesBox, weekButton, gainHeader -- Legion Key History widgets
local ticker
local redrawQueued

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
        addCompositionLines(g)
        ns.AddScoreLines(g, ns.scoreCtx)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Click to sign up. Right-click to whisper or hide the leader."], 0.4, 0.8, 1, true)
    GameTooltip:Show()
end

local function fillRow(row, g)
    local changed = row.resultID ~= g.id
    row.resultID = g.id
    row.key:SetText(g.key and ("+" .. g.key) or "-")
    row.dungeon:SetText(g.dungeon)

    local title = escape(g.title)
    local tag = g.app and ns.APP_TAGS[g.app] or (g.autoAccept and "|cff66ccff[" .. L["auto"] .. "]|r")
    if tag then
        title = tag .. " " .. title
    end
    if g.comment ~= "" then
        title = title .. "  |cff999999" .. escape(g.comment) .. "|r"
    end
    row.title:SetText(title)
    local color = g.friends > 0 and BATTLENET_FONT_COLOR or HIGHLIGHT_FONT_COLOR
    row.title:SetTextColor(color.r, color.g, color.b)

    if pcall(LFGListGroupDataDisplay_Update, row.display, g.activityID, g.counts, false) then
        row.display:Show()
        paintClassBars(row, g)
    else
        row.display:Hide()
    end
    row.ilvl:SetText(g.ilvl > 0 and math.floor(g.ilvl) or "")

    -- The leader, after their Legion Key History score when it knows them.
    local leader = g.leader and escape(g.leader) or "|cff808080?|r"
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
    if u then
        local t = UPGRADE_TINTS[u.kind]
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
    for i = 1, NUM_ROWS do
        local row, g = rows[i], visible[offset + i]
        if g then
            fillRow(row, g)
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

-- The Legion Key History widgets show only when that addon is loaded.
local function updateScoreWidgets()
    if not (upgradesBox and weekButton and gainHeader) then
        return -- the window is still being built
    end
    local ctx = ns.scoreCtx
    upgradesBox:SetShown(ctx ~= nil)
    gainHeader:SetShown(ctx ~= nil)
    weekButton:SetShown(ctx ~= nil and ctx.weekly)
    if ctx and ctx.weekly then
        local name = ctx.week and string.format(L["%s week"], ns.WEEK_NAMES[ctx.week]) or L["Week unknown"]
        weekButton:SetText(ns.db.week == "auto" and name or string.format(L["%s (set)"], name))
    end
end

local function countLine()
    local text = string.format(L["%d shown / %d groups"], #ns.visible, ns.listed)
    local hidden = 0
    for _ in pairs(ns.db.hiddenLeaders) do
        hidden = hidden + 1
    end
    if hidden > 0 then
        text = text .. "  -  " .. string.format(L["%d leaders hidden"], hidden)
    end
    return text
end

function ns.Redraw()
    if not ns.IsOpen() then
        return
    end
    ns.Refilter()
    updateRows()
    updateScoreWidgets()
    statusText:SetText(statusLine())
    countText:SetText(countLine())
end

-- One redraw at the next frame, however many updates arrive before it.
function ns.QueueRedraw()
    if not redrawQueued then
        redrawQueued = true
        C_Timer.After(0, function()
            redrawQueued = false
            ns.Redraw()
        end)
    end
end

-- After our own refresh: a sound and the game's taskbar icon flashing when it found new groups
-- that pass the filters (and the "Alert" box is ticked).
function ns.AlertNew()
    if not ns.db.alert then
        return
    end
    for _, g in ipairs(ns.visible) do
        if g.new and not g.app then
            if SOUNDKIT and SOUNDKIT.PVP_ENTER_QUEUE then
                PlaySound(SOUNDKIT.PVP_ENTER_QUEUE)
            end
            if FlashClientIcon then
                FlashClientIcon()
            end
            return
        end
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

-- Every second while the window is open: ages move, and the age filter and countdown with them.
-- It never searches: the game blocks searches from a timer.
local function tick()
    ns.CheckTimeout()
    ns.Redraw()
end

-- ---------------------------------------------------------------------------
-- Right-click menu: whisper or hide the leader
-- ---------------------------------------------------------------------------

local MENU_WIDTH, ITEM_HEIGHT = 220, 18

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

    local function item(i, onClick)
        local b = CreateFrame("Button", nil, m)
        b:SetSize(MENU_WIDTH - 12, ITEM_HEIGHT)
        b:SetPoint("TOPLEFT", 6, -24 - (i - 1) * ITEM_HEIGHT)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("LEFT", 6, 0)
        b:SetScript("OnClick", function()
            m:Hide()
            onClick(m.leader)
        end)
        b:SetScript("OnLeave", closeSoon)
        return b
    end
    m.whisper = item(1, function(leader)
        ChatFrame_OpenChat("/w " .. leader .. " ")
    end)
    m.hide = item(2, function(leader)
        ns.db.hiddenLeaders[leader:lower()] = true
        ns.say(string.format(L["%s's groups are hidden. The Clear button shows them again."], leader))
        ns.Redraw()
    end)
    m.cancel = item(3, function() end)
    m.cancel.text:SetText(L["Cancel"])
    m:SetSize(MENU_WIDTH, 24 + 3 * ITEM_HEIGHT + 8)
    tinsert(UISpecialFrames, "MythicPlusRadarMenu") -- Escape closes it
    m:Hide()
    return m
end

local function showMenu(row)
    local g = row.resultID and ns.byId[row.resultID]
    if not g then
        return
    end
    menu = menu or createMenu()
    local leader = g.leader
    menu.leader = leader
    menu.title:SetText(g.dungeon .. (g.key and (" +" .. g.key) or ""))
    for _, b in ipairs({ menu.whisper, menu.hide }) do
        if leader then
            b:Enable()
            b.text:SetTextColor(1, 1, 1)
        else
            b:Disable()
            b.text:SetTextColor(0.5, 0.5, 0.5)
        end
    end
    local name = leader and escape(leader) or "?"
    menu.whisper.text:SetText(string.format(L["Whisper %s"], name))
    menu.hide.text:SetText(string.format(L["Hide %s's groups"], name))
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale - 8, y / scale + 8)
    menu:Show()
    menu.CloseSoon()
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

-- An edit box bound to the setting `key`, placed after `anchor`.
local function editBox(parent, anchor, width, key, numeric, help)
    local db = ns.db
    local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    e:SetSize(width, 20)
    e:SetPoint("LEFT", anchor, "RIGHT", 10, 0)
    e:SetAutoFocus(false)
    if numeric then
        e:SetNumeric(true)
        e:SetMaxLetters(4)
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

-- A check box bound to the setting `key`, placed after `anchor`.
local function checkBox(parent, anchor, gap, text, key, help, onClick)
    local db = ns.db
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("LEFT", anchor, "RIGHT", gap, 0)
    cb.text:SetText(text)
    cb:SetChecked(db[key])
    cb:SetScript("OnClick", function(self)
        db[key] = self:GetChecked() and true or false
        if onClick then
            onClick(db[key])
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

    row:SetScript("OnEnter", showTooltip)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            showMenu(self)
        else
            hideMenu()
            signUp(self.resultID)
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
    f:SetFrameStrata("HIGH")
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
        L["Hide groups whose title or comment contains any of these words. Separate them with commas."])
    local includeLabel = label(f, L["Only with:"])
    includeLabel:SetPoint("LEFT", exclude, "RIGHT", 18, 0)
    local include = editBox(f, includeLabel, 170, "include", false,
        L["Show only groups whose title or comment contains at least one of these words. Separate them with commas. Leave empty to show every group."])
    local ageLabel = label(f, L["Hide older than"])
    ageLabel:SetPoint("LEFT", include, "RIGHT", 18, 0)
    local age = editBox(f, ageLabel, 34, "maxAge", true,
        L["Hide groups listed more than this many minutes ago. Leave empty to show every group."])
    local minLabel = label(f, L["min"])
    minLabel:SetPoint("LEFT", age, "RIGHT", 6, 0)

    local clear = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    clear:SetSize(80, 22)
    clear:SetPoint("TOPRIGHT", -16, -36)
    clear:SetText(L["Clear"])
    tooltipOn(clear, L["Clear the words, the age limit, the roles and the hidden leaders."])

    -- Second filter row: roles, sort, auto-refresh, alert, upgrades, refresh.
    local needsLabel = label(f, L["Needs:"])
    needsLabel:SetPoint("TOPLEFT", 16, -68)
    local roleHelp = L["Show only groups with a free slot for at least one of the ticked roles. Tick none to show every group."]
    local tank = checkBox(f, needsLabel, 6, L["Tank"], "tank", roleHelp)
    local healer = checkBox(f, tank.text, 10, L["Healer"], "healer", roleHelp)
    local dps = checkBox(f, healer.text, 10, L["DPS"], "dps", roleHelp)

    local sortButton = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    sortButton:SetSize(150, 22)
    sortButton:SetPoint("LEFT", dps.text, "RIGHT", 18, 0)
    sortButton:SetText(SORT_LABELS[db.sort] or SORT_LABELS.keydesc)
    sortButton:SetScript("OnClick", function(self)
        local nextSort = SORTS[1]
        for i, s in ipairs(SORTS) do
            if s == db.sort then
                nextSort = SORTS[i % #SORTS + 1]
            end
        end
        db.sort = nextSort
        self:SetText(SORT_LABELS[nextSort])
        ns.Redraw()
    end)
    tooltipOn(sortButton, L["Click to switch between: key level high to low, key level low to high, newest first. The key level is the number after a \"+\" in the title, otherwise its first number."])

    local autoBox = checkBox(f, sortButton, 14, string.format(L["Auto-refresh (%d s)"], ns.INTERVAL), "auto",
        string.format(L["Search again every %d seconds while this window is open.\n\nWoW only lets addons search the Group Finder when you click or scroll their own window, so the search runs at your first click or scroll on this window after the %d seconds.\n\nIt waits while the Group Finder or its sign-up dialog is open."], ns.INTERVAL, ns.INTERVAL),
        function(on)
            if on then
                ns.ClearBlockedTriggers()
            end
        end)

    local alertBox = checkBox(f, autoBox.text, 14, L["Alert"], "alert",
        L["Play a sound and flash the game's taskbar icon when a refresh finds new groups that pass your filters. New groups show their age in green."])

    -- Legion Key History: shown only when that addon is loaded (see updateScoreWidgets).
    upgradesBox = checkBox(f, alertBox.text, 14, L["Upgrades only"], "upgradesOnly",
        L["Show only the groups whose key can raise your Legion Key History score this week (green: any timed run does; yellow: only a fast enough one). Groups you applied to always show."])

    local refresh = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    refresh:SetSize(80, 22)
    refresh:SetPoint("TOPRIGHT", -16, -66)
    refresh:SetText(L["Refresh"])
    refresh:SetScript("OnClick", function()
        ns.Search("button")
        ns.Redraw()
    end)

    clear:SetScript("OnClick", function()
        exclude:SetText("")
        include:SetText("")
        age:SetText("")
        for _, cb in ipairs({ tank, healer, dps }) do
            cb:SetChecked(false)
        end
        db.exclude, db.include, db.maxAge = "", "", 0
        db.tank, db.healer, db.dps = false, false, false
        wipe(db.hiddenLeaders)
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
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, updateRows)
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
    local function weekTooltip(self)
        local week, source = ns.CurrentWeek()
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Week for the Legion Key History score"], 1, 1, 1)
        GameTooltip:AddLine(week and (ns.WEEK_NAMES[week] .. ", " .. source .. ".") or L["Unknown: neither the game nor Legion Key History's file says."], 1, 0.82, 0, true)
        GameTooltip:AddLine(L["A dungeon adds half its best Fortified key and half its best Tyrannical key, so a group is rated against your best run of this week's type."], 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine(L["Click to switch: automatic, Fortified, Tyrannical."], 0.4, 0.8, 1, true)
        GameTooltip:Show()
    end
    weekButton:SetScript("OnClick", function(self)
        db.week = (db.week == "auto" and "fort") or (db.week == "fort" and "tyr") or "auto"
        ns.Redraw()
        weekTooltip(self)
    end)
    weekButton:SetScript("OnEnter", weekTooltip)
    weekButton:SetScript("OnLeave", GameTooltip_Hide)

    f:SetScript("OnShow", function()
        ns.Rebuild()
        ticker = C_Timer.NewTicker(1, tick)
        -- /mp is typed with Enter: a key press, so a due search may run right away.
        ns.TrySearch("open")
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

function ns.Toggle()
    if not frame then
        createWindow()
    end
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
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
