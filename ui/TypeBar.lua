local addonName, ns = ...

-- ====================================================
-- TYPEBAR: Type / Strong vs / Weak vs bar + 10 types, at the top of the left column
-- (under the search). Drives the native C_PetJournal filter and fires ROSTER_REFRESH so
-- LeftPanel rebuilds the list.
-- ====================================================

ns.RegisterModule("TypeBar", {})

local bar, typeBtns, tabBtns, levelBtns, dupeBtn = nil, {}, {}, {}, nil
local state = { mode = "type", type = nil }
local COL = ns.Style.COL
local TAB_H = 20
local ROW2_Y = -28     -- row of round filters, under the tabs

-- Level filter shared with LeftPanel: nil | "max" (25) | "notmax".
ns.LevelFilter = ns.LevelFilter or nil
-- "Duplicates" filter (independent): true = only species owned more than once.
ns.DupeFilter = ns.DupeFilter or nil

local function TypeIcon(t)
    -- GetPetTypeTexture returns the single icon (the one of the Blizzard list). We avoid
    -- Interface\PetBattles\PetIcon-*, which is a 2-image sprite.
    if GetPetTypeTexture then return GetPetTypeTexture(t) end
    if PET_TYPE_SUFFIX and PET_TYPE_SUFFIX[t] then
        return "Interface\\PetBattles\\PetIcon-" .. PET_TYPE_SUFFIX[t]
    end
end
local function TypeName(t) return _G["BATTLE_PET_NAME_" .. t] or tostring(t) end

local function ResolveTarget()
    if state.mode == "strong" then return ns.STRONG_AGAINST[state.type] end
    if state.mode == "tough"  then return ns.TOUGH_AGAINST[state.type]  end
    return state.type
end

local function ApplyFilter()
    if not C_PetJournal.SetPetTypeFilter then return end
    if not state.type then
        C_PetJournal.SetAllPetTypesChecked(true)
    else
        local target = ResolveTarget()
        C_PetJournal.SetAllPetTypesChecked(false)
        if target then C_PetJournal.SetPetTypeFilter(target, true) end
    end
    ns.Fire("ROSTER_REFRESH")
end

local function UpdateVisuals()
    for mode, b in pairs(tabBtns) do b:SetActive(mode == state.mode) end
    for i, b in ipairs(typeBtns) do
        -- Gold ring around the circle if selected.
        b.ring:SetShown(state.type == i)
    end
    for _, b in pairs(levelBtns) do
        local c = (ns.LevelFilter == b.kind) and COL.gold or COL.edge
        b:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end
    if dupeBtn then
        local c = ns.DupeFilter and COL.gold or COL.edge
        dupeBtn:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end
end

local function MakeTab(mode, label, x, w)
    local b = ns.Style.Button(bar, label, w, TAB_H, {
        bg = COL.card, border = COL.border, text = { 0.78, 0.88, 0.35 },
        activeBg = COL.navy, activeBorder = COL.blue, activeText = { 1, 1, 1 },
    })
    b:SetPoint("TOPLEFT", x, 0)
    b:SetScript("OnClick", function()
        state.mode = mode; UpdateVisuals()
        if state.type then ApplyFilter() end
    end)
    tabBtns[mode] = b
end

