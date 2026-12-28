local addonName, ns = ...

-- ====================================================
-- TEAMRESOLVE: finds an owned petID matching an imported species/breed (matching), and
-- automatically resolves "uncollected" slots as soon as the player gets the missing
-- species. Extracted from TeamStore; attaches to the same ns.Teams module.
-- ====================================================

local Teams = ns.Teams

-- Scans the current journal list for the best petID of the species. Respects the active
-- UI filters: will not find a species hidden by a type/search filter. If a specific
-- breed is requested AND detectable (BattlePetBreedID installed), the match is STRICT: a
-- copy of the wrong breed is not a candidate, even if it is the only one owned. Without
-- BattlePetBreedID (breed undetectable) or if the imported code requests no breed ("0"),
-- the old ranking by rarity then level is kept, for lack of better.
local function ScanForOwned(speciesID, breedStr)
    local wantBreed = breedStr and breedStr ~= "0" and ns.Breed and ns.Breed.IsAvailable()
    local best, bestScore
    local num = C_PetJournal.GetNumPets() or 0
    for i = 1, num do
        local pid, sp, isOwned, _, level = C_PetJournal.GetPetInfoByIndex(i)
        if isOwned and sp == speciesID and pid and (not wantBreed or ns.Breed.GetKey(pid) == breedStr) then
            local _, _, _, _, rarity = C_PetJournal.GetPetStats(pid)
            local score = (rarity or 0) * 100 + (level or 0)
            if not bestScore or score > bestScore then best, bestScore = pid, score end
        end
    end
    return best
end

