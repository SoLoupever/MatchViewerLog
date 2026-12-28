local addonName, ns = ...

-- ====================================================
-- PUBLICAPI — the supported extension point for other addons, exposed as the
-- global `MatchViewerLog`. Documentation: docs/API.md.
-- MatchViewerLog works on its own: nothing here is required.
-- ====================================================

-- Modes added to the right panel button bar.
ns.rightPanelExtraModes = ns.rightPanelExtraModes or {}

-- A companion can add its own data to a team export code and read it back.
ns.exportHooks = ns.exportHooks or {}
ns.importHooks = ns.importHooks or {}

-- Foreign string formats (Rematch / Xu-Fu...): fn(text) -> payload, and
-- fn(text) -> list of payloads for a whole category.
ns.stringImporters = ns.stringImporters or {}
ns.categoryStringImporters = ns.categoryStringImporters or {}

-- Controls added under the built-in options.
ns.optionControls = ns.optionControls or {}

-- "Does this team have a script?" providers.
ns.teamScriptProviders = ns.teamScriptProviders or {}
function ns.TeamHasScript(teamID)
    if not teamID then return false end
    for _, fn in ipairs(ns.teamScriptProviders) do
        local ok, has = pcall(fn, teamID)
        if ok and has then return true end
    end
    return false
end

-- Name of one of the player's pets, as MatchViewerLog displays it.
local function PetName(petID)
    if type(petID) ~= "string" then return nil end
    local speciesID, customName, _, _, _, _, _, speciesName = C_PetJournal.GetPetInfoByPetID(petID)
    if not speciesName then return nil end
    return ns.Options.DisplayName(customName, speciesName, petID, speciesID)
end

