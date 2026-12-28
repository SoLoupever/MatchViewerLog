local addonName, ns = ...

-- ====================================================
-- PLAYER: goes through the steps from the top and stops at the first one whose
-- conditions are true and whose move is possible: ONE action per press.
-- ====================================================

local Engine = ns.Engine

local function Passes(tests)
    for i = 1, #tests do
        if not tests[i]() then return false end
    end
    return true
end

-- Returns the step played (or that would be played), or nil.
local function Walk(steps, perform)
    for i = 1, #steps do
        local step = steps[i]
        if Passes(step.tests) then
            if step.steps then
                local found = Walk(step.steps, perform)
                if found then return found end
            elseif step.move(step.arg, perform) then
                return step
            end
        end
    end
end

-- Plays one action. CALL ON A HARDWARE CLICK only.
function Engine.RunOnce(program)
    if not (C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle()) then
        return false
    end
    if type(program) ~= "table" then return false end
    local ok, played = pcall(Walk, program, true)
    if not ok then ns.Debug("RunOnce error", played) end
    return ok and played ~= nil
end

-- Text of the next action (without playing it), or nil.
function Engine.PeekNext(program)
    if type(program) ~= "table" then return nil end
    local ok, step = pcall(Walk, program, false)
    if not ok then ns.Debug("PeekNext error", step); return nil end
    return step and step.text
end

-- For /msvl why: writes one line per step saying whether it passes.
function Engine.Explain(program, write, depth)
    depth = depth or 1
    local pad = ("  "):rep(depth)
    for _, step in ipairs(program) do
        local ok, passes = pcall(Passes, step.tests)
        passes = ok and passes
        if step.steps then
            write(("%sif [%s] -> %s"):format(pad, step.condition or "", tostring(passes)))
            if passes then Engine.Explain(step.steps, write, depth + 1) end
        else
            local possible = false
            if passes then
                local okMove, result = pcall(step.move, step.arg, false)
                possible = okMove and result or false
            end
            write(("%s%s  [%s]  cond=%s test=%s"):format(pad, step.text, step.condition or "",
                tostring(passes), tostring(possible)))
        end
    end
end
