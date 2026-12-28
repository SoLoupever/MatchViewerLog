local addonName, ns = ...

-- ====================================================
-- TEAMCAGING: "uncollected" fallback when a team pet is caged or released (its GUID
-- stops resolving): species/breed are remembered while it is owned, then the slot is
-- switched so it resolves by itself when the pet is learned again (see TeamResolve).
-- Extracted from TeamStore; attaches to the same ns.Teams module.
-- ====================================================

local Teams = ns.Teams

---- Team pets caged / released ----
-- A slot stores its pet by petID (GUID). Once caged or released, that GUID no longer
-- resolves: without a fallback the slot became "empty" and, since a re-learned pet gets
-- a new GUID, it never filled again. Species/breed are remembered while the pet is
-- owned; when its GUID stops resolving, the slot moves into the existing "uncollected"
-- system (greyed icon + automatic resolution on re-learning through ResolveAllUnowned).
local function MetaStore()
    ns.DB.settings.petMeta = ns.DB.settings.petMeta or {}
    return ns.DB.settings.petMeta
end

-- Remembers species/breed of a still owned petID (fallback if caged).
local function RememberPet(petID)
    if type(petID) ~= "string" or not petID:find("^BattlePet") then return end
    local meta = MetaStore()
    local e = meta[petID]
    -- A petID's species and breed are fixed: complete meta = nothing to redo.
    if e and e.species and (e.breed or not ns.Breed.IsAvailable()) then return end
    local speciesID = C_PetJournal.GetPetInfoByPetID(petID)
    if not speciesID then return end
    local breed = ns.Breed.GetForPetID(petID)
    if e then e.species, e.breed = speciesID, breed
    else meta[petID] = { species = speciesID, breed = breed } end
end

-- Switches to "uncollected" the slots whose petID no longer resolves, using the meta.
-- abilBySlot: chosen abilities, restored on re-learning. true if changed.
local function ConvertCagedSlots(pets, unowned, abilBySlot)
    if type(pets) ~= "table" then return false end
    local meta, changed = MetaStore(), false
    for i = 1, 3 do
        local pid = pets[i]
        if type(pid) == "string" and pid:find("^BattlePet")
           and not C_PetJournal.GetPetInfoByPetID(pid) then
            local m = meta[pid]
            if m and m.species then
                local a = abilBySlot and abilBySlot[i]
                unowned[i] = { species = m.species, breed = m.breed,
                               abil = a and { a[1], a[2], a[3] } or nil }
                pets[i] = nil
                changed = true
            end
        end
    end
    return changed
end

-- Purges meta no longer referenced by any team (pet resolved or converted).
local keepSet = {}
local function PruneMeta()
    local meta, keep = MetaStore(), wipe(keepSet)
    local c = Teams.current
    for i = 1, 3 do if type(c.pets[i]) == "string" then keep[c.pets[i]] = true end end
    for _, t in pairs(ns.DB.teams) do
        if type(t.pets) == "table" then
            for i = 1, 3 do if type(t.pets[i]) == "string" then keep[t.pets[i]] = true end end
        end
    end
    for pid in pairs(meta) do if not keep[pid] then meta[pid] = nil end end
end

-- Pass over the current team + all saved teams on every journal change: remember owned
-- pets, then convert those that were just caged.
local reconciling = false
function Teams.ReconcileCaged()
    if reconciling then return end
    if not (ns.DB and ns.DB.teams) then return end
    reconciling = true
    local c = Teams.current
    for i = 1, 3 do RememberPet(c.pets[i]) end
    for _, t in pairs(ns.DB.teams) do
        if type(t.pets) == "table" then
            for i = 1, 3 do RememberPet(t.pets[i]) end
        end
    end
    local any = false
    for _, t in pairs(ns.DB.teams) do
        t.unowned = t.unowned or {}
        if ConvertCagedSlots(t.pets, t.unowned, t.abil) then any = true end
    end
    c.unowned = c.unowned or {}
    local curChanged = ConvertCagedSlots(c.pets, c.unowned, c.abil)
    PruneMeta()
    reconciling = false
    if any then ns.Fire("TEAMS_CHANGED") end
    if curChanged then ns.Fire("TEAM_LOADED") end
end
ns.RegisterWowEvent("PET_JOURNAL_LIST_UPDATE", ns.Coalesce(Teams.ReconcileCaged))
