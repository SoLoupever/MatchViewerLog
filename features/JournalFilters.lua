local addonName, ns = ...

-- ====================================================
-- JOURNALFILTERS: the left list reads the filtered Blizzard journal. The filters
-- (collected, battle/non-battle, sources, types, search) are global and persistent: they
-- are reset when the window is created, and restored if the journal comes back empty
-- while the player owns pets.
-- ====================================================

local Filters = ns.RegisterModule("JournalFilters", {})

-- Constants read at call time (defined by the client, not in Blizzard's Lua).
local FILTER_NAMES = {
    "LE_PET_JOURNAL_FILTER_COLLECTED",
    "LE_PET_JOURNAL_FILTER_NOT_COLLECTED",
    "LE_PET_JOURNAL_FILTER_TYPE_BATTLE_PETS",
    "LE_PET_JOURNAL_FILTER_TYPE_NON_COMBAT_PETS",
}

local HEAL_WINDOW = 3     -- seconds after opening during which a repair is attempted
local healUntil = 0

local function ResetCollection()
    local J = C_PetJournal
    if J.SetFilterChecked then
        for _, name in ipairs(FILTER_NAMES) do
            local id = _G[name]
            if id then J.SetFilterChecked(id, true) end
        end
    end
    if J.SetAllPetSourcesChecked then J.SetAllPetSourcesChecked(true) end
end

function Filters.ResetAll()
    ResetCollection()
    C_PetJournal.SetAllPetTypesChecked(true)
    ns.petSearchText = nil
    C_PetJournal.SetSearchFilter("")
    ns.Fire("ROSTER_REFRESH")
end

ns.On("MVL_FRAME_READY", Filters.ResetAll)

-- Journal empty despite owned pets: leftover Blizzard filter. Attempted only just after
-- opening (avoids breaking a deliberate type filter that would return nothing).
local function Heal()
    if GetTime() > healUntil then return end
    local num, owned = C_PetJournal.GetNumPets()
    if (num or 0) > 0 or (owned or 0) == 0 then return end
    if (C_PetJournal.GetSearchFilter and C_PetJournal.GetSearchFilter() or "") ~= "" then return end
    healUntil = 0
    if C_PetJournal.SetDefaultFilters then C_PetJournal.SetDefaultFilters() end
    ResetCollection()
    C_PetJournal.SetAllPetTypesChecked(true)
    ns.Fire("ROSTER_REFRESH")
    ns.Fire("MVL_JOURNAL_HEALED")
end

ns.On("MVL_FRAME_SHOW", function()
    healUntil = GetTime() + HEAL_WINDOW
    Heal()
    C_Timer.After(1, Heal)
end)
ns.RegisterWowEvent("PET_JOURNAL_LIST_UPDATE", Heal, true)

-- /mvl journal: raw state of the filters (empty list diagnostic).
function Filters.Diagnose()
    local J = C_PetJournal
    local num, owned = J.GetNumPets()
    print("|cff4da6ffMVL|r " .. ns.L("SLASH_JOURNAL_DIAG"))
    print("GetNumPets", num, owned)
    for _, name in ipairs(FILTER_NAMES) do
        local id = _G[name]
        print(name, id, id and J.IsFilterChecked and J.IsFilterChecked(id))
    end
    if J.IsUsingDefaultFilters then print("IsUsingDefaultFilters", J.IsUsingDefaultFilters()) end
    if J.GetSearchFilter then print("GetSearchFilter", "[" .. tostring(J.GetSearchFilter()) .. "]") end
    local types, sources = 0, 0
    for i = 1, J.GetNumPetTypes() do if J.IsPetTypeChecked(i) then types = types + 1 end end
    for i = 1, J.GetNumPetSources() do if J.IsPetSourceChecked(i) then sources = sources + 1 end end
    print("types", types, "/", J.GetNumPetTypes(), "sources", sources, "/", J.GetNumPetSources())
end