-- Batch version of ScanForOwned: the journal is read once for all the wanted species
-- ([speciesID] = true). Same ranking, respects the active UI filters. Returns a lookup
-- function (speciesID, breedStr) -> petID.
local function IndexOwned(wanted)
    local bySpecies = {}
    local num = C_PetJournal.GetNumPets() or 0
    for i = 1, num do
        local pid, sp, isOwned, _, level = C_PetJournal.GetPetInfoByIndex(i)
        if isOwned and pid and wanted[sp] then
            local _, _, _, _, rarity = C_PetJournal.GetPetStats(pid)
            local list = bySpecies[sp] or {}
            bySpecies[sp] = list
            list[#list + 1] = { pid = pid, score = (rarity or 0) * 100 + (level or 0) }
        end
    end
    local breedKeys = {}   -- [petID] = breed (false if unknown), read once per pet
    return function(speciesID, breedStr)
        local wantBreed = breedStr and breedStr ~= "0" and ns.Breed and ns.Breed.IsAvailable()
        local best, bestScore
        for _, c in ipairs(bySpecies[speciesID] or {}) do
            if wantBreed and breedKeys[c.pid] == nil then breedKeys[c.pid] = ns.Breed.GetKey(c.pid) or false end
            if (not wantBreed or breedKeys[c.pid] == breedStr) and (not bestScore or c.score > bestScore) then
                best, bestScore = c.pid, c.score
            end
        end
        return best
    end
end

-- Species still missing in at least one team and now collected: [speciesID] = true, or
-- nil if there is nothing to look for.
local function WantedSpecies(teams)
    local wanted, checked, any = {}, {}, false
    for _, t in pairs(teams) do
        if type(t.unowned) == "table" then
            for i = 1, 3 do
                local sp = t.unowned[i] and t.unowned[i].species
                if sp and not checked[sp] then
                    checked[sp] = true
                    local collected = C_PetJournal.GetNumCollectedInfo(sp)
                    if collected and collected > 0 then wanted[sp], any = true, true end
                end
            end
        end
    end
    return any and wanted or nil
end

-- Avoids nested "unfiltered" scans: touching the filters fires PET_JOURNAL_LIST_UPDATE,
-- which could start another resolution.
local inFullScan = false

-- Runs fn(...) with the journal filters (types + search) neutralized, then restores
-- them. Direct call when no filter is active. Touching them fires
-- PET_JOURNAL_LIST_UPDATE, hence the guard against nested scans.
function Teams.WithUnfilteredJournal(fn, ...)
    if inFullScan then return fn(...) end
    local numTypes = C_PetJournal.GetNumPetTypes() or 0
    local saved, filtered = {}, ns.petSearchText and ns.petSearchText ~= ""
    for t = 1, numTypes do
        saved[t] = C_PetJournal.IsPetTypeChecked(t)
        if not saved[t] then filtered = true end
    end
    if not filtered then return fn(...) end
    inFullScan = true
    C_PetJournal.SetAllPetTypesChecked(true)
    C_PetJournal.SetSearchFilter("")
    local ok, res = pcall(fn, ...)
    C_PetJournal.SetSearchFilter(ns.petSearchText or "")
    for t = 1, numTypes do C_PetJournal.SetPetTypeFilter(t, saved[t]) end
    inFullScan = false
    if not ok then error(res, 0) end
    return res
end

-- Looks for an owned petID of the given species (and exact breed if requested and
-- detectable, see ScanForOwned). First in the current filtered list; if not found
-- although the species is collected, retries without filters. nil if the species is not
-- collected, OR if it is but not in the exact requested breed -> the caller treats that
-- as "uncollected" (same path as TeamShare.ApplyPayload). listOnly: do not touch the
-- filters. Required from a PET_JOURNAL_LIST_UPDATE handler, otherwise the event loops.
function Teams.FindOwnedPet(speciesID, breedStr, listOnly)
    if not speciesID then return nil end
    local collected = C_PetJournal.GetNumCollectedInfo(speciesID)
    if not collected or collected <= 0 then return nil end
    if listOnly then return ScanForOwned(speciesID, breedStr) end
    return ScanForOwned(speciesID, breedStr)
        or Teams.WithUnfilteredJournal(ScanForOwned, speciesID, breedStr)
end

-- Resolves an "uncollected" slot into a real pet once the player has it: it is put in
-- the slot, its imported abilities are restored, and if it is below max level it is
-- added to the XP queue.
local function ResolveTeamUnowned(t, findPet)
    if type(t.unowned) ~= "table" then return false end
    local changed = false
    for i = 1, 3 do
        local u = t.unowned[i]
        if u and u.species then
            local pid = findPet(u.species, u.breed)
            if pid then
                t.pets = t.pets or {}
                t.pets[i] = pid
                if u.abil and (u.abil[1] or u.abil[2] or u.abil[3]) then
                    t.abil = t.abil or {}
                    t.abil[i] = { u.abil[1] ~= 0 and u.abil[1] or nil,
                                  u.abil[2] ~= 0 and u.abil[2] or nil,
                                  u.abil[3] ~= 0 and u.abil[3] or nil }
                end
                t.unowned[i] = nil
                local lvl = select(3, C_PetJournal.GetPetInfoByPetID(pid))
                if lvl and lvl < ns.MAX_PET_LEVEL then Teams.QueueAdd(pid) end
                changed = true
            end
        end
    end
    return changed
end

-- Scans all teams when the roster changes (pet obtained): locked slots fill themselves
-- as soon as the pet is owned.
local resolving = false
function Teams.ResolveAllUnowned()
    if resolving then return end
    if not (ns.DB and ns.DB.teams) then return end
    local wanted = WantedSpecies(ns.DB.teams)
    if not wanted then return end
    resolving = true
    local findPet = IndexOwned(wanted)
    local curId, curChanged, any = Teams.current.sourceTeamID, false, false
    for id, t in pairs(ns.DB.teams) do
        if ResolveTeamUnowned(t, findPet) then
            any = true
            if id == curId then curChanged = true end
        end
    end
    resolving = false
    if any then ns.Fire("TEAMS_CHANGED") end
    if curChanged and ns.DB.teams[curId] then Teams.Load(ns.DB.teams[curId]) end
end

ns.RegisterWowEvent("PET_JOURNAL_LIST_UPDATE", ns.Coalesce(Teams.ResolveAllUnowned))
