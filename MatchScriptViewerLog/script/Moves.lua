local addonName, ns = ...

-- ====================================================
-- MOVES: the actions a script line can play. Each one receives (argument, perform):
-- it returns true if the move is possible right now, and only plays it when perform is
-- true. The game API used here is PROTECTED: perform must come from a hardware click.
-- ====================================================

local Engine = ns.Engine
local Field = Engine.Field

local PB = C_PetBattles
local ALLY = Enum.BattlePetOwner.Ally

local moves = {}
Engine.Moves = moves

local function NextSwappable(active)
    local count = PB.GetNumPets(ALLY)
    for step = 1, count do
        local pet = (active + step - 1) % count + 1
        if PB.GetHealth(ALLY, pet) ~= 0 and PB.CanPetSwapIn(pet) then return pet end
    end
end

function moves.change(wanted, perform)
    if wanted == nil then return false end
    local active = PB.GetActivePet(ALLY)
    local target
    if wanted == "next" then target = NextSwappable(active)
    else target = Field.Pet(ALLY, wanted) end

    if not target or target == active then return false end
    if not (PB.CanActivePetSwapOut() or PB.ShouldShowPetSelect()) then return false end
    if not PB.CanPetSwapIn(target) then return false end
    if perform then PB.ChangePet(target) end
    return true
end

function moves.use(wanted, perform)
    local active = PB.GetActivePet(ALLY)
    local slot = Field.Ability(ALLY, active, wanted)
    if not slot or not PB.GetAbilityState(ALLY, active, slot) then return false end
    if perform then PB.UseAbility(slot) end
    return true
end
moves.ability = moves.use

function moves.standby(_, perform)
    if not PB.IsSkipAvailable() then return false end
    if perform then PB.SkipTurn() end
    return true
end

moves["catch"] = function(_, perform)
    if not PB.IsTrapAvailable() then return false end
    if perform then PB.UseTrap() end
    return true
end

function moves.quit(_, perform)
    if perform then PB.ForfeitGame() end
    return true
end

function moves.test(message, perform)
    if perform then print(message) end
    return true
end
