local addonName, ns = ...

-- ====================================================
-- CENTERSLOTS: the 3 team cards of the center panel (build and refresh).
-- ====================================================

local Slots = ns.RegisterModule("CenterSlots", {})
ns.CenterSlots = Slots

local COL = ns.Style.COL
local Abilities = ns.CenterAbilities
local ShowAbilityTip, HideAbilityTip, ShowFlyout = Abilities.ShowTip, Abilities.HideTip, Abilities.ShowFlyout
local slots = {}
local ABIL_SIZE = 32
local BREED_HEX = "|cff9a9aa6"


-- Health bar color: gradient green (full) -> yellow (half) -> red.
local function HpColor(r)
    r = math.max(0, math.min(1, r))
    if r >= 0.5 then
        local t = (r - 0.5) * 2            -- yellow -> green
        return 0.90 - 0.72 * t, 0.78, 0.12 + 0.10 * t
    else
        local t = r * 2                    -- red -> yellow
        return 0.85 + 0.05 * t, 0.16 + 0.62 * t, 0.14
    end
end

---- tooltips ----
local function ShowPetTip(owner, petID)
    if not petID then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if GameTooltip.SetCompanionPet then GameTooltip:SetCompanionPet(petID) end
    GameTooltip:Show()
end
local function HidePetTip() GameTooltip:Hide() end


-- Localized name of a pet type (game data, not made up).
local function TypeName(t)
    return _G["BATTLE_PET_NAME_" .. t] or ("#" .. t)
end

-- Slot marked "random": by type or "XP" (XP queue). The preview reads Teams.ResolveSlots
-- (memoized, no duplicate with the other slots), the same resolution as deploy (MVL and
-- MatchScriptViewerLog): the displayed pet is the one that will be sent out.
local function ShowRandom(slot, i, t)
    slot.hpBar:Hide(); slot.hpText:SetText("")
    for a = 1, 3 do slot.abilities[a].abilityID = nil; slot.abilities[a]:Hide() end

    if t == ns.RANDOM_XP then
        slot.typeIcon:Hide()
        local previewID = ns.Teams and ns.Teams.ResolveSlots()[i]
        local info = previewID and ns.Teams.GetPetDisplay(previewID)
        if info then
            slot.icon:SetTexture(info.icon); slot.icon:Show()
            slot.level:SetText(info.level and ("|cffffd200" .. info.level .. "|r") or "")
            slot.breed:SetText(info.breed and (BREED_HEX .. info.breed .. "|r") or "")
            local q = info.rarity and ITEM_QUALITY_COLORS[info.rarity - 1]
            slot.name:SetText(ns.L("SLOT_RANDOM_XP"))
            if q then slot.name:SetTextColor(q.r, q.g, q.b) else slot.name:SetTextColor(0.55, 0.85, 0.55) end
            slot.empty:Hide()
        else
            slot.icon:Hide(); slot.level:SetText(""); slot.breed:SetText("")
            slot.name:SetText(ns.L("SLOT_RANDOM_XP")); slot.name:SetTextColor(0.55, 0.85, 0.55)
            slot.empty:SetText("|cff8fd3ff" .. ns.L("SLOT_RANDOM_XP") .. "|r"); slot.empty:Show()
        end
        return
    end

    local level = ns.Teams.GetRandomLevel(i)
    local suffix = ns.Teams.RandomSuffix(level, ns.Teams.GetRandomBreed(i))
    local randName = ns.L("SLOT_RANDOM") .. suffix
    -- type 0 = random of any type (Rematch import "random:0").
    local typeIndex = (t ~= 0) and t or nil
    if typeIndex and GetPetTypeTexture then
        slot.typeIcon:SetTexture(GetPetTypeTexture(typeIndex))
        slot.typeIcon:SetTexCoord(unpack(ns.Style.TYPE_COORDS))
        slot.typeIcon:Show()
    else
        slot.typeIcon:Hide()
    end

    -- Current candidate: the pet that would actually be sent out now.
    local previewID = ns.Teams and ns.Teams.ResolveSlots()[i]
    local info = previewID and ns.Teams.GetPetDisplay(previewID)

    if info then
        slot.icon:SetTexture(info.icon); slot.icon:Show()
        slot.level:SetText(info.level and ("|cffffd200" .. info.level .. "|r") or "")
        slot.breed:SetText(info.breed and (BREED_HEX .. info.breed .. "|r") or "")
        local q = info.rarity and ITEM_QUALITY_COLORS[info.rarity - 1]
        slot.name:SetText(randName)
        if q then slot.name:SetTextColor(q.r, q.g, q.b) else slot.name:SetTextColor(0.7, 0.85, 1) end
        slot.empty:Hide()
    else
        -- No owned pet of this type: nothing to preview.
        slot.icon:Hide(); slot.level:SetText(""); slot.breed:SetText("")
        slot.name:SetText(randName); slot.name:SetTextColor(0.7, 0.85, 1)
        local label = typeIndex and TypeName(typeIndex) or ns.L("RAND_ANY_TYPE")
        label = label .. suffix
        slot.empty:SetText("|cff8fd3ff" .. label .. "|r"); slot.empty:Show()
    end
