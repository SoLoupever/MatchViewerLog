local addonName, ns = ...

-- ====================================================
-- INIT (MatchScriptViewerLog): companion of MatchViewerLog. No new bus or event facade:
-- we REUSE MVL's through its public API (_G.MatchViewerLog), declared as a hard
-- dependency in the .toc. The companion has its own saved database (data isolation),
-- initialized on ADDON_LOADED.
-- ====================================================

ns.name = addonName

local M = _G.MatchViewerLog
if not M then
    -- Should not happen (## Dependencies: MatchViewerLog).
    print("|cffff4040MatchScriptViewerLog|r: MatchViewerLog introuvable.")
    return
end
ns.MVL = M

-- Bus + event facade: MVL's (no parallel system).
ns.On               = M.On
ns.Fire             = M.Fire
ns.RegisterWowEvent = M.RegisterWowEvent

-- The companion's own module registry.
ns.modules = {}
function ns.RegisterModule(name, tbl)
    tbl = tbl or {}
    ns.modules[name] = tbl
    return tbl
end

-- Translation (locales are loaded before this file).
local locale   = GetLocale()
local strings  = (ns._locales and (ns._locales[locale] or ns._locales.enUS)) or {}
local fallback = (ns._locales and ns._locales.enUS) or {}
function ns.L(key)
    return strings[key] or fallback[key] or key
end

function ns.Debug(...)
    if ns.DB and ns.DB.settings and ns.DB.settings.debug then
        print("|cffa060ffMSVL|r", ...)
    end
end

-- Saved database: only available on ADDON_LOADED.
ns.RegisterWowEvent("ADDON_LOADED", function(loaded)
    if loaded ~= addonName then return end
    MatchScriptViewerLogDB = MatchScriptViewerLogDB or {}
    local db = MatchScriptViewerLogDB
    db.scripts  = db.scripts  or {}   -- [teamID] = { steps = {...} }
    db.settings = db.settings or {}
    if db.settings.key == nil then db.settings.key = "A" end
    ns.DB = db
    ns.Fire("MSVL_DB_READY")
end)
