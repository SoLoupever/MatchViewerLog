local addonName, ns = ...

-- ====================================================
-- TEAMCURRENT: the team being edited (3 slots): pets, abilities, markers.
-- ====================================================

local Teams = ns.Teams

local NormalizeLeveling = Teams.NormalizeLeveling

-- random[i] = 1..10: slot i is a random pet of that type (takes priority over pets[i]
-- for display/deploy). special[i] = "leveling"/"ignored": Rematch slot without a usable
-- petID (leveling pet or deliberately ignored slot). Only informative for the display,
-- does not replace random.
Teams.current = { pets = {}, abil = {}, abilAll = {}, random = {}, randomLevel = {}, randomBreed = {}, special = {}, unowned = {}, name = nil, category = nil, sourceTeamID = nil }

-- Tier t: default choice list[t], alternative list[t+3].
local function ComputeAbil(petID)
    if type(petID) ~= "string" or not petID:find("^BattlePet") then return nil, nil end
    local speciesID = C_PetJournal.GetPetInfoByPetID(petID)
    if not speciesID then return nil, nil end
    local list = C_PetJournal.GetPetAbilityList(speciesID)
    if type(list) ~= "table" then return nil, nil end
    return { list[1], list[2], list[3] }, list
end

-- Flat copy of the chosen abilities (for save/export).
local function CaptureAbil()
    local c, out = Teams.current, {}
    for i = 1, 3 do
        if c.abil[i] then out[i] = { c.abil[i][1], c.abil[i][2], c.abil[i][3] } end
    end
    return out
end

-- Flat copy of the random types.
local function CaptureRandom()
    local c, out = Teams.current, {}
    for i = 1, 3 do out[i] = c.random[i] end
    return out
end

local function CaptureRandomLevel()
    local c, out = Teams.current, {}
    for i = 1, 3 do out[i] = c.randomLevel[i] end
    return out
end

local function CaptureRandomBreed()
    local c, out = Teams.current, {}
    for i = 1, 3 do out[i] = c.randomBreed[i] end
    return out
end

-- Flat copy of the "special" markers (leveling/ignored).
local function CaptureSpecial()
    local c, out = Teams.current, {}
    for i = 1, 3 do out[i] = c.special[i] end
    return out
end

-- Flat copy of the "uncollected" slots (imported or caged).
local function CaptureUnowned()
    local c, out = Teams.current, {}
    for i = 1, 3 do
        local u = c.unowned[i]
        if u then
            out[i] = { species = u.species, breed = u.breed,
                       abil = u.abil and { u.abil[1], u.abil[2], u.abil[3] } or nil }
        end
    end
    return out
end

-- Copy of the edited team, for saving.
function Teams.Snapshot()
    local c = Teams.current
    local pets = {}
    for i = 1, 3 do pets[i] = c.pets[i] end
    return {
        pets = pets, abil = CaptureAbil(), random = CaptureRandom(), special = CaptureSpecial(),
        randomLevel = CaptureRandomLevel(), randomBreed = CaptureRandomBreed(), unowned = CaptureUnowned(),
    }
end

-- Visual info of a pet (petID GUID). nil if it cannot be shown.
function Teams.GetPetDisplay(petID)
    if type(petID) ~= "string" or not petID:find("^BattlePet") then return nil end
    local speciesID, customName, level, _, _, _, _, name, icon, petType = C_PetJournal.GetPetInfoByPetID(petID)
    if not name then return nil end
    local health, maxHealth, _, _, rarity = C_PetJournal.GetPetStats(petID)
    return {
        name      = ns.Options and ns.Options.DisplayName(customName, name, petID, speciesID) or customName or name,
        icon      = icon,
        level     = level,
        petType   = petType,
        breed     = ns.Breed and ns.Breed.GetForPetID(petID) or nil,
        health    = health,
        maxHealth = maxHealth,
        rarity    = rarity,
    }
end

-- Rank of an ability in its tier: 1 = list[t], 2 = list[t+3] (nil if unknown).
function Teams.AbilityChoice(list, tier, id)
    if not list or not id then return nil end
    if id == list[tier] then return 1 end
    if id == list[tier + 3] then return 2 end
end

-- Full ability list of the slot; recomputed if missing (restore before the journal is
-- loaded) and cached.
local function SlotAbilAll(i)
    local c = Teams.current
    local all = c.abilAll[i]
    if not all or not all[1] then
        local _, list = ComputeAbil(c.pets[i])
        all = list
        c.abilAll[i] = all
    end
    return all
end

-- Icons/names of the 3 selected abilities of a slot (+ the alternative).
function Teams.GetSlotAbilities(i)
    local sel = Teams.current.abil[i]
    if not sel then return nil end
    local all = SlotAbilAll(i)
    local out = {}
    for t = 1, 3 do
        local id = sel[t]
        if id then
            local aname, aicon = C_PetJournal.GetPetAbilityInfo(id)
            local altID = all and ((sel[t] == all[t]) and all[t + 3] or all[t]) or nil
            out[t] = { id = id, icon = aicon, name = aname, altID = altID, choice = Teams.AbilityChoice(all, t, id) }
        end
    end
    return out
end

