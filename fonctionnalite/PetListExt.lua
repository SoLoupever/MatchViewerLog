local addonName, ns = ...

-- ====================================================
-- PETLISTEXT — registre des extensions de la liste de mascottes
-- (ligne d'info et tris fournis par un compagnon). Les libelles
-- viennent du compagnon ; aucun appel direct vers l'UI.
-- ====================================================

local Ext = ns.RegisterModule("PetListExt", {})
ns.PetListExt = Ext

local providers, sorts, byKey = {}, {}, {}
local RESERVED = { level_name = true, level_rarity_name = true, rarity_name = true, name = true,
    type_name = true }

local function Changed() ns.Fire("PET_LIST_EXT_CHANGED") end
Ext.Refresh = Changed

-- fn(petID, speciesID) -> texte ou nil (petID nil si non possedee).
function Ext.AddInfoProvider(fn)
    if type(fn) ~= "function" then return false end
    providers[#providers + 1] = fn
    Changed()
    return true
end

-- def = { key, label, value = fn(petID, speciesID) -> nombre }.
function Ext.AddSort(def)
    if type(def) ~= "table" or type(def.key) ~= "string" or type(def.label) ~= "string"
        or type(def.value) ~= "function" then return false end
    if RESERVED[def.key] or byKey[def.key] then return false end
    sorts[#sorts + 1] = def
    byKey[def.key] = def
    Changed()
    return true
end

function Ext.Sorts() return sorts end
function Ext.GetSort(key) return byKey[key] end
function Ext.HasInfo() return #providers > 0 end

function Ext.GetInfo(petID, speciesID)
    local out
    for i = 1, #providers do
        local ok, text = pcall(providers[i], petID, speciesID)
        if ok and type(text) == "string" and text ~= "" then
            out = out and (out .. "  " .. text) or text
        end
    end
    return out
end

-- Name formatters: fn(name, petID, speciesID) -> string|nil, applied in order.
local formatters = {}

function Ext.AddNameFormatter(fn)
    if type(fn) ~= "function" then return false end
    formatters[#formatters + 1] = fn
    Changed()
    return true
end

function Ext.FormatName(name, petID, speciesID)
    for i = 1, #formatters do
        local ok, text = pcall(formatters[i], name, petID, speciesID)
        if ok and type(text) == "string" and text ~= "" then name = text end
    end
    return name
end
