local addonName, ns = ...

-- ====================================================
-- REMATCHSTRING: imports a pasted REMATCH team string (provided by xufu.gg /
-- wow-petguide) instead of reading SavedVariables. The string is decoded with Rematch's
-- exact format (process/teamStrings.lua + process/petTags.lua) and converted into an MVL
-- payload (same shape as TeamShare.Decode). The tdBattlePetScript script, embedded in
-- the notes between the BEGIN/END markers, comes out as a "code:" scriptBlob (read back
-- by MatchScriptViewerLog's import hook). Nothing invented: everything comes from the
-- Rematch/TD source code. Registers as a string converter with MVL.
-- ====================================================

local MVL = ns.MVL
local Xufu = ns.RegisterModule("ImportXufu", {})

-- Abilities of a Rematch tag: positions 1-3 = base32 offsets (0 ignored, 1 = list[t], 2
-- = list[t+3]). Same convention as source/Import.lua.
local function DecodeAbil(tag, species)
    local out = { 0, 0, 0 }
    if not species then return out end
    local list = C_PetJournal.GetPetAbilityList(species)
    if type(list) ~= "table" then return out end
    for t = 1, 3 do
        local choice = tonumber(tag:sub(t, t), 32)
        if choice == 1 then out[t] = list[t] or 0
        elseif choice == 2 then out[t] = list[t + 3] or 0 end
    end
    return out
end

-- Turns a petTag into a payload entry. Returns kind + data: "pet" {species,breed,abil} |
-- "random" N | "special" "leveling"/"ignored" | "skip". Rematch special tags
-- (process/petTags.lua): ZL leveling, ZI ignored, ZR<n> random (n = type 0..10), ZN/ZU
-- without a usable equivalent.
local function DecodeTag(tag)
    if type(tag) ~= "string" or tag == "" then return "skip" end
    if tag == "ZL" then return "special", "leveling" end
    if tag == "ZI" then return "special", "ignored" end
    local rt = tag:match("^ZR(%w+)")
    if rt then return "random", tonumber(rt, 32) end
    if tag:sub(1, 1) == "Z" then return "skip" end

    local species = tonumber(tag:sub(5, -1), 32)
    if not species then return "skip" end
    local breedID = tonumber(tag:sub(4, 4), 32) or 0
    return "pet", { species = species, breed = MVL.GetBreedName(breedID) or "0", abil = DecodeAbil(tag, species) }
end

-- Parses a Rematch team string (a single team). Format:
-- Name:npc,npc:tag1:tag2:tag3:[P:...:][N:notes]  (line breaks in the notes are escaped
-- as "\n" -> they are restored). Returns a TeamShare payload, or nil if the string is
-- not recognized.
function Xufu.Parse(text)
    if type(text) ~= "string" then return nil end
    text = text:gsub("\r", ""):gsub("^%s+", "")

    -- Mandatory base + extras (Lua "." also matches "\n": multiline extras are
    -- captured).
    local teamStr, extras = text:match("^([^\n]-:[%w,]*:%w*:%w*:%w*:)(.*)$")
    if not teamStr then return nil end
    local name, npcIDs, t1, t2, t3 = teamStr:match("^([^\n]-):([%w,]*):(%w*):(%w*):(%w*):$")
    if not name then return nil end

    local payload = {
        name = name:gsub("^%s+", ""):gsub("%s+$", ""),
        pets = {}, random = {}, special = {},
    }

    local tags = { t1, t2, t3 }
    for i = 1, 3 do
        local kind, data = DecodeTag(tags[i])
        if kind == "pet" then payload.pets[i] = data
        elseif kind == "random" then payload.random[i] = data
        elseif kind == "special" then payload.special[i] = data end
    end

    -- Targets (base32 npcIDs, comma separated).
    if npcIDs ~= "" then
        local targets = {}
        for id in npcIDs:gmatch("[^,]+") do
            local n = tonumber(id, 32)
            if n then targets[#targets + 1] = n end
        end
        if #targets > 0 then payload.targets = targets end
    end

    -- Extras: notes (N:...) and embedded script. Preferences (P:...) are not carried by
    -- the MVL format.
    if extras and extras ~= "" then
        local notes = extras:match("N:(.+)$")
        if notes then
            local script
            payload.notes, script = ns.SplitNotes(notes)
            if script then payload.scriptBlob = "code:" .. script end
        end
    end

    return payload
end

-- Detects a xufu/Rematch "team header" line (Name:npcs:tag1:tag2:tag3:). Only used to
-- split a batch of several codes pasted one after another (whole category import); the
-- real validation is still Xufu.Parse, which silently rejects any false positive of the
-- split.
local function IsHeaderLine(line)
    return line:match("^[^\n]-:[%w,]*:%w*:%w*:%w*:") ~= nil
end

-- Splits a text containing SEVERAL xufu codes pasted one after another (e.g. a strategy
-- page copied as is) into as many payloads. Each block runs from a header line to the
-- next one (or the end of the text); each block is decoded by Xufu.Parse (no duplicated
-- decoding logic).
function Xufu.ParseMulti(text)
    if type(text) ~= "string" then return nil end
    -- Normalizes line breaks: real ones (\r\n) AND literal ones (the two characters
    -- "\n", as Xufu exports them when several teams are copied one after another) into
    -- real line breaks. Xufu.Parse already unescapes "\n" in the notes: on text already
    -- normalized here that unescaping is a no-op, nothing breaks.
    text = text:gsub("\r\n", "\n"):gsub("\r", "\n"):gsub("\\n", "\n")
    local starts = {}
    local pos = 1
    for line in (text .. "\n"):gmatch("(.-)\n") do
        if IsHeaderLine(line) then starts[#starts + 1] = pos end
        pos = pos + #line + 1
    end
    if #starts == 0 then return nil end
    local payloads = {}
    for k, s in ipairs(starts) do
        local e = starts[k + 1] and (starts[k + 1] - 1) or #text
        local p = Xufu.Parse(text:sub(s, e))
        if p then payloads[#payloads + 1] = p end
    end
    return #payloads > 0 and payloads or nil
end

-- Registers with MVL (automatic detection on import).
MVL.RegisterStringImporter(Xufu.Parse)
MVL.RegisterCategoryStringImporter(Xufu.ParseMulti)
