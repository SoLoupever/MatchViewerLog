local addonName, ns = ...

-- ====================================================
-- THEME: active interface theme (blizzard by default | mvl). Resolved only once (1st
-- read after DB_READY): a change is saved through ns.Options but only applied on reload.
-- UI modules do not test the theme: they go through ns.Style.
-- ====================================================

local Theme = ns.RegisterModule("Theme", {})
ns.Theme = Theme

Theme.ORDER = { "mvl", "blizzard" }
Theme.LABEL = { mvl = "THEME_MVL", blizzard = "THEME_BLIZZARD" }

local VALID = { mvl = true, blizzard = true }
local active

-- Saved theme (may differ from the active one until reload).
function Theme.Saved()
    local id = ns.Options.Get("theme")
    return VALID[id] and id or "blizzard"
end

function Theme.Get()
    if not active then
        if not ns.DB then return "mvl" end   -- no SavedVariables yet
        active = Theme.Saved()
    end
    return active
end

function Theme.IsBlizzard() return Theme.Get() == "blizzard" end

function Theme.Set(id)
    if VALID[id] then ns.Options.Set("theme", id) end
end

function Theme.PendingReload()
    return active ~= nil and Theme.Saved() ~= active
end
