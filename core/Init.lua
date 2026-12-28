local addonName, ns = ...

-- ====================================================
-- INIT: namespace, module registry, translation, and above all initialization of the
-- SAVED database at the right time. IMPORTANT: SavedVariables are NOT available when the
-- .lua files run; WoW restores them just before ADDON_LOADED. So ns.DB is initialized in
-- ADDON_LOADED, otherwise it points to an empty table that is never saved (original
-- bug).
-- ====================================================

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
        print("|cff4da6ffMVL|r", ...)
    end
end

-- Saved database: initialized on ADDON_LOADED (dedicated frame because core/Events.lua
-- is not loaded yet when this file runs).
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, loaded)
    if loaded ~= addonName then return end
    MatchViewerLogDB = MatchViewerLogDB or {}
    local db = MatchViewerLogDB
    db.teams      = db.teams      or {}
    db.categories = db.categories or {}
    db.settings   = db.settings   or {}
    ns.DB = db
    self:UnregisterEvent("ADDON_LOADED")
    if ns.Fire then ns.Fire("DB_READY") end
end)
