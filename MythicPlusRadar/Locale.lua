-- Locale: the window's texts. The code writes them in English (L["English text"]); a translation
-- maps each English text to its own. A text missing from a translation stays in English.

local ADDON, ns = ...

local L = setmetatable({}, { __index = function(_, key) return key end })
ns.L = L

local translations = {}

translations.frFR = {
    ["Open or close the window"] = "Ouvrir ou fermer la fenêtre",
    ["Refresh the list"] = "Actualiser la liste",

    -- Application status tags.
    ["applied"] = "postulé",
    ["invited"] = "invité",
    ["joined"] = "rejoint",
    ["declined"] = "refusé",
    ["full"] = "complet",
    ["delisted"] = "retiré",
    ["invite declined"] = "invitation refusée",
    ["expired"] = "expiré",
    ["cancelled"] = "annulé",
    ["failed"] = "échec",
    ["auto"] = "auto",

    -- Searching.
    ["Group Finder open"] = "Recherche de groupe ouverte",
    ["sign-up open"] = "inscription ouverte",
    ["blocked by the game"] = "bloquée par le jeu",
    ["the game blocked the search."] = "le jeu a bloqué la recherche.",
    ["no answer"] = "pas de réponse",
    ["unknown reason"] = "raison inconnue",
    ["the game blocked %s. If you were signing up, use the Group Finder for that group."] = "le jeu a bloqué %s. Si vous postuliez, passez par la Recherche de groupe pour ce groupe.",

    -- Legion Key History.
    ["Fortified"] = "Fortifié",
    ["Tyrannical"] = "Tyrannique",
    ["set by you"] = "choisie par vous",
    ["this week's affixes"] = "affixes de la semaine",
    ["Legion Key History's leaderboard file"] = "fichier de classement de Legion Key History",
    ["Legion Key History's leaderboard file, more than a week old"] = "fichier de classement de Legion Key History, vieux de plus d'une semaine",
    ["Legion Key History, %s week:"] = "Legion Key History, semaine %s :",
    ["Legion Key History:"] = "Legion Key History :",
    ["(rank #%d)"] = "(rang n°%d)",
    ["Leader's score: %s"] = "Score du chef : %s",
    ["This week's affix isn't known. Set it with the week button at the bottom."] = "L'affixe de la semaine est inconnu. Choisissez-le avec le bouton de semaine en bas.",
    ["Your best %s key (%s): +%d (%.1f)."] = "Votre meilleure clé %s (%s) : +%d (%.1f).",
    ["Your best %s key: +%d (%.1f)."] = "Votre meilleure clé %s : +%d (%.1f).",
    ["No %s key (%s) yet."] = "Aucune clé %s (%s) pour l'instant.",
    ["No %s key yet."] = "Aucune clé %s pour l'instant.",
    ["No key level in the title."] = "Pas de niveau de clé dans le titre.",
    ["A timed +%d scores %.1f at most: it adds no IO."] = "Un +%d dans les temps rapporte %.1f au plus : aucun IO en plus.",
    ["Timing this +%d adds +%.1f to +%.1f IO."] = "Ce +%d dans les temps ajoute de +%.1f à +%.1f IO.",
    ["Adds up to +%.1f IO, only if timed in under %s (timer %s)."] = "Jusqu'à +%.1f IO, seulement si fini en moins de %s (chrono %s).",
    ["Adds up to +%.1f IO, only if timed with %d%% of the timer to spare."] = "Jusqu'à +%.1f IO, seulement si fini avec %d%% du chrono d'avance.",
    ["Week for the Legion Key History score"] = "Semaine du score Legion Key History",
    ["Unknown: neither the game nor Legion Key History's file says."] = "Inconnue : ni le jeu ni le fichier de Legion Key History ne l'indiquent.",
    ["A dungeon adds half its best Fortified key and half its best Tyrannical key, so a group is rated against your best run of this week's type."] = "Un donjon compte pour moitié sa meilleure clé Fortifiée et pour moitié sa meilleure clé Tyrannique : chaque groupe est comparé à votre meilleure clé du type de cette semaine.",
    ["Click to switch: automatic, Fortified, Tyrannical."] = "Cliquez pour changer : automatique, Fortifié, Tyrannique.",
    ["%s week"] = "Semaine %s",
    ["Week unknown"] = "Semaine inconnue",
    ["%s (set)"] = "%s (choisie)",

    -- Columns and sorting.
    ["Key"] = "Clé",
    ["IO"] = "IO",
    ["Dungeon"] = "Donjon",
    ["Title / comment"] = "Titre / commentaire",
    ["Group"] = "Groupe",
    ["iLvl"] = "iLvl",
    ["Leader"] = "Chef",
    ["Age"] = "Âge",
    ["Sort: key, high first"] = "Tri : clé haute d'abord",
    ["Sort: key, low first"] = "Tri : clé basse d'abord",
    ["Sort: newest first"] = "Tri : récents d'abord",

    -- Status line and list.
    ["Mythic+ groups only show to level %d characters."] = "Les groupes Mythique+ ne s'affichent qu'aux personnages de niveau %d.",
    ["Searching..."] = "Recherche...",
    ["Search failed (%s)"] = "Échec de la recherche (%s)",
    ["Auto-refresh off"] = "Actualisation auto désactivée",
    ["Paused: %s"] = "En pause : %s",
    ["Next refresh in %d s"] = "Prochaine actualisation dans %d s",
    ["Click or scroll this window to refresh"] = "Cliquez ou faites défiler la fenêtre pour actualiser",
    ["updated %s ago"] = "mise à jour il y a %s",
    ["No group matches your filters."] = "Aucun groupe ne correspond à vos filtres.",
    ["No Mythic+ group is listed right now."] = "Aucun groupe Mythique+ en ce moment.",
    ["Searching the Group Finder..."] = "Recherche des groupes...",
    ["%d shown / %d groups"] = "%d affichés / %d groupes",
    ["%d leaders hidden"] = "%d chefs masqués",

    -- Group composition.
    ["%d unknown"] = "%d inconnus",
    ["unknown"] = "inconnu",
    ["%d open"] = "%d libres",
    ["open"] = "libre",
    ["Other: %s"] = "Autres : %s",

    -- Signing up and the right-click menu.
    ["Click to sign up. Right-click to whisper or hide the leader."] = "Clic : postuler. Clic droit : chuchoter au chef ou le masquer.",
    ["that group isn't listed anymore."] = "ce groupe n'est plus inscrit.",
    ["your group is listed, so it can't sign up for another one."] = "votre groupe est inscrit, il ne peut pas postuler ailleurs.",
    ["only your group leader can sign up."] = "seul votre chef de groupe peut postuler.",
    ["you've already applied to that group."] = "vous avez déjà postulé à ce groupe.",
    ["%s's groups are hidden. The Clear button shows them again."] = "Les groupes de %s sont masqués. Le bouton Effacer les réaffiche.",
    ["Cancel"] = "Annuler",
    ["Whisper %s"] = "Chuchoter à %s",
    ["Hide %s's groups"] = "Masquer les groupes de %s",

    -- Filters.
    ["Exclude words:"] = "Exclure :",
    ["Hide groups whose title or comment contains any of these words. Separate them with commas."] = "Masque les groupes dont le titre ou le commentaire contient l'un de ces mots. Séparez-les par des virgules.",
    ["Only with:"] = "Avec :",
    ["Show only groups whose title or comment contains at least one of these words. Separate them with commas. Leave empty to show every group."] = "N'affiche que les groupes dont le titre ou le commentaire contient au moins un de ces mots. Séparez-les par des virgules. Laissez vide pour tout afficher.",
    ["Hide older than"] = "Plus vieux que",
    ["Hide groups listed more than this many minutes ago. Leave empty to show every group."] = "Masque les groupes inscrits depuis plus de ce nombre de minutes. Laissez vide pour tout afficher.",
    ["min"] = "min",
    ["Clear"] = "Effacer",
    ["Clear the words, the age limit, the roles and the hidden leaders."] = "Efface les mots, la limite d'âge, les rôles et les chefs masqués.",
    ["Needs:"] = "Besoin :",
    ["Show only groups with a free slot for at least one of the ticked roles. Tick none to show every group."] = "N'affiche que les groupes avec une place libre pour au moins un des rôles cochés. N'en cochez aucun pour tout afficher.",
    ["Tank"] = "Tank",
    ["Healer"] = "Soigneur",
    ["DPS"] = "DPS",
    ["Click to switch between: key level high to low, key level low to high, newest first. The key level is the number after a \"+\" in the title, otherwise its first number."] = "Cliquez pour changer : clé la plus haute d'abord, la plus basse d'abord, les plus récents d'abord. Le niveau de clé est le nombre après un \"+\" dans le titre, sinon son premier nombre.",
    ["Auto-refresh (%d s)"] = "Actualiser (%d s)",
    ["Search again every %d seconds while this window is open.\n\nWoW only lets addons search the Group Finder when you click or scroll their own window, so the search runs at your first click or scroll on this window after the %d seconds.\n\nIt waits while the Group Finder or its sign-up dialog is open."] = "Relance la recherche toutes les %d secondes tant que la fenêtre est ouverte.\n\nWoW ne laisse les addons chercher des groupes que quand vous cliquez ou faites défiler leur propre fenêtre : la recherche part à votre premier clic ou défilement sur cette fenêtre après les %d secondes.\n\nElle attend tant que la Recherche de groupe ou sa fenêtre d'inscription est ouverte.",
    ["Alert"] = "Alerte",
    ["Play a sound and flash the game's taskbar icon when a refresh finds new groups that pass your filters. New groups show their age in green."] = "Joue un son et fait clignoter l'icône du jeu dans la barre des tâches quand une actualisation trouve de nouveaux groupes qui passent vos filtres. Les nouveaux groupes ont leur âge en vert.",
    ["Upgrades only"] = "Gains IO seuls",
    ["Show only the groups whose key can raise your Legion Key History score this week (green: any timed run does; yellow: only a fast enough one). Groups you applied to always show."] = "N'affiche que les groupes dont la clé peut augmenter votre score Legion Key History cette semaine (vert : toute clé dans les temps ; jaune : seulement une clé assez rapide). Les groupes où vous avez postulé restent affichés.",
    ["Refresh"] = "Actualiser",
}

local translation = translations[GetLocale()]
if translation then
    for english, text in pairs(translation) do
        rawset(L, english, text)
    end
end