-- The 2 choices of a tier (for the selection menu).
function Teams.GetTierChoices(i, tier)
    local all = SlotAbilAll(i)
    if not all then return nil end
    local out = {}
    for _, id in ipairs({ all[tier], all[tier + 3] }) do
        if id then
            local aname, aicon = C_PetJournal.GetPetAbilityInfo(id)
            out[#out + 1] = { id = id, icon = aicon, name = aname }
        end
    end
    return out
end

-- Records the abilities of a slot in the saved team it comes from, as long as the slot
-- still holds the same pet. Written explicitly: after a /reload the current team is a
-- copy of the saved one, so editing it alone would not reach the saved team.
local function SaveAbility(i, sel)
    local c = Teams.current
    local t = c.sourceTeamID and ns.DB and ns.DB.teams[c.sourceTeamID]
    if not t or not t.pets or t.pets[i] ~= c.pets[i] or (t.random and t.random[i]) then return end
    t.abil = t.abil or {}
    t.abil[i] = { sel[1], sel[2], sel[3] }
end

-- Sets the ability of a tier.
function Teams.SetAbility(i, tier, abilityID)
    local sel = Teams.current.abil[i]
    if not sel then return end
    sel[tier] = abilityID
    SaveAbility(i, sel)
    ns.Fire("TEAM_LOADED")
end

-- speciesID of a slot's pet (for the ability tooltip).
function Teams.GetSlotSpecies(i)
    local petID = Teams.current.pets[i]
    if type(petID) ~= "string" then return nil end
    return C_PetJournal.GetPetInfoByPetID(petID)
end

-- Random type of a slot, or nil.
function Teams.GetRandomType(i)
    return Teams.current.random[i]
end

-- UNCOLLECTED pet of a slot (imported but not in the collection), or nil. { species =
-- speciesID, breed = "S/S" }.
function Teams.GetUnowned(i)
    return Teams.current.unowned[i]
end

-- "leveling"/"ignored" if the slot comes from a Rematch special slot without a usable
-- petID, otherwise nil (really empty slot or normal pet).
function Teams.GetSpecialSlotType(i)
    return Teams.current.special[i]
end

-- Level requested by a random slot (nil = highest available).
function Teams.GetRandomLevel(i)
    return Teams.current.randomLevel[i]
end

-- Breeds requested by a random slot (nil = all).
function Teams.GetRandomBreed(i)
    return Teams.current.randomBreed[i]
end

-- kind: 0 (any type), 1..10, ns.RANDOM_XP, or nil (removes the random).
function Teams.SetRandom(i, kind, level, breeds)
    if i < 1 or i > 3 then return end
    Teams.current.random[i] = kind
    Teams.current.randomLevel[i] = (type(kind) == "number") and level or nil   -- number or "lo-hi"
    Teams.current.randomBreed[i] = (type(kind) == "number") and breeds or nil
    ns.Fire("TEAM_LOADED")
end

function Teams.Load(team)
    local c = Teams.current
    wipe(c.pets); wipe(c.abil); wipe(c.abilAll); wipe(c.random); wipe(c.randomLevel); wipe(c.randomBreed); wipe(c.special); wipe(c.unowned)
    for i = 1, 3 do
        c.pets[i] = team.pets and team.pets[i] or nil
        local def, all = ComputeAbil(c.pets[i])
        c.abilAll[i] = all
        c.abil[i] = (team.abil and team.abil[i]) or def
        c.random[i] = team.random and team.random[i] or nil
        c.randomLevel[i] = team.randomLevel and team.randomLevel[i] or nil
        c.randomBreed[i] = team.randomBreed and team.randomBreed[i] or nil
        c.special[i] = team.special and team.special[i] or nil
        c.unowned[i] = team.unowned and team.unowned[i] or nil
    end
    NormalizeLeveling(c.random, c.special)
    c.name, c.category, c.sourceTeamID = team.name, team.category, team.id
    Teams.ResetResolved()
    ns.Fire("TEAM_LOADED")
end

function Teams.SetSlot(i, petID)
    if i < 1 or i > 3 then return end
    Teams.current.pets[i] = petID
    Teams.current.random[i] = nil   -- a specific pet replaces the random
    Teams.current.randomLevel[i] = nil
    Teams.current.randomBreed[i] = nil
    Teams.current.special[i] = nil  -- ... and also replaces a special marker
    Teams.current.unowned[i] = nil  -- ... and replaces an "uncollected" slot
    Teams.current.abil[i], Teams.current.abilAll[i] = ComputeAbil(petID)
    ns.Fire("TEAM_LOADED")
end

function Teams.HasPets()
    for i = 1, 3 do
        if Teams.current.pets[i] or Teams.current.random[i] then return true end
    end
    return false
end

---- Persistence of the current team (keeps the last one used) ----
function Teams.SaveState()
    if not ns.DB then return end
    local c = Teams.current
    local state = Teams.Snapshot()
    state.name, state.category, state.sourceTeamID = c.name, c.category, c.sourceTeamID
    ns.DB.settings.lastTeam = state
end

function Teams.RestoreState()
    if not ns.DB then return end
    local s = ns.DB.settings.lastTeam
    if not s then return end
    local c = Teams.current
    wipe(c.pets); wipe(c.abil); wipe(c.abilAll); wipe(c.random); wipe(c.randomLevel); wipe(c.randomBreed); wipe(c.special); wipe(c.unowned)
    for i = 1, 3 do
        c.pets[i] = s.pets and s.pets[i] or nil
        local _, all = ComputeAbil(c.pets[i])
        c.abilAll[i] = all
        c.abil[i] = (s.abil and s.abil[i]) or (all and { all[1], all[2], all[3] }) or nil
        c.random[i] = s.random and s.random[i] or nil
        c.randomLevel[i] = s.randomLevel and s.randomLevel[i] or nil
        c.randomBreed[i] = s.randomBreed and s.randomBreed[i] or nil
        c.special[i] = s.special and s.special[i] or nil
        c.unowned[i] = s.unowned and s.unowned[i] or nil
    end
    NormalizeLeveling(c.random, c.special)
    c.name, c.category, c.sourceTeamID = s.name, s.category, s.sourceTeamID
    ns.Fire("TEAM_LOADED")
end

ns.On("TEAM_LOADED", Teams.SaveState)
ns.On("DB_READY", Teams.RestoreState)