end

-- Rematch "ignored" special slot: no usable pet, but not an empty slot either. Same
-- skeleton as ShowRandom to stay visually consistent. (The leveling slot is merged into
-- the random "XP" slot.)
local function ShowSpecial(slot)
    slot.icon:Hide(); slot.typeIcon:Hide()
    slot.level:SetText(""); slot.breed:SetText("")
    slot.hpBar:Hide(); slot.hpText:SetText("")
    for a = 1, 3 do slot.abilities[a].abilityID = nil; slot.abilities[a]:Hide() end
    local label = ns.L("SLOT_IGNORED")
    slot.name:SetText(label); slot.name:SetTextColor(0.7, 0.85, 1)
    slot.empty:SetText("|cff8fd3ff" .. label .. "|r"); slot.empty:Show()
end

-- Imported pet the player DOES NOT OWN: its icon is still shown (greyed) + a lock + its
-- name, to tell what is missing.
local function ShowUnowned(slot, u)
    local name, tex, petType = C_PetJournal.GetPetInfoBySpeciesID(u.species)
    slot.icon:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
    slot.icon:SetDesaturated(true); slot.icon:Show()
    slot.lock:Show()
    slot.level:SetText("")
    slot.name:SetText(name or "?"); slot.name:SetTextColor(0.7, 0.7, 0.7)
    slot.breed:SetText((u.breed and u.breed ~= "0") and (BREED_HEX .. u.breed .. "|r") or "")
    if petType and GetPetTypeTexture then
        slot.typeIcon:SetTexture(GetPetTypeTexture(petType))
        slot.typeIcon:SetTexCoord(unpack(ns.Style.TYPE_COORDS))
        slot.typeIcon:Show()
    else
        slot.typeIcon:Hide()
    end
    slot.hpBar:Hide(); slot.hpText:SetText("")
    if slot.hpBar.spark then slot.hpBar.spark:Hide() end
    -- Abilities the pet WILL have once unlocked (greyed). Ability icons are game data:
    -- available even without owning the pet.
    local list = C_PetJournal.GetPetAbilityList(u.species)
    for a = 1, 3 do
        local btn = slot.abilities[a]
        local id = u.abil and u.abil[a]
        if id and id ~= 0 then
            local _, aicon = C_PetJournal.GetPetAbilityInfo(id)
            btn.tex:SetTexture(aicon)
            btn.tex:SetDesaturated(true)
            btn.abilityID = id
            btn.choice:SetText(ns.Teams.AbilityChoice(list, a, id) or "")
            if btn.lock then btn.lock:Hide() end
            if btn.req then btn.req:Hide() end
            btn:Show()
        else
            btn.abilityID = nil
            btn:Hide()
        end
    end
    slot.empty:Hide()
end

