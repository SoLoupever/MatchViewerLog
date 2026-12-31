local addonName, ns = ...

-- ====================================================
-- OPTIONSPANEL: content of the "Options" mode of the right panel. Builds a container
-- (like RightPanelScript) shown/hidden by the mode. Stores nothing: reads/writes the
-- state through ns.Options. No hardcoded string (ns.L).
-- ====================================================

local OptionsPanel = ns.RegisterModule("OptionsPanel", {})
ns.OptionsPanel = OptionsPanel

local container, sortBtn, nbCheck, xpBtn, xpAddAllBtn, baseCheck, authorCheck, battleCheck, themeBtn, themeNote
-- Controls injected by a companion (ns.optionControls): frames already placed + anchor
-- of the last one, to stack the next one below.
local extraCtrls, extraAnchor = {}, nil

-- Order of the menu choices + associated label key.
local SORT_ORDER, SORT_LABEL = ns.PetSort.ORDER, ns.PetSort.LABEL

local function SortLabel(mode)
    local ext = ns.PetListExt.GetSort(mode)
    if ext then return ext.label end
    return ns.L(SORT_LABEL[mode] or "OPT_SORT_LEVEL_NAME")
end

-- Modes of the random "XP" slot (XP queue).
local XP_ORDER = { "closest25", "closest25_rare", "random", "lowest" }
local XP_LABEL = {
    closest25      = "OPT_XP_CLOSEST25",
    closest25_rare = "OPT_XP_RARE",
    random         = "OPT_XP_RANDOM",
    lowest         = "OPT_XP_LOWEST",
}
local function XpLabel(mode) return ns.L(XP_LABEL[mode] or "OPT_XP_CLOSEST25") end

-- Generic picker button (rendered by ns.Style according to the theme).
local MakePicker = function(parent) return ns.Style.Picker(parent) end

-- Theme: the change is only applied when the interface reloads.
local function ThemeLabel(id) return ns.L(ns.Theme.LABEL[id] or "THEME_MVL") end

