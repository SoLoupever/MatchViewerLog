local addonName, ns = ...

-- ====================================================
-- TEAMEXPORTDIALOG — fenetre d'export de l'equipe chargee. Codec :
-- ns.TeamShare ; apparence : ns.Style (theme actif).
-- ====================================================

local Export = ns.RegisterModule("TeamExportDialog", {})

local TeamShare = ns.TeamShare

local W, PAD = 480, 16
local CONTENT_H = 240
local ROW_H, ROW_STEP, ICON = 28, 30, 24
local BLUE_HEX = "|cff8fd3ff"

local dlg

local function Label(parent, font, ...)
    local fs = parent:CreateFontString(nil, "OVERLAY", font)
    fs:SetPoint(...)
    fs:SetJustifyH("LEFT"); fs:SetWordWrap(false)
    return fs
end

local function BuildRow(i)
    local row = CreateFrame("Frame", nil, dlg.body)
    row:SetHeight(ROW_H)
    row:SetPoint("TOPLEFT", PAD, -(dlg.top + (i - 1) * ROW_STEP))
    row:SetPoint("RIGHT", -PAD, 0)

    Label(row, "GameFontDisable", "LEFT", 4, 0):SetText(i)
    row.icon = ns.Style.IconFrame(row, ICON)
    row.icon:SetPoint("LEFT", 22, 0)
    row.lock = row.icon:CreateTexture(nil, "OVERLAY", nil, 2)
    row.lock:SetSize(14, 14); row.lock:SetPoint("CENTER")
    row.lock:SetTexture("Interface\\PetBattles\\PetBattle-LockIcon")
    row.name = Label(row, "GameFontHighlight", "LEFT", 56, 0)
    row.breed = Label(row, "GameFontNormal", "LEFT", row.name, "RIGHT", 8, 0)
    row.breed:SetTextColor(0.56, 0.83, 1)

    row.abil = {}
    for a = 1, 3 do
        local b = ns.Style.IconFrame(row, ICON)
        if a == 1 then b:SetPoint("LEFT", row.breed, "RIGHT", 14, 0)
        else b:SetPoint("LEFT", row.abil[a - 1], "RIGHT", 4, 0) end
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        row.abil[a] = b
    end
    return row
end

local function SetName(row, text, maxW)
    row.name:SetWidth(0)
    row.name:SetText(text)
    if row.name:GetStringWidth() > maxW then row.name:SetWidth(maxW) end
end

local function SetRowIcon(row, texture, l, r, t, b)
    row.icon:SetShown(texture ~= nil)
    if not texture then return end
    row.icon.icon:SetTexture(texture)
    row.icon.icon:SetTexCoord(l or 0.08, r or 0.92, t or 0.08, b or 0.92)
    row.icon:SetColor(unpack(ns.Style.COL.edge))
end

