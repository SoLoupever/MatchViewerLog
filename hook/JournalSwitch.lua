local addonName, ns = ...

-- ====================================================
-- JOURNALSWITCH: switches between the MVL interface and the default Blizzard journal. A
-- checkbox in the MVL header (checked) shows the Blizzard journal when unchecked; a
-- checkbox next to Summon brings MVL back. The choice is persistent (ns.Options, key
-- blizzardJournal); actual visibility is still the one described in JournalTakeover (MVL
-- is a child of PetJournal).
-- ====================================================

local Switch = ns.RegisterModule("JournalSwitch", {})
ns.JournalSwitch = Switch

local KEY = "blizzardJournal"
local backChk, useChk

function Switch.IsBlizzard()
    return ns.Options.Get(KEY) and true or false
end

local function Apply()
    local f = ns.Frame and ns.Frame.frame
    if not f then return end
    local blizz = Switch.IsBlizzard()
    f:SetShown(not blizz)
    if useChk then useChk:SetShown(blizz); useChk:SetChecked(false) end
    if backChk then backChk:SetChecked(not blizz) end
end

function Switch.Set(blizz)
    ns.Options.Set(KEY, blizz and true or false)
    Apply()
end

-- Above the frame's NineSlice (fixed level, otherwise it covers the children).
local function AboveNineSlice(btn, owner)
    local ns9 = owner and owner.NineSlice
    if ns9 then btn:SetFrameLevel(ns9:GetFrameLevel() + 1) end
end

-- Checkbox in the MVL interface (right of the achievement counter): checked = MVL
-- active; unchecking it opens the Blizzard journal.
local function BuildMvlCheck(frame)
    local c = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    local anchor = frame.achievBox or frame
    c:SetPoint("LEFT", anchor, "RIGHT", 22, 0)
    AboveNineSlice(c, frame)
    c:SetChecked(true)
    c:SetScript("OnClick", function() Switch.Set(true) end)
    c:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(ns.L("JOURNAL_USE_MVL"), 1, 1, 1)
        GameTooltip:AddLine(ns.L("JOURNAL_BACK_TIP"), nil, nil, nil, true)
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    backChk = c
end

-- Checkbox in the Blizzard journal, right of the Summon button.
local function BuildUseCheck()
    if not (PetJournal and CollectionsJournal) then return end
    local c = CreateFrame("CheckButton", nil, PetJournal, "UICheckButtonTemplate")
    c:SetSize(24, 24)
    local summon = PetJournal.SummonButton
    if summon then
        c:SetPoint("LEFT", summon, "RIGHT", 6, 0)
    else
        c:SetPoint("BOTTOMLEFT", PetJournal, "BOTTOMLEFT", 150, 2)
    end
    AboveNineSlice(c, CollectionsJournal)
    c.label = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.label:SetPoint("LEFT", c, "RIGHT", 2, 0)
    c.label:SetText(ns.L("JOURNAL_USE_MVL"))
    c:SetScript("OnClick", function() Switch.Set(false) end)
    c:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns.L("JOURNAL_USE_MVL"), 1, 1, 1)
        GameTooltip:AddLine(ns.L("JOURNAL_USE_MVL_TIP"), nil, nil, nil, true)
        GameTooltip:Show()
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    c:SetShown(Switch.IsBlizzard())
    useChk = c
end

-- Do not force Show/Hide here: JournalTakeover decides the initial state.
ns.On("MVL_FRAME_READY", function()
    BuildMvlCheck(ns.Frame.frame)
    BuildUseCheck()
end)
