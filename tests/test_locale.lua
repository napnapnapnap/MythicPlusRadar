-- Translations: every text the code shows (L["..."]) has a French translation with the same
-- format codes in the same order, and the French table holds no unused text. Also checks the
-- code's backslash escapes.

local ADDON_PATH, LOCALE = ...

local function check(cond, msg)
    if not cond then error("FAILED: " .. msg, 2) end
    print("ok  " .. msg)
end

-- Every L["..."] in the Lua files the TOC lists (Locale.lua aside), as Lua strings.
local used, order = {}, {}
for line in io.lines(ADDON_PATH .. "/MythicPlusRadar.toc") do
    local name = line:match("^([%w_]+%.lua)%s*$")
    if name and name ~= "Locale.lua" then
        local file = assert(io.open(ADDON_PATH .. "/" .. name, "rb"))
        local source = file:read("*a")
        file:close()
        local from = 1
        while true do
            local s, e = source:find('L%["', from)
            if not s then
                break
            end
            local j = e + 1
            while source:sub(j, j) ~= '"' do
                assert(source:sub(j, j) ~= "", 'unterminated L["..."] in ' .. name)
                j = j + (source:sub(j, j) == "\\" and 2 or 1)
            end
            local key = assert(loadstring('return "' .. source:sub(e + 1, j - 1) .. '"'))()
            if not used[key] then
                used[key] = true
                order[#order + 1] = key
            end
            from = j + 1
        end
    end
end
check(#order > 80, "found the texts the code shows: " .. #order)

function GetLocale() return LOCALE end
local ns = {}
assert(loadfile(ADDON_PATH .. "/Locale.lua"))("MythicPlusRadar", ns)
local L = ns.L

local function formatCodes(text)
    local codes = {}
    for code in text:gmatch("%%[%d%.]*[%a%%]") do
        codes[#codes + 1] = code
    end
    return table.concat(codes, " ")
end

local missing, badCodes, unused = {}, {}, {}
for _, key in ipairs(order) do
    local text = rawget(L, key)
    if text == nil then
        missing[#missing + 1] = key
    elseif formatCodes(text) ~= formatCodes(key) then
        badCodes[#badCodes + 1] = key .. "  =>  " .. text
    end
end
for key in pairs(L) do
    if not used[key] then
        unused[#unused + 1] = key
    end
end
check(#missing == 0, LOCALE .. ": every text is translated" .. (#missing > 0 and (":\n  " .. table.concat(missing, "\n  ")) or ""))
check(#badCodes == 0, LOCALE .. ": same format codes" .. (#badCodes > 0 and (":\n  " .. table.concat(badCodes, "\n  ")) or ""))
check(#unused == 0, LOCALE .. ": no unused translation" .. (#unused > 0 and (":\n  " .. table.concat(unused, "\n  ")) or ""))
check(L["A text nobody translated"] == "A text nobody translated", "a missing text falls back to English")

-- Lua 5.1 drops the backslash of an escape it doesn't know, without an error: a texture path
-- written "Interface\Icons\..." reads "InterfaceIcons..." and the game draws a green square.
-- Every backslash in the code must be a known escape (paths take "\\").
local badEscapes = {}
for line in io.lines(ADDON_PATH .. "/MythicPlusRadar.toc") do
    local name = line:match("^([%w_]+%.lua)%s*$")
    if name then
        local number = 0
        for text in io.lines(ADDON_PATH .. "/" .. name) do
            number = number + 1
            for c in text:gmatch("\\(.?)") do
                if c ~= "" and not c:find("^[abfnrtv\\\"'%d\r]$") then
                    badEscapes[#badEscapes + 1] = name .. ":" .. number .. ": \\" .. c
                end
            end
        end
    end
end
check(#badEscapes == 0, "no unknown backslash escape in the code" .. (#badEscapes > 0 and (":\n  " .. table.concat(badEscapes, "\n  ")) or ""))
print("ALL CHECKS PASSED (" .. LOCALE .. " texts)")
