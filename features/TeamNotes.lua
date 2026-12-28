local addonName, ns = ...

-- ====================================================
-- TEAMNOTES: free notes attached to a saved team. Attaches to the same ns.Teams module
-- (TeamTargets/TeamQueue pattern).
-- ====================================================

local Teams = ns.Teams

local MAX_LETTERS = 4000
Teams.NOTES_MAX = MAX_LETTERS

-- Cuts by characters, not bytes (accents, Cyrillic, CJK).
local function Truncate(text)
    if #text <= MAX_LETTERS then return text end
    local n = 0
    for pos in text:gmatch("()[^\128-\191]") do
        n = n + 1
        if n > MAX_LETTERS then return text:sub(1, pos - 1) end
    end
    return text
end

function Teams.GetNotes(id)
    local t = id and ns.DB and ns.DB.teams[id]
    return t and t.notes or ""
end

-- Empty text = field removed (no dead key in the DB).
function Teams.SetNotes(id, text)
    local t = id and ns.DB and ns.DB.teams[id]
    if not t then return false end
    text = text or ""
    t.notes = (text ~= "") and Truncate(text) or nil
    ns.Fire("TEAM_NOTES_CHANGED", id)
    return true
end
