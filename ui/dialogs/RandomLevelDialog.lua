local addonName, ns = ...

-- Level (exact or range) and breeds of a random slot.

local Dialog = ns.RegisterModule("RandomLevelDialog", {})
ns.RandomLevelDialog = Dialog

local W, H, PAD = 300, 316, 20
local BOX_W, BTN_W, BTN_H, GAP = 112, 48, 30, 5
local ANY_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local dlg
local breedButtons, selected = {}, {}

local function Accent()
    return ns.Style.TYPE_COL[dlg.kind] or ns.Style.COL.gold
end

local function PaintBreed(b)
    ns.Style.SetToggle(b, selected[b.breed] and true or false, Accent())
end

local function Validate()
    local level = ns.Teams.MakeLevel(tonumber(dlg.from:GetText()), tonumber(dlg.to:GetText()))
    if not level then return end
    -- Without BPBID, keep the filter already saved.
    local breeds = dlg.breeds
    if ns.Breed.IsAvailable() then breeds = ns.Breed.FromSet(selected) end
    ns.Teams.SetRandom(dlg.slot, dlg.kind, level, breeds)
    dlg:Hide()
end

local function MakeText(font, point, x, y)
    local fs = dlg:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint(point, x, y)
    return fs
end

local function MakeInput(x, label)
    local COL = ns.Style.COL
    MakeText("GameFontHighlightSmall", "TOPLEFT", x, -68):SetText(label)
    local box = ns.Style.Box(dlg, COL.input, COL.edge)
    box:SetSize(BOX_W, 36); box:SetPoint("TOPLEFT", x, -84)
    local e = CreateFrame("EditBox", nil, box)
    e:SetAllPoints()
    e:SetFontObject("GameFontHighlightLarge")
    e:SetAutoFocus(false); e:SetNumeric(true); e:SetMaxLetters(2)
    e:SetJustifyH("CENTER")
    e:SetScript("OnEnterPressed", Validate)
    e:SetScript("OnEscapePressed", function() dlg:Hide() end)
    return e
end

local function BuildHeader()
    dlg.icon = dlg:CreateTexture(nil, "ARTWORK")
    dlg.icon:SetSize(32, 32); dlg.icon:SetPoint("TOPLEFT", PAD - 4, -11)

    dlg.title = dlg:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    dlg.title:SetPoint("LEFT", dlg.icon, "RIGHT", 10, 0)
    dlg.title:SetPoint("RIGHT", -44, 0)
    dlg.title:SetJustifyH("LEFT"); dlg.title:SetWordWrap(false)

    ns.Style.CloseButton(dlg, 26):SetPoint("TOPRIGHT", -10, -14)

    dlg.line = dlg:CreateTexture(nil, "ARTWORK")
    dlg.line:SetHeight(1)
    dlg.line:SetPoint("TOPLEFT", 4, -54); dlg.line:SetPoint("TOPRIGHT", -4, -54)
end

local function BuildBreeds()
    local title = MakeText("GameFontNormal", "TOPLEFT", PAD, -154)
    title:SetText(ns.L("RAND_BREEDS"))
    for i, breed in ipairs(ns.Breed.LIST) do
        local b = ns.Style.ToggleButton(dlg, breed, BTN_W, BTN_H)
        b:SetPoint("TOPLEFT", PAD + ((i - 1) % 5) * (BTN_W + GAP),
            -172 - math.floor((i - 1) / 5) * (BTN_H + GAP + 1))
        b.breed = breed
        b:SetScript("OnClick", function(self)
            selected[self.breed] = not selected[self.breed] or nil
            PaintBreed(self)
        end)
        breedButtons[i] = b
    end
    dlg.breedHint = MakeText("GameFontDisableSmall", "TOP", 0, -246)
end

