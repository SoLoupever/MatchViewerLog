local addonName, ns = ...

-- ====================================================
-- COLLECTIONSTATS: hovering the "Pets N" box (top left) opens a detail window: species
-- in the game vs collected, copies, levels, rarity and per pet type. Species are read
-- by ID (not through the journal list), so the journal filters do not change the
-- figures.
-- ====================================================

ns.RegisterModule("CollectionStats", {})

local MAX_SPECIES_ID = 10000   -- well above the highest species ID in the game
local GREEN, WHITE = "|cff40ff40", "|cffffffff"

local species          -- static game data, read once per session
local stats            -- computed figures, dropped when the journal changes
local hooked = false

local function Species()
    if species then return species end
    local list = {}
    for id = 1, MAX_SPECIES_ID do
        local ok, name, _, petType, _, _, _, isWild, canBattle, isTradeable, _, obtainable =
            pcall(C_PetJournal.GetPetInfoBySpeciesID, id)
        if ok and type(name) == "string" and name ~= "" and type(petType) == "number" then
            list[#list + 1] = { id = id, petType = petType, isWild = isWild,
                canBattle = canBattle, tradable = isTradeable, obtainable = obtainable }
        end
    end
    if #list > 0 then species = list end
    return list
end

local function Compute()
    if stats then return stats end
    local s = { total = 0, have = 0, battleTotal = 0, battleHave = 0, wildMissing = 0,
        tradeMissing = 0, typeTotal = {}, typeHave = {}, copies = 0, extra = 0,
        max = 0, leveling = 0, favorites = 0, rarity = {} }
    for _, sp in ipairs(Species()) do
        local n = C_PetJournal.GetNumCollectedInfo(sp.id) or 0
        -- Unobtainable species (tamer and test pets) only count if the player has one.
        if sp.obtainable or n > 0 then
            local t = sp.petType
            s.total = s.total + 1
            s.typeTotal[t] = (s.typeTotal[t] or 0) + 1
            if sp.canBattle then s.battleTotal = s.battleTotal + 1 end
            if n > 0 then
                s.have = s.have + 1
                s.typeHave[t] = (s.typeHave[t] or 0) + 1
                if sp.canBattle then s.battleHave = s.battleHave + 1 end
                s.extra = s.extra + n - 1
            else
                if sp.isWild then s.wildMissing = s.wildMissing + 1 end
                if sp.tradable then s.tradeMissing = s.tradeMissing + 1 end
            end
        end
    end
    local _, owned = C_PetJournal.GetNumPets()
    s.copies = owned or 0
    -- Level, rarity and favorites need each owned pet.
    local ids = C_PetJournal.GetOwnedPetIDs and C_PetJournal.GetOwnedPetIDs()
    s.detailed = ids ~= nil
    for _, petID in ipairs(ids or {}) do
        local _, _, level, _, _, _, favorite, _, _, _, _, _, _, _, canBattle =
            C_PetJournal.GetPetInfoByPetID(petID)
        if favorite then s.favorites = s.favorites + 1 end
        if canBattle then
            if level and level >= ns.MAX_PET_LEVEL then s.max = s.max + 1
            else s.leveling = s.leveling + 1 end
            local _, _, _, _, rarity = C_PetJournal.GetPetStats(petID)
            if rarity then s.rarity[rarity] = (s.rarity[rarity] or 0) + 1 end
        end
    end
    -- Nothing loaded yet: do not keep an empty result.
    if s.total > 0 and s.copies > 0 then stats = s end
    return s
end

local function Ratio(have, total)
    local pct = total > 0 and math.floor(have / total * 100) or 0
    local color = (total > 0 and have >= total) and GREEN or WHITE
    return color .. have .. " / " .. total .. "|r  |cff9a9aa6(" .. pct .. "%)|r"
end

local function Line(label, value)
    GameTooltip:AddDoubleLine(label, value, 0.9, 0.9, 0.92, 1, 1, 1)
end

local function Header(key)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(ns.L(key), 1, 0.82, 0)
end

local function Show(owner)
    local s = Compute()
    GameTooltip:SetOwner(owner, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:SetText(ns.L("STATS_TITLE"), 1, 0.82, 0)

    Header("STATS_GAME")
    Line(ns.L("STATS_SPECIES_TOTAL"), s.total)
    Line(ns.L("STATS_COLLECTED"), Ratio(s.have, s.total))
    Line(ns.L("STATS_MISSING"), s.total - s.have)
    Line(ns.L("STATS_BATTLE"), Ratio(s.battleHave, s.battleTotal))
    Line(ns.L("STATS_NONBATTLE"), Ratio(s.have - s.battleHave, s.total - s.battleTotal))
    Line(ns.L("STATS_WILD_MISSING"), s.wildMissing)
    Line(ns.L("STATS_TRADE_MISSING"), s.tradeMissing)

    Header("STATS_MINE")
    Line(ns.L("STATS_COPIES"), s.copies)
    Line(ns.L("UNIQUE_PETS"), s.have)
    Line(ns.L("STATS_DUPES"), s.extra)
    if s.detailed then
        Line(ns.L("STATS_FAVORITES"), s.favorites)
        Line(ns.L("STATS_MAX_LEVEL"), s.max)
        Line(ns.L("STATS_LEVELING"), s.leveling)
        -- Qualities 1..4 of a battle pet are item qualities 0..3.
        for q = 4, 1, -1 do
            local color = ITEM_QUALITY_COLORS[q - 1]
            GameTooltip:AddDoubleLine(_G["ITEM_QUALITY" .. (q - 1) .. "_DESC"] or q,
                s.rarity[q] or 0, color.r, color.g, color.b, 1, 1, 1)
        end
    end

    Header("STATS_BY_TYPE")
    for t = 1, ns.NUM_PET_TYPES do
        local icon = ns.TypeIcon(t)
        local label = _G["BATTLE_PET_NAME_" .. t] or tostring(t)
        -- The texture is a 128x256 sheet: keep only the sharp round icon (same area as
        -- Style.TYPE_COORDS, in pixels). Without the crop the whole sheet is squeezed.
        if icon then label = "|T" .. icon .. ":18:18:0:0:128:256:63:102:129:168|t " .. label end
        Line(label, Ratio(s.typeHave[t] or 0, s.typeTotal[t] or 0))
    end
    GameTooltip:Show()
end

local function Build()
    local box = ns.Frame and ns.Frame.frame and ns.Frame.frame.totalBox
    if hooked or not box then return end
    hooked = true
    box:EnableMouse(true)
    box:SetScript("OnEnter", Show)
    box:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

ns.On("MVL_FRAME_READY", Build)
ns.RegisterWowEvent("PET_JOURNAL_LIST_UPDATE", function() stats = nil end)
