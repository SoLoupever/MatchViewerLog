local addonName, ns = ...

-- ====================================================
-- DEPLOY: actually equips the battle team: places the team's 3 pets in the battle slots
-- and sets their abilities to the ones named by the script. Without this, `use(Name:ID)`
-- does not find the ability (it is not in the 3 active slots) and the script falls
-- through to change(). Only possible out of combat.
-- ====================================================

local Deploy = ns.RegisterModule("Deploy", {})
ns.Deploy = Deploy

-- Ability IDs referenced by use()/ability() in a piece of code.
local function AbilityIDsInCode(code)
    local ids = {}
    for cmd, arg in code:gmatch("(%a+)%s*%(([^)]*)%)") do
        if cmd == "use" or cmd == "ability" then
            local id = arg:match(":(%d+)") or arg:match("^%s*(%d+)%s*$")
            if id then ids[tonumber(id)] = true end
        end
    end
    return ids
end

local function InBattle()
    return C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle()
end

-- Value of a random slot that "picks from the XP queue" (MVL side: ns.RANDOM_XP).
local RANDOM_XP = "xp"

-- Random slot by type: delegated to MVL (ns.MVL.PickRandomPetOfType), the single source
-- of selection (level, then rarity). The logic is not duplicated here, which guarantees
-- that what gets deployed matches what the center panel preview (MVL side) showed.
-- typeIndex 0 or nil = any type (Rematch import "random:0").
local function RandomOwnedOfType(typeIndex, used, level, breeds)
    return ns.MVL.PickRandomPetOfType(typeIndex, used, level, breeds)
end

-- Random "XP" slot: delegated to MVL (ns.MVL.PickLevelingPet), which applies the pick
-- option (closest to 25 / rare / random / lowest level). Falls back to the old behavior
-- (first unused) if MVL does not expose the function yet (compatibility with an older
-- MVL).
local function RandomXPPet(used)
    if ns.MVL.PickLevelingPet then return ns.MVL.PickLevelingPet(used) end
    local pets = ns.MVL.GetLevelingQueuePets and ns.MVL.GetLevelingQueuePets() or nil
    if type(pets) ~= "table" then return nil end
    for _, pid in ipairs(pets) do
        if type(pid) == "string" and pid:find("^BattlePet") and not used[pid] then
            return pid
        end
    end
    return nil
end

-- Deploys team teamID. Returns true, or false + reason.
function Deploy.Team(teamID)
    if InBattle() then return false, "battle" end
    if InCombatLockdown() then return false, "combat" end
    local team = ns.MVL.GetTeam(teamID)
    if not team or type(team.pets) ~= "table" then return false, "noteam" end

    -- If the deployed team is the one being EDITED in the center, its current setup
    -- (pets/random/abilities) is used instead of the saved one, so a pet change is taken
    -- into account without saving.
    local cur = ns.MVL.GetCurrentTeam()
    local useCurrent = cur and cur.sourceTeamID == teamID
    local pets    = (useCurrent and cur.pets)    or team.pets
    local random  = (useCurrent and cur.random)  or team.random
    local special = (useCurrent and cur.special) or team.special
    local levels  = (useCurrent and cur.randomLevel) or team.randomLevel
    local breeds  = (useCurrent and cur.randomBreed) or team.randomBreed
    local abil    = (useCurrent and cur.abil)    or team.abil

    -- 1) Place the pets (random slot -> pet of the type / from the XP queue). A Rematch
    -- "leveling" slot (special="leveling") has no usable petID and no random value:
    -- without this the old pet of the Blizzard loadout (possibly level 25) would stay
    -- instead of picking a pet to level, against the slot's intent. It is treated as a
    -- random "xp".
    local placed, used = {}, {}
    if ns.MVL.ResolveSlots and useCurrent then
        -- Same (memoized) resolution as the MVL loadout: fixed pets first, no
        -- duplicates.
        placed = ns.MVL.ResolveSlots()
        for slot = 1, 3 do
            local petID = placed[slot]
            if petID then
                local ok, err = pcall(C_PetJournal.SetPetLoadOutInfo, slot, petID)
                ns.Debug("deploy", slot, petID, ok, err, "->", (C_PetJournal.GetPetLoadOutInfo(slot)))
            else
                ns.Debug("deploy", slot, "aucun pet (random=" .. tostring(random and random[slot]) .. ")")
            end
        end
    else
    for slot = 1, 3 do
        local petID = pets[slot]
        if random and random[slot] then
            if random[slot] == RANDOM_XP then
                petID = RandomXPPet(used)
            else
                petID = RandomOwnedOfType(random[slot], used, levels and levels[slot], breeds and breeds[slot])
            end
        elseif special and special[slot] == "leveling" then
            petID = RandomXPPet(used)
        end
        if type(petID) == "string" and petID:find("^BattlePet") then
            used[petID] = true
            placed[slot] = petID
            pcall(C_PetJournal.SetPetLoadOutInfo, slot, petID)
        end
    end
    end

    -- 2a) Explicit abilities of the team/editor (what the center shows).
    for slot = 1, 3 do
        local petID = placed[slot]
        local a = abil and abil[slot]
        if type(petID) == "string" and petID:find("^BattlePet") and type(a) == "table" then
            for tier = 1, 3 do
                if a[tier] then pcall(C_PetJournal.SetAbility, slot, tier, a[tier]) end
            end
        end
    end

    -- 2b) Abilities named by the script: they win when the pet has them (keeps the
    -- script working).
    if ns.Scripts.Has(teamID) then
        local want = AbilityIDsInCode(ns.Scripts.GetCode(teamID))
        for slot = 1, 3 do
            local petID = placed[slot]
            if type(petID) == "string" and petID:find("^BattlePet") then
                local speciesID = C_PetJournal.GetPetInfoByPetID(petID)
                local list = speciesID and C_PetJournal.GetPetAbilityList(speciesID)
                if type(list) == "table" then
                    for idx, aid in ipairs(list) do
                        if want[aid] then
                            local tier = ((idx - 1) % 3) + 1   -- 1..6 -> tiers 1..3
                            pcall(C_PetJournal.SetAbility, slot, tier, aid)
                        end
                    end
                end
            end
        end
    end
    return true
end

-- Deploys the team currently loaded in MVL.
function Deploy.Current(verbose)
    local cur = ns.MVL.GetCurrentTeam()
    local id  = cur and cur.sourceTeamID
    if not id then
        if verbose then print("|cffa060ffMatchScriptViewerLog|r " .. ns.L("DEPLOY_NO_TEAM")) end
        return false
    end
    local ok, why = Deploy.Team(id)
    if verbose then
        if ok then print("|cffa060ffMatchScriptViewerLog|r " .. ns.L("DEPLOY_DONE"):format(cur.name or id))
        elseif why == "battle" or why == "combat" then print("|cffa060ffMSVL|r " .. ns.L("DEPLOY_IN_COMBAT"))
        else print("|cffa060ffMSVL|r " .. ns.L("DEPLOY_FAILED")) end
    end
    return ok
end

-- Auto-deploy: when a scripted team is loaded while the MVL window is open (so a
-- deliberate action) and out of combat.
ns.On("TEAM_LOADED", function()
    if ns.DB and ns.DB.settings and ns.DB.settings.autoDeploy == false then return end
    if InBattle() then return end
    if not (_G.MatchViewerLogFrame and MatchViewerLogFrame:IsShown()) then return end
    local cur = ns.MVL.GetCurrentTeam()
    local id  = cur and cur.sourceTeamID
    if id and ns.Scripts.Has(id) then Deploy.Team(id) end
end)
