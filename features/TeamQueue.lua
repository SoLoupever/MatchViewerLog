local addonName, ns = ...

-- ====================================================
-- TEAMQUEUE: XP queue (pets to level): persistent manual queue + pets of the teams below
-- max level, and the pick for the random "XP" slot on deploy. Extracted from TeamStore;
-- attaches to the same ns.Teams module.
-- ====================================================

local Teams = ns.Teams

-- Pets (unique petIDs) below max level AND present in at least one saved team. Computed
-- live (retroactive and up to date). Sorted by ascending level, then name.
function Teams.LevelingPets()
    -- Decorate (pid, level, name) in a single pass, then sort: the API is no longer
    -- called inside the comparator (O(n) calls instead of O(n log n)).
    local seen, deco = {}, {}
    for _, t in pairs(ns.DB.teams or {}) do
        if type(t.pets) == "table" then
            for i = 1, 3 do
                local pid = t.pets[i]
                if type(pid) == "string" and pid:find("^BattlePet") and not seen[pid] then
                    seen[pid] = true
                    local _, cname, level, _, _, _, _, name = C_PetJournal.GetPetInfoByPetID(pid)
                    if level and level < ns.MAX_PET_LEVEL then
                        deco[#deco + 1] = { pid = pid, level = level, name = cname or name or "" }
                    end
                end
            end
        end
    end
    table.sort(deco, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        return a.name < b.name
    end)
    local out = {}
    for i = 1, #deco do out[i] = deco[i].pid end
    return out
end

---- Persistent XP queue (pets added by hand / imported) ----
-- Stored in ns.DB.settings.xpQueue: ordered list of petIDs.
local function QueueTable()
    ns.DB.settings.xpQueue = ns.DB.settings.xpQueue or {}
    return ns.DB.settings.xpQueue
end

function Teams.QueueHas(petID)
    if type(petID) ~= "string" then return false end
    for _, p in ipairs(QueueTable()) do if p == petID then return true end end
    return false
end

function Teams.QueueAdd(petID)
    if type(petID) ~= "string" or not petID:find("^BattlePet") then return end
    local q = QueueTable()
    for _, p in ipairs(q) do if p == petID then return end end
    q[#q + 1] = petID
    ns.Fire("TEAMS_CHANGED")
end

function Teams.QueueRemove(petID)
    local q = QueueTable()
    for i, p in ipairs(q) do
        if p == petID then table.remove(q, i); ns.Fire("TEAMS_CHANGED"); return end
    end
end

-- Batch add (e.g. Rematch leveling queue). Ignores duplicates, fires a single
-- TEAMS_CHANGED. Returns the number actually added.
function Teams.QueueImport(petIDs)
    if type(petIDs) ~= "table" then return 0 end
    local q = QueueTable()
    local have = {}
    for _, p in ipairs(q) do have[p] = true end
    local added = 0
    for _, pid in ipairs(petIDs) do
        if type(pid) == "string" and pid:find("^BattlePet") and not have[pid] then
            q[#q + 1] = pid; have[pid] = true; added = added + 1
        end
    end
    if added > 0 then ns.Fire("TEAMS_CHANGED") end
    return added
end

-- Adds to the queue all owned pets below max level (battle pets, not revoked), journal
-- filters neutralized. Returns the number actually added.
local function ScanBelowMax()
    local ids = {}
    for i = 1, C_PetJournal.GetNumPets() or 0 do
        local pid, _, isOwned, _, level, _, isRevoked, _, _, _, _, _, _, _, canBattle = C_PetJournal.GetPetInfoByIndex(i)
        if isOwned and pid and canBattle and not isRevoked and level and level < ns.MAX_PET_LEVEL then
            ids[#ids + 1] = pid
        end
    end
    return ids
end

function Teams.QueueAddAllBelowMax()
    return Teams.QueueImport(Teams.WithUnfilteredJournal(ScanBelowMax))
end

-- XP queue: pets of the manual queue + pets of the teams, all below max level,
-- deduplicated and sorted by DESCENDING level (closest to 25 first, like the "to level"
-- filter on the left) then name. This order is also used on deploy (the "XP" slot takes
-- the first unused).
function Teams.QueuePets()
    -- Same decoration as LevelingPets: level/name captured once, sort without API calls
    -- in the comparator. DESCENDING level order (closest to 25) by default, ASCENDING if
    -- the option xpPick = "lowest".
    local seen, deco = {}, {}
    local function add(pid)
        if type(pid) == "string" and pid:find("^BattlePet") and not seen[pid] then
            local _, cname, level, _, _, _, _, name = C_PetJournal.GetPetInfoByPetID(pid)
            if level and level < ns.MAX_PET_LEVEL then
                seen[pid] = true
                deco[#deco + 1] = { pid = pid, level = level, name = cname or name or "" }
            end
        end
    end
    for _, pid in ipairs(QueueTable()) do add(pid) end
    for _, pid in ipairs(Teams.LevelingPets()) do add(pid) end
    local asc = (ns.Options and ns.Options.Get("xpPick")) == "lowest"
    table.sort(deco, function(a, b)
        if a.level ~= b.level then
            if asc then return a.level < b.level else return a.level > b.level end
        end
        return a.name < b.name
    end)
    local out = {}
    for i = 1, #deco do out[i] = deco[i].pid end
    return out
end

-- Picks the pet of the random "XP" slot according to the xpPick option. Single source of
-- selection (the companion uses it through the public API, like PickRandomOfType), so
-- preview and deploy stay consistent.
--   closest25 (default)  first unused of the queue (already sorted close to 25)
--   lowest               first unused (queue sorted lowest level first)
--   closest25_rare       first unused of rare (blue) quality; otherwise empty
--   random               an unused one at random (changes on every deploy)
function Teams.PickLevelingPet(used)
    used = used or {}
    local mode = (ns.Options and ns.Options.Get("xpPick")) or "closest25"
    local cands = {}
    for _, pid in ipairs(Teams.QueuePets()) do
        if not used[pid] then cands[#cands + 1] = pid end
    end
    if #cands == 0 then return nil end
    if mode == "random" then
        return cands[math.random(#cands)]
    end
    if mode == "closest25_rare" then
        for _, pid in ipairs(cands) do
            if select(5, C_PetJournal.GetPetStats(pid)) == 4 then return pid end
        end
        return nil
    end
    return cands[1]
end
