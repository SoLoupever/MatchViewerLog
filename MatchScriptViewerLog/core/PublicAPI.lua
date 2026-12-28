local addonName, ns = ...

-- ====================================================
-- PUBLICAPI: exposes _G.MatchScriptViewerLog for the converter
-- (MatchViewerLog_Converter), which imports tdBattlePetScript scripts. Nothing is
-- recreated: these helpers delegate to ScriptStore / Engine and write to
-- MatchScriptViewerLogDB. No hard dependency: MSVL works on its own if the converter is
-- missing.
-- ====================================================

local API = {
    -- Writes a "code" script on a team. true if ok.
    StoreScriptCode = function(teamID, code)
        local s = ns.Scripts and ns.Scripts.Ensure(teamID)
        if not s then return false end
        s.code = code
        return true
    end,

    -- Validates code through the engine: true if it compiles, false otherwise.
    ValidateCode = function(code)
        if ns.Engine and ns.Engine.Build then
            return (ns.Engine.Build(code)) and true or false
        end
        return true
    end,

    -- Reports a script change (refreshes the UI and the MVL marker).
    NotifyScriptsChanged = function() if ns.Fire then ns.Fire("MSVL_SCRIPTS_CHANGED") end end,

    -- "Import already done" flag (avoids reimporting on every login).
    IsImported  = function() return ns.DB and ns.DB.settings and ns.DB.settings.imported or false end,
    SetImported = function(v) if ns.DB and ns.DB.settings then ns.DB.settings.imported = v and true or false end end,

    -- MSVL translation (fallback; the converter has its own locales).
    L = function(key) return ns.L(key) end,
}

ns.API = API
_G.MatchScriptViewerLog = API
