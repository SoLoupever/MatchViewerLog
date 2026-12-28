local addonName, ns = ...

-- ====================================================
-- CATEGORIES: data of the team categories. Each category: { id, name, color(hex) }.
-- Default names are localized; the user can create/rename them, and the (Rematch) import
-- adds some. The team count becomes real once TeamStore (next phase) exists; 0 for now.
-- ====================================================

local Cats = ns.RegisterModule("Categories", {})
ns.Cats = Cats

-- Default categories (seeded only once if the database is empty).
local function DefaultCategories()
    return {
        { id = "group:favorites", name = ns.L("CAT_FAVORITES"), color = "ffd200" },
        { id = "group:none", name = ns.L("CAT_NONE"), color = "9d9d9d" },
        { id = "leveling",name = ns.L("CAT_LEVELING"),    color = "40e0d0" },
        { id = "wq",       name = ns.L("CAT_WORLDQUESTS"), color = "40e040" },
        { id = "tournament",name = ns.L("CAT_TOURNAMENT"), color = "ff8040" },
        { id = "dungeons", name = ns.L("CAT_DUNGEONS"),    color = "ff6060" },
    }
end

local function EnsureSeed()
    local db = ns.DB.categories
    if not db.list or #db.list == 0 then
        db.list = DefaultCategories()
    end
    return db.list
end

function Cats.List()
    return EnsureSeed()
end

-- Guarantees the reserved categories, and that every category referenced by a team
-- exists in the list. Otherwise a team pointing to a missing category (typically
-- "group:none" after an import where the list was rebuilt without it) is never drawn by
-- the Teams panel (it only walks the categories of the list) and becomes invisible.
-- Idempotent, touches neither favorites nor user categories.
function Cats.EnsureIntegrity()
    local db = ns.DB and ns.DB.categories
    local teams = ns.DB and ns.DB.teams
    if not db or not teams then return end
    local added = not db.list or #db.list == 0
    EnsureSeed()
    local have = {}
    for _, c in ipairs(db.list) do have[c.id] = true end
    -- Favorites and Uncategorized: always present, at the top.
    for i, def in ipairs(DefaultCategories()) do
        if i <= 2 and not have[def.id] then
            table.insert(db.list, i, def)
            have[def.id] = true
            added = true
        end
    end
    for _, t in pairs(teams) do
        local cid = t.category
        if cid and not have[cid] then
            table.insert(db.list, { id = cid, name = cid, color = "9d9d9d" })
            have[cid] = true
            added = true
        end
    end
    if added then ns.Fire("CATS_CHANGED") end
end

-- Repairs the list as soon as the database opens (even without an active import source)
-- AND on every team change: a manual save (TeamDialog) may reference a category
-- (typically "group:none") missing from the list as long as no other team pointed to it;
-- without this watcher it stayed invisible until the next /reload.
ns.On("DB_READY", Cats.EnsureIntegrity)
ns.On("TEAMS_CHANGED", Cats.EnsureIntegrity)

-- Exposes the defaults for the import fallback (when there is no source).
function Cats.Defaults()
    return DefaultCategories()
end

-- Creates a user category (id "mvl:cat:N", preserved by the import). Returns the created
-- id (used by category import, TeamShare).
function Cats.Create(name, color)
    local db = ns.DB.categories
    db.list = db.list or {}
    db._catCounter = (db._catCounter or 0) + 1
    local id = "mvl:cat:" .. db._catCounter
    table.insert(db.list, { id = id, name = name, color = color or "ffd200" })
    ns.Fire("CATS_CHANGED")
    return id
end

function Cats.GetByID(id)
    for _, c in ipairs(ns.DB.categories.list or {}) do
        if c.id == id then return c end
    end
end

-- Favorites and Uncategorized: reserved (name localized on display, cannot be renamed or
-- deleted).
local DEFAULT_NAME_KEY = { ["group:favorites"] = "CAT_FAVORITES", ["group:none"] = "CAT_NONE" }

function Cats.IsNameLocked(id)
    return DEFAULT_NAME_KEY[id] ~= nil
