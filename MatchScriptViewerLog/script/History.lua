local addonName, ns = ...

-- ====================================================
-- HISTORY: what has happened in the current battle: how many rounds were played (overall
-- and since each side last swapped) and which pets have already been on the field.
-- Not kept across a /reload.
-- ====================================================

ns.Engine = ns.Engine or {}
local Engine = ns.Engine

local total = 0
local sinceSwap = {}     -- [owner] = rounds since that side last swapped
local seen = {}          -- [owner] = { [petIndex] = true }

local function Reset()
    total = 0
    for _, owner in pairs({ Enum.BattlePetOwner.Ally, Enum.BattlePetOwner.Enemy }) do
        sinceSwap[owner] = 0
        seen[owner] = {}
    end
end
Reset()

-- Without owner: the battle's round. With one: rounds since its last swap.
function Engine.GetRound(owner)
    if owner then return sinceSwap[owner] end
    return total
end

function Engine.HasFought(owner, pet)
    return seen[owner] ~= nil and seen[owner][pet] == true
end

ns.RegisterWowEvent("PET_BATTLE_OPENING_START", Reset)

ns.RegisterWowEvent("PET_BATTLE_PET_ROUND_RESULTS", function(finished)
    -- The game sometimes sends the previous round a second time.
    if finished == total - 1 then return end
    total = finished + 1
    for owner, count in pairs(sinceSwap) do sinceSwap[owner] = count + 1 end
end)

ns.RegisterWowEvent("PET_BATTLE_PET_CHANGED", function(owner)
    if not seen[owner] then return end
    sinceSwap[owner] = 1
    seen[owner][C_PetBattles.GetActivePet(owner)] = true
end)
