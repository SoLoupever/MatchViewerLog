local addonName, ns = ...

-- ====================================================
-- REMATCH: fetches groups/teams from Rematch by READING its SavedVariables (globals
-- loaded by the addon when it is enabled). Deduplicated by key (name + pets). AUTOMATIC
-- import at login: no command required. Writes to MatchViewerLogDB through MVL's public
-- API (no access to MatchViewerLog internals). Nothing without the player's consent.
-- ====================================================

local MVL = ns.MVL
local Import = ns.RegisterModule("Import", {})

local SOURCES = { "Rematch" }

local function TeamKey(name, pets)
    local ids = {}
    for _, p in ipairs(pets or {}) do ids[#ids + 1] = tostring(p) end
    table.sort(ids)
    return (name or ""):lower() .. "|" .. table.concat(ids, ",")
end

local function Count(t)
    local n = 0
    if type(t) == "table" then for _ in pairs(t) do n = n + 1 end end
    return n
end

-- Decodes a Rematch tag (see Rematch/process/petTags.lua) into 3 abilityIDs. Format: 3
-- base32 digits (choice 0/1/2 per tier) + breed + speciesID, e.g. "22201A5" -> tiers
-- 2/2/2, breed 0, speciesID base32 "1A5". Choice 1 = list[tier], choice 2 = list[tier+3]
-- (same convention as Deploy.lua). Returns nil if the tag is missing, special
-- (ZL/ZI/ZR...) or too short.
local function DecodeTagAbilities(tag)
    if type(tag) ~= "string" or #tag < 5 or tag:sub(1, 1) == "Z" then return nil end
    local speciesID = tonumber(tag:sub(5, -1), 32)
    if not speciesID then return nil end
    local list = C_PetJournal.GetPetAbilityList(speciesID)
    if type(list) ~= "table" then return nil end
    local out
    for tier = 1, 3 do
        local choice = tonumber(tag:sub(tier, tier), 32)
        local id = (choice == 1 and list[tier]) or (choice == 2 and list[tier + 3]) or nil
        if id then out = out or {}; out[tier] = id end
    end
    return out
end

-- Builds abil[slot] for the 3 slots from the t.tags of Rematch. Returns nil if no tier
-- could be decoded (no silent loss: Teams.Load() then falls back to its own default).
local function DecodeAbilFromTags(tags)
    if type(tags) ~= "table" then return nil end
    local abil
    for slot = 1, 3 do
        local a = DecodeTagAbilities(tags[slot])
        if a then abil = abil or {}; abil[slot] = a end
    end
    return abil
end

local function ImportSource(prefix, log)
    local teams  = _G[prefix .. "5SavedTeams"]
    local groups = _G[prefix .. "5SavedGroups"]
    local sett   = _G[prefix .. "5Settings"]
    if type(teams) ~= "table" then return 0, 0 end

    local db = MVL.GetDB()
    db.categories = db.categories or {}
    db.categories.list = db.categories.list or {}
    db.teams = db.teams or {}

    -- Categories from the groups (GroupOrder order if available). "group:none" INCLUDED:
    -- on the Rematch side it is not a mere sentinel but a real group (savedGroups.lua
    -- always creates it with a name and a list of teams), which the user can rename /
    -- change the icon of like any other. Rematch always shows it in its own group tree,
    -- so we do the same, otherwise its teams become invisible in MVL (category never
    -- created).
    local haveCat = {}
    for _, c in ipairs(db.categories.list) do haveCat[c.id] = true end
    local addedCats = 0
    local function AddCat(gid)
        if not gid or haveCat[gid] then return end
        local g = groups and groups[gid]
        table.insert(db.categories.list, {
            id = gid, name = (g and g.name) or gid, color = g and g.color or nil,
        })
        haveCat[gid] = true
        addedCats = addedCats + 1
    end
    if type(sett) == "table" and type(sett.GroupOrder) == "table" then
        for _, gid in ipairs(sett.GroupOrder) do AddCat(gid) end
    end
    if type(groups) == "table" then for gid in pairs(groups) do AddCat(gid) end end

    -- Teams (deduplicated by key). keyToID is also used to fill in missing abilities on
    -- already imported teams (see below).
    local keyToID = {}
    for id, t in pairs(db.teams) do if t.srcKey then keyToID[t.srcKey] = id end end
    local seen, named, added, backfilled = 0, 0, 0, 0
    -- Notes of already imported teams: only once, so that a note deleted by the player
    -- is not restored.
    local fillNotes = not db.settings.rematchNotes
    for _, t in pairs(teams) do
        seen = seen + 1
        if type(t) == "table" and t.name then
            named = named + 1
            local key = TeamKey(t.name, t.pets)
            local existingID = keyToID[key]
            local notes = ns.SplitNotes(t.notes)
            local existing = fillNotes and existingID and db.teams[existingID]
            if existing and not existing.notes then existing.notes = notes end

            if not existingID then
                db._teamCounter = (db._teamCounter or 0) + 1
                local id = "mvl:" .. db._teamCounter
                local pref = t.preferences

                -- pets[slot] is not always a real petID (see
                -- Rematch/savedvars/savedTeams.lua): "random:N" (random), 0 (leveling)
                -- or "ignored" (ignored slot). These cases are moved out of pets into
                -- dedicated tables so the display tells them apart from a really empty
                -- slot instead of trying a C_PetJournal.GetPetInfoByPetID() that is
                -- bound to fail. The Rematch leveling slot (0) is merged into the random
                -- "XP" slot.
                local pets = t.pets and CopyTable(t.pets) or {}
                local random, special
                for slot = 1, 3 do
                    local v = pets[slot]
                    if type(v) == "string" then
                        local rt = v:match("^random:(%d+)")
                        if rt then
                            random = random or {}
                            random[slot] = tonumber(rt)
                            pets[slot] = false
                        elseif v == "ignored" then
                            special = special or {}
                            special[slot] = "ignored"
                            pets[slot] = false
                        end
                    elseif v == 0 then
                        random = random or {}
                        random[slot] = MVL.RANDOM_XP
                        pets[slot] = false
                    end
                end

                db.teams[id] = {
                    id       = id,
                    name     = t.name,
                    pets     = pets,
                    random   = random,
                    special  = special,
                    abil     = DecodeAbilFromTags(t.tags),
                    notes    = notes,
                    category = t.groupID or "group:none",
                    target   = t.targets and t.targets[1] or nil,
                    targets  = t.targets and CopyTable(t.targets) or nil,
                    xp       = (pref and pref.minXP and pref.minXP > 0) and true or false,
                    favorite = t.favorite and true or false,
                    source   = prefix,
                    srcKey   = key,
                }
                keyToID[key] = id
                added = added + 1
            elseif not db.teams[existingID].abil then
                -- Team imported before this fix: abilities are recovered from the
                -- Rematch tags without touching anything else (never overwrite a choice
                -- already made by the user).
                local abil = DecodeAbilFromTags(t.tags)
                if abil then
                    db.teams[existingID].abil = abil
                    backfilled = backfilled + 1
                end
            end
        end
    end

    db.settings.rematchNotes = true

    if log then
        print(string.format("  %s : vus=%d nommes=%d ajoutes=%d rattrapes=%d cats=%d",
            prefix, seen, named, added, backfilled, addedCats))
    end
    return addedCats, added
end

-- Migration: teams imported BEFORE random slots were supported still have "random:N"
-- stuck in pets (and no random field). They are fixed once and for all. Idempotent
-- (nothing to do when there is no "random:" left).
local function MigrateRandomSlots(db)
    for _, t in pairs(db.teams or {}) do
        if type(t.pets) == "table" then
            for slot = 1, 3 do
                local v = t.pets[slot]
                if type(v) == "string" then
                    local rt = v:match("^random:(%d+)")
                    if rt then
                        t.random = t.random or {}
                        t.random[slot] = tonumber(rt)
                        t.pets[slot] = false
                    end
                end
            end
        end
    end
end

-- Migration: same principle as above for teams imported BEFORE leveling/ignored slots
-- were supported (0 or "ignored" stuck in pets). Rematch leveling (0) is merged into the
-- random "XP" slot; only "ignored" stays special. Does not need the Rematch source.
-- Idempotent.
local function MigrateSpecialSlots(db)
    for _, t in pairs(db.teams or {}) do
        if type(t.pets) == "table" then
            for slot = 1, 3 do
                local v = t.pets[slot]
                if v == 0 then
                    t.random = t.random or {}
                    t.random[slot] = MVL.RANDOM_XP
                    t.pets[slot] = false
                elseif v == "ignored" then
                    t.special = t.special or {}
                    t.special[slot] = "ignored"
                    t.pets[slot] = false
                end
            end
        end
    end
end

-- Number of distinct Rematch teams (same key as the import).
function Import.Count()
    local seen, n = {}, 0
    for _, prefix in ipairs(SOURCES) do
        local teams = _G[prefix .. "5SavedTeams"]
        if type(teams) == "table" then
            for _, t in pairs(teams) do
                if type(t) == "table" and t.name then
                    local key = TeamKey(t.name, t.pets)
                    if not seen[key] then seen[key] = true; n = n + 1 end
                end
            end
        end
    end
    return n
end

function Import.SetChoice(choice)
    MVL.GetDB().settings.rematchImport = choice
end

-- "yes" / "no" / nil (not asked yet).
function Import.Choice()
    local db = MVL.GetDB()
    if not db.settings.rematchImport then
        -- Import already done before the popup: implicit consent.
        for _, t in pairs(db.teams or {}) do
            if t.source == "Rematch" then Import.SetChoice("yes"); break end
        end
    end
    return db.settings.rematchImport
end

function Import.Blocked()
    local choice = Import.Choice()
    return choice == "no" or (not choice and Import.Count() > 0)
end

function Import.Run(verbose)
    local db = MVL.GetDB()
    db.categories = db.categories or {}
    db.teams = db.teams or {}
    MigrateRandomSlots(db)
    MigrateSpecialSlots(db)

    -- If a source is loaded, the category list is rebuilt from scratch (no more stray
    -- defaults mixed with the real ones). Without a source, keep what is already
    -- imported (erase nothing).
    local anySource = false
    for _, p in ipairs(SOURCES) do
        if type(_G[p .. "5SavedTeams"]) == "table" then anySource = true end
    end
    if anySource then
        -- Keep the categories created by the user (id "mvl:cat:...").
        local kept = {}
        for _, c in ipairs(db.categories.list or {}) do
            if type(c.id) == "string" and c.id:find("^mvl:cat:") then kept[#kept + 1] = c end
        end
        db.categories.list = kept
        Import.SetChoice("yes")
    end

    local totalC, totalT = 0, 0
    for _, prefix in ipairs(SOURCES) do
        local c, t = ImportSource(prefix, verbose)
        totalC, totalT = totalC + c, totalT + t
    end

    -- XP leveling queue: <prefix>5Settings.LevelingQueue = list of { petID, petTag,
    -- added, preferred }. Only the petIDs are kept.
    local qids = {}
    for _, prefix in ipairs(SOURCES) do
        local sett = _G[prefix .. "5Settings"]
        local lq = type(sett) == "table" and sett.LevelingQueue
        if type(lq) == "table" then
            for _, e in ipairs(lq) do
                local pid = (type(e) == "table" and e.petID) or (type(e) == "string" and e) or nil
                if pid then qids[#qids + 1] = pid end
            end
        end
    end
    local totalQ = MVL.QueueImport(qids)

    -- Still empty (never had a source, never imported): default categories.
    if not db.categories.list or #db.categories.list == 0 then
        db.categories.list = MVL.GetDefaultCategories()
    end

    -- "group:favorites" is guaranteed by MVL from DB_READY on (Categories.lua, default
    -- seed): no need to insert it by hand here anymore.

    -- Safety net: makes sure the categories referenced by imported teams (including
    -- "group:none") exist in the list, otherwise they would stay invisible in the Teams
    -- panel.
    MVL.EnsureCategoriesIntegrity()

    ns.Fire("CATS_CHANGED")
    ns.Fire("TEAMS_CHANGED")

    if verbose then
        local any = false
        for _, p in ipairs(SOURCES) do if type(_G[p .. "5SavedTeams"]) == "table" then any = true end end
        print("|cff4da6ffMatchViewerLog|r " ..
            (any and string.format(ns.L("IMPORT_DONE"), totalT, totalC) or ns.L("IMPORT_NO_SOURCE")))
        if any then print("|cff4da6ffMatchViewerLog|r " .. string.format(ns.L("IMPORT_QUEUE_DONE"), totalQ)) end
    end
    return totalC, totalT
end

function Import.Diagnose()
    local db = MVL.GetDB()
    print("|cff4da6ffMatchViewerLog|r diagnostic import :")
    for _, prefix in ipairs(SOURCES) do
        local t = _G[prefix .. "5SavedTeams"]
        local g = _G[prefix .. "5SavedGroups"]
        local s = _G[prefix .. "5Settings"]
        local order = (type(s) == "table") and s.GroupOrder or nil
        print(string.format("  %s : teams=%s(%d)  groups=%s(%d)  GroupOrder=%s(%d)",
            prefix, type(t), Count(t), type(g), Count(g), type(order), Count(order)))
    end
    print(string.format("  MatchViewerLogDB : teams=%d  categories=%d",
        Count(db.teams), Count(db.categories and db.categories.list)))
end

-- Exposed triggers (slash /mvl import, etc.).
ns.API.ImportRematch = Import.Run
ns.API.Diagnose      = Import.Diagnose

---- AUTOMATIC import ----
local ran = false
local function AutoRun()
    if ran or Import.Choice() ~= "yes" then return end
    local any = false
    for _, p in ipairs(SOURCES) do if type(_G[p .. "5SavedTeams"]) == "table" then any = true end end
    if not any then return end   -- no active source: we will retry later
    ran = true
    Import.Run(false)
end

ns.RegisterWowEvent("PLAYER_LOGIN", function() C_Timer.After(1, AutoRun) end)
ns.On("MVL_FRAME_READY", AutoRun)

-- Fixes already imported teams even if no source is loaded this session ("random:N", 0
-- or "ignored" slots stuck in pets). PLAYER_LOGIN: DB_READY has already fired when the
-- Converter loads.
ns.RegisterWowEvent("PLAYER_LOGIN", function()
    local db = MVL.GetDB()
    if db and db.teams then
        MigrateRandomSlots(db)
        MigrateSpecialSlots(db)
        ns.Fire("TEAMS_CHANGED")
    end
end)