local function RefreshSlot(i)
    local slot = slots[i]
    if not slot then return end
    slot.lock:Hide(); slot.icon:SetDesaturated(false)
    ns.Style.SetSlotArt(slot)

    local rand = ns.Teams and ns.Teams.GetRandomType(i)
    if rand then
        local isXP = rand == ns.RANDOM_XP
        ns.Style.SetSlotArt(slot, isXP and "leveling" or "random", (not isXP and rand ~= 0) and rand or nil)
        slot.empty:SetText(ns.L("SLOT_EMPTY")); ShowRandom(slot, i, rand); return
    end

    local special = ns.Teams and ns.Teams.GetSpecialSlotType(i)
    if special then ns.Style.SetSlotArt(slot, "ignored"); ShowSpecial(slot); return end

    local unowned = ns.Teams and ns.Teams.GetUnowned(i)
    if unowned then
        local _, _, utype = C_PetJournal.GetPetInfoBySpeciesID(unowned.species)
        ns.Style.SetSlotArt(slot, nil, utype)
        slot.empty:SetText(ns.L("SLOT_EMPTY")); ShowUnowned(slot, unowned); return
    end

    local petID = ns.Teams and ns.Teams.current.pets[i]
    local info = petID and ns.Teams.GetPetDisplay(petID)
    slot.empty:SetText(ns.L("SLOT_EMPTY"))
    if info then
        ns.Style.SetSlotArt(slot, nil, info.petType)
        slot.icon:SetTexture(info.icon); slot.icon:Show()
        slot.level:SetText(info.level and ("|cffffd200" .. info.level .. "|r") or "")
        slot.name:SetText(info.name or "")
        local q = info.rarity and ITEM_QUALITY_COLORS[info.rarity - 1]
        if q then slot.name:SetTextColor(q.r, q.g, q.b) else slot.name:SetTextColor(1, 1, 1) end
        slot.breed:SetText(info.breed and (BREED_HEX .. info.breed .. "|r") or "")
        if info.petType and GetPetTypeTexture then
            slot.typeIcon:SetTexture(GetPetTypeTexture(info.petType))
            slot.typeIcon:SetTexCoord(unpack(ns.Style.TYPE_COORDS))
            slot.typeIcon:Show()
        else
            slot.typeIcon:Hide()
        end
        -- Health bar: current / max HP (visible after a battle).
        local hp, hpMax = info.health or 0, info.maxHealth or 0
        slot.hpBar:SetMinMaxValues(0, hpMax > 0 and hpMax or 1)
        slot.hpBar:SetValue(hpMax > 0 and hp or 1)
        local ratio = hpMax > 0 and (hp / hpMax) or 1
        slot.hpBar:SetStatusBarColor(HpColor(ratio))
        -- Spark at the edge of the fill (hidden at 0% and 100%).
        if slot.hpBar.spark then
            if ratio > 0.02 and ratio < 0.98 then
                slot.hpBar.spark:ClearAllPoints()
                slot.hpBar.spark:SetPoint("CENTER", slot.hpBar, "LEFT", slot.hpBar:GetWidth() * ratio, 0)
                slot.hpBar.spark:Show()
            else
                slot.hpBar.spark:Hide()
            end
        end
        slot.hpBar:Show()
        slot.hpText:SetText(hpMax > 0 and (hp .. " / " .. hpMax) or "")
        local abil = ns.Teams.GetSlotAbilities(i)
        -- Level required by each ability (levelList from the API), to lock the abilities
        -- the pet's level does not allow yet.
        local reqByID
        local speciesID = ns.Teams.GetSlotSpecies(i)
        if speciesID then
            local ids, lvls = C_PetJournal.GetPetAbilityList(speciesID)
            if ids and lvls then
                reqByID = {}
                for k = 1, #ids do reqByID[ids[k]] = lvls[k] end
            end
        end
        for a = 1, 3 do
            local ab = abil and abil[a]
            local btn = slot.abilities[a]
            if ab and ab.icon then
                btn.tex:SetTexture(ab.icon)
                btn.abilityID = ab.id
                btn.choice:SetText(ab.choice or "")
                local req = reqByID and reqByID[ab.id]
                local locked = req and info.level and info.level < req
                btn.tex:SetDesaturated(locked and true or false)
                btn.lock:SetShown(locked and true or false)
                if locked then btn.req:SetText(req); btn.req:Show() else btn.req:Hide() end
                btn:Show()
            else
                btn.abilityID = nil
                btn:Hide()
            end
        end
        slot.empty:Hide()
    else
        slot.icon:Hide(); slot.typeIcon:Hide(); slot.hpBar:Hide()
        slot.level:SetText(""); slot.name:SetText(""); slot.breed:SetText(""); slot.hpText:SetText("")
        for a = 1, 3 do slot.abilities[a]:Hide() end
        slot.empty:Show()
    end
