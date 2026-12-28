local addonName, ns = ...

-- Small "Load the team" window when targeting an NPC while MVL is closed.

ns.RegisterModule("TargetPrompt", {})

local frame
local teams, idx = nil, 1
local known  -- [npcID] = true, rebuilt after TEAMS_CHANGED

local function HasTeam(npcID)
    if not known then
        known = {}
        for _, t in pairs(ns.DB.teams) do
            if t.target then known[t.target] = true end
            if t.targets then
                for _, n in ipairs(t.targets) do known[n] = true end
            end
        end
    end
    return known[npcID]
end

local function Hide()
    if frame then frame:Hide() end
end

local function IsLoaded(team)
    if ns.Teams.current.sourceTeamID ~= team.id then return false end
    local slots = ns.Teams.ResolveSlots()
    for i = 1, 3 do
        if slots[i] and C_PetJournal.GetPetLoadOutInfo(i) ~= slots[i] then return false end
    end
    return true
end

local function Refresh()
    local team = teams[idx]
    frame.teamFS:SetText(team.name or "")
    local multi = #teams > 1
    frame.prev:SetShown(multi); frame.next:SetShown(multi)
end

local function Step(d)
    idx = (idx - 1 + d) % #teams + 1
    Refresh()
end

local function Load()
    local team = teams and teams[idx]
    if not team then return end
    ns.Teams.Load(team)
    ns.Teams.ApplyLoadout()  -- auto sync only runs while the window is open
    print("|cff4da6ffMatchViewerLog|r " .. ns.L("TPROMPT_LOADED"):format(team.name or ""))
    Hide()
end

local function Build()
    local COL = ns.Style.COL
    frame = ns.Style.Box(UIParent, COL.bg, COL.border)
    frame:SetSize(240, 82)
    local pos = ns.DB.settings.targetPromptPos
    if pos then frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else frame:SetPoint("TOP", UIParent, "TOP", 0, -140) end
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true); frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint(1)
        ns.DB.settings.targetPromptPos = { point, relPoint, x, y }
    end)

    frame.name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.name:SetPoint("TOPLEFT", 26, -8); frame.name:SetPoint("TOPRIGHT", -26, -8)
    frame.name:SetWordWrap(false)
    frame.teamFS = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.teamFS:SetPoint("TOPLEFT", 30, -30); frame.teamFS:SetPoint("TOPRIGHT", -30, -30)
    frame.teamFS:SetWordWrap(false)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetSize(22, 22); close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", Hide)

    local function Arrow(kind, d, point, x)
        local b = CreateFrame("Button", nil, frame)
        b:SetSize(22, 22); b:SetPoint(point, x, -24)
        b:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. kind .. "Page-Up")
        b:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-" .. kind .. "Page-Down")
        b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
        b:SetScript("OnClick", function() Step(d) end)
        return b
    end
    frame.prev = Arrow("Prev", -1, "TOPLEFT", 4)
    frame.next = Arrow("Next", 1, "TOPRIGHT", -4)

    local load = ns.Style.Button(frame, ns.L("TPROMPT_LOAD"), 140, 22, { border = COL.border, text = COL.gold })
    load:SetPoint("BOTTOM", 0, 8)
    load:SetScript("OnClick", Load)
    frame:Hide()
end

local function Update()
    if not (ns.DB and ns.Teams) then return end
    if ns.IsFrameShown() or InCombatLockdown()
        or (C_PetBattles and C_PetBattles.IsInBattle()) then return Hide() end
    local npcID = ns.Teams.CurrentTargetNpcID()
    if not (npcID and HasTeam(npcID)) then return Hide() end

    local list = ns.Teams.FindAllByTarget(npcID)
    local start = 1
    for i, t in ipairs(list) do
        if t.id == ns.Teams.current.sourceTeamID then start = i; break end
    end
    if #list == 0 or (#list == 1 and IsLoaded(list[1])) then return Hide() end

    if not frame then Build() end
    teams, idx = list, start
    frame.name:SetText(UnitName("target"))
    Refresh()
    frame:Show()
end

ns.RegisterWowEvent("PLAYER_TARGET_CHANGED", Update)
ns.RegisterWowEvent("PET_BATTLE_OPENING_START", Hide)
ns.RegisterWowEvent("PLAYER_REGEN_DISABLED", Hide)
ns.On("MVL_FRAME_SHOW", Hide)
ns.On("TEAMS_CHANGED", function()
    known = nil
    if frame and frame:IsShown() then Update() end
end)
