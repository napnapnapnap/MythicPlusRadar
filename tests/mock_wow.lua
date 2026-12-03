-- A mock of the WoW 7.3.5 client for Mythic+ Radar's tests, run under Lua 5.1 (lupa): frames,
-- the Group Finder (C_LFGList), timers and events, enough to load the addon from its TOC, open
-- the window and drive it. tests/run.py puts this file and test_radar.lua together.
local ADDON_PATH, LOCALE = ...

local now = 1000
function GetTime() return now end

local frames = {}
local chat = {}
local calls = { search = {}, apply = {}, cancel = {}, tooltip = 0, display = 0 }

local MockMT = {}
local methods = {}

local function mock(kind)
    local o = { _kind = kind, _scripts = {}, _shown = true, _children = {} }
    return setmetatable(o, MockMT)
end

MockMT.__index = function(t, k)
    local m = methods[k]
    if m then return m end
    if type(k) == "string" and k:match("^_") then return nil end
    if type(k) == "string" and k:match("^[A-Z]") then
        -- Unknown method: a no-op.
        return function() end
    end
    -- Unknown child key (TitleText, text, ScrollBar...): a mock region.
    local child = mock("child:" .. tostring(k))
    rawset(t, k, child)
    return child
end

function methods.SetScript(self, name, fn) self._scripts[name] = fn end
function methods.GetScript(self, name) return self._scripts[name] end
function methods.HookScript(self, name, fn) self._scripts[name] = fn end
function methods.Show(self)
    if not self._shown then
        self._shown = true
        local s = self._scripts.OnShow
        if s then s(self) end
    end
end
function methods.Hide(self)
    if self._shown then
        self._shown = false
        local s = self._scripts.OnHide
        if s then s(self) end
    end
end
function methods.IsShown(self) return self._shown end
function methods.IsVisible(self) return self._shown end
function methods.SetShown(self, v) if v then self:Show() else self:Hide() end end
function methods.SetText(self, t) self._text = t end
function methods.GetText(self) return self._text end
function methods.SetFormattedText(self, fmt, ...) self._text = string.format(fmt, ...) end
function methods.SetChecked(self, v) self._checked = v and true or false end
function methods.GetChecked(self) return self._checked or false end
function methods.GetFrameLevel() return 1 end
function methods.GetName(self) return self._name end
function methods.GetParent(self) return self._parent end
function methods.GetPoint() return "CENTER", nil, "CENTER", 0, 0 end
function methods.GetHeight() return 100 end
function methods.GetWidth() return 140 end
function methods.GetCenter() return 500, 400 end
function methods.GetValue() return 0 end
function methods.CreateFontString(self)
    local fs = mock("FontString")
    fs._parent = self
    table.insert(frames, fs)
    return fs
end
function methods.CreateTexture(self)
    local t = mock("Texture")
    t._parent = self
    return t
end
function methods.RegisterEvent(self, e) self._events = self._events or {}; self._events[e] = true end
function methods.UnregisterEvent(self, e) if self._events then self._events[e] = nil end end
function methods.SetTextColor(self, r, g, b) self._color = { r, g, b } end
function methods.SetPoint(self, ...) self._point = { ... } end
function methods.GetEffectiveScale() return 1 end
function methods.Enable(self) self._disabled = false end
function methods.Disable(self) self._disabled = true end
function methods.SetAlpha(self, a) self._alpha = a end
function methods.SetTexture(self, t) self._texture = t end
function methods.SetAtlas(self, a) self._atlas = a end
function methods.SetColorTexture(self, r, g, b, a) self._color = { r, g, b, a } end

function CreateFrame(kind, name, parent, template)
    local f = mock(kind)
    f._name, f._parent, f._template = name, parent, template
    if name then _G[name] = f end
    if template == "LFGListGroupDataDisplayTemplate" then
        f.Enumerate = mock("Frame")
        f.Enumerate.Icons = {}
        for i = 1, 5 do f.Enumerate.Icons[i] = mock("Texture") end
    end
    if template == "BasicFrameTemplateWithInset" then
        f.TitleText = mock("FontString")
    end
    if template == "FauxScrollFrameTemplate" then
        f.ScrollBar = mock("Slider")
        _G[name .. "ScrollBar"] = f.ScrollBar
    end
    table.insert(frames, f)
    return f
end

