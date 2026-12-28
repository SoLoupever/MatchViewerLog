local addonName, ns = ...

-- ====================================================
-- INIT (MatchViewerLog_Converter): import converter, depends on MatchViewerLog. Nothing
-- is stored here: imports write to MatchViewerLogDB (teams/categories) and
-- MatchScriptViewerLogDB (scripts) through the public APIs _G.MatchViewerLog /
-- _G.MatchScriptViewerLog. MVL's event bus is REUSED (no parallel system).
-- ====================================================

ns.name = addonName

local MVL = _G.MatchViewerLog
if not MVL then
    -- Should not happen (## Dependencies: MatchViewerLog).
    print("|cffff4040MatchViewerLog_Converter|r: MatchViewerLog introuvable.")
    return
end
ns.MVL = MVL
-- MSVL is optional: present only if MatchScriptViewerLog is enabled.
ns.MSVL = _G.MatchScriptViewerLog

-- Bus + event facade: MVL's.
ns.On               = MVL.On
ns.Fire             = MVL.Fire
ns.RegisterWowEvent = MVL.RegisterWowEvent

-- The converter's own module registry.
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

-- Global API: triggers called by the MVL and MSVL slash commands/buttons. Filled by the
-- source files (ImportRematch, Diagnose, ImportTd).
ns.API = {}
_G.MatchViewerLog_Converter = ns.API
