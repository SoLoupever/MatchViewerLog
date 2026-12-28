local addonName, ns = ...

-- ====================================================
-- SELECTION: pet "pinned" for the detail card (ns.PetCard): an owned pet (petID) OR an
-- uncollected species (speciesID), mutually exclusive. Not a team concept (independent
-- from TeamStore): used by LeftPanel, RightPanel, BottomBar and PetCard.
-- ====================================================

-- Two mutually exclusive selections: an owned pet (petID) OR an uncollected species
-- (speciesID), to pin its card.
function ns.SetSelectedPet(petID)
    ns.selectedPetID = petID
    ns.selectedSpecies = nil
    ns.Fire("PET_SELECTED")
end

function ns.SetSelectedSpecies(speciesID)
    ns.selectedSpecies = speciesID
    ns.selectedPetID = nil
    ns.Fire("PET_SELECTED")
end
