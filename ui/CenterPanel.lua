local addonName, ns = ...

-- ====================================================
-- CENTERPANEL: 3 equal team cards. Each card: icon top left (pet tooltip on hover), name
-- (rarity color), type top right, breed, health bar, and 3 abilities on the right.
-- Hovering an ability: arrow + ability tooltip. Click: menu of the tier's 2 choices.
-- Accepts drag and drop.
-- ====================================================

ns.RegisterModule("CenterPanel", {})

local built
local Slots = ns.CenterSlots
local tbox, teamFS, slots = nil, nil, Slots.list
local TOP_USED = 8 + 56 + 6 + 26 + 6
local ABIL_SIZE = Slots.ABIL_SIZE
local RefreshSlot, MakeBox = Slots.Refresh, Slots.MakeBox
local COL = ns.Style.COL
local NOTES_ICON = "Interface\\Icons\\INV_Icon_Daily_Mission_Scroll"

---- target / team ----
local NAME_X, ARROW = 60, 22
local EMPTY = {}
-- Teams of the target NPC + displayed index (arrow navigation).
local tgt = { npcID = nil, list = EMPTY, idx = 1 }

-- Shows the current team of the list + arrows if there are several.
local function ShowTargetTeam()
    local team, n = tgt.list[tgt.idx], #tgt.list
    tbox.name:SetJustifyH(tgt.has and "LEFT" or "CENTER")
    if team then
        tbox.teamFS:SetText("|cff40e0d0" .. (team.name or "") .. "|r")
        tbox.loadBtn.team = team; tbox.loadBtn:Show()
    else
        tbox.teamFS:SetText(""); tbox.loadBtn:Hide()
    end
    local multi = n > 1
    tbox.prev:SetShown(multi); tbox.next:SetShown(multi); tbox.counter:SetShown(multi)
    if multi then tbox.counter:SetText(tgt.idx .. "/" .. n) end
    tbox.name:ClearAllPoints()
    if not tgt.has then
        -- No target: title centered in the box.
        tbox.name:SetPoint("LEFT", tbox, "LEFT", 8, 0)
        tbox.name:SetPoint("RIGHT", tbox, "RIGHT", -8, 0)
        return
    end
    tbox.name:SetPoint("TOPLEFT", tbox, "TOPLEFT", NAME_X, -6)
    if multi then tbox.name:SetPoint("RIGHT", tbox.prev, "LEFT", -4, 0)
    else tbox.name:SetPoint("RIGHT", tbox, "RIGHT", -8, 0) end
end

local function StepTargetTeam(d)
    local n = #tgt.list
    if n < 2 then return end
    tgt.idx = (tgt.idx - 1 + d) % n + 1
    ShowTargetTeam()
end

local function UpdateTarget()
    if not tbox then return end
    local npcID
    if UnitExists("target") and not UnitIsPlayer("target") then
        tgt.has = true
        SetPortraitTexture(tbox.portrait, "target"); tbox.portrait:Show()
        tbox.name:SetFontObject("GameFontNormalLarge")
        tbox.name:SetText(UnitName("target")); tbox.name:SetTextColor(1, 0.82, 0)
        npcID = ns.Teams and ns.Teams.CurrentTargetNpcID()
    else
        tgt.has = false
        tbox.portrait:Hide()
        tbox.name:SetFontObject(ns.Style.TITLE_FONT)
        tbox.name:SetText(string.upper(ns.L("CENTER_NO_TARGET"))); tbox.name:SetTextColor(0.55, 0.45, 0.22)
    end
    local list = npcID and ns.Teams.FindAllByTarget(npcID) or EMPTY
    -- Same NPC: keep the displayed team; otherwise align on the loaded team.
    local shown = tgt.list[tgt.idx]
    local want = (npcID == tgt.npcID and shown and shown.id) or (ns.Teams and ns.Teams.current.sourceTeamID)
    local idx = 1
    for i, t in ipairs(list) do
        if t.id == want then idx = i; break end
    end
    tgt.npcID, tgt.list, tgt.idx = npcID, list, idx
    ShowTargetTeam()
end
local function RefreshAll()
    if teamFS then
        local n = ns.Teams and ns.Teams.current.name
        teamFS:SetText(n or ns.L("CENTER_NO_TEAM"))
    end
    for i = 1, 3 do RefreshSlot(i) end
end

local function Relayout()
    local center = ns.Frame and ns.Frame.center
    if not center or not slots[1] then return end
    local avail = center:GetHeight() - TOP_USED - 8
    local gap = 8
    local slotH = math.floor((avail - 2 * gap) / 3)
    if slotH < 60 then slotH = 60 end
    for i = 1, 3 do
        local s = slots[i]
        local y = TOP_USED + (i - 1) * (slotH + gap)
        s:ClearAllPoints()
        s:SetPoint("TOPLEFT", center, "TOPLEFT", 8, -y)
        s:SetPoint("TOPRIGHT", center, "TOPRIGHT", -8, -y)
        s:SetHeight(slotH)
        local dx = (ns.Style.PlaceSlotIcon(s, s.iconBtn, center:GetWidth() - 16, slotH) or 8) - 8
        -- Health bar: all the space between the icon and the 3 abilities.
        s.hpBar:SetWidth(math.max(40, center:GetWidth() - 16 - 16 - 8 - (3 * ABIL_SIZE + 8) - dx - (dx > 0 and 4 or 0)))
    end