local function MakeType(petType, x, size)
    local b = CreateFrame("Button", nil, bar)
    b:SetSize(size, size)
    b:SetPoint("TOPLEFT", x, ROW2_Y)
    -- Gold ring (shown by UpdateVisuals when the type is selected).
    b.ring = b:CreateTexture(nil, "BACKGROUND")
    b.ring:SetAllPoints(); b.ring:SetColorTexture(1, 0.82, 0, 1); b.ring:Hide()
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1); icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture(TypeIcon(petType))
    -- The sharp icon is a sub-region of the PetIcon-* atlas (same TexCoords as
    -- Blizzard's pet card, whatever the type).
    icon:SetTexCoord(unpack(ns.Style.TYPE_COORDS))
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.18)
    b:SetScript("OnClick", function()
        -- Explicit toggle: "cond and nil or x" can never return nil.
        if state.type == petType then state.type = nil else state.type = petType end
        UpdateVisuals(); ApplyFilter()
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(TypeName(petType), 1, 1, 1); GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    typeBtns[petType] = b
end

-- Level filter button: same style as the types, but a number in the center. kind = "max"
-- (25) or "notmax" (1). Can be combined with a type.
local function MakeLevel(kind, label, tip, x, size)
    local b = CreateFrame("Button", nil, bar, "BackdropTemplate")
    b:SetSize(size, size)
    b:SetPoint("TOPLEFT", x, ROW2_Y)
    ns.Style.Paint(b, COL.card, COL.edge, true)
    b.kind = kind
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t:SetPoint("CENTER"); t:SetText(label); t:SetTextColor(1, 0.82, 0)
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.25)
    b:SetScript("OnClick", function()
        if ns.LevelFilter == kind then ns.LevelFilter = nil else ns.LevelFilter = kind end
        UpdateVisuals(); ns.Fire("ROSTER_REFRESH")
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(tip, 1, 1, 1); GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    levelBtns[kind] = b
end

-- "Duplicates" filter button: same plate as the types, but a fixed icon. Independent
-- toggle (ns.DupeFilter), combinable with type + level filter.
local function MakeDupe(x, size)
    local b = CreateFrame("Button", nil, bar, "BackdropTemplate")
    b:SetSize(size, size)
    b:SetPoint("TOPLEFT", x, ROW2_Y)
    ns.Style.Paint(b, COL.card, COL.edge, true)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1); icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture(132599)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.25)
    b:SetScript("OnClick", function()
        ns.DupeFilter = (not ns.DupeFilter) or nil
        UpdateVisuals(); ns.Fire("ROSTER_REFRESH")
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(ns.L("FILTER_DUPES"), 1, 1, 1); GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    dupeBtn = b
end

local function Build()
    if bar then return end
    local left = ns.Frame and ns.Frame.left
    if not left then return end

    bar = CreateFrame("Frame", nil, left)
    bar:SetPoint("TOPLEFT", 6, -40)
    bar:SetPoint("TOPRIGHT", -6, -40)
    bar:SetHeight(46)

    local W = math.floor(left:GetWidth()) - 12
    if W < 180 then W = 272 end
    local gearW, gap = 18, 3
    local tabW = math.floor((W - gearW - 4 - 4) / 3)
    MakeTab("type",   ns.L("TAB_TYPE"),   0,              tabW)
    MakeTab("strong", ns.L("TAB_STRONG"), tabW + 2,       tabW)
    MakeTab("tough",  ns.L("TAB_TOUGH"),  (tabW + 2) * 2, tabW)

    local gear = CreateFrame("Button", nil, bar)
    gear:SetSize(gearW, gearW); gear:SetPoint("TOPRIGHT", 0, -1)
    local g = gear:CreateTexture(nil, "ARTWORK"); g:SetAllPoints()
    g:SetTexture("Interface\\Buttons\\UI-OptionsButton")
    gear:SetScript("OnClick", function()
        state.type = nil; ns.LevelFilter = nil; ns.DupeFilter = nil
        C_PetJournal.SetAllPetTypesChecked(true); UpdateVisuals(); ns.Fire("ROSTER_REFRESH")
    end)
    gear:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(ns.L("TYPEBAR_RESET_TIP"), 1, 1, 1); GameTooltip:Show()
    end)
    gear:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- 13 columns: "25" | 10 types | "1" | duplicates. The level filters frame the type
    -- row; the duplicates filter follows, all combinable.
    local n = ns.NUM_PET_TYPES
    local cols = n + 3
    local size = math.min(19, math.floor((W - (cols - 1) * gap) / cols))
    gap = (W - cols * size) / (cols - 1)
    MakeLevel("max", "25", ns.L("LEVELFILTER_MAX"), 0, size)
    for i = 1, n do MakeType(i, i * (size + gap), size) end
    MakeLevel("notmax", "1", ns.L("LEVELFILTER_NOTMAX"), (n + 1) * (size + gap), size)
    MakeDupe((n + 2) * (size + gap), size)

    UpdateVisuals()
end

ns.On("MVL_FRAME_READY", Build)
