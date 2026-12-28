local addonName, ns = ...

-- ====================================================
-- TEAMSHAREDIALOG: team import window and category export/import window (copyable code).
-- Team export: TeamExportDialog.lua. UI part of TeamShare: encoding/decoding and
-- applying the payload live in features/TeamShare.lua (ns.TeamShare); this file only
-- builds/drives the window around that codec.
-- ====================================================

local TeamShare = ns.TeamShare

-- a single frame reused, mode import / exportCat / importCat.
local dlg, RefreshExportCategoryCode

local function ShowDetected()
    if not (dlg.mode == "import" or dlg.mode == "importCat") then return end
    local text = dlg.edit:GetText()
    dlg.scriptFS:SetText("")
    if not text:find("%S") then dlg.detectFS:SetText(""); return end

    local isCat = dlg.mode == "importCat"
    local kind, data = ns.ImportDetect[isCat and "Category" or "Team"](text)
    local color, msg = "40e040"
    if kind == "mvl" then
        msg = ns.L("IMPORT_DETECT_MVL")
    elseif kind == "xufu" then
        msg = isCat and ns.L("IMPORT_DETECT_XUFU_N"):format(#data) or ns.L("IMPORT_DETECT_XUFU")
    elseif kind == "isCategory" then
        color, msg = "ffd200", ns.L("IMPORT_DETECT_IS_CAT")
    elseif kind == "isTeam" then
        color, msg = "ffd200", ns.L("IMPORT_DETECT_IS_TEAM")
    elseif kind == "needConverter" then
        color, msg = "ff6060", ns.L("IMPORT_NEED_CONVERTER")
    else
        color, msg = "ff6060", ns.L("IMPORT_BAD_CODE")
    end
    dlg.detectFS:SetText("|cff" .. color .. msg .. "|r")
end

local function EnsureDlg()
    if dlg then return dlg end
    dlg = CreateFrame("Frame", "MatchViewerLogShareDialog", UIParent, "BackdropTemplate")
    dlg:SetSize(420, 340); dlg:SetPoint("CENTER"); dlg:SetFrameStrata("DIALOG"); dlg:SetToplevel(true)
    dlg:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    dlg:SetBackdropColor(0.05, 0.05, 0.07, 0.98)
    dlg:EnableMouse(true); dlg:SetMovable(true); dlg:RegisterForDrag("LeftButton")
    dlg:SetScript("OnDragStart", dlg.StartMoving); dlg:SetScript("OnDragStop", dlg.StopMovingOrSizing)
    tinsert(UISpecialFrames, "MatchViewerLogShareDialog")
    ns.On("SHARE_WINDOW_OPEN", function(owner) if owner ~= "share" then dlg:Hide() end end)

    dlg.title = dlg:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dlg.title:SetPoint("TOP", 0, -14)

    local close = CreateFrame("Button", nil, dlg, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)

    -- Setup summary (inline icons).
    dlg.summary = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dlg.summary:SetPoint("TOPLEFT", 16, -38); dlg.summary:SetPoint("RIGHT", -16, 0)
    dlg.summary:SetJustifyH("LEFT"); dlg.summary:SetSpacing(4)

    dlg.scriptFS = dlg:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    dlg.scriptFS:SetPoint("TOPLEFT", dlg.summary, "BOTTOMLEFT", 0, -6)

    -- Category choice (import mode only). Picker reused from TeamDialog: the imported
    -- team goes straight into this category.
    dlg.catLabel = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dlg.catLabel:SetPoint("TOPLEFT", 16, -126)
    dlg.picker = ns.TeamDialog and ns.TeamDialog.MakeCategoryPicker(dlg) or nil
    if dlg.picker then
        dlg.picker:SetPoint("LEFT", dlg.catLabel, "RIGHT", 10, 0)
        dlg.picker:SetPoint("RIGHT", dlg, "RIGHT", -16, 0)
    end

    -- Name of the new category (importCat mode only, same spot as catLabel/picker: never
    -- visible together). If left empty, the name decoded from the code (MVL category) is
    -- the fallback.
    dlg.catNameLabel = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dlg.catNameLabel:SetPoint("TOPLEFT", 16, -126)
    dlg.catNameLabel:Hide()
    dlg.catNameEdit = CreateFrame("EditBox", nil, dlg, "InputBoxTemplate")
    dlg.catNameEdit:SetHeight(20); dlg.catNameEdit:SetAutoFocus(false)
    dlg.catNameEdit:SetPoint("LEFT", dlg.catNameLabel, "RIGHT", 14, 0)
    dlg.catNameEdit:SetPoint("RIGHT", dlg, "RIGHT", -16, 0)
    dlg.catNameEdit:Hide()

    -- Detected format of the pasted code (import modes).
    dlg.detectFS = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dlg.detectFS:SetPoint("TOPLEFT", 16, -105); dlg.detectFS:SetPoint("RIGHT", dlg, "RIGHT", -16, 0)
    dlg.detectFS:SetJustifyH("LEFT"); dlg.detectFS:SetWordWrap(true); dlg.detectFS:SetMaxLines(2)

    -- "Breed" checkbox (exportCat mode): include the exact breed of the pets in the code
    -- (the import on the other side becomes strict on breed) or not (breed "0" written,
    -- tolerant import by rarity/level, as before this checkbox). Unchecked by default,
    -- reset on every opening.
    dlg.breedChk = CreateFrame("CheckButton", nil, dlg, "UICheckButtonTemplate")
    dlg.breedChk:SetSize(22, 22); dlg.breedChk:SetPoint("TOPLEFT", 14, -100)
    dlg.breedChk.text = dlg.breedChk:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dlg.breedChk.text:SetPoint("LEFT", dlg.breedChk, "RIGHT", 2, 0)
    dlg.breedChk.text:SetText(ns.L("EXPORT_BREED_LABEL"))
    dlg.breedChk:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.L("EXPORT_BREED_TIP"), nil, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    dlg.breedChk:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local function OnOptionClick() RefreshExportCategoryCode(dlg.catID) end
    dlg.breedChk:SetScript("OnClick", OnOptionClick)

    -- "Notes" checkbox (exportCat mode): attach the notes of the category's teams to the
    -- code. On the same line as the breed checkbox, unchecked by default, reset on every
    -- opening; greyed if there is nothing to attach.
    dlg.notesChk = CreateFrame("CheckButton", nil, dlg, "UICheckButtonTemplate")
    dlg.notesChk:SetSize(22, 22); dlg.notesChk:SetPoint("LEFT", dlg.breedChk.text, "RIGHT", 14, 0)
    dlg.notesChk.text = dlg.notesChk:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    dlg.notesChk.text:SetPoint("LEFT", dlg.notesChk, "RIGHT", 2, 0)
    dlg.notesChk.text:SetText(ns.L("EXPORT_NOTES_LABEL"))
    dlg.notesChk:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.L("EXPORT_NOTES_TIP"), nil, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    dlg.notesChk:SetScript("OnLeave", function() GameTooltip:Hide() end)
    dlg.notesChk:SetScript("OnClick", OnOptionClick)

    -- Code area (multiline EditBox in a ScrollFrame).
    local box = CreateFrame("Frame", nil, dlg, "BackdropTemplate")
    box:SetPoint("TOPLEFT", 14, -150); box:SetPoint("BOTTOMRIGHT", -14, 46)
    box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    box:SetBackdropColor(0, 0, 0, 0.6); box:SetBackdropBorderColor(0.4, 0.4, 0.5, 1)

    local sf = CreateFrame("ScrollFrame", "MatchViewerLogShareScroll", box, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 6, -6); sf:SetPoint("BOTTOMRIGHT", -26, 6)
    ns.ScrollSkin.Apply(sf)

    local edit = CreateFrame("EditBox", nil, sf)
    edit:SetMultiLine(true); edit:SetAutoFocus(false)
    edit:SetFontObject("ChatFontNormal"); edit:SetWidth(360)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    local detect = ns.Coalesce(ShowDetected)
    edit:SetScript("OnTextChanged", function(_, userInput)
        if userInput and (dlg.mode == "import" or dlg.mode == "importCat") then detect() end
    end)
    sf:SetScrollChild(edit)
    dlg.edit = edit

    dlg.hintFS = dlg:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    dlg.hintFS:SetPoint("BOTTOMLEFT", 16, 20); dlg.hintFS:SetPoint("RIGHT", dlg, "RIGHT", -120, 0)
    dlg.hintFS:SetJustifyH("LEFT")

    -- Action button (Import / Select all), in the active theme.
    dlg.action = ns.Style.Button(dlg, "", 100, 22, {
        bg = { 0.16, 0.10, 0.22, 1 }, border = { 0.55, 0.35, 0.85, 1 },
    })
    dlg.action:SetPoint("BOTTOMRIGHT", -14, 14)

    return dlg
end

-- Text summary of a setup (from the loaded team).
local function ComposeSummary()
    local c = ns.Teams.current
    local lines = {}
    for i = 1, 3 do
        if c.random[i] then
            local t = c.random[i]
            if t == ns.RANDOM_XP then
                lines[i] = string.format("%d. |cff8fd3ff%s|r", i, ns.L("SLOT_RANDOM_XP"))
            else
                local tn = _G["BATTLE_PET_NAME_" .. t] or ("#" .. t)
                if t == 0 then tn = ns.L("RAND_ANY_TYPE") end
                tn = tn .. ns.Teams.RandomSuffix(c.randomLevel[i], c.randomBreed[i])
                lines[i] = string.format("%d. |cff8fd3ff%s : %s|r", i, ns.L("SLOT_RANDOM"), tn)
            end
        elseif c.special[i] then
            lines[i] = string.format("%d. |cffffd200%s|r", i, ns.L("SLOT_IGNORED"))
        elseif type(c.pets[i]) == "string" then
            local info = ns.Teams.GetPetDisplay(c.pets[i])
            local abil = ns.Teams.GetSlotAbilities(i)
            local icons = ""
            for a = 1, 3 do
                if abil and abil[a] and abil[a].icon then
                    icons = icons .. "|T" .. abil[a].icon .. ":16:16:0:0:64:64:5:59:5:59|t "
                end
            end
            local ic = info and info.icon and ("|T" .. info.icon .. ":18:18:0:0:64:64:5:59:5:59|t ") or ""
            lines[i] = string.format("%d. %s%s |cff8fd3ff%s|r  %s",
                i, ic, info and info.name or "?", info and info.breed or "", icons)
        else
            lines[i] = string.format("%d. |cff808080%s|r", i, ns.L("SLOT_EMPTY"))
        end
    end
    return table.concat(lines, "\n")
end

-- Text summary of a category (exportCat mode): name + list of its teams (not the slot
-- details, too dense for several teams).
local function ComposeCategorySummary(catID)
    local cat = ns.Cats and ns.Cats.GetByID(catID)
    local teams = ns.Cats and ns.Cats.TeamsIn(catID) or {}
    local lines = { string.format("|cff%s%s|r  (%d)",
        (cat and cat.color) or "ffd200", ns.Cats.DisplayName(cat), #teams) }
    for _, t in ipairs(teams) do lines[#lines + 1] = "- " .. (t.name or "?") end
    return table.concat(lines, "\n")
end

-- Rebuilds the displayed code (depends on the breed / notes checkboxes).
function RefreshExportCategoryCode(catID)
    if not (dlg and dlg.mode == "exportCat") then return end
    local code = TeamShare.EncodeCategory(catID, dlg.breedChk and dlg.breedChk:GetChecked(),
        dlg.notesChk and dlg.notesChk:GetChecked())
    dlg.edit:SetText(code or "")
end

-- Hides all the mode-specific fields: common starting point of the 3 Open*, each then
-- only shows what concerns it.
local function HideModeFields()
    dlg.catLabel:Hide(); if dlg.picker then dlg.picker:Hide() end
    dlg.catNameLabel:Hide(); dlg.catNameEdit:Hide()
    dlg.detectFS:SetText("")
    if dlg.breedChk then dlg.breedChk:Hide() end
    if dlg.notesChk then dlg.notesChk:Hide() end
end

-- Resets the notes checkbox when an export opens; greyed if there are no notes to attach
-- (hasNotes).
local function ResetNotesChk(hasNotes)
    if not dlg.notesChk then return end
    dlg.notesChk:SetChecked(false)
    dlg.notesChk:SetEnabled(hasNotes and true or false)
    dlg.notesChk.text:SetTextColor(hasNotes and 1 or 0.5, hasNotes and 1 or 0.5, hasNotes and 1 or 0.5)
    dlg.notesChk:Show()
end

-- optional categoryID: pre-fills the picker (right-click on a category).
function TeamShare.OpenImport(categoryID)
    EnsureDlg()
    ns.Fire("SHARE_WINDOW_OPEN", "share")
    dlg.mode = "import"
    HideModeFields()
    dlg.catLabel:SetText(ns.L("TEAMDLG_CATEGORY")); dlg.catLabel:Show()
    if dlg.picker then dlg.picker:SetCategory(categoryID or "group:none"); dlg.picker:Show() end
    dlg.title:SetText(ns.L("IMPORT_TITLE"))
    dlg.summary:SetText("")
    dlg.scriptFS:SetText("")
    dlg.hintFS:SetText(ns.L("IMPORT_HINT"))
    dlg.edit:SetText("")
    dlg.action:SetText(ns.L("IMPORT_DO"))
    dlg.action:SetScript("OnClick", function()
        local text = dlg.edit:GetText()
        local kind, payload = ns.ImportDetect.Team(text)
        if kind == "isCategory" or kind == "needConverter" then ShowDetected(); return end
        dlg.detectFS:SetText("")
        if not payload then
            dlg.scriptFS:SetText("|cffff6060" .. ns.L("IMPORT_BAD_CODE") .. "|r")
            return
        end
        local id, missing = TeamShare.ApplyPayload(payload, dlg.picker and dlg.picker:GetCategory() or nil)
        if id then
            dlg.summary:SetText(ComposeSummary())
            if missing and missing > 0 then
                dlg.scriptFS:SetText("|cffffd200" .. ns.L("IMPORT_MISSING"):format(missing) .. "|r")
            else
                dlg.scriptFS:SetText("|cff40e040" .. ns.L("IMPORT_OK") .. "|r")
            end
        else
            dlg.scriptFS:SetText("|cffff6060" .. ns.L("IMPORT_BAD_CODE") .. "|r")
        end
    end)
    dlg:Show(); dlg:Raise(); dlg.edit:SetFocus()
end

-- Exports a whole category (all its teams) as a single code.
function TeamShare.OpenExportCategory(catID)
    EnsureDlg()
    ns.Fire("SHARE_WINDOW_OPEN", "share")
    dlg.mode = "exportCat"
    dlg.catID = catID
    HideModeFields()
    if dlg.breedChk then dlg.breedChk:SetChecked(false); dlg.breedChk:Show() end
    dlg.title:SetText(ns.L("EXPORT_CAT_TITLE"))
    dlg.action:SetText(ns.L("EXPORT_SELECTALL"))

    local teams = ns.Cats and ns.Cats.TeamsIn(catID) or {}
    local anyNotes = false
    for _, t in ipairs(teams) do if t.notes and t.notes ~= "" then anyNotes = true; break end end
    ResetNotesChk(anyNotes)
    if #teams == 0 then
        dlg.summary:SetText("")
        dlg.scriptFS:SetText("")
        dlg.edit:SetText("")
        dlg.hintFS:SetText(ns.L("EXPORT_CAT_NO_TEAMS"))
        dlg:Show(); dlg:Raise()
        return
    end

    dlg.summary:SetText(ComposeCategorySummary(catID))
    local withScript = 0
    for _, t in ipairs(teams) do if ns.TeamHasScript(t.id) then withScript = withScript + 1 end end
    dlg.scriptFS:SetText(string.format(ns.L("EXPORT_CAT_SCRIPT_COUNT"), withScript, #teams))
    dlg.hintFS:SetText(ns.L("EXPORT_HINT"))
    RefreshExportCategoryCode(catID)
    dlg.action:SetScript("OnClick", function() dlg.edit:SetFocus(); dlg.edit:HighlightText() end)
    dlg:Show(); dlg:Raise()
end

-- Imports a whole category: MVL category code, or several Xufu codes pasted one after
-- another. optional existingCategoryID: joins an existing category instead of creating a
-- new one (the name field is then hidden, useless).
function TeamShare.OpenImportCategory(existingCategoryID)
    EnsureDlg()
    ns.Fire("SHARE_WINDOW_OPEN", "share")
    dlg.mode = "importCat"
    dlg.catID = existingCategoryID
    HideModeFields()
    if not existingCategoryID then
        dlg.catNameLabel:SetText(ns.L("IMPORT_CAT_NAME_LABEL")); dlg.catNameLabel:Show()
        dlg.catNameEdit:SetText(""); dlg.catNameEdit:Show()
    end
    dlg.title:SetText(ns.L("IMPORT_CAT_TITLE"))
    dlg.summary:SetText("")
    dlg.scriptFS:SetText("")
    dlg.hintFS:SetText(ns.L("IMPORT_CAT_HINT"))
    dlg.edit:SetText("")
    dlg.action:SetText(ns.L("IMPORT_DO"))
    dlg.action:SetScript("OnClick", function()
        local text = dlg.edit:GetText()
        local kind, data = ns.ImportDetect.Category(text)
        if kind == "isTeam" or kind == "needConverter" then ShowDetected(); return end
        dlg.detectFS:SetText("")
        local typed = (dlg.catNameEdit:GetText() or ""):trim()
        local catPayload
        if kind == "xufu" then
            if typed == "" and not dlg.catID then
                dlg.scriptFS:SetText("|cffff6060" .. ns.L("IMPORT_CAT_NEED_NAME") .. "|r")
                return
            end
            catPayload = { name = typed, color = nil, teams = data }
        elseif kind == "mvl" then
            catPayload = data
            if typed ~= "" then catPayload.name = typed end
        end
        if not catPayload then
            dlg.scriptFS:SetText("|cffff6060" .. ns.L("IMPORT_BAD_CODE") .. "|r")
            return
        end
        local catID, imported, missing = TeamShare.ApplyCategoryPayload(catPayload, dlg.catID)
        if catID then
            local catObj = ns.Cats and ns.Cats.GetByID(catID)
            local catName = catObj and ns.Cats.DisplayName(catObj) or catPayload.name
            dlg.summary:SetText(ComposeCategorySummary(catID))
            dlg.scriptFS:SetText("|cff40e040" .. string.format(ns.L("IMPORT_CAT_DONE"), imported, catName) .. "|r")
            if missing and missing > 0 then
                dlg.hintFS:SetText(ns.L("IMPORT_MISSING"):format(missing))
            end
        else
            dlg.scriptFS:SetText("|cffff6060" .. ns.L("IMPORT_BAD_CODE") .. "|r")
        end
    end)
    dlg:Show(); dlg:Raise(); dlg.edit:SetFocus()
end
