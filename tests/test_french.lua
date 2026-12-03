-- The addon on a French client: the window, the list, the tooltip and the menu run in French
-- without errors. (test_locale.lua checks that every text has a translation.)

local tipLines = {}
GameTooltip.AddLine = function(_, t) table.insert(tipLines, tostring(t)) end
local function rowByKey(key)
    for _, r in ipairs(shownRows()) do
        if rawget(r, "key")._text == key then return r end
    end
end
local function hover(key)
    tipLines = {}
    local r = rowByKey(key)
    r._scripts.OnEnter(r)
    return table.concat(tipLines, "\n")
end

fire("ADDON_LOADED", "MythicPlusRadar")
check(BINDING_NAME_MYTHICPLUSRADAR_TOGGLE == "Ouvrir ou fermer la fenêtre", "key binding names in French")
press(SlashCmdList.MYTHICPLUSRADAR, "")
window = MythicPlusRadarFrame
check(window._shown, "/mp opens the window")
check(textOf("^Recherche%.%.%.") ~= nil, "status in French: " .. tostring(textOf("Recherche")))
check(textOf("^Exclure :$") and textOf("^Avec :$") and textOf("^Besoin :$") and textOf("^Donjon$") and textOf("^Clés de$"),
    "labels and columns in French")
check(button("^Actualiser$") and button("^Effacer$") and button("^Tri : clé haute d'abord$"), "buttons in French")

setResults({
    { id = 1, activity = 466, title = "+15 cos", comment = "go", age = 120, counts = counts(1, 0, 2), leader = "Alice",
        members = { { "TANK", "PALADIN", "Paladin" }, { "DAMAGER", "MAGE", "Mage" }, { "DAMAGER", "MAGE", "Mage" } } },
    { id = 2, activity = 459, title = "+12 eoa", age = 30, counts = counts(1, 1, 2), auto = true },
})
fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
check(textOf("2 affichés / 2 groupes") ~= nil, "count line in French: " .. tostring(textOf("affichés")))
check(rawget(rowByKey("+12"), "title")._text:find("[auto]", 1, true), "auto-accept tag")
now = now + 30; tick()
check(textOf("Cliquez ou faites défiler la fenêtre pour actualiser") ~= nil, "refresh hint in French")

local me = { score = 1000, best = {}, weekRuns = { cos = { tyr = { 155.0, 14, 1500, 0 } } } }
LegionKeyHistory = {
    PersonalScore = function() return me.score, {}, me end,
    KeyPoints = function(_, score) return math.ceil(math.floor(score * 10 + 0.5) / 2) / 10 end,
    PlayerScore = function(_, name) if name == "Alice" then return { score = 1800 } end end,
}
LegionKeyHistoryLeaderboard = { scoreWeeks = 1, weekSpans = { "0:F,100:T" }, historyMaps = { { mapID = 210, timer = 1800 } } }
time = os.time
tick()
local tip = hover("+15")
check(tip:find("Libre", 1, true) == nil and tip:find("Soigneur", 1, true) == nil, "role names come from the game (mock: English)")
check(tip:find("Healer: |cff808080libre|r", 1, true) and tip:find("Damage: |cff69ccf0Mage|r x2, |cff8080801 libres|r", 1, true),
    "composition in French:\n" .. tip)
check(tip:find("Legion Key History, semaine Tyrannique :", 1, true) and tip:find("Score du chef : ", 1, true)
    and tip:find("Votre meilleure clé Court of Stars (Tyrannique) : +14 (155.0).", 1, true)
    and tip:find("Ce +15 dans les temps ajoute de +3.8 à +10.0 IO.", 1, true), "Legion Key History lines in French:\n" .. tip)
check(tip:find("Clic : postuler. Clic droit : options.", 1, true), "click hint in French")

click(rowByKey("+15"), "RightButton")
check(menuItem("^Chuchoter à Alice$") and menuItem("^Masquer les groupes de Alice$") and menuItem("^Fermer$"), "menu in French")
click(menuItem("^Masquer les groupes de Alice$"))
check(chat[#chat]:find("Les groupes de Alice sont masqués. Le bouton Chefs masqués les réaffiche.", 1, true)
    and button("^Chefs masqués %(1%)$"), "hidden leader message and button in French")
click(button("^Chefs masqués"))
check(menuItem("^Réafficher les groupes de Alice$") and menuItem("^Tout réafficher$"), "hidden leaders menu in French")

level = 100; tick()
check(textOf("ne s'affichent qu'aux personnages de niveau 110") ~= nil, "level note in French")
print("ALL CHECKS PASSED (frFR)")
