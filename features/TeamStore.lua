local addonName, ns = ...

-- ====================================================
-- TEAMSTORE: saved teams (save, replace, rename, delete, import).
-- Creates ns.Teams; TeamCurrent, TeamRandom, TeamQueue, TeamTargets,
-- TeamLoadout, TeamResolve, TeamNotes and TeamCaging extend it.
-- ====================================================

local Teams = ns.RegisterModule("TeamStore", {})
ns.Teams = Teams

-- The Rematch "leveling" slot (special="leveling") duplicates the random "XP" slot
-- (random=RANDOM_XP): same intent, pick from the XP queue on deploy. Both are merged
-- into RANDOM_XP; only "ignored" stays special. Idempotent: nothing to do when there is
-- no "leveling" marker.
local function NormalizeLeveling(random, special)
    if type(special) ~= "table" then return end
    for i = 1, 3 do
        if special[i] == "leveling" then
            if type(random) == "table" and not random[i] then random[i] = ns.RANDOM_XP end
            special[i] = nil
        end
    end
end

Teams.NormalizeLeveling = NormalizeLeveling

function Teams.Save(name, category)
    local c = Teams.current
    ns.DB._teamCounter = (ns.DB._teamCounter or 0) + 1
    local id = "mvl:" .. ns.DB._teamCounter
    local cat = category or c.category or "group:none"
    -- Tamer targeted at save time: the team is associated with them (nil if no target),
    -- exactly like a xufu import with a target. Teams.FindAllByTarget brings it back
    -- when that NPC is targeted again.
    local target = Teams.CurrentTargetNpcID()
    local t = Teams.Snapshot()
    t.id, t.name, t.category, t.target = id, name, cat, target
    t.source, t.srcKey = "mvl", (name or ""):lower() .. "|user:" .. id
    ns.DB.teams[id] = t
    c.sourceTeamID, c.name, c.category = id, name, cat
    -- TEAM_SAVED before TEAMS_CHANGED: the right panel expands the target category on
    -- this signal, so the team is visible right away (instead of seeming to have
    -- "disappeared" into a collapsed category, e.g. "Uncategorized" the very first time
    -- it is used).
    ns.Fire("TEAM_SAVED", id, cat)
    ns.Fire("TEAMS_CHANGED"); ns.Fire("TEAM_LOADED")
    return id
end

function Teams.Replace()
    local c = Teams.current
    local id = c.sourceTeamID
    if not id or not ns.DB.teams[id] then return false end
    local t = ns.DB.teams[id]
    for key, value in pairs(Teams.Snapshot()) do t[key] = value end
    ns.Fire("TEAMS_CHANGED")
    return true
end

-- Renames and/or moves (changes category) a saved team.
function Teams.SetInfo(id, name, category)
    local t = id and ns.DB and ns.DB.teams[id]
    if not t then return false end
    if name and name ~= "" then t.name = name end
    if category then t.category = category end
    -- Reflected on the loaded team if it is the same one.
    if Teams.current.sourceTeamID == id then
        if name and name ~= "" then Teams.current.name = name end
        if category then Teams.current.category = category end
    end
    -- Same signal as Save: the destination category expands (see Save).
    if category then ns.Fire("TEAM_SAVED", id, category) end
    ns.Fire("TEAMS_CHANGED")
    return true
end

-- Toggles the favorite flag of a saved team (right-click menu). Virtual category
-- "group:favorites" on the display side (Categories.TeamsIn/CountTeams): not a category
-- field, this flag is the only matching write.
function Teams.ToggleFavorite(id)
    local t = id and ns.DB and ns.DB.teams[id]
    if not t then return false end
    t.favorite = (not t.favorite) or nil
    ns.Fire("TEAMS_CHANGED")
    return t.favorite and true or false
end

-- Deletes a saved team.
function Teams.Delete(id)
    if not id or not ns.DB or not ns.DB.teams[id] then return false end
    ns.DB.teams[id] = nil
    if Teams.current.sourceTeamID == id then Teams.current.sourceTeamID = nil end
    ns.Fire("TEAMS_CHANGED")
    return true
end

function Teams.CountByCategory(catID)
    local n = 0
    for _, t in pairs(ns.DB and ns.DB.teams or {}) do
        if t.category == catID then n = n + 1 end
    end
    return n
end

-- Deletes all teams of a category (a single TEAMS_CHANGED, unless silent: the caller
-- fires it).
function Teams.DeleteByCategory(catID, silent)
    if not (catID and ns.DB) then return 0 end
    local n, curID = 0, Teams.current.sourceTeamID
    for id, t in pairs(ns.DB.teams) do
        if t.category == catID then
            ns.DB.teams[id] = nil
            if id == curID then Teams.current.sourceTeamID = nil end
            n = n + 1
        end
    end
    if n > 0 and not silent then ns.Fire("TEAMS_CHANGED") end
    return n
end

-- Creates a saved team from explicit data (import). silent: does not fire TEAMS_CHANGED
-- (batch import, e.g. a whole category, which fires a single signal at the end instead
-- of one per team).
function Teams.CreateStored(data, silent)
    if not ns.DB then return nil end
    ns.DB._teamCounter = (ns.DB._teamCounter or 0) + 1
    local id = "mvl:" .. ns.DB._teamCounter
    data.random = data.random or {}
    data.special = data.special or {}
    NormalizeLeveling(data.random, data.special)
    ns.DB.teams[id] = {
        id = id, name = data.name or "?",
        pets = data.pets or {}, abil = data.abil or {}, random = data.random, special = data.special,
        randomLevel = data.randomLevel, randomBreed = data.randomBreed, unowned = data.unowned or {},
        category = data.category or "group:none",
        target = (data.targets and data.targets[1]) or data.target or nil,
        targets = data.targets or nil,
        source = "import", srcKey = (data.name or ""):lower() .. "|import:" .. id,
    }
    if not silent then ns.Fire("TEAMS_CHANGED") end
    return id
end