-- Globals the addon uses.
UIParent = mock("Frame")
DEFAULT_CHAT_FRAME = { AddMessage = function(_, msg) table.insert(chat, msg) end }
UISpecialFrames = {}
SlashCmdList = {}
tinsert = table.insert
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
BATTLENET_FONT_COLOR = { r = 0.5, g = 0.8, b = 1 }
TANK, HEALER, DAMAGER = "Tank", "Healer", "Damage"
RAID_CLASS_COLORS = {
    PALADIN = { r = 0.96, g = 0.55, b = 0.73, colorStr = "fff58cba" },
    MAGE = { r = 0.41, g = 0.8, b = 0.94, colorStr = "ff69ccf0" },
    ROGUE = { r = 1, g = 0.96, b = 0.41, colorStr = "fffff569" },
}
HIGHLIGHT_FONT_COLOR = { r = 1, g = 1, b = 1 }
LE_LFG_LIST_FILTER_PVE = 4
EditBox_ClearFocus = function() end
ScrollFrameTemplate_OnMouseWheel = function() end
GameTooltip_Hide = function() GameTooltip:Hide() end
function GetLocale() return LOCALE or "enUS" end
SOUNDKIT = { PVP_ENTER_QUEUE = 8458 }
function PlaySound(id) table.insert(calls.sounds, id) end
function FlashClientIcon() calls.flashes = calls.flashes + 1 end
function ChatFrame_OpenChat(text) table.insert(calls.chatOpened, text) end
function GetCursorPosition() return 500, 400 end
local mouseOver = {}
function MouseIsOver(f) return mouseOver[f] or false end
calls.sounds, calls.flashes, calls.chatOpened = {}, 0, {}

GameTooltip = mock("GameTooltip")
GameTooltip._shown = false
function GameTooltip:SetOwner(owner) rawset(self, "_owner", owner) end
function GameTooltip:GetOwner() return rawget(self, "_owner") end

PVEFrame = mock("Frame"); PVEFrame._shown = false
Minimap = mock("Frame")
-- The ignore list: [name] = true.
local ignoredNames = {}
function IsIgnored(name) return ignoredNames[name] or false end
LFGListApplicationDialog = mock("Frame"); LFGListApplicationDialog._shown = false

function LFGListApplicationDialog_Show(_, id) table.insert(calls.apply, id) end
function LFGListUtil_SetSearchEntryTooltip() calls.tooltip = calls.tooltip + 1 end
function LFGListGroupDataDisplay_Update(display, activityID, counts)
    calls.display = calls.display + 1
    assert(counts.TANK, "member counts missing")
end

-- Blizzard's FauxScrollFrame, reduced to what matters here.
function FauxScrollFrame_Update(frame, numItems, numToDisplay)
    if numItems > numToDisplay then frame:Show() else frame:Hide() end
end
function FauxScrollFrame_GetOffset(frame) return rawget(frame, "offset") end
function FauxScrollFrame_OnVerticalScroll(self, value, itemHeight, fn)
    self.offset = math.floor(value / itemHeight + 0.5)
    fn(self)
end

local tickers, timers = {}, {}
C_Timer = {
    NewTicker = function(_, fn)
        local t = { fn = fn, cancelled = false }
        t.Cancel = function() t.cancelled = true end
        table.insert(tickers, t)
        return t
    end,
    -- One-shot timers run when the test calls runTimers().
    NewTimer = function(_, fn)
        local t = { fn = fn, cancelled = false }
        t.Cancel = function() t.cancelled = true end
        table.insert(timers, t)
        return t
    end,
    After = function(_, fn) fn() end,
}
local function runTimers()
    local due = timers
    timers = {}
    for _, t in ipairs(due) do
        if not t.cancelled then t.fn() end
    end
end

local level, inGroup, isLeader, listed = 110, false, false, false
function UnitLevel() return level end
-- The player: name and realm (the roles are saved for each character), specialization (nil: not
-- known yet), its role, and the equipped item level.
local player = { name = "Me", realm = "Tauri", spec = nil, role = "DAMAGER", ilvl = 940 }
function UnitName() return player.name end
function GetRealmName() return player.realm end
function GetSpecialization() return player.spec end
function GetSpecializationRole() return player.role end
function GetAverageItemLevel() return player.ilvl + 5, player.ilvl end
-- Item icons: a file ID, as 7.3.5 gives them. 138019 is the Mythic Keystone.
function GetItemIcon(id) if id == 138019 then return 525134 end end
function IsInGroup() return inGroup end
function UnitIsGroupLeader() return isLeader end

-- Fake Group Finder.
local ACTIVITIES = {
    [459] = "Eye of Azshara (Mythic Keystone)",
    [460] = "Darkheart Thicket (Mythic Keystone)",
    [461] = "Halls of Valor (Mythic Keystone)",
    [462] = "Neltharion's Lair (Mythic Keystone)",
    [466] = "Court of Stars (Mythic Keystone)",
    [486] = "Seat of the Triumvirate (Mythic Keystone)",
    [453] = "Court of Stars (Mythic)",
    [999] = "Brand New Dungeon (Mythic Keystone)",
}
local results = {}
local order = {}

