local addonName, ns = ...

-- Niveau (precis ou plage) d'un slot aleatoire.

local Dialog = ns.RegisterModule("RandomLevelDialog", {})
ns.RandomLevelDialog = Dialog

local dlg

local function Validate()
    local level = ns.Teams.MakeLevel(tonumber(dlg.from:GetText()), tonumber(dlg.to:GetText()))
    if not level then return end
    ns.Teams.SetRandom(dlg.slot, dlg.kind, level)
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

local function Build()
    local COL = ns.Style.COL
    dlg = ns.Style.Box(UIParent, COL.bg, COL.border)
    dlg:SetSize(230, 150); dlg:SetPoint("CENTER")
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
    dlg.from, fromLabel = MakeInput(48)
    dlg.to, toLabel = MakeInput(140)
    fromLabel:SetText(ns.L("RAND_FROM"))
    toLabel:SetText(ns.L("RAND_TO"))

    local hint = dlg:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 12, -86); hint:SetPoint("TOPRIGHT", -12, -86)
    hint:SetText(ns.L("RAND_HINT"))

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
    if ns.Teams.GetRandomType(slot) == kind then
        lo, hi = ns.Teams.LevelRange(ns.Teams.GetRandomLevel(slot))
    end
    lo = lo or ns.MAX_PET_LEVEL
    dlg.from:SetText(tostring(lo))
    dlg.to:SetText((hi and hi ~= lo) and tostring(hi) or "")
    dlg:Show(); dlg:Raise()
    dlg.from:SetFocus(); dlg.from:HighlightText()
end