StaticPopupDialogs["MATCHVIEWERLOG_THEME_RELOAD"] = {
    text = ns.L("THEME_RELOAD_PROMPT"),
    button1 = YES, button2 = NO,
    OnAccept = function() (C_UI and C_UI.Reload or ReloadUI)() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

-- XP queue: add all pets < max level, after confirmation.
StaticPopupDialogs["MATCHVIEWERLOG_QUEUE_ADD_ALL"] = {
    text = string.format(ns.L("QUEUE_ADD_ALL_CONFIRM"), ns.MAX_PET_LEVEL),
    button1 = YES, button2 = NO,
    OnAccept = function()
        if not ns.Teams then return end
        local n = ns.Teams.QueueAddAllBelowMax()
        print("|cff4da6ffMVL|r " .. string.format(ns.L("QUEUE_ADD_ALL_DONE"), n))
    end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

-- Places the companion controls not built yet, stacked under the last one.
local function BuildExtras()
    if not container then return end
    local defs = ns.optionControls or {}
    for i = #extraCtrls + 1, #defs do
        local def = defs[i]
        local ok, frame = pcall(def.build, container)
        if ok and frame then
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT", extraAnchor, "BOTTOMLEFT", 0, -16)
            frame:SetPoint("RIGHT", container, "RIGHT", -2, 0)
            extraAnchor = frame
            extraCtrls[i] = { def = def, frame = frame }
        else
            extraCtrls[i] = { def = def }   -- failed: do not retry in a loop
        end
    end
end

local function Build(panel)
    if container then return end
    container = CreateFrame("Frame", nil, panel)
    container:SetPoint("TOPLEFT", 8, -38)
    container:SetPoint("BOTTOMRIGHT", -8, 34)

    local title = container:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 2, -2); title:SetText(ns.L("OPT_TITLE"))

    local sortLbl = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sortLbl:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16); sortLbl:SetText(ns.L("OPT_SORT_LABEL"))

    -- Order picker of the left list.
    sortBtn = MakePicker(container)
    sortBtn:SetPoint("TOPLEFT", sortLbl, "BOTTOMLEFT", 0, -4)
    sortBtn:SetPoint("RIGHT", container, "RIGHT", -2, 0)
    sortBtn:SetScript("OnClick", function(self)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:SetTag("MVL_OPT_SORT")
            local function Add(m)
                root:CreateButton(SortLabel(m), function()
                    ns.PetSort.Set(m)
                    self.fs:SetText(SortLabel(m))
                end)
            end
            for _, m in ipairs(SORT_ORDER) do Add(m) end
            for _, def in ipairs(ns.PetListExt.Sorts()) do Add(def.key) end
        end)
    end)

    -- Non-battle pets last.
    nbCheck = CreateFrame("CheckButton", nil, container, "UICheckButtonTemplate")
    nbCheck:SetSize(24, 24)
    nbCheck:SetPoint("TOPLEFT", sortBtn, "BOTTOMLEFT", -2, -16)
    nbCheck.label = nbCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nbCheck.label:SetPoint("LEFT", nbCheck, "RIGHT", 2, 0)
    nbCheck.label:SetPoint("RIGHT", container, "RIGHT", -2, 0)
    nbCheck.label:SetJustifyH("LEFT"); nbCheck.label:SetWordWrap(true)
    nbCheck.label:SetText(ns.L("OPT_NONBATTLE_LAST"))
    nbCheck:SetScript("OnClick", function(self)
        ns.Options.Set("nonBattleLast", self:GetChecked() and true or false)
    end)

    -- XP queue: which pet the random "XP" slot picks.
    local xpLbl = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    xpLbl:SetPoint("TOPLEFT", nbCheck, "BOTTOMLEFT", 2, -16); xpLbl:SetText(ns.L("OPT_XP_LABEL"))
    xpBtn = MakePicker(container)
    xpBtn:SetPoint("TOPLEFT", xpLbl, "BOTTOMLEFT", 0, -4)
    xpBtn:SetPoint("RIGHT", container, "RIGHT", -2, 0)
    xpBtn:SetScript("OnClick", function(self)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:SetTag("MVL_OPT_XP")
            for _, m in ipairs(XP_ORDER) do
                root:CreateButton(XpLabel(m), function()
                    ns.Options.Set("xpPick", m)
                    self.fs:SetText(XpLabel(m))
                end)
            end
        end)
    end)

    xpAddAllBtn = ns.Style.Button(container, ns.L("QUEUE_ADD_ALL"), 100, 24)
    xpAddAllBtn:SetPoint("TOPLEFT", xpBtn, "BOTTOMLEFT", 0, -8)
    xpAddAllBtn:SetPoint("RIGHT", container, "RIGHT", -2, 0)
    xpAddAllBtn:SetScript("OnClick", function() StaticPopup_Show("MATCHVIEWERLOG_QUEUE_ADD_ALL") end)
    xpAddAllBtn:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns.L("QUEUE_ADD_ALL"), 1, 1, 1)
        GameTooltip:AddLine(string.format(ns.L("QUEUE_ADD_ALL_TIP"), ns.MAX_PET_LEVEL), nil, nil, nil, true)
        GameTooltip:Show()
    end)
    xpAddAllBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)

    -- Show renamed pets with their base name.
    baseCheck = CreateFrame("CheckButton", nil, container, "UICheckButtonTemplate")
    baseCheck:SetSize(24, 24)
    baseCheck:SetPoint("TOPLEFT", xpAddAllBtn, "BOTTOMLEFT", -2, -16)
    baseCheck.label = baseCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    baseCheck.label:SetPoint("LEFT", baseCheck, "RIGHT", 2, 0)
    baseCheck.label:SetPoint("RIGHT", container, "RIGHT", -2, 0)
    baseCheck.label:SetJustifyH("LEFT"); baseCheck.label:SetWordWrap(true)
    baseCheck.label:SetText(ns.L("OPT_BASENAME"))
    baseCheck:SetScript("OnClick", function(self)
        ns.Options.Set("baseName", self:GetChecked() and true or false)
    end)

    -- Creator's name in the window title.
    authorCheck = CreateFrame("CheckButton", nil, container, "UICheckButtonTemplate")
    authorCheck:SetSize(24, 24)
    authorCheck:SetPoint("TOPLEFT", baseCheck, "BOTTOMLEFT", 0, -8)
    authorCheck.label = authorCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    authorCheck.label:SetPoint("LEFT", authorCheck, "RIGHT", 2, 0)
    authorCheck.label:SetPoint("RIGHT", container, "RIGHT", -2, 0)
    authorCheck.label:SetJustifyH("LEFT"); authorCheck.label:SetWordWrap(true)
    authorCheck.label:SetText(ns.L("OPT_SHOW_AUTHOR"))
    authorCheck:SetScript("OnClick", function(self)
        ns.Options.Set("showAuthor", self:GetChecked() and true or false)
    end)

    -- Extra information during pet battles.
    battleCheck = CreateFrame("CheckButton", nil, container, "UICheckButtonTemplate")
    battleCheck:SetSize(24, 24)
    battleCheck:SetPoint("TOPLEFT", authorCheck, "BOTTOMLEFT", 0, -8)
    battleCheck.label = battleCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    battleCheck.label:SetPoint("LEFT", battleCheck, "RIGHT", 2, 0)
    battleCheck.label:SetPoint("RIGHT", container, "RIGHT", -2, 0)
    battleCheck.label:SetJustifyH("LEFT"); battleCheck.label:SetWordWrap(true)
    battleCheck.label:SetText(ns.L("OPT_BATTLE_INFO"))
    battleCheck:SetScript("OnClick", function(self)
        ns.Options.Set("battleInfo", self:GetChecked() and true or false)
    end)

    -- Interface theme (applied on reload).
    local themeLbl = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    themeLbl:SetPoint("TOPLEFT", battleCheck, "BOTTOMLEFT", 2, -16); themeLbl:SetText(ns.L("OPT_THEME_LABEL"))
    themeBtn = MakePicker(container)
    themeBtn:SetPoint("TOPLEFT", themeLbl, "BOTTOMLEFT", 0, -4)
    themeBtn:SetPoint("RIGHT", container, "RIGHT", -2, 0)
    themeBtn:SetScript("OnClick", function(self)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:SetTag("MVL_OPT_THEME")
            for _, id in ipairs(ns.Theme.ORDER) do
                root:CreateButton(ThemeLabel(id), function()
                    ns.Theme.Set(id)
                    self.fs:SetText(ThemeLabel(id))
                    themeNote:SetShown(ns.Theme.PendingReload())
                    if ns.Theme.PendingReload() then StaticPopup_Show("MATCHVIEWERLOG_THEME_RELOAD") end
                end)
            end
        end)
    end)
    themeNote = container:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    themeNote:SetPoint("TOPLEFT", themeBtn, "BOTTOMLEFT", 0, -4)
    themeNote:SetPoint("RIGHT", container, "RIGHT", -2, 0)
    themeNote:SetJustifyH("LEFT"); themeNote:SetWordWrap(true)
    themeNote:SetText(ns.L("THEME_PENDING")); themeNote:Hide()

    -- Native options placed: companions stack below.
    extraAnchor = themeNote
    BuildExtras()

    container:Hide()
