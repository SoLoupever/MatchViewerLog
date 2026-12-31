local addonName, ns = ...

-- ====================================================
-- BREED: data. Delegated to BattlePetBreedID (like Rematch reads BPBID):
-- GetBreedID_Journal(petID) directly returns "S/S", "B/B", ... The breed does not exist
-- in the WoW API; without BattlePetBreedID nothing is shown.
-- ====================================================

local Breed = ns.RegisterModule("Breed", {})
ns.Breed = Breed

function Breed.IsAvailable()
    return type(_G.GetBreedID_Journal) == "function"
end

-- Returns "S/S" / "B/B" / ... or nil.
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

-- Breed of a pet in the current battle (owner, slot), or nil. BattlePetBreedID computes it
-- at the start of the battle, before stats are changed.
function Breed.GetForBattle(owner, index)
    local f = _G.GetBreedID_Battle
    if not f then return nil end
    local ok, raw = pcall(f, { petOwner = owner, petIndex = index })
    if not ok then return nil end
    local id = tonumber(raw) or (type(raw) == "string" and tonumber(raw:match("^(%d+)/")))
    if id then return ns.BREED_NAMES[id > 12 and id - 10 or id] end
    if type(raw) == "string" and raw:find("^%u/%u$") then return raw end
    return nil
end

-- Display order of the breeds (breedID 3..12).
Breed.LIST = {}
for id = 3, 12 do Breed.LIST[#Breed.LIST + 1] = ns.BREED_NAMES[id] end

-- Breed in letters whatever format is chosen in BPBID (5, "5/15", "S/S").
function Breed.GetKey(petID)
    local f = _G.GetBreedID_Journal
    if not (petID and f) then return nil end
    local ok, raw = pcall(f, petID)
    if not ok then return nil end
    local id = tonumber(raw) or (type(raw) == "string" and tonumber(raw:match("^(%d+)/")))
    if id then return ns.BREED_NAMES[id > 12 and id - 10 or id] end
    return raw
end

-- "S/S,P/S" -> { ["S/S"]=true, ["P/S"]=true }; nil = no filter.
function Breed.ToSet(list)
    if type(list) ~= "string" then return nil end
    local set
    for name in list:gmatch("[^,]+") do
        set = set or {}
        set[name] = true
    end
    return set
end

-- Inverse of ToSet, in LIST order.
function Breed.FromSet(set)
    local out = {}
    for _, name in ipairs(Breed.LIST) do
        if set[name] then out[#out + 1] = name end
    end
    return out[1] and table.concat(out, ",") or nil
end
