local addonName, ns = ...

-- ====================================================
-- BATTLEINFO: extra information during a pet battle, built into Blizzard's own battle
-- frame (no window of ours):
--   * under the enemy's frame, the three abilities of the active enemy pet as action
--     buttons (cooldown, strong/weak badge, Blizzard tooltip); the enemy auras move down;
--   * next to each active pet's name, its speed (gold for the faster one);
--   * beside each bench pet, its breed and speed.
-- Everything is a child of PetBattleFrame, so it follows its scale and visibility. Read
-- only (C_PetBattles). The breed needs BattlePetBreedID. Turned off in Options.
-- ====================================================

ns.RegisterModule("BattleInfo", {})

local ICON, GAP, NUM_ABILITIES = 36, 12, 3
local BORDER = ICON * 18 / 52   -- same border overhang as Blizzard's action buttons
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local BADGE_STRONG = "Interface\\PetBattles\\BattleBar-AbilityBadge-Strong"
local BADGE_WEAK   = "Interface\\PetBattles\\BattleBar-AbilityBadge-Weak"
local SPEED_ICON   = "|TInterface\\PetBattles\\PetBattle-StatIcons:14:14:0:0:32:32:0:16:16:32|t"

local bar, buttons, texts
local active = false

-- Blizzard's unit frames, per owner: the active pet first, then the bench.
local function UnitFrames()
    local f = PetBattleFrame
    local ally, enemy = Enum.BattlePetOwner.Ally, Enum.BattlePetOwner.Enemy
    return {
        { owner = ally,  frame = f.ActiveAlly,  side = "LEFT",  isActive = true },
        { owner = enemy, frame = f.ActiveEnemy, side = "RIGHT", isActive = true },
        { owner = ally,  frame = f.Ally2,  side = "LEFT" },
        { owner = ally,  frame = f.Ally3,  side = "LEFT" },
        { owner = enemy, frame = f.Enemy2, side = "RIGHT" },
        { owner = enemy, frame = f.Enemy3, side = "RIGHT" },
    }
end

-- ---------- construction ----------

local function ShowAbilityTooltip(self)
    if not (self.abilityID and PetBattleAbilityTooltip_SetAbility and PetBattleAbilityTooltip_Show) then return end
    local enemy = Enum.BattlePetOwner.Enemy
    PetBattleAbilityTooltip_SetAbility(enemy, C_PetBattles.GetActivePet(enemy), self.slot)
    PetBattleAbilityTooltip_Show("TOPRIGHT", self, "BOTTOMLEFT", 0, 0)
end

local function HideAbilityTooltip()
    if PetBattlePrimaryAbilityTooltip then PetBattlePrimaryAbilityTooltip:Hide() end
end

local function BuildAbility(slot)
    local b = CreateFrame("Frame", nil, bar)
    b:SetSize(ICON, ICON)
    b.slot = slot
    b.icon = b:CreateTexture(nil, "BACKGROUND")
    b.icon:SetAllPoints()
    b.border = b:CreateTexture(nil, "BORDER")
    b.border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    b.border:SetPoint("TOPLEFT", -BORDER, BORDER)
    b.border:SetPoint("BOTTOMRIGHT", BORDER, -BORDER)
    b.shade = b:CreateTexture(nil, "ARTWORK")
    b.shade:SetAllPoints()
    b.shade:SetColorTexture(0, 0, 0, 0.65)
    b.cooldown = b:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    b.cooldown:SetPoint("CENTER")
    b.badge = b:CreateTexture(nil, "OVERLAY")
    b.badge:SetSize(24, 24)
    b.badge:SetPoint("BOTTOMRIGHT", 7, -7)
    b:EnableMouse(true)
    b:SetScript("OnEnter", ShowAbilityTooltip)
    b:SetScript("OnLeave", HideAbilityTooltip)
    return b
end

local function Build()
    if bar then return true end
    if not (PetBattleFrame and PetBattleFrame.ActiveEnemy) then return false end

    bar = CreateFrame("Frame", "MatchViewerLogEnemyAbilities", PetBattleFrame)
    bar:SetSize(NUM_ABILITIES * ICON + (NUM_ABILITIES - 1) * GAP, ICON)
    bar:SetPoint("TOPRIGHT", PetBattleFrame.ActiveEnemy, "BOTTOMRIGHT", -2, -14)
    buttons = {}
    for slot = 1, NUM_ABILITIES do
        buttons[slot] = BuildAbility(slot)
        buttons[slot]:SetPoint("TOPLEFT", (slot - 1) * (ICON + GAP), 0)
    end

    texts = UnitFrames()
    for _, t in ipairs(texts) do
        local f = t.frame
        local fs = f:CreateFontString(nil, "OVERLAY", t.isActive and "GameFontNormalLarge" or "GameFontHighlightSmallOutline")
        local ally = t.side == "LEFT"
        if t.isActive then
            -- Same line as the pet's name, after it (towards the middle of the screen).
            if ally then fs:SetPoint("LEFT", f.Name, "RIGHT", 8, 0)
            else fs:SetPoint("RIGHT", f.Name, "LEFT", -8, 0) end
        else
            -- Bench: outside the frame, where nothing of Blizzard's is.
            if ally then fs:SetPoint("RIGHT", f, "LEFT", -4, 0); fs:SetJustifyH("RIGHT")
            else fs:SetPoint("LEFT", f, "RIGHT", 4, 0); fs:SetJustifyH("LEFT") end
        end
        t.fs = fs
    end
    return true