local function setResults(list)
    local kept = {}
    for id, r in pairs(results) do
        if r.app then kept[id] = r end
    end
    results, order = kept, {}
    for _, r in ipairs(list) do
        results[r.id] = r
        table.insert(order, r.id)
    end
end

local function counts(t, h, d)
    return { TANK = t, HEALER = h, DAMAGER = d, NOROLE = 0,
        TANK_REMAINING = 1 - t, HEALER_REMAINING = 1 - h, DAMAGER_REMAINING = 3 - d }
end

-- Like the 7.3.5 client: Search only runs during a key press or click ("hardware event"),
-- otherwise ADDON_ACTION_BLOCKED fires synchronously with "UNKNOWN()".
local hardware, blockAll = false, false
-- consumeModel: a key press already used by Blizzard's own action (moving, casting) can't also search.
local consumeModel, consumed = false, false
local fireEvent
calls.blocked = 0
C_LFGList = {
    Search = function(cat, terms, filter, preferred, langs)
        if not hardware or blockAll or (consumeModel and consumed) then
            calls.blocked = calls.blocked + 1
            fireEvent("ADDON_ACTION_BLOCKED", "MythicPlusRadar", "UNKNOWN()")
            return
        end
        table.insert(calls.search, { cat = cat, terms = terms, filter = filter, preferred = preferred, langs = langs })
    end,
    -- Withdrawing an application: like Search, only inside a key press or click here.
    CancelApplication = function(id)
        if not hardware or blockAll then
            calls.blocked = calls.blocked + 1
            fireEvent("ADDON_ACTION_BLOCKED", "MythicPlusRadar", "UNKNOWN()")
            return
        end
        table.insert(calls.cancel, id)
    end,
    GetSearchResults = function() return #order, order end,
    GetSearchResultInfo = function(id)
        local r = results[id]
        if not r then return nil end
        return r.id, r.activity, r.title, r.comment or "", r.voice or "", r.ilvl or 0, 0, r.age or 0,
            0, 0, r.guild or 0, r.delisted or false, r.leader, r.members and #r.members or 1, r.auto or false
    end,
    GetActivityInfo = function(id) return ACTIVITIES[id], "short", 2, 0, 0, 0, 110, 5, 3 end,
    GetSearchResultMemberInfo = function(id, i)
        local m = results[id] and results[id].members and results[id].members[i]
        if m then return m[1], m[2], m[3] end
    end,
    GetSearchResultMemberCounts = function(id) return results[id] and results[id].counts end,
    GetApplicationInfo = function(id) return id, results[id] and results[id].app or "none", nil, 0 end,
    GetApplications = function()
        local list = {}
        for id, r in pairs(results) do
            if r.app then table.insert(list, id) end
        end
        table.sort(list)
        return list
    end,
    GetActiveEntryInfo = function() return listed end,
    GetAvailableLanguageSearchFilter = function() return { "enUS", "frFR", "deDE" } end,
    GetLanguageSearchFilter = function() return { enUS = true } end,
    ClearSearchResults = function() setResults({}) end,
}

-- Blizzard's Premade Groups panel, reduced to Find a Group: LFGListCategorySelection_StartFindGroup
-- clears the results, sets the search panel, searches (C_LFGList.Search, like
-- LFGListSearchPanel_DoSearch) and shows the search panel. Fields are set explicitly: unknown
-- lower-case keys of a mock are child mocks.
function HideUIPanel(f) f:Hide() end
LFGListFrame = mock("Frame")
LFGListFrame.activePanel = false
LFGListFrame.CategorySelection = mock("Frame")
LFGListFrame.CategorySelection.selectedCategory = 2
LFGListFrame.CategorySelection.selectedFilters = 0
LFGListFrame.SearchPanel = mock("Frame")
LFGListFrame.SearchPanel.SearchBox = mock("EditBox")
LFGListFrame.SearchPanel.CategoryName = mock("FontString")
LFGListFrame.baseFilters = LE_LFG_LIST_FILTER_PVE -- PvP stub: LE_LFG_LIST_FILTER_PVP
function LFGListCategorySelection_StartFindGroup(self, searchText, questID)
    local panel = LFGListFrame.SearchPanel
    C_LFGList.ClearSearchResults()
    panel.SearchBox:SetText(searchText or "")
    panel.categoryID, panel.filters, panel.preferredFilters = self.selectedCategory, self.selectedFilters, LFGListFrame.baseFilters
    local terms = {}
    if (searchText or "") ~= "" then terms = { { matches = { searchText } } } end
    C_LFGList.Search(panel.categoryID, terms, panel.filters, panel.preferredFilters, C_LFGList.GetLanguageSearchFilter())
    -- LFGListFrame_SetActivePanel: the category list hides, the search panel shows (its OnShow).
    panel:Hide()
    LFGListFrame.activePanel = panel
    panel:Show()