end

local function OnSlotReceive(i)
    local kind, id = GetCursorInfo()
    if kind == "battlepet" and id then ns.Teams.SetSlot(i, id); ClearCursor() end
end

local function MakeBox(parent, h)
    local b = ns.Style.Box(parent, COL.slot, COL.edge)
    if h then b:SetHeight(h) end
    return b
end

-- Left click/drop = place a pet; right click = random pets menu.
local function OnSlotClick(i, button)
    if button ~= "RightButton" and SpellIsTargeting() and C_PetJournal.SpellTargetBattlePet then
        local petID = ns.Teams.current.pets[i]
        if type(petID) == "string" and petID:find("^BattlePet") then
            C_PetJournal.SpellTargetBattlePet(petID)
            return
        end
    end
    if button == "RightButton" then
        if ns.RandomMenu then ns.RandomMenu.Open(slots[i], i) end
    else
        OnSlotReceive(i)
    end
end

local function BuildSlot(center, i)
    local slot = MakeBox(center)
    ns.Style.SlotArt(slot)
    slot:EnableMouse(true)
    slot:SetScript("OnMouseUp", function(_, button) OnSlotClick(i, button) end)
    slot:SetScript("OnReceiveDrag", function() OnSlotReceive(i) end)

    -- Icon = button (pet tooltip + drop).
    local iconBtn = CreateFrame("Button", nil, slot)
    iconBtn:SetSize(36, 36); iconBtn:SetPoint("TOPLEFT", 8, -8)
    iconBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    iconBtn:SetScript("OnEnter", function(self) ShowPetTip(self, ns.Teams.current.pets[i]) end)
    iconBtn:SetScript("OnLeave", HidePetTip)
    iconBtn:SetScript("OnReceiveDrag", function() OnSlotReceive(i) end)
    iconBtn:SetScript("OnMouseUp", function(_, button) OnSlotClick(i, button) end)
    slot.iconBtn = iconBtn
    slot.icon = iconBtn:CreateTexture(nil, "ARTWORK")
    slot.icon:SetAllPoints(); slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    -- Lock: pet imported but not owned (shown by ShowUnowned).
    slot.lock = iconBtn:CreateTexture(nil, "OVERLAY")
    slot.lock:SetTexture("Interface\\PetBattles\\PetBattle-LockIcon")
    slot.lock:SetSize(22, 22); slot.lock:SetPoint("CENTER"); slot.lock:Hide()

    slot.name = slot:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    slot.name:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", 8, -3)
    slot.name:SetJustifyH("LEFT"); slot.name:SetWordWrap(false)

    -- Level right of the type (rightmost element of the slot header).
    slot.level = slot:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    slot.level:SetWidth(22); slot.level:SetJustifyH("CENTER")
    slot.level:SetPoint("TOPRIGHT", -6, -10)

    slot.typeIcon = slot:CreateTexture(nil, "OVERLAY")
    slot.typeIcon:SetSize(18, 18)
    slot.typeIcon:SetPoint("RIGHT", slot.level, "LEFT", -3, 0)
    slot.name:SetPoint("RIGHT", slot.typeIcon, "LEFT", -4, 0)

    slot.breed = slot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    slot.breed:SetPoint("TOPLEFT", slot.name, "BOTTOMLEFT", 0, -4)

    slot.hpBar = CreateFrame("StatusBar", nil, slot, "BackdropTemplate")
    slot.hpBar:SetSize(96, 14); slot.hpBar:SetPoint("TOPLEFT", iconBtn, "BOTTOMLEFT", 0, -8)
    slot.hpBar:SetStatusBarTexture("Interface\\RaidFrame\\Raid-Bar-Hp-Fill")
    slot.hpBar:SetStatusBarColor(0.20, 0.75, 0.25); slot.hpBar:SetMinMaxValues(0, 1); slot.hpBar:SetValue(1)
    -- Thin frame + darkened background (sharper than the bare bar).
    slot.hpBar:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    slot.hpBar:SetBackdropBorderColor(0, 0, 0, 0.9)
    local hpBg = slot.hpBar:CreateTexture(nil, "BACKGROUND")
    hpBg:SetPoint("TOPLEFT", 1, -1); hpBg:SetPoint("BOTTOMRIGHT", -1, 1)
    hpBg:SetColorTexture(0.07, 0.08, 0.10, 0.95)
    -- Highlight at the top of the bar (slight gradient to light).
    local hpGloss = slot.hpBar:CreateTexture(nil, "OVERLAY")
    hpGloss:SetPoint("TOPLEFT", 1, -1); hpGloss:SetPoint("TOPRIGHT", -1, -1); hpGloss:SetHeight(6)
    hpGloss:SetColorTexture(1, 1, 1, 0.10)
    -- Spark at the edge of the fill.
    slot.hpBar.spark = slot.hpBar:CreateTexture(nil, "OVERLAY")
    slot.hpBar.spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
    slot.hpBar.spark:SetBlendMode("ADD"); slot.hpBar.spark:SetSize(10, 20); slot.hpBar.spark:Hide()
    slot.hpText = slot.hpBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); slot.hpText:SetPoint("CENTER")
    slot.hpText:SetShadowColor(0, 0, 0, 1); slot.hpText:SetShadowOffset(1, -1)

    slot.abilities = {}
    for a = 1, 3 do
        local ab = CreateFrame("Button", nil, slot)
        ab:SetSize(ABIL_SIZE, ABIL_SIZE)
        if a == 1 then ab:SetPoint("LEFT", slot.hpBar, "RIGHT", 8, 0)
        else ab:SetPoint("LEFT", slot.abilities[a - 1], "RIGHT", 4, 0) end
        ab.tex = ab:CreateTexture(nil, "ARTWORK"); ab.tex:SetAllPoints(); ab.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        local hl = ab:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.3)
        -- Locked ability (pet level too low): lock + required level.
        ab.lock = ab:CreateTexture(nil, "OVERLAY")
        ab.lock:SetTexture("Interface\\PetBattles\\PetBattle-LockIcon")
        ab.lock:SetSize(16, 16); ab.lock:SetPoint("CENTER"); ab.lock:Hide()
        ab.req = ab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        ab.req:SetPoint("TOPRIGHT", 1, 0); ab.req:SetTextColor(1, 0.2, 0.2); ab.req:Hide()
        -- Rank of the ability in its tier (1 or 2), bottom right.
        ab.choice = ab:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        ab.choice:SetPoint("BOTTOMRIGHT", -1, 1)
        -- Down arrow (on hover).
        ab.arrow = ab:CreateTexture(nil, "OVERLAY")
        ab.arrow:SetSize(12, 12); ab.arrow:SetPoint("BOTTOM", 0, -2)
        ab.arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up"); ab.arrow:Hide()
        ab:SetScript("OnEnter", function(self)
            self.arrow:Show()
            ShowAbilityTip(self, self.abilityID, i)
        end)
        ab:SetScript("OnLeave", function(self) self.arrow:Hide(); HideAbilityTip() end)
        ab:SetScript("OnClick", function(self) ShowFlyout(self, i, a) end)
        slot.abilities[a] = ab
    end

    slot.empty = slot:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    slot.empty:SetPoint("CENTER"); slot.empty:SetText(ns.L("SLOT_EMPTY"))
    return slot
end

Slots.list, Slots.ABIL_SIZE = slots, ABIL_SIZE
Slots.Refresh, Slots.MakeBox = RefreshSlot, MakeBox
function Slots.Build(center, i) slots[i] = BuildSlot(center, i) end
