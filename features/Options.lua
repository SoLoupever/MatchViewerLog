local addonName, ns = ...

-- ====================================================
-- OPTIONS: persisted display preferences (ns.DB.settings.options). Pure state: the UI
-- (ui/OptionsPanel) reads/writes through Get/Set, consumers (LeftPanel) read through
-- Get. A change fires ROSTER_REFRESH (existing system): no parallel event. Defaults =
-- current behavior.
-- ====================================================

local Options = ns.RegisterModule("Options", {})
ns.Options = Options

-- sort: order of the left list.
--   level_name         favorites -> level desc -> name  (default)
--   level_rarity_name  favorites -> level desc -> rarity desc -> name
--   rarity_name        favorites -> rarity desc -> name
--   name               favorites -> name
--   type_name          favorites -> type -> name
-- nonBattleLast: non-battle pets pushed to the very bottom.
-- xpPick: choice for the random "XP" slot (XP queue).
--   closest25          the closest to 25 (default)
--   closest25_rare     the closest to 25, rare (blue) quality only
--   random             one at random, changes on every deploy
--   lowest             lowest level first
-- baseName: show renamed pets with their base name (the custom name is ignored in
-- lists).
-- showAuthor: show the creator's name in the window title (off by default).
-- battleInfo: extra information in Blizzard's battle frame (ui/BattleInfo), on by default.
-- theme: "blizzard" (default) | "mvl"; applied on reload (ns.Theme).
-- blizzardJournal: true = default Blizzard journal instead of MVL (hook/JournalSwitch).
local DEFAULTS = { sort = "level_name", nonBattleLast = false, xpPick = "closest25", baseName = false, theme = "blizzard",
    blizzardJournal = false, showAuthor = false, battleInfo = true }

function Options.Get(key)
    local o = ns.DB and ns.DB.settings and ns.DB.settings.options
    if o and o[key] ~= nil then return o[key] end
    return DEFAULTS[key]
end

function Options.Set(key, val)
    if DEFAULTS[key] == nil then return end
    if not (ns.DB and ns.DB.settings) then return end
    ns.DB.settings.options = ns.DB.settings.options or {}
    ns.DB.settings.options[key] = val
    if key == "blizzardJournal" then return end   -- no re-sort nor refresh
    -- ROSTER_REFRESH: the left list (sort). MVL_OPTIONS_CHANGED: the other consumers
    -- (e.g. the XP queue on the right) without re-sorting the left for nothing.
    if key ~= "theme" and key ~= "battleInfo" then ns.Fire("ROSTER_REFRESH") end
    ns.Fire("MVL_OPTIONS_CHANGED")
end

-- Name to display for a pet: base name if the option is on, otherwise the custom name
-- (falling back to the base name). Single point so all lists stay consistent. A
-- companion can rewrite this name (RegisterPetNameFormatter API).
function Options.DisplayName(customName, baseName, petID, speciesID)
    local name
    if Options.Get("baseName") then name = baseName or customName
    else name = customName or baseName end
    return ns.PetListExt.FormatName(name, petID, speciesID)
end