local function Build()
    local COL = ns.Style.COL
    dlg = CreateFrame("Frame", "MatchViewerLogRandomLevelDialog", UIParent, "BackdropTemplate")
    dlg:SetSize(W, H); dlg:SetPoint("CENTER")
    dlg:SetFrameStrata("DIALOG"); dlg:SetToplevel(true)
    dlg:EnableMouse(true); dlg:SetMovable(true); dlg:RegisterForDrag("LeftButton")
    dlg:SetScript("OnDragStart", dlg.StartMoving); dlg:SetScript("OnDragStop", dlg.StopMovingOrSizing)
    tinsert(UISpecialFrames, "MatchViewerLogRandomLevelDialog")
    ns.Style.TypePanel(dlg, 190)

    BuildHeader()

    dlg.from = MakeInput(PAD, ns.L("RAND_FROM"))
    dlg.to = MakeInput(W - PAD - BOX_W, ns.L("RAND_MAX"))
    dlg.sep = MakeText("GameFontHighlight", "TOP", 0, -96)
    dlg.sep:SetText(ns.L("RAND_TO"))

    local empty = dlg.to:CreateFontString(nil, "OVERLAY", "GameFontDisableLarge")
    empty:SetPoint("CENTER"); empty:SetText("—")
    dlg.to:SetScript("OnTextChanged", function(self) empty:SetShown(self:GetText() == "") end)

    MakeText("GameFontDisableSmall", "TOP", 0, -128):SetText(ns.L("RAND_HINT"))

    BuildBreeds()

    local ok = ns.Style.Button(dlg, ns.L("RAND_OK"), W - PAD * 2, 34, {
        bg = { 0.45, 0.12, 0.10, 0.95 }, border = COL.gold, text = COL.gold,
        hover = COL.text, font = "GameFontNormal",
    })
    ok:SetPoint("BOTTOM", 0, 14)
    ok:SetScript("OnClick", Validate)

    -- With the MVL window closed, the choice no longer makes sense.
    ns.On("MVL_FRAME_HIDE", function() dlg:Hide() end)
end

local function ApplyType(label)
    local c = Accent()
    ns.Style.SetTypePanel(dlg, dlg.kind ~= 0 and dlg.kind or nil)
    local tex = ns.TypeIcon(dlg.kind ~= 0 and dlg.kind or nil)
    dlg.icon:SetTexture(tex or ANY_ICON)
    if tex then dlg.icon:SetTexCoord(unpack(ns.Style.TYPE_COORDS))
    else dlg.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    dlg.title:SetText(label)
    dlg.title:SetTextColor(c[1], c[2], c[3])
    dlg.sep:SetTextColor(c[1], c[2], c[3])
    dlg.line:SetColorTexture(c[1], c[2], c[3], 0.35)
end

function Dialog.Open(slot, kind, label)
    if not dlg then Build() end
    dlg.slot, dlg.kind = slot, kind

    local lo, hi
    dlg.breeds = nil
    if ns.Teams.GetRandomType(slot) == kind then
        lo, hi = ns.Teams.LevelRange(ns.Teams.GetRandomLevel(slot))
        dlg.breeds = ns.Teams.GetRandomBreed(slot)
    end
    ApplyType(label)

    local set, available = ns.Breed.ToSet(dlg.breeds) or {}, ns.Breed.IsAvailable()
    wipe(selected)
    for _, b in ipairs(breedButtons) do
        selected[b.breed] = set[b.breed]
        PaintBreed(b)
        b:SetEnabled(available)
        b:SetAlpha(available and 1 or 0.4)
    end
    dlg.breedHint:SetText(ns.L(available and "RAND_BREED_HINT" or "RAND_BREED_MISSING"))

    lo = lo or ns.MAX_PET_LEVEL
    dlg.from:SetText(tostring(lo))
    dlg.to:SetText((hi and hi ~= lo) and tostring(hi) or "")
    dlg:Show(); dlg:Raise()
    dlg.from:SetFocus(); dlg.from:HighlightText()
end
