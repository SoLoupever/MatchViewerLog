local addonName, ns = ...

-- ====================================================
-- PETSORT — pet list ordering, shared by the left list and the public API.
-- Pure data, no UI. Names are compared as DISPLAYED (nickname or species
-- name), ignoring case and accents. The "Sort by" menu of the Blizzard filter
-- button, borrowed by the MVL window, drives the MVL order too.
-- ====================================================

local Sort = ns.RegisterModule("PetSort", {})
ns.PetSort = Sort

Sort.ORDER = { "level_name", "level_rarity_name", "rarity_name", "name", "type_name" }
Sort.LABEL = {
    level_name        = "OPT_SORT_LEVEL_NAME",
    level_rarity_name = "OPT_SORT_LEVEL_RARITY",
    rarity_name       = "OPT_SORT_RARITY",
    name              = "OPT_SORT_NAME",
    type_name         = "OPT_SORT_TYPE",
}

-- ---- name folding (UTF-8 aware, lower case, no accents) ----
local FOLD = {}
local function Map(chars, base)
    for c in chars:gmatch("[\194-\244][\128-\191]*") do FOLD[c] = base end
end
Map("ÀÁÂÃÄÅàáâãäå", "a"); Map("Çç", "c"); Map("ÈÉÊËèéêë", "e"); Map("ÌÍÎÏìíîï", "i")
Map("Ññ", "n"); Map("ÒÓÔÕÖØòóôõöø", "o"); Map("ÙÚÛÜùúûü", "u"); Map("ÝýÿŸ", "y")
Map("Œœ", "oe"); Map("Ææ", "ae"); Map("ß", "ss")
-- Cyrillic: upper case to lower case, "yo" sorted as "ye".
for i = 0, 31 do
    local upper = "\208" .. string.char(144 + i)
    local lower = i < 16 and ("\208" .. string.char(176 + i)) or ("\209" .. string.char(128 + i - 16))
    FOLD[upper] = lower
end
FOLD["\208\129"] = "\208\181"; FOLD["\209\145"] = "\208\181"

function Sort.Fold(text)
    return ((text or ""):lower():gsub("[\194-\244][\128-\191]*", FOLD))
end

-- True when the order needs the rarity (avoids one GetPetStats call per pet).
function Sort.NeedsRarity(mode)
    return mode == "rarity_name" or mode == "level_rarity_name"
end

-- Entry fields: name (folded), level, rarity, petType, fav, canBattle,
-- wrapped, value (companion sorts), idx (journal index, final tie-break).
local function ByName(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return a.idx < b.idx
end

function Sort.Comparator(mode, nonBattleLast, isExtension)
    return function(a, b)
        if a.wrapped ~= b.wrapped then return a.wrapped end
        if nonBattleLast and a.canBattle ~= b.canBattle then return a.canBattle end
        if a.fav ~= b.fav then return a.fav end
        if isExtension then
            if a.value ~= b.value then return a.value > b.value end
        elseif mode == "rarity_name" then
            if a.rarity ~= b.rarity then return a.rarity > b.rarity end
        elseif mode == "level_rarity_name" then
            if a.level ~= b.level then return a.level > b.level end
            if a.rarity ~= b.rarity then return a.rarity > b.rarity end
        elseif mode == "type_name" then
            if a.petType ~= b.petType then return a.petType < b.petType end
        elseif mode ~= "name" then -- level_name (default)
            if a.level ~= b.level then return a.level > b.level end
        end
        return ByName(a, b)
    end
end

-- Current order key (a built-in key or a companion sort key).
function Sort.Current()
    return (ns.Options and ns.Options.Get("sort")) or "level_name"
end

function Sort.IsValid(mode)
    return Sort.LABEL[mode] ~= nil or ns.PetListExt.GetSort(mode) ~= nil
end

function Sort.Set(mode)
    if not Sort.IsValid(mode) then return false end
    ns.Options.Set("sort", mode)
    ns.Fire("MVL_SORT_CHANGED", mode)
    return true
end

-- Sorts a list of entries in place with the given (or current) order.
function Sort.Apply(list, mode)
    mode = mode or Sort.Current()
    local ext = ns.PetListExt.GetSort(mode)
    local nonBattleLast = (ns.Options and ns.Options.Get("nonBattleLast")) or false
    table.sort(list, Sort.Comparator(mode, nonBattleLast, ext ~= nil))
    return list
end

-- One entry for journal index i (the journal is already filtered by Blizzard).
function Sort.Entry(i, mode, ext)
    local petID, speciesID, isOwned, customName, level, favorite, _, speciesName, _, petType,
        _, _, _, _, canBattle = C_PetJournal.GetPetInfoByIndex(i)
    local rarity = 0
    if Sort.NeedsRarity(mode) and isOwned and petID then
        rarity = select(5, C_PetJournal.GetPetStats(petID)) or 0
    end
    local value
    if ext then
        local ok, v = pcall(ext.value, petID, speciesID)
        value = (ok and type(v) == "number" and v == v) and v or -math.huge
    end
    local shown = ns.Options.DisplayName(customName, speciesName, petID, speciesID)
    return {
        idx = i, petID = petID, species = speciesID, owned = isOwned,
        displayName = shown or "", name = Sort.Fold(shown),
        value = value, level = level or 0, rarity = rarity, petType = petType or 0,
        fav = (favorite and isOwned) and true or false,
        wrapped = (isOwned and petID and ns.PetUnwrap.Needs(petID)) and true or false,
        canBattle = canBattle and true or false,
    }
end

-- "Sort by" entries of the Blizzard filter menu -> MVL orders. Only while the
-- MVL window is shown: other Blizzard screens call the same function.
local BLIZZARD_SORTS = {
    LE_SORT_BY_NAME = "name",
    LE_SORT_BY_LEVEL = "level_name",
    LE_SORT_BY_RARITY = "rarity_name",
    LE_SORT_BY_PETTYPE = "type_name",
}

if C_PetJournal and C_PetJournal.SetPetSortParameter and hooksecurefunc then
    hooksecurefunc(C_PetJournal, "SetPetSortParameter", function(parameter)
        if not (ns.IsFrameShown and ns.IsFrameShown()) then return end
        for constant, mode in pairs(BLIZZARD_SORTS) do
            if _G[constant] ~= nil and _G[constant] == parameter then
                Sort.Set(mode)
                return
            end
        end
    end)
end
