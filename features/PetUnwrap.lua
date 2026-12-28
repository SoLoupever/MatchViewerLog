local addonName, ns = ...

-- ====================================================
-- PETUNWRAP: "gift" pets not unwrapped yet (Blizzard API C_PetJournal.PetNeedsFanfare /
-- ClearFanfare). Tells whether a pet is waiting to be unwrapped and unwraps it; the UI
-- (list, card, menu) listens to PET_UNWRAPPED to refresh.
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
