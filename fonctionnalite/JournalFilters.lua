local addonName, ns = ...

-- ====================================================
-- JOURNALFILTERS — la liste de gauche lit le journal Blizzard filtre.
-- Les filtres (collecte, combat/non-combat, sources, types, recherche) sont
-- globaux et persistants : on les remet a zero a la creation de la fenetre,
-- et on les retablit si le journal revient vide alors que le joueur
-- possede des mascottes.
-- ====================================================

local Filters = ns.RegisterModule("JournalFilters", {})

-- Constantes lues a l'appel (definies cote client, pas dans le Lua Blizzard).
local FILTER_NAMES = {
    "LE_PET_JOURNAL_FILTER_COLLECTED",
    "LE_PET_JOURNAL_FILTER_NOT_COLLECTED",
    "LE_PET_JOURNAL_FILTER_TYPE_BATTLE_PETS",
    "LE_PET_JOURNAL_FILTER_TYPE_NON_COMBAT_PETS",
}

local HEAL_WINDOW = 3     -- secondes apres l'ouverture ou on tente de reparer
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

-- Journal vide malgre des mascottes possedees : filtre Blizzard residuel.
-- Tentee seulement juste apres l'ouverture (evite de casser un filtre de
-- type volontaire qui ne renverrait rien).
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

-- /mvl journal : etat brut des filtres (diagnostic liste vide).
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
