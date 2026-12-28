local addonName, ns = ...

-- ====================================================
-- JOURNALFILTERDROPDOWN: the native Filter button of the Blizzard journal
-- (PetJournal.FilterDropdown) is lent to the left column, right of the search box, while
-- the MVL window is visible. It is given back to the journal (original parent + anchors)
-- as soon as MVL hides: the Blizzard journal stays intact. The menu and its filters are
-- Blizzard's (C_PetJournal).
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

    -- The search box makes room for the button.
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
