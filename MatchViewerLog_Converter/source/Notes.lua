local addonName, ns = ...

-- Separates the Rematch/Xufu notes from the tdBattlePetScript script.

local BEGIN_MARK = "-----BEGIN PET BATTLE SCRIPT-----"
local END_MARK   = "-----END PET BATTLE SCRIPT-----"

local function Trim(s)
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
end

-- Returns notes, script (nil if empty).
function ns.SplitNotes(raw)
    if type(raw) ~= "string" then return nil end
    local notes = raw:gsub("\\n", "\n"):gsub("\r", "")
    -- find in plain mode: hyphens are magic in patterns.
    local b1, b2 = notes:find(BEGIN_MARK, 1, true)
    if not b1 then return Trim(notes) end
    local e1, e2 = notes:find(END_MARK, b2 + 1, true)
    local script = Trim(notes:sub(b2 + 1, e1 and (e1 - 1) or nil))
    -- Without MSVL, the script stays in the notes so it is not lost.
    if ns.MSVL then
        notes = notes:sub(1, b1 - 1) .. (e2 and notes:sub(e2 + 1) or "")
    end
    return Trim(notes), script
end
