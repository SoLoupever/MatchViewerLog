local addonName, ns = ...

-- ====================================================
-- CHECKS: every word usable between [ ] in a script. Each entry says what it returns and
-- how it is written:
--   kind  "flag" (self.dead, !self.dead), "number" (compared with a value) or
--         "choice" (equal to / among given values)
--   side  "required" (default), "none" or "optional" (self. / enemy. prefix)
--   pet   false when self(#2). is not accepted
--   arg   "text" or "ability" when the word takes a (...) argument
--   value converts the written value (numbers by default)
-- read(owner, pet, arg) is called in battle only.
-- ====================================================

local Engine = ns.Engine
local Field = Engine.Field

local PB = C_PetBattles
local PJ = C_PetJournal
local WEATHER = Enum.BattlePetOwner.Weather

local checks = {}
Engine.Checks = checks

local function Add(name, spec, read)
    spec.side = spec.side or "required"
    if spec.pet == nil then spec.pet = true end
    spec.value = spec.value or tonumber
    spec.read = read
    checks[name] = spec
end

local function MaxHealth(owner, pet)
    return pet and PB.GetMaxHealth(owner, pet) or math.huge
end

local function HealthPercent(owner, pet)
    return PB.GetHealth(owner, pet) / MaxHealth(owner, pet) * 100
end

-- Health ------------------------------------------------------------------
Add("dead", { kind = "flag" }, function(o, p) return PB.GetHealth(o, p) == 0 end)
Add("hp", { kind = "number" }, function(o, p) return PB.GetHealth(o, p) end)
Add("hpp", { kind = "number" }, HealthPercent)
Add("hp.full", { kind = "flag" }, function(o, p) return PB.GetHealth(o, p) == MaxHealth(o, p) end)
Add("hp.low", { kind = "flag", pet = false }, function(o, p)
    return PB.GetHealth(o, p) < PB.GetHealth(Field.Opponent(o))
end)
Add("hp.high", { kind = "flag", pet = false }, function(o, p)
    return PB.GetHealth(o, p) > PB.GetHealth(Field.Opponent(o))
end)
Add("hp.diff", { kind = "number" }, function(o, p)
    return PB.GetHealth(o, p) - PB.GetHealth(Field.Opponent(o))
end)
Add("hpp.diff", { kind = "number" }, function(o, p)
    return HealthPercent(o, p) - HealthPercent(Field.Opponent(o))
end)
-- "Explode" removes 40% of the attacker's maximum health.
Add("hp.can_be_exploded", { kind = "flag" }, function(o, p)
    return p and PB.GetHealth(o, p) <= floor(MaxHealth(Field.Opponent(o)) * 0.4)
end)
checks["hp.can_explode"] = checks["hp.can_be_exploded"]

-- Stats and identity ------------------------------------------------------
Add("speed", { kind = "number" }, function(o, p) return PB.GetSpeed(o, p) end)
Add("power", { kind = "number" }, function(o, p) return PB.GetPower(o, p) end)
Add("level", { kind = "number" }, function(o, p) return PB.GetLevel(o, p) end)
Add("level.max", { kind = "flag" }, function(o, p) return p and PB.GetLevel(o, p) == 25 end)
Add("speed.fast", { kind = "flag", pet = false }, function(o)
    return PB.GetSpeed(o, PB.GetActivePet(o)) > PB.GetSpeed(Field.Opponent(o))
end)
Add("speed.slow", { kind = "flag", pet = false }, function(o)
    return PB.GetSpeed(o, PB.GetActivePet(o)) < PB.GetSpeed(Field.Opponent(o))
end)
Add("type", { kind = "choice", value = Field.Family }, function(o, p)
    return p and PB.GetPetType(o, p)
end)
Add("quality", { kind = "number", value = Field.Rarity }, function(o, p)
    return p and PB.GetBreedQuality(o, p) + 1
end)
Add("exists", { kind = "flag" }, function(_, p) return p ~= nil end)
Add("is", { kind = "flag", arg = "text" }, function(o, p, wanted)
    if not p then return false end
    if type(wanted) == "string" then wanted = tonumber(wanted:match(":(%d+)$")) or wanted end
    return Field.IsPet(o, p, wanted)
end)
Add("id", { kind = "choice" }, function(o, p) return p and PB.GetPetSpeciesID(o, p) or 0 end)
Add("active", { kind = "flag" }, function(o, p) return PB.GetActivePet(o) == p end)

-- Collection --------------------------------------------------------------
Add("collected", { kind = "flag" }, function(o, p)
    local _, speciesName = PB.GetName(o, p)
    local _, guid = PJ.FindPetIDByName(speciesName)
    return guid ~= nil
end)
-- Owned copies (1) or allowed copies (2) of the pet's species.
local function Copies(which)
    return function(o, p)
        local species = p and PB.GetPetSpeciesID(o, p)
        if not species or not select(11, PJ.GetPetInfoBySpeciesID(species)) then return 0 end
        return (select(which, PJ.GetNumCollectedInfo(species))) or 0
    end
end
Add("collected.count", { kind = "number" }, Copies(1))
Add("collected.max", { kind = "number" }, Copies(2))

-- Abilities ---------------------------------------------------------------
Add("ability.usable", { kind = "flag", arg = "ability" }, function(o, p, slot)
    return slot and PB.GetAbilityState(o, p, slot)
end)
Add("ability.duration", { kind = "number", arg = "ability" }, function(o, p, slot)
    if not slot then return math.huge end
    local _, cooldown, lockdown = PB.GetAbilityState(o, p, slot)
    return max(cooldown, lockdown)
end)

-- Damage multiplier of an ability against the opponent's active pet.
local function Modifier(o, p, slot)
    if not p or not slot then return nil end
    local family, noHints = select(7, PB.GetAbilityInfo(o, p, slot))
    if noHints then return nil end
    return PB.GetAttackModifier(family, PB.GetPetType(Field.Opponent(o)))
end
Add("ability.strong", { kind = "flag", arg = "ability" }, function(o, p, slot)
    local m = Modifier(o, p, slot)
    return m ~= nil and m > 1
end)
Add("ability.weak", { kind = "flag", arg = "ability" }, function(o, p, slot)
    local m = Modifier(o, p, slot)
    return m ~= nil and m < 1
end)
Add("ability.type", { kind = "choice", arg = "ability", value = Field.Family }, function(o, p, slot)
    if not slot then return nil end
    return (select(7, PB.GetAbilityInfo(o, p, slot)))
end)

-- Auras and weather -------------------------------------------------------
Add("aura.exists", { kind = "flag", arg = "text" }, function(o, p, wanted)
    return wanted ~= nil and Field.Aura(o, p, wanted) ~= nil
end)
Add("aura.duration", { kind = "number", arg = "text" }, function(o, p, wanted)
    if wanted == nil then return 0 end
    local holder, index = Field.Aura(o, p, wanted)
    if not index then return 0 end
    return (select(3, PB.GetAuraInfo(o, holder, index)))
end)

local function Weather(wanted)
    local id, _, duration = PB.GetAuraInfo(WEATHER, PET_BATTLE_PAD_INDEX, 1)
    if wanted == nil or not id then return false end
    local _, name = PB.GetAbilityInfoByID(id)
    return id == wanted or name == wanted, duration
end
Add("weather.exists", { kind = "flag", side = "none", pet = false, arg = "text" }, function(_, _, wanted)
    return (Weather(wanted))
end)
checks["weather"] = checks["weather.exists"]
Add("weather.duration", { kind = "number", side = "none", pet = false, arg = "text" }, function(_, _, wanted)
    local present, duration = Weather(wanted)
    return present and duration or 0
end)

-- Battle ------------------------------------------------------------------
Add("round", { kind = "number", side = "optional", pet = false }, function(o) return Engine.GetRound(o) end)
Add("played", { kind = "flag" }, function(o, p) return p and Engine.HasFought(o, p) end)
-- A trap counts as available when only the enemy's health is still too high (code 4).
Add("trap", { kind = "flag", side = "none", pet = false }, function()
    local usable, reason = PB.IsTrapAvailable()
    return usable or reason == 4
end)
