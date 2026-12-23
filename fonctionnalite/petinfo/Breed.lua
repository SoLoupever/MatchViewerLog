local addonName, ns = ...

-- ====================================================
-- BREED — donnee. On delegue a BattlePetBreedID (comme
-- Rematch lit dans BPBID) : GetBreedID_Journal(petID) renvoie
-- directement "S/S", "B/B", ... Le breed n'existe pas dans
-- l'API WoW ; sans BattlePetBreedID, on ne montre rien.
-- ====================================================

local Breed = ns.RegisterModule("Breed", {})
ns.Breed = Breed

function Breed.IsAvailable()
    return type(_G.GetBreedID_Journal) == "function"
end

-- Renvoie "S/S" / "B/B" / ... ou nil.
function Breed.GetForPetID(petID)
    if not petID then return nil end
    local f = _G.GetBreedID_Journal
    if not f then return nil end
    local ok, name = pcall(f, petID)
    if ok and type(name) == "string" and name ~= "" and not name:find("ERR") then
        return name
    end
    return nil
end

-- Ordre d'affichage des breeds (breedID 3..12).
Breed.LIST = {}
for id = 3, 12 do Breed.LIST[#Breed.LIST + 1] = ns.BREED_NAMES[id] end

-- Breed en lettres quel que soit le format choisi dans BPBID (5, "5/15", "S/S").
function Breed.GetKey(petID)
    local f = _G.GetBreedID_Journal
    if not (petID and f) then return nil end
    local ok, raw = pcall(f, petID)
    if not ok then return nil end
    local id = tonumber(raw) or (type(raw) == "string" and tonumber(raw:match("^(%d+)/")))
    if id then return ns.BREED_NAMES[id > 12 and id - 10 or id] end
    return raw
end

-- "S/S,P/S" -> { ["S/S"]=true, ["P/S"]=true } ; nil = aucun filtre.
function Breed.ToSet(list)
    if type(list) ~= "string" then return nil end
    local set
    for name in list:gmatch("[^,]+") do
        set = set or {}
        set[name] = true
    end
    return set
end

-- Inverse de ToSet, dans l'ordre de LIST.
function Breed.FromSet(set)
    local out = {}
    for _, name in ipairs(Breed.LIST) do
        if set[name] then out[#out + 1] = name end
    end
    return out[1] and table.concat(out, ",") or nil
end
