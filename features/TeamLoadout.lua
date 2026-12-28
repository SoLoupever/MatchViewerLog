local addonName, ns = ...

-- ====================================================
-- TEAMLOADOUT: syncs the Blizzard battle loadout with the setup edited in the center.
-- Extracted from TeamStore; attaches to the same ns.Teams module.
-- ====================================================

local Teams = ns.Teams

---- Sync of the Blizzard battle loadout with the displayed setup ----
-- The CONCRETE pets of the current team are placed in the battle slots (out of combat /
-- out of battle), so a pet change goes into battle right away without saving. Random
-- slots are left to deployment (companion). Pending: an edit happened while the loadout
-- API was locked (pet battle or world combat). It is applied again on exit.
local pendingSync = false

local function IsPetID(v) return type(v) == "string" and v:find("^BattlePet") ~= nil end

-- Effective pet per slot: fixed ones first (marked "used"), then random slots (XP /
-- type) resolved without duplicates. The result is memoized for the current team
-- (pets/random/special signature): editing an ability does not reroll a random, and
-- MSVL/MVL deploy the same result. Reset on team load, on teams/queue change and at the
-- end of a battle (levels changed).
local resolved
function Teams.ResetResolved() resolved = nil end

function Teams.ResolveSlots(src)
    local c = Teams.current
    src = src or c
    local random, special, pets = src.random or {}, src.special or {}, src.pets or {}
    local levels = src.randomLevel or {}
    local breeds = src.randomBreed or {}
    local sig
    if src == c then
        local p = {}
        for i = 1, 3 do p[i] = tostring(pets[i]) .. "|" .. tostring(random[i]) .. "|" .. tostring(levels[i]) .. "|" .. tostring(breeds[i]) .. "|" .. tostring(special[i]) end
        sig = table.concat(p, ";")
        if resolved and resolved.sig == sig then
            local valid = true
            for i = 1, 3 do
                local pid = resolved.out[i]
                if pid and not C_PetJournal.GetPetInfoByPetID(pid) then valid = false; break end
            end
            if valid then return resolved.out end
        end
    end
    local out, used = {}, {}
    for i = 1, 3 do
        if not random[i] and special[i] ~= "leveling" and IsPetID(pets[i]) then
            out[i] = pets[i]; used[pets[i]] = true
        end
    end
    for i = 1, 3 do
        if not out[i] then
            local pid
            if random[i] == ns.RANDOM_XP or special[i] == "leveling" then
                pid = Teams.PickLevelingPet(used)
            elseif random[i] then
                pid = Teams.PickRandomOfType(random[i], used, levels[i], breeds[i])
            end
            if pid then out[i] = pid; used[pid] = true end
        end
    end
    if sig then resolved = { sig = sig, out = out } end
    return out
end

ns.On("TEAMS_CHANGED", Teams.ResetResolved)
ns.RegisterWowEvent("PET_BATTLE_CLOSE", Teams.ResetResolved)

-- Actually writes the setup into the battle slots (random slots included). If the game
-- state forbids it (combat), it is remembered to retry when combat ends: without this, a
-- setup changed during combat was never applied and the old loadout came back in the
-- next fight.
function Teams.ApplyLoadout()
    if C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle() then pendingSync = true; return end
    if InCombatLockdown() then pendingSync = true; return end
    if C_PetJournal.IsJournalUnlocked and not C_PetJournal.IsJournalUnlocked() then pendingSync = true; return end
    pendingSync = false
    local c = Teams.current
    local slots = Teams.ResolveSlots()
    for slot = 1, 3 do
        local petID = slots[slot]
        if petID then
            local cur = C_PetJournal.GetPetLoadOutInfo(slot)
            if cur ~= petID then pcall(C_PetJournal.SetPetLoadOutInfo, slot, petID) end
            local a = c.abil[slot]
            if type(a) == "table" then
                for tier = 1, 3 do
                    if a[tier] then pcall(C_PetJournal.SetAbility, slot, tier, a[tier]) end
                end
            end
        end
    end
end

-- Sync from editing (TEAM_LOADED): only while the window is open (active editing).
-- Coalesces close edits (ability change, slot cycling) into a single loadout write
-- instead of one per event.
local syncPending = false
local function DoSync()
    syncPending = false
    if _G.MatchViewerLogFrame and MatchViewerLogFrame:IsShown() then Teams.ApplyLoadout() end
end
function Teams.SyncLoadout()
    if not (_G.MatchViewerLogFrame and MatchViewerLogFrame:IsShown()) then return end
    if syncPending then return end
    syncPending = true
    C_Timer.After(0.2, DoSync)
end

ns.On("TEAM_LOADED", Teams.SyncLoadout)
-- End of a pet battle / leaving world combat: if an edit was made meanwhile, apply it at
-- last (short delay after PET_BATTLE_CLOSE, the "in battle" state can linger a moment).
ns.RegisterWowEvent("PET_BATTLE_CLOSE", function()
    if pendingSync then C_Timer.After(0.1, Teams.ApplyLoadout) end
end)
ns.RegisterWowEvent("PLAYER_REGEN_ENABLED", function()
    if pendingSync then Teams.ApplyLoadout() end
end)
