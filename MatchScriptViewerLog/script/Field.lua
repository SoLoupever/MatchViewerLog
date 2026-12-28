local addonName, ns = ...

-- ====================================================
-- FIELD: turns the names written in a script (pet, ability, aura, pet family, rarity)
-- into what the game API expects. A name may be written "#2" (position), "Name",
-- "Name:123" or "123" (id).
-- ====================================================

local Engine = ns.Engine
local Field = {}
Engine.Field = Field

local PB = C_PetBattles
local ALLY, ENEMY = Enum.BattlePetOwner.Ally, Enum.BattlePetOwner.Enemy
local SIDES = { self = ALLY, ally = ALLY, enemy = ENEMY }

function Field.Side(word)
    return SIDES[word]
end

function Field.Opponent(owner)
    local other = owner == ALLY and ENEMY or ALLY
    return other, PB.GetActivePet(other)
end

-- "label(value)" -> "label", value. A value ending in ":123" becomes the number 123.
function Field.SplitCall(text)
    local label, value = text:match("^([^()]-)%s*%((.+)%)$")
    if not label then return text end
    return label, tonumber(value:match(":(%d+)$")) or value
end

local function Position(value)
    return type(value) == "string" and tonumber(value:match("^#(%d+)$")) or nil
end

function Field.IsPet(owner, pet, wanted)
    return wanted == PB.GetName(owner, pet) or tonumber(wanted) == PB.GetPetSpeciesID(owner, pet)
end

-- Pet position for a side. No name: the active pet. The active pet wins over a bench pet
-- of the same species.
function Field.Pet(owner, wanted)
    if not wanted then return PB.GetActivePet(owner) end
    local position = Position(wanted)
    if position then
        if position >= 1 and position <= PB.GetNumPets(owner) then return position end
        return nil
    end
    local active = PB.GetActivePet(owner)
    if Field.IsPet(owner, active, wanted) then return active end
    for pet = 1, PB.GetNumPets(owner) do
        if Field.IsPet(owner, pet, wanted) then return pet end
    end
end

-- Ability slot (1 to 3) of a pet. If several slots match, a ready one comes first, then
-- the one with the shortest wait.
function Field.Ability(owner, pet, wanted)
    if wanted == nil then return nil end
    local position = Position(wanted)
    if position then
        if position >= 1 and position <= NUM_BATTLE_PET_ABILITIES then return position end
        return nil
    end
    local choice, shortest
    for slot = 1, NUM_BATTLE_PET_ABILITIES do
        local id, name = PB.GetAbilityInfo(owner, pet, slot)
        if id == tonumber(wanted) or name == wanted then
            local ready, cooldown, lockdown = PB.GetAbilityState(owner, pet, slot)
            if ready then return slot end
            local wait = max(cooldown, lockdown)
            if not shortest or wait < shortest then choice, shortest = slot, wait end
        end
    end
    return choice
end

-- Looks for an aura on the pet, then on its side of the field (pad).
function Field.Aura(owner, pet, wanted)
    for _, holder in ipairs({ pet, PET_BATTLE_PAD_INDEX }) do
        for index = 1, PB.GetNumAuras(owner, holder) do
            local id, name = PB.GetAbilityInfoByID(PB.GetAuraInfo(owner, holder, index))
            if id == wanted or name == wanted then return holder, index end
        end
    end
end

-- Lookup "localized name or number" -> number, for families and rarities.
local function Lookup(prefix, count)
    local map = {}
    for i = 1, count do
        map[i] = i
        map[_G[prefix .. i]:lower()] = i
    end
    return function(value)
        if type(value) == "string" then
            return map[value:lower()] or map[tonumber(value:match(":(%d+)$") or "")]
        end
        return value and map[value]
    end
end

Field.Family = Lookup("BATTLE_PET_NAME_", C_PetJournal.GetNumPetTypes())
Field.Rarity = Lookup("BATTLE_PET_BREED_QUALITY", 6)