-- Emplacement non possede : grise, cadenas, attaques demandees.
local function FillUnowned(row, u)
    local name, icon = C_PetJournal.GetPetInfoBySpeciesID(u.species)
    SetRowIcon(row, icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.icon.icon:SetDesaturated(true)
    row.lock:Show()
    SetName(row, "|cffb3b3b3" .. (name or "?") .. "|r", 230)
    row.breed:SetText((u.breed and u.breed ~= "0") and u.breed or "")
    for a = 1, 3 do
        local id, b = u.abil and u.abil[a], row.abil[a]
        if id and id ~= 0 then
            local _, tex = C_PetJournal.GetPetAbilityInfo(id)
            b.icon:SetTexture(tex)
            b.icon:SetDesaturated(true)
            b:SetColor(unpack(ns.Style.COL.edge))
            b:Show()
        end
    end
end

local function FillRow(i)
    local c, row = ns.Teams.current, dlg.rows[i]
    row.breed:SetText("")
    row.lock:Hide(); row.icon.icon:SetDesaturated(false)
    for a = 1, 3 do row.abil[a]:Hide(); row.abil[a].icon:SetDesaturated(false) end

    local kind = c.random[i]
    if kind == ns.RANDOM_XP then
        SetRowIcon(row, nil)
        SetName(row, BLUE_HEX .. ns.L("SLOT_RANDOM_XP") .. "|r", 360)
    elseif kind then
        local typeName = (kind == 0) and ns.L("RAND_ANY_TYPE") or _G["BATTLE_PET_NAME_" .. kind] or ("#" .. kind)
        local tex = kind ~= 0 and ns.TypeIcon(kind) or nil
        SetRowIcon(row, tex, unpack(ns.Style.TYPE_COORDS))
        SetName(row, BLUE_HEX .. ns.L("SLOT_RANDOM") .. " : " .. typeName
            .. ns.Teams.RandomSuffix(c.randomLevel[i], c.randomBreed[i]) .. "|r", 360)
    elseif c.special[i] then
        SetRowIcon(row, nil)
        SetName(row, "|cffffd200" .. ns.L("SLOT_IGNORED") .. "|r", 360)
    else
        local u = c.unowned[i]
        if u then FillUnowned(row, u); return end
        local info = c.pets[i] and ns.Teams.GetPetDisplay(c.pets[i])
        if not info then
            SetRowIcon(row, nil)
            SetName(row, "|cff808080" .. ns.L("SLOT_EMPTY") .. "|r", 360)
            return
        end
        SetRowIcon(row, info.icon)
        SetName(row, info.name, 230)
        row.breed:SetText(info.breed or "")

        -- Bordures a la couleur de la rarete.
        local q = info.rarity and ITEM_QUALITY_COLORS[info.rarity - 1]
        if q then row.icon:SetColor(q.r, q.g, q.b) end
        local abil = ns.Teams.GetSlotAbilities(i)
        for a = 1, 3 do
            local b = row.abil[a]
            if abil and abil[a] and abil[a].icon then
                b.icon:SetTexture(abil[a].icon)
                if q then b:SetColor(q.r, q.g, q.b) end
                b:Show()
            end
        end
    end
end

-- Meme condition que le contenu du code (HasPets ignore les non possedees).
local function HasContent()
    return ns.Teams.HasPets() or next(ns.Teams.current.unowned) ~= nil
end

-- Seuls le code et l'etat du script dependent des cases.
local function RefreshCode()
    local code, hasScript = "", false
    if HasContent() then
        local payload = TeamShare.BuildPayload(dlg.breedChk:GetChecked(), dlg.notesChk:GetChecked())
        hasScript = (payload.scriptBlob or "") ~= ""
        code = TeamShare.Encode(payload)
    end
    dlg.edit:SetText(code)
    dlg.scriptFS:SetText(hasScript
        and ("|A:common-icon-checkmark:14:14|a |cff70d060" .. ns.L("EXPORT_SCRIPT_INCLUDED") .. "|r")
        or ("|cff808080" .. ns.L("EXPORT_SCRIPT_NONE") .. "|r"))
end

local function MakeOption(x, y, label, tip)
    local b = ns.Style.CheckBox(dlg.body, label)
    b:SetPoint("LEFT", dlg.body, "TOPLEFT", x, y)
    b.text:SetWidth(150)
    b:SetMotionScriptsWhileDisabled(true)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.L(tip), nil, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    b:SetScript("OnClick", RefreshCode)
    return b
end

local function BuildCodeBox(top)
    local box = ns.Style.CodeBox(dlg.body)
    box:SetPoint("TOPLEFT", PAD, -top)
    box:SetPoint("BOTTOMRIGHT", -PAD, dlg.footer)

    local sf = CreateFrame("ScrollFrame", "MatchViewerLogExportScroll", box, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 10, -8); sf:SetPoint("BOTTOMRIGHT", -(ns.Style.SCROLL_INSET + 8), 8)
    ns.ScrollSkin.Apply(sf)

    local edit = CreateFrame("EditBox", nil, sf)
    edit:SetMultiLine(true); edit:SetAutoFocus(false)
    edit:SetFontObject("ChatFontNormal")
    edit:SetWidth(W - PAD * 2 - ns.Style.SCROLL_INSET - 18)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    edit:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    sf:SetScrollChild(edit)
    dlg.edit = edit

    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function() edit:SetFocus() end)
end

local function Build()
    dlg = ns.Style.Window("MatchViewerLogExportDialog", W, CONTENT_H)
    dlg:SetTitle(ns.L("EXPORT_TITLE"))
    local body, top = dlg.body, dlg.top

    dlg.rows = {}
    for i = 1, 3 do dlg.rows[i] = BuildRow(i) end

    Label(body, "GameFontNormal", "TOPLEFT", PAD, -(top + 100)):SetText(ns.L("EXPORT_OPTIONS"))

    local y = -(top + 132)
    dlg.breedChk = MakeOption(PAD, y, ns.L("EXPORT_BREED_SHORT"), "EXPORT_BREED_TIP")
    dlg.notesChk = MakeOption(PAD + 190, y, "", "EXPORT_NOTES_TIP")
    dlg.scriptFS = Label(body, "GameFontHighlightSmall", "RIGHT", body, "TOPRIGHT", -PAD, y)

    BuildCodeBox(top + 152)

    local action = ns.Style.Button(body, ns.L("EXPORT_SELECTALL"), 130, 24, {
        bg = { 0.16, 0.10, 0.22, 1 }, border = { 0.55, 0.35, 0.85, 1 },
    })
    action:SetPoint("BOTTOMRIGHT", -PAD, dlg.footerY)
    action:SetScript("OnClick", function() dlg.edit:SetFocus(); dlg.edit:HighlightText() end)

    dlg.hintFS = Label(body, "GameFontDisableSmall", "LEFT", body, "BOTTOMLEFT", PAD, dlg.footerY + 12)
    dlg.hintFS:SetPoint("RIGHT", action, "LEFT", -10, 0)

    ns.On("SHARE_WINDOW_OPEN", function(owner) if owner ~= "export" then dlg:Hide() end end)
end

function TeamShare.OpenExport()
    if not dlg then Build() end
    ns.Fire("SHARE_WINDOW_OPEN", "export")

    for i = 1, 3 do FillRow(i) end

    local hasNotes = ns.Teams.GetNotes(ns.Teams.current.sourceTeamID) ~= ""
    dlg.breedChk:SetChecked(false)
    dlg.notesChk:SetChecked(false)
    dlg.notesChk:SetEnabled(hasNotes)
    dlg.notesChk:SetAlpha(hasNotes and 1 or 0.45)
    dlg.notesChk.text:SetText(ns.L(hasNotes and "EXPORT_NOTES_LABEL" or "EXPORT_NOTES_NONE"))

    dlg.hintFS:SetText(ns.L(HasContent() and "EXPORT_HINT" or "EXPORT_NO_TEAM"))
    RefreshCode()
    dlg:Show(); dlg:Raise()
end
