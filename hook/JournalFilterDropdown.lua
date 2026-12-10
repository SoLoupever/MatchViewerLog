local addonName, ns = ...

-- ====================================================
-- JOURNALFILTERDROPDOWN — le bouton Filtre natif du journal Blizzard
-- (PetJournal.FilterDropdown) est prete a la colonne gauche, a droite de la
-- recherche, tant que la fenetre MVL est visible. Il est rendu au journal
-- (parent + ancres d'origine) des que MVL se cache : le journal Blizzard
-- reste intact. Le menu et ses filtres sont ceux de Blizzard (C_PetJournal).
-- ====================================================

ns.RegisterModule("JournalFilterDropdown", {})

local MARGIN = 8
local saved, adopted = nil, false

local function Adopt()
    local dd = PetJournal and PetJournal.FilterDropdown
    local left = ns.Frame and ns.Frame.left
    if not (dd and left) or adopted then return end

    if not saved then
        saved = { parent = dd:GetParent(), level = dd:GetFrameLevel(), points = {} }
        for i = 1, dd:GetNumPoints() do saved.points[i] = { dd:GetPoint(i) } end
    end

    dd:SetParent(left)
    dd:ClearAllPoints()
    dd:SetPoint("TOPRIGHT", left, "TOPRIGHT", -(MARGIN + 2), -11)
    dd:SetFrameLevel(left:GetFrameLevel() + 5)

    -- La recherche cede la place au bouton.
    local search = ns.Frame.search
    if search then
        search:SetPoint("TOPRIGHT", left, "TOPRIGHT", -(dd:GetWidth() + MARGIN + 12), -8)
    end
    adopted = true
end

local function Release()
    if not adopted then return end
    local dd = PetJournal and PetJournal.FilterDropdown
    adopted = false
    if not (dd and saved) then return end
    dd:SetParent(saved.parent)
    dd:ClearAllPoints()
    for _, p in ipairs(saved.points) do dd:SetPoint(unpack(p)) end
    dd:SetFrameLevel(saved.level)
end

ns.On("MVL_FRAME_SHOW", Adopt)
ns.On("MVL_FRAME_HIDE", Release)
