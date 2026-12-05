local addonName, ns = ...

-- ====================================================
-- PETUNWRAP — mascottes "cadeau" non deballees (API Blizzard
-- C_PetJournal.PetNeedsFanfare / ClearFanfare). Indique si une
-- mascotte attend d'etre deballee et la deballe ; l'UI (liste,
-- carte, menu) ecoute PET_UNWRAPPED pour se rafraichir.
-- ====================================================

local PetUnwrap = ns.RegisterModule("PetUnwrap", {})
ns.PetUnwrap = PetUnwrap

local FALLBACK_ICON = "Interface/Icons/Item_Shop_GiftBox01"

function PetUnwrap.Icon()
    return _G.COLLECTIONS_FANFARE_ICON or FALLBACK_ICON
end

function PetUnwrap.Needs(petID)
    return petID ~= nil and C_PetJournal.PetNeedsFanfare(petID) and true or false
end

function PetUnwrap.Do(petID)
    if not PetUnwrap.Needs(petID) then return end
    C_PetJournal.ClearFanfare(petID)
    ns.Fire("PET_UNWRAPPED", petID)
end
