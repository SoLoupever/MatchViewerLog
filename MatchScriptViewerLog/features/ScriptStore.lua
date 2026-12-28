local addonName, ns = ...

-- ====================================================
-- SCRIPTSTORE: one "code" script per team (imported or written,
-- Pet Battle Scripts writing), run by ns.Engine. Data in MatchScriptViewerLogDB.scripts[teamID], indexed by
-- MVL's teamID (linked by a stable key, SavedVariables are not coupled).
-- ====================================================

local Scripts = ns.RegisterModule("ScriptStore", {})
ns.Scripts = Scripts

local function db() return ns.DB and ns.DB.scripts end

function Scripts.Get(teamID)
    local d = db()
    return d and teamID and d[teamID] or nil
end

local function Ensure(teamID)
    local d = db()
    if not d or not teamID then return nil end
    d[teamID] = d[teamID] or {}
    return d[teamID]
end
Scripts.Ensure = Ensure

-- Does the team have a usable code script?
function Scripts.Has(teamID)
    local s = Scripts.Get(teamID)
    return s ~= nil and s.code ~= nil and s.code ~= ""
end

function Scripts.GetCode(teamID)
    local s = Scripts.Get(teamID)
    return s and s.code or ""
end

-- Validates through the engine; returns true, or false + error message.
function Scripts.SetCode(teamID, code)
    local s = Ensure(teamID)
    if not s then return false end
    code = code or ""
    if code ~= "" and ns.Engine and ns.Engine.Build then
        local ok, err = ns.Engine.Build(code)
        if not ok then return false, err end
    end
    s.code = code
    ns.Fire("MSVL_SCRIPTS_CHANGED")
    return true
end

function Scripts.Delete(teamID)
    local d = db()
    if not (d and teamID and d[teamID]) then return false end
    d[teamID] = nil
    ns.Fire("MSVL_SCRIPTS_CHANGED")
    return true
end

-- teamIDs that have a usable script, sorted by MVL team name.
function Scripts.AllScriptedIDs()
    local d, out = db(), {}
    if not d then return out end
    for id in pairs(d) do
        if Scripts.Has(id) then out[#out + 1] = id end
    end
    table.sort(out, function(a, b)
        local ta = ns.MVL.GetTeam(a); local tb = ns.MVL.GetTeam(b)
        return (ta and ta.name or a) < (tb and tb.name or b)
    end)
    return out
end

-- Purges scripts whose MVL team no longer exists.
local function Purge()
    local d = db()
    local teams = ns.MVL.GetTeams()
    if not d or not teams then return end
    local changed = false
    for id in pairs(d) do
        if not teams[id] then d[id] = nil; changed = true end
    end
    if changed then ns.Fire("MSVL_SCRIPTS_CHANGED") end
end

ns.On("MSVL_DB_READY", function() ns.On("TEAMS_CHANGED", Purge) end)

-- "Scripted team" marker on the MVL side: we declare a provider (MVL shows the dragonkin
-- icon) and ask for a refresh when a script changes.
if ns.MVL and ns.MVL.RegisterTeamScriptProvider then
    ns.MVL.RegisterTeamScriptProvider(function(teamID) return Scripts.Has(teamID) end)
end
ns.On("MSVL_SCRIPTS_CHANGED", function()
    if ns.MVL and ns.MVL.NotifyTeamsVisualChanged then ns.MVL.NotifyTeamsVisualChanged() end
end)