end

-- The Group Finder's pages (GroupFinderFrame_ShowGroupFrame) and its key / micro button
-- (PVEFrame_ToggleFrame: closes it, or opens it on its last page).
GroupFinderFrame = mock("Frame")
LFGListPVEStub = mock("Frame")
LFDParentFrame = mock("Frame")
GroupFinderFrame.selection = LFGListPVEStub
function GroupFinderFrame_ShowGroupFrame(frame)
    GroupFinderFrame.selection = frame or GroupFinderFrame.selection
end
function PVEFrame_ToggleFrame()
    if PVEFrame:IsShown() then
        HideUIPanel(PVEFrame)
        return
    end
    PVEFrame:Show()
    GroupFinderFrame_ShowGroupFrame(nil)
end

-- Binding functions and hooksecurefunc.
local INPUTS = { "MoveForwardStart", "MoveBackwardStart", "StrafeLeftStart", "StrafeRightStart",
    "TurnLeftStart", "TurnRightStart", "JumpOrAscendStart", "ToggleAutoRun",
    "CameraOrSelectOrMoveStart", "TurnOrActionStart", "UseAction" }
local originalCalls = 0
for _, name in ipairs(INPUTS) do
    _G[name] = function() originalCalls = originalCalls + 1; consumed = true end
end
local hooked = {}
function hooksecurefunc(name, fn)
    local orig = assert(_G[name], "hooking a missing function " .. name)
    hooked[name] = true
    _G[name] = function(...)
        local a, b = orig(...)
        fn(...)
        return a, b
    end
end

-- Load the addon: every file the TOC lists, in order, sharing one private table, like WoW.
local globalsBefore = {}
for k in pairs(_G) do globalsBefore[k] = true end
local ns = {}
local loaded = {}
for line in io.lines(ADDON_PATH .. "/MythicPlusRadar.toc") do
    local name = line:match("^([%w_]+%.lua)%s*$")
    if name then
        local chunk = assert(loadfile(ADDON_PATH .. "/" .. name))
        chunk("MythicPlusRadar", ns)
        loaded[#loaded + 1] = name
    end
end
assert(#loaded == 6, "expected 6 Lua files in the TOC, got " .. #loaded)

local events
for _, f in ipairs(frames) do
    if f._events and f._events.LFG_LIST_SEARCH_RESULTS_RECEIVED then events = f end
end
assert(events, "event frame not found")
local function fire(event, ...) events._scripts.OnEvent(events, event, ...) end
fireEvent = fire

-- A key press or a click: runs `fn` as WoW does with the hardware-event flag set.
local function press(fn, ...)
    hardware, consumed = true, false
    fn(...)
    hardware = false
end
local function move() press(MoveForwardStart) end
local function click(b, mouseButton) press(b._scripts.OnClick, b, mouseButton or "LeftButton") end

local function tick()
    for _, t in ipairs(tickers) do
        if not t.cancelled then t.fn() end
    end
end

-- Helpers to read the window.
local window
local function rows()
    local list = {}
    for _, f in ipairs(frames) do
        if f._kind == "Button" and f._parent == window and not f._template then table.insert(list, f) end
    end
    return list
end
local function shownRows()
    local list = {}
    for _, r in ipairs(rows()) do
        if r._shown then table.insert(list, r) end
    end
    return list
end
local function column(name)
    local list = {}
    for _, r in ipairs(shownRows()) do table.insert(list, rawget(r, name)._text) end
    return table.concat(list, " | ")
end
local function textOf(pattern)
    for _, f in ipairs(frames) do
        if f._kind == "FontString" and type(f._text) == "string" and f._text:find(pattern) then return f._text end
    end
end
local function button(textPattern)
    for _, f in ipairs(frames) do
        if f._kind == "Button" and f._text and f._text:find(textPattern) then return f end
    end
end
-- A shown item of the right-click menu, by its text.
local function menuItem(textPattern)
    local m = rawget(_G, "MythicPlusRadarMenu")
    for _, f in ipairs(frames) do
        local t = rawget(f, "text")
        if m and f._kind == "Button" and f._parent == m and f._shown and t and type(t._text) == "string"
            and t._text:find(textPattern) then return f end
    end
end

local function check(cond, msg)
    if not cond then error("FAILED: " .. msg, 2) end
    print("ok  " .. msg)
end

---------------------------------------------------------------------------
