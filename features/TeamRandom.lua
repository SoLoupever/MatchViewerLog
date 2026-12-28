local addonName, ns = ...

-- ====================================================
-- TEAMRANDOM: "random pet" slots (level ranges, breeds, picking).
-- ====================================================

local Teams = ns.Teams

-- Best owned pet for a "random by type" slot: highest level first, then highest rarity
-- at equal level (same logic as Rematch's random pick, see randomPets.lua
-- GetPetIDWeight), drawn among ties. Reads the journal without the UI filters (type,
-- search) and ignores non-battle / revoked pets. Direct call: use Teams.ResolveSlots for
-- a stable result (preview and deploy share the same draw). Level of a random slot:
-- number (exact) or text "10-18" (range).
function Teams.LevelRange(level)
    if type(level) == "number" then return level, level end
    if type(level) == "string" then
        local lo, hi = level:match("^(%d+)%-(%d+)$")
        return tonumber(lo), tonumber(hi)
    end
end

-- Typed bounds -> stored value (clamped and put in order).
function Teams.MakeLevel(a, b)
    a, b = a or b, b or a
    if not a then return nil end
    a = math.max(1, math.min(ns.MAX_PET_LEVEL, a))
    b = math.max(1, math.min(ns.MAX_PET_LEVEL, b))
    if a == b then return a end
    return math.min(a, b) .. "-" .. math.max(a, b)
end

local function ScanOfType(typeIndex, excluded, breeds, lo, hi)
    local pool, bestLevel, bestRarity = {}, 0, 0
    local num = C_PetJournal.GetNumPets() or 0
    for i = 1, num do
        local pid, _, isOwned, _, level, _, isRevoked, _, _, petType, _, _, _, _, canBattle = C_PetJournal.GetPetInfoByIndex(i)
        if isOwned and pid and canBattle and not isRevoked
            and (not excluded or not excluded[pid]) and (not typeIndex or petType == typeIndex)
            and (not lo or (level and level >= lo and level <= hi)) then
            level = lo and 0 or level or 0   -- range: any pet inside it can be picked
            local _, _, _, _, rarity = C_PetJournal.GetPetStats(pid)
            rarity = rarity or 0
            local better = level > bestLevel or (level == bestLevel and rarity > bestRarity)
            -- Breed tested last: only for useful candidates.
            if (better or (level == bestLevel and rarity == bestRarity))
                and (not breeds or breeds[ns.Breed.GetKey(pid) or ""]) then
                if better then
                    wipe(pool)
                    bestLevel, bestRarity = level, rarity
                end
                pool[#pool + 1] = pid
            end
        end
    end
    return (#pool > 0) and pool[math.random(#pool)] or nil
end

-- typeIndex nil/0 = any type. excluded = optional table {petID=true}. level = level or
-- range (nil = highest available). breeds = "S/S,P/S" (nil = all; ignored without
-- BattlePetBreedID).
function Teams.PickRandomOfType(typeIndex, excluded, level, breeds)
    if typeIndex == 0 then typeIndex = nil end
    local set = ns.Breed and ns.Breed.IsAvailable() and ns.Breed.ToSet(breeds) or nil
    return Teams.WithUnfilteredJournal(ScanOfType, typeIndex, excluded, set, Teams.LevelRange(level))
end

-- Display suffix " lvl 25 S/S, P/S".
function Teams.RandomSuffix(level, breeds)
    local s = level and (" " .. ns.L("RAND_LEVEL_SHORT"):format(level)) or ""
    if breeds then s = s .. " " .. breeds:gsub(",", ", ") end
    return s
end
