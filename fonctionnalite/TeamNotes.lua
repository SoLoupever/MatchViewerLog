local addonName, ns = ...

-- ====================================================
-- TEAMNOTES — notes libres attachees a une equipe enregistree.
-- S'attache au meme module ns.Teams (patron TeamTargets/TeamQueue).
-- ====================================================

local Teams = ns.Teams

local MAX_LETTERS = 4000
Teams.NOTES_MAX = MAX_LETTERS

-- Coupe en caracteres, pas en octets (accents, cyrillique, CJK).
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

-- Texte vide = champ supprime (pas de cle morte dans la DB).
function Teams.SetNotes(id, text)
    local t = id and ns.DB and ns.DB.teams[id]
    if not t then return false end
    text = text or ""
    t.notes = (text ~= "") and Truncate(text) or nil
    ns.Fire("TEAM_NOTES_CHANGED", id)
    return true
end
