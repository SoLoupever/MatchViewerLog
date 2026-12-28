local addonName, ns = ...

-- ====================================================
-- CONST: shared pure data. No logic.
-- ====================================================

-- breedID -> label (fallback if needed; the real breed comes from BattlePetBreedID
-- through features/Breed.lua).
ns.BREED_NAMES = {
    nil, nil, "B/B", "P/P", "S/S", "H/H", "H/P", "P/S", "H/S", "P/B", "S/B", "H/B",
}

ns.NUM_PET_TYPES = 10

-- Memoized type icon: GetPetTypeTexture returns a constant fileID per type. Avoids
-- calling the API for every row refreshed/scrolled.
local typeIconCache = {}
function ns.TypeIcon(petType)
    if not petType then return nil end
    local tex = typeIconCache[petType]
    if tex then return tex end
    tex = GetPetTypeTexture and GetPetTypeTexture(petType) or nil
    if tex then typeIconCache[petType] = tex end
    return tex
end

-- Max level of a battle pet (game value).
ns.MAX_PET_LEVEL = 25

-- Dragonkin: type used as the "this team has a script" marker.
ns.DRAGONKIN_TYPE = 2

-- Special value of a random slot: "pick from the XP queue". (The other random slot
-- values are types 1..10.)
ns.RANDOM_XP = "xp"

-- Strengths/weaknesses table (fixed game data, not from the API). Type index: 1
-- Humanoid, 2 Dragonkin, 3 Flying, 4 Undead, 5 Critter, 6 Magic, 7 Elemental, 8 Beast, 9
-- Aquatic, 10 Mechanical.

-- STRONG_AGAINST[X] = the type that hits type X STRONG (+50%).
ns.STRONG_AGAINST = { [1]=4, [2]=1, [3]=6, [4]=5, [5]=8, [6]=2, [7]=9, [8]=10, [9]=3, [10]=7 }

-- TOUGH_AGAINST[X] = the type that RESISTS type X (takes -33% from X).
ns.TOUGH_AGAINST  = { [1]=8, [2]=4, [3]=2, [4]=9, [5]=1, [6]=10, [7]=5, [8]=3, [9]=6, [10]=7 }