end

-- The enemy auras hang right under the enemy frame: they go below our ability bar, and
-- back to Blizzard's place when the option is off.
local function PlaceAuras(below)
    local auras = PetBattleFrame and PetBattleFrame.EnemyBuffFrame
    if not auras then return end
    auras:ClearAllPoints()
    if below then auras:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -8)
    else auras:SetPoint("TOPRIGHT", PetBattleFrame.TopArtRight, "BOTTOMRIGHT", -70, 20) end
end

-- ---------- refresh ----------

local function RefreshAbilities(allyPet, enemyPet)
    local ally, enemy = Enum.BattlePetOwner.Ally, Enum.BattlePetOwner.Enemy
    local allyType = C_PetBattles.GetPetType(ally, allyPet)
    for slot, b in ipairs(buttons) do
        local id, _, icon, _, _, _, petType, noHints = C_PetBattles.GetAbilityInfo(enemy, enemyPet, slot)
        b.abilityID = id
        b.icon:SetTexture(icon or UNKNOWN_ICON)

        local turns = 0
        if id then
            local _, cooldown, lockdown = C_PetBattles.GetAbilityState(enemy, enemyPet, slot)
            turns = math.max(cooldown or 0, lockdown or 0)
        end
        b.shade:SetShown(turns > 0)
        b.cooldown:SetText(turns > 0 and turns or "")

        local modifier = 1
        if petType and allyType and not noHints then
            modifier = C_PetBattles.GetAttackModifier(petType, allyType) or 1
        end
        b.badge:SetShown(modifier ~= 1)
        if modifier ~= 1 then b.badge:SetTexture(modifier > 1 and BADGE_STRONG or BADGE_WEAK) end
    end
end

local function RefreshUnit(t, allySpeed, enemySpeed)
    local index = t.frame.petIndex
    if not index or index > (C_PetBattles.GetNumPets(t.owner) or 0) then
        t.fs:SetText("")
        return
    end
    local breed = ns.Breed.GetForBattle(t.owner, index)
    local speed = C_PetBattles.GetSpeed(t.owner, index) or ""
    if t.isActive then
        -- BattlePetBreedID may already write the breed in the name: do not repeat it.
        local name = t.frame.Name and t.frame.Name:GetText() or ""
        if breed and name:find(breed, 1, true) then breed = nil end
        local mine, theirs = allySpeed, enemySpeed
        if t.owner == Enum.BattlePetOwner.Enemy then mine, theirs = enemySpeed, allySpeed end
        if mine and theirs and mine > theirs then t.fs:SetTextColor(1, 0.82, 0)
        else t.fs:SetTextColor(0.85, 0.85, 0.85) end
        t.fs:SetText((breed and (breed .. "  ") or "") .. SPEED_ICON .. " " .. speed)
    else
        t.fs:SetText((breed and (breed .. "\n") or "") .. speed)
    end
end

local function Refresh()
    if not (bar and active) then return end
    local ally, enemy = Enum.BattlePetOwner.Ally, Enum.BattlePetOwner.Enemy
    local allyPet, enemyPet = C_PetBattles.GetActivePet(ally), C_PetBattles.GetActivePet(enemy)
    if not (allyPet and enemyPet and allyPet > 0 and enemyPet > 0) then return end

    RefreshAbilities(allyPet, enemyPet)
    local allySpeed, enemySpeed = C_PetBattles.GetSpeed(ally, allyPet), C_PetBattles.GetSpeed(enemy, enemyPet)
    for _, t in ipairs(texts) do
        RefreshUnit(t, allySpeed, enemySpeed)
        t.fs:Show()
    end
    bar:Show()
    PlaceAuras(true)
end

-- ---------- events ----------

-- Deferred and grouped: a round fires many events, and Blizzard's frame and
-- BattlePetBreedID update on the same ones as ours.
local QueueRefresh = ns.Coalesce(Refresh, 0.05)

local function Stop()
    active = false
    if not bar then return end
    HideAbilityTooltip()
    bar:Hide()
    for _, t in ipairs(texts) do t.fs:Hide() end
    PlaceAuras(false)
end

local function Start()
    if not ns.Options.Get("battleInfo") then return end
    if not Build() then return end
    active = true
    QueueRefresh()
end

ns.RegisterWowEvent("PET_BATTLE_OPENING_START", Start)
ns.RegisterWowEvent("PET_BATTLE_OPENING_DONE", Start)
ns.RegisterWowEvent("PET_BATTLE_CLOSE", Stop)
for _, event in ipairs({
    "PET_BATTLE_PET_CHANGED", "PET_BATTLE_PET_ROUND_PLAYBACK_COMPLETE", "PET_BATTLE_HEALTH_CHANGED",
    "PET_BATTLE_AURA_APPLIED", "PET_BATTLE_AURA_CHANGED", "PET_BATTLE_AURA_CANCELED",
    "PET_BATTLE_PET_TYPE_CHANGED", "PET_BATTLE_OVERRIDE_ABILITY",
}) do
    ns.RegisterWowEvent(event, function() if active then QueueRefresh() end end)
end

ns.On("MVL_OPTIONS_CHANGED", function()
    if not ns.Options.Get("battleInfo") then Stop()
    elseif C_PetBattles and C_PetBattles.IsInBattle() then Start() end
end)
