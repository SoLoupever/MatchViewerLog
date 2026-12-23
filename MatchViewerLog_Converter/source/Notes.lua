local addonName, ns = ...

-- Separe les notes Rematch/Xufu du script tdBattlePetScript.

local BEGIN_MARK = "-----BEGIN PET BATTLE SCRIPT-----"
local END_MARK   = "-----END PET BATTLE SCRIPT-----"

local function Trim(s)
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
end

-- Retourne notes, script (nil si vide).
function ns.SplitNotes(raw)
    if type(raw) ~= "string" then return nil end
    local notes = raw:gsub("\\n", "\n"):gsub("\r", "")
    -- find en mode plain : les tirets sont magiques en pattern.
    local b1, b2 = notes:find(BEGIN_MARK, 1, true)
    if not b1 then return Trim(notes) end
    local e1, e2 = notes:find(END_MARK, b2 + 1, true)
    local script = Trim(notes:sub(b2 + 1, e1 and (e1 - 1) or nil))
    -- Sans MSVL, le script reste dans les notes pour ne pas le perdre.
    if ns.MSVL then
        notes = notes:sub(1, b1 - 1) .. (e2 and notes:sub(e2 + 1) or "")
    end
    return Trim(notes), script
end
