local addonName, ns = ...

-- ====================================================
-- NEWPETSELECT: click on Blizzard's "new pet" toast. Blizzard opens the Codex and calls
-- PetJournal_SelectPet(journal, petID). Our window covers the journal: the selection is
-- relayed to the MVL list (selection + scroll). No hard dependency: if the Blizzard
-- function does not exist, nothing is done.
-- ====================================================

ns.RegisterModule("NewPetSelect", {})

local hooked = false

local function Relay(_, petID)
    if type(petID) ~= "string" then return end
    ns.SetSelectedPet(petID)
    if ns.MVL_RevealPet then ns.MVL_RevealPet(petID) end
end

local function Install()
    if hooked then return end
    if type(PetJournal_SelectPet) ~= "function" then return end
    hooksecurefunc("PetJournal_SelectPet", Relay)
    hooked = true
end

if C_AddOns and C_AddOns.IsAddOnLoaded("Blizzard_Collections") and _G.PetJournal_SelectPet then
    Install()
else
    ns.RegisterWowEvent("ADDON_LOADED", function(loaded)
        if loaded == "Blizzard_Collections" then Install() end
    end)
end