end

function Cats.IsDeletable(id)
    return DEFAULT_NAME_KEY[id] == nil
end

-- Displayed name: localized for reserved categories, stored name otherwise.
function Cats.DisplayName(c)
    if not c then return ns.L("CAT_NONE") end
    local key = DEFAULT_NAME_KEY[c.id]
    return key and ns.L(key) or c.name or "?"
end

function Cats.Update(id, name, color)
    local c = Cats.GetByID(id)
    if not c then return end
    if name and name ~= "" and not DEFAULT_NAME_KEY[id] then c.name = name end
    if color then c.color = color end
    ns.Fire("CATS_CHANGED")
end

-- Deletes a category. Its teams go back to "uncategorized" (group:none), unless
-- withTeams: then they are deleted with it.
function Cats.Delete(id, withTeams)
    if not Cats.IsDeletable(id) then return end
    local list = ns.DB.categories.list
    if not list then return end
    local idx
    for i, c in ipairs(list) do if c.id == id then idx = i break end end
    if not idx then return end
    table.remove(list, idx)
    if withTeams and ns.Teams then
        ns.Teams.DeleteByCategory(id, true)
    else
        for _, t in pairs(ns.DB.teams or {}) do
            if t.category == id then t.category = "group:none" end
        end
    end
    ns.Fire("CATS_CHANGED"); ns.Fire("TEAMS_CHANGED")
end

-- Moves category dragId just before targetId (reordering). targetId nil = move to the
-- end of the list.
function Cats.MoveBefore(dragId, targetId)
    local list = ns.DB.categories.list
    if not list or dragId == targetId then return end
    local di
    for i, c in ipairs(list) do
        if c.id == dragId then di = i break end
    end
    if not di then return end
    local moved = table.remove(list, di)
    -- recompute the target index after removal
    local ti
    for i, c in ipairs(list) do if c.id == targetId then ti = i break end end
    table.insert(list, ti or (#list + 1), moved)
    ns.Fire("CATS_CHANGED")
end

-- Teams of a category (favorites = teams flagged favorite). Sorted by manual order
-- (t.order, set by drag and drop), then by name.
function Cats.TeamsIn(catID)
    local out = {}
    local teams = ns.DB.teams or {}
    for _, t in pairs(teams) do
        if catID == "group:favorites" then
            if t.favorite then out[#out + 1] = t end
        elseif t.category == catID then
            out[#out + 1] = t
        end
    end
    table.sort(out, function(a, b)
        local ao, bo = a.order, b.order
        if ao and bo and ao ~= bo then return ao < bo end
        if ao and not bo then return true end
        if bo and not ao then return false end
        return (a.name or "") < (b.name or "")
    end)
    return out
end

-- Moves team dragID just before targetID, within its category. targetID nil = end of
-- category. Reassigns t.order to the whole category for a stable order. Ignored if the
-- target is in another category.
function Cats.MoveTeamBefore(dragID, targetID)
    local teams = ns.DB.teams or {}
    local drag = teams[dragID]
    if not drag or dragID == targetID then return end
    local target = targetID and teams[targetID]
    if targetID and (not target or target.category ~= drag.category) then return end
    local list = Cats.TeamsIn(drag.category)
    for i, t in ipairs(list) do if t.id == dragID then table.remove(list, i) break end end
    local ti
    if targetID then
        for i, t in ipairs(list) do if t.id == targetID then ti = i break end end
    end
    table.insert(list, ti or (#list + 1), drag)
    for i, t in ipairs(list) do t.order = i end
    ns.Fire("TEAMS_CHANGED")
end

-- Number of teams in a category. "group:favorites" is virtual: we count the teams
-- flagged favorite.
function Cats.CountTeams(catID)
    local teams = ns.DB.teams
    if not teams then return 0 end
    local n = 0
    for _, t in pairs(teams) do
        if catID == "group:favorites" then
            if t.favorite then n = n + 1 end
        elseif t.category == catID then
            n = n + 1
        end
    end
    return n
end
