local addonName, ns = ...

-- ====================================================
-- SCRIPTSHARE: plugs the team's "code" script into MVL's export/import through its
-- hooks. MVL carries an OPAQUE blob: only this file can read/write it. Form:
-- "code:<code>".
-- ====================================================

ns.RegisterModule("ScriptShare", {})

local function Serialize(teamID)
    if not (teamID and ns.Scripts and ns.Scripts.Has(teamID)) then return nil end
    return "code:" .. (ns.Scripts.GetCode(teamID) or "")
end

-- The "seq:" fallback is deliberately missing: the old sequence form is no longer read,
-- an old shared code with that prefix is ignored (no error).
local function Deserialize(teamID, blob)
    if type(blob) ~= "string" or not teamID then return end
    if blob:sub(1, 5) ~= "code:" then return end
    local s = ns.Scripts.Ensure(teamID)
    if not s then return end
    s.code = blob:sub(6)
    ns.Fire("MSVL_SCRIPTS_CHANGED")
end

-- Registers the hooks with MVL (no reverse coupling).
if ns.MVL.RegisterExportHook then
    ns.MVL.RegisterExportHook(function(payload, teamID)
        local blob = Serialize(teamID)
        if blob then payload.scriptBlob = blob end
    end)
end
if ns.MVL.RegisterImportHook then
    ns.MVL.RegisterImportHook(function(payload, newTeamID)
        if payload.scriptBlob then Deserialize(newTeamID, payload.scriptBlob) end
    end)
end
