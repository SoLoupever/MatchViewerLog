local addonName, ns = ...

-- ====================================================
-- CENTERABILITIES: ability tooltips and the two-choice menu of a team card.
-- ====================================================

local Abilities = ns.RegisterModule("CenterAbilities", {})
ns.CenterAbilities = Abilities

local COL = ns.Style.COL

local function ShowAbilityTip(owner, abilityID, i)
    if not abilityID or not PetJournal_ShowAbilityTooltip then return end
    local speciesID = ns.Teams and ns.Teams.GetSlotSpecies(i)
    local petID = ns.Teams and ns.Teams.current.pets[i]
    PetJournal_ShowAbilityTooltip(owner, abilityID, speciesID, petID)
end
local function HideAbilityTip()
    if PetJournalPrimaryAbilityTooltip then PetJournalPrimaryAbilityTooltip:Hide() end
end

---- ability choice menu (shared) ----
local flyout
local FLY_PAD
local function EnsureFlyout()
    if flyout then return flyout end
    FLY_PAD = ns.Style.IsBlizzard() and 7 or 4
    flyout = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    flyout:SetFrameStrata("TOOLTIP")
    ns.Style.Paint(flyout, COL.flyout, COL.border)
    flyout.btns = {}
    for c = 1, 2 do
        local b = CreateFrame("Button", nil, flyout)
        b:SetSize(30, 30)
        b:SetPoint("TOPLEFT", FLY_PAD, -FLY_PAD - (c - 1) * 34)
        b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints(); b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 0.82, 0, 0.3)
        b.check = b:CreateTexture(nil, "OVERLAY")
        b.check:SetPoint("TOPLEFT", -2, 2); b.check:SetPoint("BOTTOMRIGHT", 2, -2)
        b.check:SetColorTexture(1, 0.82, 0, 0)
        b:SetScript("OnEnter", function(self) ShowAbilityTip(self, self.abilityID, flyout.slot) end)
        b:SetScript("OnLeave", HideAbilityTip)
        b:SetScript("OnClick", function(self)
            ns.Teams.SetAbility(flyout.slot, flyout.tier, self.abilityID)
            flyout:Hide()
        end)
        flyout.btns[c] = b
    end
    flyout:SetWidth(30 + 2 * FLY_PAD)
    -- Closes when the mouse leaves the menu and its anchor.
    flyout:SetScript("OnUpdate", function(self, e)
        self.t = (self.t or 0) + e
        if self.t < 0.1 then return end
        self.t = 0
        if not self:IsMouseOver() and not (self.anchor and self.anchor:IsMouseOver()) then self:Hide() end
    end)
    return flyout
end

local function ShowFlyout(anchor, i, tier)
    local choices = ns.Teams and ns.Teams.GetTierChoices(i, tier)
    if not choices or #choices < 2 then return end
    EnsureFlyout()
    flyout.slot, flyout.tier, flyout.anchor = i, tier, anchor
    local sel = ns.Teams.current.abil[i] and ns.Teams.current.abil[i][tier]
    for c = 1, 2 do
        local b, ch = flyout.btns[c], choices[c]
        b.abilityID = ch.id
        b.tex:SetTexture(ch.icon)
        b.check:SetColorTexture(1, 0.82, 0, (sel == ch.id) and 0.6 or 0)
    end
    flyout:SetHeight(2 * FLY_PAD + 2 * 34 - 4)
    flyout:ClearAllPoints()
    flyout:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -4, -2)
    flyout:Show()
end

Abilities.ShowTip, Abilities.HideTip, Abilities.ShowFlyout = ShowAbilityTip, HideAbilityTip, ShowFlyout
