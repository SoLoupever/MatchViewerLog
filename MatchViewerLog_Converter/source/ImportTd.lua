local addonName, ns = ...

-- ====================================================
-- TDSCRIPT: imports tdBattlePetScript (Pet Battle Scripts) scripts and attaches them to
-- MVL teams. The scripts are in TD_DB_BATTLEPETSCRIPT_GLOBAL.scripts.Rematch[teamID] = {
-- name, code }, indexed by Rematch teamID. The MVL team is found with the SAME key as
-- the Rematch import (name + sorted pets), through Rematch5SavedTeams. Fallback by name
-- if needed. Writes the scripts to MatchScriptViewerLogDB through MSVL's public API.
-- ====================================================

local MVL  = ns.MVL
local MSVL = ns.MSVL
if not MSVL then return end   -- MatchScriptViewerLog missing: nothing to import.

local Import = ns.RegisterModule("ImportTd", {})

-- Reproduces exactly MVL's import key (source/Import.lua).
local function TeamKey(name, pets)
    local ids = {}
    for _, p in ipairs(pets or {}) do ids[#ids + 1] = tostring(p) end
    table.sort(ids)
    return (name or ""):lower() .. "|" .. table.concat(ids, ",")
end

-- Writes the code on the MVL team (skipping strict validation so no script is lost;
-- validation is used for the report).
local function StoreCode(teamID, code)
    MSVL.StoreScriptCode(teamID, code)
end

local function GetScripts()
    -- AceDB stores the data under .global (key of the SavedVariables file).
    local td = _G.TD_DB_BATTLEPETSCRIPT_GLOBAL
    local scripts = td and td.global and td.global.scripts
    return type(scripts) == "table" and scripts or nil
end

-- Number of Rematch teams that have a script (same fallbacks as Run).
function Import.Count()
    local scripts, rematch = GetScripts(), _G.Rematch5SavedTeams
    if not scripts or type(rematch) ~= "table" then return 0 end

    local byName = {}
    for _, t in pairs(rematch) do
        if type(t) == "table" and t.name then
            byName[t.name:lower()] = byName[t.name:lower()] or t
        end
    end

    local seen, n = {}, 0
    for _, bucket in ipairs({ scripts.Rematch or {}, scripts.Rematch4 or {} }) do
        for scriptKey, data in pairs(bucket) do
            if type(data) == "table" and type(data.code) == "string" and data.code ~= "" then
                local rt = rematch[scriptKey]
                if not (rt and rt.name) then rt = data.name and byName[data.name:lower()] end
                local key = rt and TeamKey(rt.name, rt.pets)
                if key and not seen[key] then seen[key] = true; n = n + 1 end
            end
        end
    end
    return n
end

function Import.Run(verbose)
    local scripts = GetScripts()
    if not scripts then
        if verbose then print("|cffa060ffMatchScriptViewerLog|r " .. ns.L("IMPORT_TD_NO_SOURCE")) end
        return 0, 0, 0
    end

    local teams = MVL.GetTeams()
    if type(teams) ~= "table" then
        if verbose then print("|cffa060ffMatchScriptViewerLog|r " .. ns.L("IMPORT_TD_NO_TEAMS")) end
        return 0, 0, 0
    end

    -- Index of MVL teams: by srcKey and by name.
    local byKey, byName = {}, {}
    for id, t in pairs(teams) do
        if t.srcKey then byKey[t.srcKey] = id end
        if t.name then byName[t.name:lower()] = byName[t.name:lower()] or id end
    end

    local rematch = _G.Rematch5SavedTeams

    local function FindTeam(scriptKey, data)
        -- 1) through the original Rematch team (exact name+pets key).
        local rt = rematch and rematch[scriptKey]
        if rt then
            local id = byKey[TeamKey(rt.name, rt.pets)]
            if id then return id end
        end
        -- 2) fallback by script name.
        if data.name then return byName[data.name:lower()] end
    end

    local matched, total, errors = 0, 0, 0

    local function Process(bucket)
        if type(bucket) ~= "table" then return end
        for scriptKey, data in pairs(bucket) do
            if type(data) == "table" and type(data.code) == "string" and data.code ~= "" then
                total = total + 1
                local id = FindTeam(scriptKey, data)
                if id then
                    StoreCode(id, data.code)
                    matched = matched + 1
                    if not MSVL.ValidateCode(data.code) then errors = errors + 1 end
                end
            end
        end
    end

    Process(scripts.Rematch)
    Process(scripts.Rematch4)

    MSVL.SetImported(true)
    MSVL.NotifyScriptsChanged()

    if verbose then
        print("|cffa060ffMatchScriptViewerLog|r " ..
            ns.L("IMPORT_TD_DONE"):format(matched, total, total - matched))
        if errors > 0 then
            print("|cffa060ffMSVL|r " .. ns.L("IMPORT_TD_ERRORS"):format(errors))
        end
    end
    return matched, total, errors
end

-- Exposed trigger (slash /msvl import, "Import Rematch" button).
ns.API.ImportTd = Import.Run

-- Automatic import, only once (after MVL has loaded its teams).
local function AutoRun()
    if not ns.modules.Import.Blocked() and not MSVL.IsImported() then
        if _G.TD_DB_BATTLEPETSCRIPT_GLOBAL then Import.Run(false) end
    end
end

ns.RegisterWowEvent("PLAYER_LOGIN", function() C_Timer.After(3, AutoRun) end)
