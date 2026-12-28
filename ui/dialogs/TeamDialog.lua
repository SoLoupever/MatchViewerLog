local addonName, ns = ...

-- ====================================================
-- TEAMDIALOG: name + category window of a team. Two uses: OpenSave (save the current
-- setup: name + category) and OpenEdit (rename / move an already saved team). Also
-- exposes MakeCategoryPicker, a category picker reused on import (TeamShare). No
-- hardcoded string: everything through ns.L.
-- ====================================================

local TD = ns.RegisterModule("TeamDialog", {})
ns.TeamDialog = TD

local NONE = "group:none"

-- Colored label of a category (or "none" if nil/missing/none).
local function CatLabel(id)
    if not id or id == NONE then return ns.L("TEAMDLG_NO_CATEGORY") end
    local c = ns.Cats and ns.Cats.GetByID(id)
    if not c then return ns.L("TEAMDLG_NO_CATEGORY") end
    return "|cff" .. (c.color or "ffd200") .. ns.Cats.DisplayName(c) .. "|r"
end

-- Reusable category picker. The menu lists "none" + the real categories; Favorites is
-- left out (virtual: flag t.favorite, not a category field). The parent sets the width
-- through SetPoint.
function TD.MakeCategoryPicker(parent)
    local btn = ns.Style.Picker(parent)
    btn.selected = NONE
    local fs = btn.fs

    function btn:GetCategory() return self.selected end
    function btn:SetCategory(id)
        self.selected = id or NONE
        fs:SetText(CatLabel(self.selected))
    end

    btn:SetScript("OnClick", function(self)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:SetTag("MVL_CATPICKER")
            root:CreateButton(ns.L("TEAMDLG_NO_CATEGORY"), function() self:SetCategory(NONE) end)
            for _, c in ipairs(ns.Cats and ns.Cats.List() or {}) do
                -- group:none is already covered by the "Uncategorized" entry above.
                if c.id ~= "group:favorites" and c.id ~= NONE then
                    root:CreateButton("|cff" .. (c.color or "ffd200") .. ns.Cats.DisplayName(c) .. "|r", function()
                        self:SetCategory(c.id)
                    end)
                end
            end
        end)
    end)

    btn:SetCategory(NONE)
    return btn
end

local dlg

local function OnAccept()
    local name = dlg.edit:GetText()
    if not name or name:trim() == "" then return end
    name = name:trim()
    local cat = dlg.picker:GetCategory()
    if not ns.Teams then dlg:Hide(); return end
    if dlg.editID then
        ns.Teams.SetInfo(dlg.editID, name, cat)
    else
        ns.Teams.Save(name, cat)
    end
    dlg:Hide()
end

local function Build()
    if dlg then return dlg end
    dlg = CreateFrame("Frame", "MatchViewerLogTeamDialog", UIParent, "BackdropTemplate")
    dlg:SetSize(300, 172); dlg:SetPoint("CENTER"); dlg:SetFrameStrata("DIALOG"); dlg:SetToplevel(true)
    dlg:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 16,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    dlg:SetBackdropColor(0.05, 0.05, 0.07, 0.98)
    dlg:EnableMouse(true); dlg:SetMovable(true); dlg:RegisterForDrag("LeftButton")
    dlg:SetScript("OnDragStart", dlg.StartMoving); dlg:SetScript("OnDragStop", dlg.StopMovingOrSizing)
    tinsert(UISpecialFrames, "MatchViewerLogTeamDialog")

    dlg.title = dlg:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    dlg.title:SetPoint("TOP", 0, -14)

    local nl = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nl:SetPoint("TOPLEFT", 16, -42); nl:SetText(ns.L("CATDLG_NAME"))
    dlg.edit = CreateFrame("EditBox", nil, dlg, "InputBoxTemplate")
    dlg.edit:SetSize(246, 20); dlg.edit:SetPoint("TOPLEFT", 22, -58); dlg.edit:SetAutoFocus(false)
    dlg.edit:SetScript("OnEnterPressed", OnAccept)
    dlg.edit:SetScript("OnEscapePressed", function() dlg:Hide() end)

    local cl = dlg:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cl:SetPoint("TOPLEFT", 16, -92); cl:SetText(ns.L("TEAMDLG_CATEGORY"))
    dlg.picker = TD.MakeCategoryPicker(dlg)
    dlg.picker:SetPoint("TOPLEFT", 22, -108); dlg.picker:SetPoint("RIGHT", dlg, "RIGHT", -22, 0)

    dlg.ok = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
    dlg.ok:SetSize(96, 22); dlg.ok:SetPoint("BOTTOMRIGHT", -16, 14); dlg.ok:SetText(OKAY)
    dlg.ok:SetScript("OnClick", OnAccept)
    local cancel = CreateFrame("Button", nil, dlg, "UIPanelButtonTemplate")
    cancel:SetSize(96, 22); cancel:SetPoint("BOTTOMLEFT", 16, 14); cancel:SetText(CANCEL)
    cancel:SetScript("OnClick", function() dlg:Hide() end)

    return dlg
end

-- Saves the current setup (name + category). "Save" ALWAYS creates a new team
-- (Teams.Save, never an update): the default category is "none", never the one of the
-- last team loaded/saved (Teams.current.category), otherwise a team silently inherited
-- the last category used when confirming with Enter without reopening the picker.
function TD.OpenSave()
    Build()
    dlg.editID = nil
    dlg.title:SetText(ns.L("TEAMDLG_SAVE_TITLE"))
    local c = ns.Teams and ns.Teams.current
    dlg.edit:SetText(c and c.name or "")
    dlg.picker:SetCategory(NONE)
    dlg:Show(); dlg:Raise(); dlg.edit:SetFocus()
end

-- Renames / moves a saved team (right-click on a team).
function TD.OpenEdit(id)
    Build()
    local t = id and ns.DB and ns.DB.teams[id]
    if not t then return end
    dlg.editID = id
    dlg.title:SetText(ns.L("TEAMDLG_EDIT_TITLE"))
    dlg.edit:SetText(t.name or "")
    dlg.picker:SetCategory(t.category or NONE)
    dlg:Show(); dlg:Raise(); dlg.edit:SetFocus()
end
