local addonName, ns = ...

-- Reconnait le format d'un code colle (MVL ou Xufu/Rematch).

local Detect = ns.RegisterModule("ImportDetect", {})
ns.ImportDetect = Detect

local function Try(list, text)
    for _, fn in ipairs(list or {}) do
        local ok, res = pcall(fn, text)
        if ok and res then return res end
    end
end

local function Prefix(text)
    return (text or ""):gsub("%s+", ""):match("^(MVL[TC]1):")
end

local function HasContent(p)
    return p and (p.name ~= "" or next(p.pets) or next(p.random) or next(p.special)) and p or nil
end

-- Retourne kind, data. kind : "mvl" | "xufu" | "isCategory" | nil.
function Detect.Team(text)
    local prefix = Prefix(text)
    if prefix == "MVLC1" then return "isCategory" end
    if prefix == "MVLT1" then
        local p = HasContent(ns.TeamShare.Decode(text))
        if p then return "mvl", p end
        return
    end
    local many = Try(ns.categoryStringImporters, text)
    if many and #many > 1 then return "isCategory" end
    local p = Try(ns.stringImporters, text)
    if p then return "xufu", p end
end

-- kind : "mvl" (categorie) | "xufu" (liste de payloads) | "isTeam" | nil.
function Detect.Category(text)
    local prefix = Prefix(text)
    if prefix == "MVLT1" then return "isTeam" end
    if prefix == "MVLC1" then
        local c = ns.TeamShare.DecodeCategory(text)
        if c then return "mvl", c end
        return
    end
    local teams = Try(ns.categoryStringImporters, text)
    if teams and #teams > 0 then return "xufu", teams end
end