end

-- Aligns the controls with the persisted state (on every opening).
local function Sync()
    if not container then return end
    sortBtn.fs:SetText(SortLabel(ns.Options.Get("sort")))
    nbCheck:SetChecked(ns.Options.Get("nonBattleLast") and true or false)
    xpBtn.fs:SetText(XpLabel(ns.Options.Get("xpPick")))
    baseCheck:SetChecked(ns.Options.Get("baseName") and true or false)
    authorCheck:SetChecked(ns.Options.Get("showAuthor") and true or false)
    battleCheck:SetChecked(ns.Options.Get("battleInfo") and true or false)
    themeBtn.fs:SetText(ThemeLabel(ns.Theme.Saved()))
    themeNote:SetShown(ns.Theme.PendingReload())
    for _, c in ipairs(extraCtrls) do
        if c.def and c.def.sync then pcall(c.def.sync) end
    end
end

function OptionsPanel.OnShow(panel)
    Build(panel)
    Sync()
    container:Show()
end

function OptionsPanel.OnHide()
    if container then container:Hide() end
end

-- A companion registers a control afterwards: place it if the panel already exists
-- (otherwise Build will do it on first opening).
ns.On("MVL_OPTIONCTRLS_CHANGED", function()
    if not container then return end
    BuildExtras()
    if container:IsShown() then Sync() end
end)

ns.On("PET_LIST_EXT_CHANGED", function()
    if container and container:IsShown() then Sync() end
end)

-- The order can also change from the Blizzard filter menu or from a companion.
ns.On("MVL_SORT_CHANGED", function(mode)
    if sortBtn then sortBtn.fs:SetText(SortLabel(mode)) end
end)
