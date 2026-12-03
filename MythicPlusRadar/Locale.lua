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
    ["friend"] = "ami",
    ["ignored"] = "ignoré",
    ["%s is on your ignore list."] = "%s est dans votre liste d'ignorés.",

    -- Searching.
    ["Group Finder open"] = "Recherche de groupe ouverte",
    ["sign-up open"] = "inscription ouverte",
    ["blocked by the game"] = "bloquée par le jeu",
    ["the game blocked the search."] = "le jeu a bloqué la recherche.",
    ["no answer"] = "pas de réponse",
    ["unknown reason"] = "raison inconnue",
    ["the game blocked %s. If you were signing up, use the Group Finder for that group."] = "le jeu a bloqué %s. Si vous postuliez, passez par la Recherche de groupe pour ce groupe.",
    ["the game blocked cancelling the application. Cancel it in the Group Finder."] = "le jeu a bloqué l'annulation de la candidature. Annulez-la dans la Recherche de groupe.",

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
    ["Adds up to +%.1f IO, only if timed in %s (timer %s)."] = "Jusqu'à +%.1f IO, seulement si fini en %s (chrono %s).",
    ["Adds up to +%.1f IO, only if timed with %d%% of the timer to spare."] = "Jusqu'à +%.1f IO, seulement si fini avec %d%% du chrono d'avance.",
    ["Faster than a +2 chest: not highlighted."] = "Plus rapide qu'un +2 coffres : pas mis en avant.",
    ["Week for the Legion Key History score"] = "Semaine du score Legion Key History",
    ["Unknown: the game and Legion Key History don't say."] = "Inconnue : ni le jeu ni Legion Key History ne l'indiquent.",
    ["A week you set lasts up to 7 days."] = "Une semaine choisie dure jusqu'à 7 jours.",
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
    ["Sort: IO gain first"] = "Tri : gain IO d'abord",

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

    -- Group composition.
    ["%d unknown"] = "%d inconnus",
    ["unknown"] = "inconnu",
    ["%d open"] = "%d libres",
    ["open"] = "libre",
    ["Other: %s"] = "Autres : %s",
    ["New since the last refresh."] = "Nouveau depuis la dernière actualisation.",

    -- Signing up and the right-click menu.
    ["Click: sign up. Right-click: options."] = "Clic : postuler. Clic droit : options.",
    ["that group isn't listed anymore."] = "ce groupe n'est plus inscrit.",
    ["your group is listed, so it can't sign up for another one."] = "votre groupe est inscrit, il ne peut pas postuler ailleurs.",
    ["only your group leader can sign up."] = "seul votre chef de groupe peut postuler.",
    ["you've already applied to that group."] = "vous avez déjà postulé à ce groupe.",
    ["%s's groups are hidden. The Hidden leaders button shows them again."] = "Les groupes de %s sont masqués. Le bouton Chefs masqués les réaffiche.",
    ["Whisper %s"] = "Chuchoter à %s",
    ["Hide %s's groups"] = "Masquer les groupes de %s",
    ["Cancel my application"] = "Annuler ma candidature",
    ["Close"] = "Fermer",
    ["Hidden leaders"] = "Chefs masqués",
    ["Hidden leaders (%d)"] = "Chefs masqués (%d)",
    ["Show the hidden leaders' groups again."] = "Réaffiche les groupes des chefs masqués.",
    ["Show %s's groups"] = "Réafficher les groupes de %s",
    ["Show all"] = "Tout réafficher",

    -- Filters.
    ["Exclude words:"] = "Exclure :",
    ["Hide groups with any of these words. Separate them with commas or spaces."] = "Masque les groupes avec l'un de ces mots. Séparez-les par des virgules ou des espaces.",
    ["Only with:"] = "Avec :",
    ["Show only groups with one of these words, like cos or brh."] = "N'affiche que les groupes avec l'un de ces mots, comme cos ou brh.",
    ["Hide older than"] = "Plus vieux que",
    ["Hide groups listed more than this many minutes ago."] = "Masque les groupes inscrits depuis plus de ce nombre de minutes.",
    ["min"] = "min",
    ["Keys from"] = "Clés de",
    ["to"] = "à",
    ["Show only keys in this range. Either box can stay empty."] = "N'affiche que les clés de cet intervalle. Chaque case peut rester vide.",
    ["Clear"] = "Effacer",
    ["Clear the filters and the roles."] = "Efface les filtres et les rôles.",
    ["Needs:"] = "Besoin :",
    ["Show only groups with a free spot for a ticked role. Saved per character."] = "N'affiche que les groupes avec une place pour un rôle coché. Enregistré par personnage.",
    ["Tank"] = "Tank",
    ["Healer"] = "Soigneur",
    ["DPS"] = "DPS",
    ["Click to change the order."] = "Cliquez pour changer l'ordre.",
    ["Auto-refresh (%d s)"] = "Actualiser (%d s)",
    ["Refresh every %d s, at your next click or scroll on this window."] = "Actualise toutes les %d s, à votre prochain clic ou défilement sur cette fenêtre.",
    ["Upgrades only"] = "Gains IO seuls",
    ["Show only keys that can raise your Legion Key History score."] = "N'affiche que les clés qui peuvent augmenter votre score Legion Key History.",
    ["Refresh"] = "Actualiser",
    ["Replace Group Finder"] = "Remplacer la RdG",
    ["Open this window instead of the Group Finder's Dungeons list."] = "Ouvre cette fenêtre à la place de la liste des Donjons de la Recherche de groupe.",
    ["Group Finder"] = "Recherche de groupe",
    ["Minimap button"] = "Bouton minicarte",
    ["Show a minimap button that opens this window."] = "Affiche un bouton sur la minicarte pour ouvrir cette fenêtre.",
    ["Click: open or close. Drag: move."] = "Clic : ouvrir ou fermer. Glisser : déplacer.",
    ["Show these groups in Mythic+ Radar."] = "Affiche ces groupes dans Mythic+ Radar.",
    ["opens in place of the Group Finder's Dungeons list. Its Group Finder button, at the top left, opens the Group Finder; untick \"Replace Group Finder\" to keep the Group Finder's own list."] = "s'ouvre à la place de la liste des Donjons de la Recherche de groupe. Son bouton Recherche de groupe, en haut à gauche, ouvre la Recherche de groupe ; décochez \"Remplacer la RdG\" pour garder la liste de la Recherche de groupe.",
    ["Open the Group Finder."] = "Ouvre la Recherche de groupe.",
}

local translation = translations[GetLocale()]
if translation then
    for english, text in pairs(translation) do
        rawset(L, english, text)
    end
end