end

local function Build()
    if built then return end
    local center = ns.Frame and ns.Frame.center
    if not center then return end
    built = true

    local box = MakeBox(center, 56)
    box:SetBackdropColor(unpack(COL.bg)); box:SetBackdropBorderColor(unpack(COL.border))
    box:SetPoint("TOPLEFT", 8, -8); box:SetPoint("TOPRIGHT", -8, -8)
    tbox = box
    box.portrait = box:CreateTexture(nil, "ARTWORK")
    box.portrait:SetSize(40, 40); box.portrait:SetPoint("LEFT", 8, 0); box.portrait:Hide()
    box.name = box:CreateFontString(nil, "OVERLAY", ns.Style.TITLE_FONT)
    box.name:SetJustifyH("CENTER")
    box.name:SetText(string.upper(ns.L("CENTER_NO_TARGET"))); box.name:SetTextColor(0.55, 0.45, 0.22)
    box.teamFS = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box.teamFS:SetPoint("TOPLEFT", box.name, "BOTTOMLEFT", 0, -4)

    -- Arrows (top right): change team when the NPC has several.
    local function MakeArrow(kind, tip, d)
        local b = CreateFrame("Button", nil, box)
        b:SetSize(ARROW, ARROW)
        b:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. kind .. "Page-Up")
        b:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. kind .. "Page-Down")
        b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        b:SetScript("OnClick", function() StepTargetTeam(d) end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM"); GameTooltip:SetText(ns.L(tip)); GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:Hide()
        return b
    end
    box.next = MakeArrow("Next", "CENTER_NEXT_TEAM", 1)
    box.next:SetPoint("TOPRIGHT", -4, -4)
    box.counter = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box.counter:SetWidth(30); box.counter:SetJustifyH("CENTER")
    box.counter:SetPoint("RIGHT", box.next, "LEFT", 0, 0); box.counter:Hide()
    box.prev = MakeArrow("Prev", "CENTER_PREV_TEAM", -1)
    box.prev:SetPoint("RIGHT", box.counter, "LEFT", 0, 0)
    box.loadBtn = ns.Style.Button(box, ns.L("CENTER_DEPLOY"), 84, 18, {
        bg = COL.card, border = COL.border, text = COL.gold,
    })
    box.loadBtn:SetPoint("BOTTOMRIGHT", -6, 5)
    box.loadBtn:Hide()
    box.loadBtn:SetScript("OnClick", function(self)
        if self.team and ns.Teams then ns.Teams.Load(self.team) end
    end)

    local teamBar = MakeBox(center, 26)
    teamBar:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -6); teamBar:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", 0, -6)
    ns.Style.Paint(teamBar, COL.team, COL.teamBd, true)
    ns.Style.TeamBarArt(teamBar)
    -- Team notes: button right of the name (NotesDialog window).
    local notesBtn = CreateFrame("Button", nil, teamBar)
    notesBtn:SetSize(20, 20); notesBtn:SetPoint("RIGHT", -4, 0)
    local notesIcon = notesBtn:CreateTexture(nil, "ARTWORK")
    notesIcon:SetAllPoints(); notesIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    notesIcon:SetTexture(NOTES_ICON)
    local notesHl = notesBtn:CreateTexture(nil, "HIGHLIGHT"); notesHl:SetAllPoints(); notesHl:SetColorTexture(1, 1, 1, 0.25)
    notesBtn:SetScript("OnClick", function() if ns.NotesDialog then ns.NotesDialog.Toggle() end end)
    notesBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT"); GameTooltip:SetText(ns.L("NOTES_BTN_TIP")); GameTooltip:Show()
    end)
    notesBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    teamFS = teamBar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    teamFS:SetPoint("LEFT", 8, 0); teamFS:SetPoint("RIGHT", notesBtn, "LEFT", -4, 0)
    teamFS:SetJustifyH("CENTER"); teamFS:SetWordWrap(false)
    teamFS:SetText(ns.L("CENTER_NO_TEAM"))

    for i = 1, 3 do Slots.Build(center, i) end
    Relayout()
    center:HookScript("OnSizeChanged", Relayout)
    RefreshAll(); UpdateTarget()
end

ns.On("MVL_FRAME_READY", Build)
ns.On("MVL_FRAME_SHOW", function() if built then Relayout(); RefreshAll(); UpdateTarget() end end)
ns.On("TEAM_LOADED", RefreshAll)
ns.RegisterWowEvent("PLAYER_TARGET_CHANGED", UpdateTarget, true)
ns.On("TEAMS_CHANGED", UpdateTarget)
ns.On("MVL_OPTIONS_CHANGED", function() if built and ns.IsFrameShown() then RefreshAll() end end)
-- HP changes after a battle: refresh the health bars.
ns.RegisterWowEvent("PET_BATTLE_CLOSE", function() if built then RefreshAll() end end, true)
-- The game sends this several times in a row (every letter typed in the search): one
-- refresh for the whole burst.
ns.RegisterWowEvent("PET_JOURNAL_LIST_UPDATE", ns.Coalesce(function() if built then RefreshAll() end end), true)
