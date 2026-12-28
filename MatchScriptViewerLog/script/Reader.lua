local addonName, ns = ...

-- ====================================================
-- READER: reads a script once and turns it into a tree of steps. It uses the usual pet
-- battle script writing, so that existing and shared scripts keep working:
--   action(argument) [condition & condition]
--   if [condition] ... endif      (or ei)
--   -- comment
-- A step is { text, tests, move, arg } or, for an "if" block, { tests, steps }.
-- Nothing here looks at the battle: errors found are writing errors only.
-- ====================================================

local Engine = ns.Engine
local Field = Engine.Field

local function Fail(message, ...)
    error(message:format(...), 0)
end

local COMPARE = {
    ["="]  = function(a, b) return a == b end,
    ["=="] = function(a, b) return a == b end,
    ["!="] = function(a, b) return a ~= b end,
    [">"]  = function(a, b) return a > b end,
    ["<"]  = function(a, b) return a < b end,
    [">="] = function(a, b) return a >= b end,
    ["<="] = function(a, b) return a <= b end,
    ["~"]  = function(a, set) return set[a] == true end,
    ["!~"] = function(a, set) return not set[a] end,
}
local CHOICE_OPS = { ["="] = true, ["=="] = true, ["!="] = true, ["~"] = true, ["!~"] = true }

-- Splits on dots, except inside parentheses (names may contain dots).
local function DotParts(text)
    local parts, current, inside = {}, "", false
    for char in text:gmatch(".") do
        if char == "." and not inside then
            parts[#parts + 1], current = current, ""
        else
            if char == "(" then inside = true elseif char == ")" then inside = false end
            current = current .. char
        end
    end
    parts[#parts + 1] = current
    return parts
end

local function ReadValue(spec, raw, source)
    local value = spec.value(tonumber(raw) or raw)
    if value == nil then Fail("Invalid Condition: `%s` (bad value)", source) end
    return value
end

-- One condition -> a function returning true or false for the current battle state.
local function ReadTest(source)
    local negate, subject, op, raw = source:match("^(!?)([^!=<>~]+)%s*([!=<>~]*)%s*(.*)$")
    if not negate then Fail("Invalid Condition: `%s`", source) end

    local parts, first = DotParts(strtrim(subject)), 1
    local head, petName = Field.SplitCall(parts[1])
    local side = Field.Side(head)
    if side then first = 2 else petName = nil end
    if not parts[first] then Fail("Invalid Condition: `%s`", source) end

    local name, arg = Field.SplitCall(parts[first])
    if parts[first + 1] then name = name .. "." .. parts[first + 1] end

    local spec = Engine.Checks[name]
    if not spec then Fail("Invalid Condition: `%s` (unknown word `%s`)", source, name) end
    if spec.side == "required" and not side then Fail("Invalid Condition: `%s` (needs self. or enemy.)", source) end
    if spec.side == "none" and side then Fail("Invalid Condition: `%s` (no self. or enemy. here)", source) end
    if not spec.pet and petName ~= nil then Fail("Invalid Condition: `%s` (no pet name here)", source) end
    if not spec.arg and arg ~= nil then Fail("Invalid Condition: `%s` (no argument here)", source) end
    if arg ~= nil then arg = tonumber(arg) or arg end

    local function Read()
        local pet = side and Field.Pet(side, petName)
        local value = arg
        if spec.arg == "ability" then value = Field.Ability(side, pet, arg) end
        return spec.read(side, pet, value)
    end

    if spec.kind == "flag" then
        if op ~= "" or raw ~= "" then Fail("Invalid Condition: `%s` (takes no value)", source) end
        local expected = negate ~= "!"
        return function() return (not not Read()) == expected end
    end

    if negate == "!" then Fail("Invalid Condition: `%s` (`!` not allowed)", source) end
    if op == "" or raw == "" then Fail("Invalid Condition: `%s` (needs a value)", source) end
    local compare = COMPARE[op]
    if not compare or (spec.kind == "choice" and not CHOICE_OPS[op]) then
        Fail("Invalid Condition: `%s` (bad operator)", source)
    end

    local expected
    if op == "~" or op == "!~" then
        expected = {}
        for _, item in ipairs({ strsplit(",", raw) }) do
            expected[ReadValue(spec, strtrim(item), source)] = true
        end
    else
        expected = ReadValue(spec, raw, source)
    end
    return function() return compare(Read(), expected) end
end

local function ReadTests(block)
    local tests = {}
    if not block then return tests end
    for _, piece in ipairs({ strsplit("&", block) }) do
        piece = strtrim(piece)
        if piece ~= "" then
            tests[#tests + 1] = ReadTest(piece)
        end
    end
    return tests
end

-- "/action [block]" -> "action", "block"
local function SplitLine(line)
    local action, block
    if line:find("[", 1, true) then
        action, block = line:match("^/?([^%[]-)%s*%[([^%]]+)%]$")
    else
        action = line:match("^/?(.+)$")
    end
    if not action then Fail("Invalid Line: `%s`", line) end
    return action, block
end

local function Read(code)
    local root = {}
    local open = { root }          -- stack of the blocks being filled
    for line in code:gmatch("[^\r\n]+") do
        line = strtrim(line)
        if line ~= "" and not line:find("^%-%-") then
            local action, block = SplitLine(line)
            local steps = open[#open]
            if action:find("^%-%-") then        -- "/-- comment", "-- note [x]"
                ReadTests(block)                   -- never played, conditions still checked
            elseif action == "endif" or action == "ei" then
                if #open == 1 then Fail("Invalid Script: if endif unpaired") end
                open[#open] = nil
            elseif action == "if" then
                local step = { tests = ReadTests(block), condition = block, steps = {} }
                steps[#steps + 1] = step
                open[#open + 1] = step.steps
            else
                local name, arg = Field.SplitCall(action)
                local move = Engine.Moves[name]
                if not move then Fail("Invalid Action: `%s`", action) end
                steps[#steps + 1] = { text = action, condition = block, tests = ReadTests(block), move = move, arg = arg }
            end
        end
    end
    if #open > 1 then Fail("Invalid Script: if endif unpaired") end
    return root
end

-- Returns the tree, or nil and an error message.
function Engine.Build(code)
    if type(code) ~= "string" then return nil, "No code" end
    local ok, result = pcall(Read, code)
    if ok then return result end
    return nil, result
end
