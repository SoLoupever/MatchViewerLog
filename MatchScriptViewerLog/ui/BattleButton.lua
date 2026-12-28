local addonName, ns = ...

-- ====================================================
-- BATTLEBUTTON: button added to the pet battle interface. One press = one step (through
-- Runner.ExecuteNext, called on the hardware click). The key (default "A") is bound as
-- an OVERRIDE only during a battle with an armed script: out of battle the key keeps its
-- normal role (movement).
-- ====================================================

ns.RegisterModule("BattleButton", {})

local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local BTN_NAME = "MatchScriptViewerLogBattleButton"

local btn, icon, label, keyFS, stepFS
local battleActive = false

-- ClearOverrideBindings / SetOverrideBindingClick are protected: blocked under combat
-- lockdown. The key is (re)bound out of lockdown; otherwise a reminder is flagged and
-- handled when combat ends (PLAYER_REGEN_ENABLED).
local overridePending = false
local function ApplyOverride()
    if not btn then return end
    if InCombatLockdown() then overridePending = true; return end
    overridePending = false
    ClearOverrideBindings(btn)
    if battleActive and ns.Runner.IsArmed() then
        local key = (ns.DB and ns.DB.settings.key) or "A"
        SetOverrideBindingClick(btn, true, key, BTN_NAME, "LeftButton")
    end
end

-- Pet Battle Scripts puts its own button right after "Pass" (global name below).
-- Declared before Refresh: a Lua local is only visible to the code written after it.
local function OtherScriptButton()
    return _G.tdBattlePetScriptAutoButton
end

local function Refresh()
    if not btn then return end
    if not battleActive then btn:Hide(); return end
    -- With Pet Battle Scripts installed, stay out of its way when the loaded team has no
    -- script here: no button, and the key stays theirs.
    if OtherScriptButton() and not ns.Runner.IsArmed() then
        btn:Hide()
        ApplyOverride()
        return
    end
    btn:Show()

    local key = (ns.DB and ns.DB.settings.key) or "A"
    keyFS:SetText(key)

    local info = ns.Runner.NextStepInfo()
    if ns.Runner.IsArmed() and info then
        btn:Enable()
        icon:SetDesaturated(false)
        icon:SetTexture(info.icon or FALLBACK_ICON)
        label:SetText(info.label or "")
        if info.i and info.n then
            stepFS:SetText((info.repeated and "» " or "") .. info.i .. "/" .. info.n)
        else
            stepFS:SetText("")   -- "code" script: no step counter
        end
    else
        btn:Disable()
        icon:SetDesaturated(true)
        icon:SetTexture(FALLBACK_ICON)
        label:SetText(ns.L("BTN_NO_SCRIPT"))
        stepFS:SetText("")
    end
    ApplyOverride()
end

-- Blizzard's "Pass" button is under TurnTimer, not directly under BottomFrame (both
-- names are tried just in case).
local function SkipBtn()
    local bf = PetBattleFrame and PetBattleFrame.BottomFrame
    if not bf then return nil end
    return (bf.TurnTimer and bf.TurnTimer.SkipButton) or bf.SkipButton
end

local function Anchor()
    btn:ClearAllPoints()
    local skip = SkipBtn()
    local other = OtherScriptButton()
    if skip and other then
        btn:SetHeight(other:GetHeight())
        btn:SetPoint("LEFT", other, "RIGHT", 6, 0)
    elseif skip then
        -- To the right of the "Pass" button, same height.
        local h = skip:GetHeight()
        if h and h > 0 then btn:SetHeight(h) end
        btn:SetPoint("LEFT", skip, "RIGHT", 6, 0)
    else
        local bf = PetBattleFrame and PetBattleFrame.BottomFrame
        if bf then
            btn:SetPoint("BOTTOM", bf, "TOP", 0, 6)
        else
            btn:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 200)
        end
    end
end

local function Build()
    if btn then return end
    -- Global name required by SetOverrideBindingClick.
    btn = ns.MVL.Button(UIParent, "", 150, 22, {
        name = BTN_NAME, bg = { 0.08, 0.06, 0.12, 0.95 }, border = { 0.63, 0.38, 1, 1 },
    })
    btn:SetFrameStrata("FULLSCREEN_DIALOG")
    btn:SetToplevel(true)

    -- Single row layout (fits in the height of "Pass"): icon | label | step (i/n) | key.
    icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(16, 16)
    icon:SetPoint("LEFT", 4, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    keyFS = btn:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    keyFS:SetPoint("RIGHT", -5, 0)

    stepFS = btn:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    stepFS:SetPoint("RIGHT", keyFS, "LEFT", -5, 0)

    label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetPoint("LEFT", icon, "RIGHT", 5, 0)
    label:SetPoint("RIGHT", stepFS, "LEFT", -4, 0)
    label:SetJustifyH("LEFT"); label:SetWordWrap(false)

    btn:RegisterForClicks("LeftButtonUp")
    btn:SetScript("OnClick", function()
        ns.Runner.ExecuteNext()   -- hardware call: protected action allowed
    end)

    btn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.L("BTN_TOOLTIP_TITLE"), 0.8, 0.5, 1)
        GameTooltip:AddLine(ns.L("BTN_TOOLTIP_LEFT"), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", GameTooltip_Hide)

    btn:Hide()
end

Build()

ns.RegisterWowEvent("PET_BATTLE_OPENING_START", function()
    battleActive = true
    Anchor()
    Refresh()
end)
ns.RegisterWowEvent("PET_BATTLE_OPENING_DONE", function()
    battleActive = true
    Anchor()
    Refresh()
end)
ns.RegisterWowEvent("PET_BATTLE_CLOSE", function()
    battleActive = false
    if btn then btn:Hide() end
    ApplyOverride()   -- removes the key (deferred if still locked down)
end)

-- Lockdown over: apply the pending key binding/unbinding.
ns.RegisterWowEvent("PLAYER_REGEN_ENABLED", function()
    if overridePending then ApplyOverride() end
end)

ns.On("MSVL_RUNNER_CHANGED", Refresh)
ns.On("MSVL_KEY_CHANGED", Refresh)