local API = {
    -- Raised when a function is added. Changes stay backward compatible.
    API_VERSION = 2,

    -- ---- Pet names ----
    GetPetDisplayName = PetName,
    -- fn(name, petID, speciesID) -> string|nil : rewrites the displayed name.
    RegisterPetNameFormatter = function(fn) return ns.PetListExt.AddNameFormatter(fn) end,

    -- ---- Pet order ----
    GetSortModes = function()
        local out = {}
        for _, key in ipairs(ns.PetSort.ORDER) do
            out[#out + 1] = { key = key, label = ns.L(ns.PetSort.LABEL[key]) }
        end
        for _, def in ipairs(ns.PetListExt.Sorts()) do
            out[#out + 1] = { key = def.key, label = def.label }
        end
        return out
    end,
    GetSortMode = function() return ns.PetSort.Current() end,
    SetSortMode = function(key) return ns.PetSort.Set(key) end,
    -- Pets of the Pet Journal (with its current filters), in MatchViewerLog
    -- order. `mode` is optional and does not change the player's setting.
    GetSortedPets = function(mode)
        if mode and not ns.PetSort.IsValid(mode) then return nil end
        mode = mode or ns.PetSort.Current()
        local ext = ns.PetListExt.GetSort(mode)
        local list = {}
        for i = 1, (C_PetJournal.GetNumPets() or 0) do
            list[#list + 1] = ns.PetSort.Entry(i, mode, ext)
        end
        ns.PetSort.Apply(list, mode)
        local out = {}
        for k, e in ipairs(list) do
            out[k] = { petID = e.petID, speciesID = e.species, name = e.displayName,
                       level = e.level, owned = e.owned and true or false, favorite = e.fav }
        end
        return out
    end,
    GetSelectedPet = function() return ns.selectedPetID end,

    -- Value of a random slot that picks from the XP queue.
    RANDOM_XP = ns.RANDOM_XP,

    -- ---- Events ----
    -- Internal event bus (see docs/API.md for the event names).
    On               = function(evt, fn) return ns.On(evt, fn) end,
    Fire             = function(evt, ...) return ns.Fire(evt, ...) end,
    RegisterWowEvent = function(evt, fn, visibleOnly) return ns.RegisterWowEvent(evt, fn, visibleOnly) end,
    RegisterModule   = function(name, tbl) return ns.RegisterModule(name, tbl) end,

    -- ---- Teams (read access) ----
    GetDB          = function() return ns.DB end,
    GetTeams       = function() return ns.DB and ns.DB.teams end,
    GetTeam        = function(id) return ns.DB and ns.DB.teams and ns.DB.teams[id] end,
    GetCurrentTeam = function() return ns.Teams and ns.Teams.current end,
    -- XP queue: pets still to be leveled.
    GetLevelingQueuePets = function() return ns.Teams and ns.Teams.QueuePets() end,
    -- Pet picked for an "XP" slot (used = {[petID]=true} already placed).
    PickLevelingPet = function(used)
        return ns.Teams and ns.Teams.PickLevelingPet(used)
    end,
    -- Best owned pet for a "random by type" slot.
    PickRandomPetOfType = function(typeIndex, excluded, level, breeds)
        return ns.Teams and ns.Teams.PickRandomOfType(typeIndex, excluded, level, breeds)
    end,
    -- Pet actually deployed in each of the 3 slots (random slots resolved).
    ResolveSlots = function(src)
        return ns.Teams and ns.Teams.ResolveSlots(src)
    end,
    SelectTeam     = function(id)
        local t = ns.DB and ns.DB.teams and ns.DB.teams[id]
        if t and ns.Teams then ns.Teams.Load(t) end
    end,

    -- ---- User interface ----
    -- def = { key, label, col = {r,g,b}, custom = true, onShow(panel), onHide(panel) }
    RegisterRightPanelMode = function(def)
        if type(def) ~= "table" or not def.key then return end
        for _, m in ipairs(ns.rightPanelExtraModes) do
            if m.key == def.key then return end -- already registered
        end
        ns.rightPanelExtraModes[#ns.rightPanelExtraModes + 1] = def
        if ns.Fire then ns.Fire("MVL_RIGHTMODES_CHANGED") end
    end,

    -- Text shown under the pet name: fn(petID, speciesID) -> string|nil.
    RegisterPetInfoProvider = function(fn) return ns.PetListExt.AddInfoProvider(fn) end,
    -- Extra order, highest value first: def = { key, label, value = fn(petID, speciesID) }.
    RegisterPetSort = function(def) return ns.PetListExt.AddSort(def) end,
    -- Call when your data changed: the list is sorted and drawn again.
    RefreshPetList = function() ns.PetListExt.Refresh() end,

    -- def = { build = fn(parent) -> frame, sync = fn() }
    RegisterOptionControl = function(def)
        if type(def) ~= "table" or type(def.build) ~= "function" then return end
        ns.optionControls[#ns.optionControls + 1] = def
        if ns.Fire then ns.Fire("MVL_OPTIONCTRLS_CHANGED") end
    end,

    -- ---- Team codes ----
    -- fn(payload, teamID) adds data to an exported team.
    RegisterExportHook = function(fn)
        if type(fn) == "function" then ns.exportHooks[#ns.exportHooks + 1] = fn end
    end,
    -- fn(payload, newTeamID) reads it back after the team is created.
    RegisterImportHook = function(fn)
        if type(fn) == "function" then ns.importHooks[#ns.importHooks + 1] = fn end
    end,

    -- fn(teamID) -> true if your addon has a script for this team.
    RegisterTeamScriptProvider = function(fn)
        if type(fn) == "function" then ns.teamScriptProviders[#ns.teamScriptProviders + 1] = fn end
    end,
    -- Redraw the team list.
    NotifyTeamsVisualChanged = function() if ns.Fire then ns.Fire("TEAMS_CHANGED") end end,

    -- Widgets styled with the active theme.
    SkinScrollBar = function(scroll) if ns.ScrollSkin then ns.ScrollSkin.Apply(scroll) end end,

    Button = function(parent, label, w, h, spec) return ns.Style.Button(parent, label, w, h, spec) end,
    Picker = function(parent) return ns.Style.Picker(parent) end,

    -- MatchViewerLog translation of a key.
    L = function(key) return ns.L(key) end,

    -- ---- Helpers for importers (MatchViewerLog_Converter) ----
    QueueImport               = function(ids) return (ns.Teams and ns.Teams.QueueImport(ids)) or 0 end,
    GetDefaultCategories      = function() return (ns.Cats and ns.Cats.Defaults()) or {} end,
    EnsureCategoriesIntegrity = function() if ns.Cats and ns.Cats.EnsureIntegrity then ns.Cats.EnsureIntegrity() end end,
    GetBreedName              = function(breedID) return ns.BREED_NAMES and ns.BREED_NAMES[breedID] end,
    -- fn(text) -> payload
    RegisterStringImporter    = function(fn)
        if type(fn) == "function" then ns.stringImporters[#ns.stringImporters + 1] = fn end
    end,
    -- fn(text) -> {payload, ...}
    RegisterCategoryStringImporter = function(fn)
        if type(fn) == "function" then ns.categoryStringImporters[#ns.categoryStringImporters + 1] = fn end
    end,
}

ns.API = API
_G.MatchViewerLog = API
