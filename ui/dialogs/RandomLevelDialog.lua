local addonName, ns = ...

-- Niveau (precis ou plage) et breeds d'un slot aleatoire.

local Dialog = ns.RegisterModule("RandomLevelDialog", {})
ns.RandomLevelDialog = Dialog

local dlg
local checks = {}

local function CheckedBreeds()
    if not ns.Breed.IsAvailable() then return dlg.breeds end
    local set = {}
    for _, c in ipairs(checks) do
        if c:GetChecked() then set[c.breed] = true end
    end
    return ns.Breed.FromSet(set)
end

local function Validate()
    local level = ns.Teams.MakeLevel(tonumber(dlg.from:GetText()), tonumber(dlg.to:GetText()))
    if not level then return end
    ns.Teams.SetRandom(dlg.slot, dlg.kind, level, CheckedBreeds())
    dlg:Hide()
end

local function MakeInput(x)
    local e = CreateFrame("EditBox", nil, dlg, "InputBoxTemplate")
    e:SetSize(46, 22); e:SetPoint("TOPLEFT", x, -56)
    e:SetAutoFocus(false); e:SetNumeric(true); e:SetMaxLetters(2)
    e:SetJustifyH("CENTER")
    e:SetScript("OnEnterPressed", Validate)
    e:SetScript("OnEscapePressed", function() dlg:Hide() end)
    local label = e:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("BOTTOM", e, "TOP", -2, 2)
    return e, label
end

local function BuildBreeds()
    local title = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    title:SetPoint("TOP", 0, -106)
    title:SetText(ns.L("RAND_BREEDS"))
    for i, breed in ipairs(ns.Breed.LIST) do
        local c = CreateFrame("CheckButton", nil, dlg, "UICheckButtonTemplate")
        c:SetSize(22, 22)
        c:SetPoint("TOPLEFT", 12 + ((i - 1) % 5) * 50, -122 - math.floor((i - 1) / 5) * 24)
        local fs = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", c, "RIGHT", 0, 0); fs:SetText(breed)
        c.breed = breed
        checks[i] = c
    end
    dlg.breedHint = dlg:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    dlg.breedHint:SetPoint("TOPLEFT", 12, -174); dlg.breedHint:SetPoint("TOPRIGHT", -12, -174)
end

local function Build()
    local COL = ns.Style.COL
    dlg = ns.Style.Box(UIParent, COL.bg, COL.border)
    dlg:SetSize(270, 240); dlg:SetPoint("CENTER")
    dlg:SetFrameStrata("DIALOG"); dlg:SetToplevel(true)
    dlg:EnableMouse(true); dlg:SetMovable(true); dlg:RegisterForDrag("LeftButton")
    dlg:SetScript("OnDragStart", dlg.StartMoving); dlg:SetScript("OnDragStop", dlg.StopMovingOrSizing)
    _G.MatchViewerLogRandomLevelDialog = dlg
    tinsert(UISpecialFrames, "MatchViewerLogRandomLevelDialog")

    dlg.title = dlg:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dlg.title:SetPoint("TOP", 0, -12)
    local close = CreateFrame("Button", nil, dlg, "UIPanelCloseButton")
    close:SetSize(22, 22); close:SetPoint("TOPRIGHT", -2, -2)

    local fromLabel, toLabel
    dlg.from, fromLabel = MakeInput(68)
    dlg.to, toLabel = MakeInput(160)
    fromLabel:SetText(ns.L("RAND_FROM"))
    toLabel:SetText(ns.L("RAND_TO"))

    local hint = dlg:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 12, -86); hint:SetPoint("TOPRIGHT", -12, -86)
    hint:SetText(ns.L("RAND_HINT"))

    BuildBreeds()

    local ok = ns.Style.Button(dlg, ns.L("RAND_OK"), 110, 22, { border = COL.border, text = COL.gold })
    ok:SetPoint("BOTTOM", 0, 10)
    ok:SetScript("OnClick", Validate)

    -- La fenetre MVL fermee, le choix n'a plus de sens.
    ns.On("MVL_FRAME_HIDE", function() dlg:Hide() end)
end

function Dialog.Open(slot, kind, label)
    if not dlg then Build() end
    dlg.slot, dlg.kind = slot, kind
    dlg.title:SetText(label)

    local lo, hi
    dlg.breeds = nil
    if ns.Teams.GetRandomType(slot) == kind then
        lo, hi = ns.Teams.LevelRange(ns.Teams.GetRandomLevel(slot))
        dlg.breeds = ns.Teams.GetRandomBreed(slot)
    end
    local set, available = ns.Breed.ToSet(dlg.breeds) or {}, ns.Breed.IsAvailable()
    for _, c in ipairs(checks) do
        c:SetChecked(set[c.breed] or false)
        c:SetEnabled(available)
    end
    dlg.breedHint:SetText(ns.L(available and "RAND_BREED_HINT" or "RAND_BREED_MISSING"))
    lo = lo or ns.MAX_PET_LEVEL
    dlg.from:SetText(tostring(lo))
    dlg.to:SetText((hi and hi ~= lo) and tostring(hi) or "")
    dlg:Show(); dlg:Raise()
    dlg.from:SetFocus(); dlg.from:HighlightText()
end
