local addonName, ns = ...

-- ====================================================
-- UTILITYBAR: small row above the right panel (frame.utilityAnchor): revive pets (spell
-- 125439, with cooldown animation), Flawless Battle-Stone (98715), Flawless Training
-- Stone (116429), Battle Pet Bandage (86143), Safari Hat (toy 92738, buff 158486: click
-- = put on / click again = take off), pet treats (98114 / 98112). Far right: summon a
-- random favorite pet (spell 243819). SECURE buttons: usable only out of combat
-- (Blizzard restriction on cast/use).
-- ====================================================

ns.RegisterModule("UtilityBar", {})

local REVIVE_SPELL = 125439
local STONE_ITEM   = 98715
local TRAIN_ITEM   = 116429
local BANDAGE_ITEM = 86143
local SAFARI_TOY   = 92738
local SAFARI_BUFF  = 158486
local TREAT_ITEM   = 98114
local TREAT_LESSER = 98112
local SUMMON_SPELL = 243819

local BTN, GAP = 26, 6
local bar, buttons, built = nil, {}, false
local safariBtn

local function SpellName(id)
    local i = C_Spell.GetSpellInfo(id)
    return i and i.name
end

local function SpellTexture(id)
    return C_Spell.GetSpellTexture(id)
end

local function SpellCooldown(id)
    local i = C_Spell.GetSpellCooldown(id)
    if i then return i.startTime, i.duration, i.isEnabled end
end

local function ItemTexture(id)
    return C_Item.GetItemIconByID(id)
end

local function ItemName(id)
    return C_Item.GetItemNameByID(id)
end

local function SpellNameByID(id)
    return C_Spell.GetSpellName(id)
end

local function ItemCount(id)
    return C_Item.GetItemCount(id) or 0
end

-- Is the Safari Hat buff on the player?
local function SafariActive()
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        return C_UnitAuras.GetPlayerAuraBySpellID(SAFARI_BUFF) ~= nil
    end
    if AuraUtil and AuraUtil.FindAuraBySpellID then
        return AuraUtil.FindAuraBySpellID(SAFARI_BUFF, "player", "HELPFUL") ~= nil
    end
    return false
end

-- Hat toggle: "use" macro when absent, "cancel aura" when present. Arrow on the icon
-- when active. Does not rewrite the attribute in combat.
local function UpdateSafari(b)
    if not b then return end
    b.icon:SetTexture(ItemTexture(SAFARI_TOY) or 134400)
    b.icon:SetDesaturated(false)
    local active = SafariActive()
    if b.arrow then b.arrow:SetShown(active) end
    if not InCombatLockdown() then
        local toy  = ItemName(SAFARI_TOY)
        local buff = SpellNameByID(SAFARI_BUFF)
        if active and buff then
            b:SetAttribute("macrotext", "/cancelaura " .. buff)
        else
            b:SetAttribute("macrotext", toy and ("/use " .. toy) or ("/use item:" .. SAFARI_TOY))
        end
    end
end

-- Updates icon/count/cooldown and greys out if unavailable.
local function RefreshButton(b)
    if b.kind == "spell" then
        b.icon:SetTexture(SpellTexture(b.id) or 134400)
        b.icon:SetDesaturated(false)
        if b.cd then
            local start, dur = SpellCooldown(b.id)
            if start and dur and dur > 0 then b.cd:SetCooldown(start, dur) else b.cd:Clear() end
        end
    elseif b.kind == "safari" then
        UpdateSafari(b)
    else
        b.icon:SetTexture(ItemTexture(b.id) or 134400)
        local n = ItemCount(b.id)
        b.count:SetText(n > 0 and n or "")
        b.icon:SetDesaturated(n == 0)
    end
end

local function RefreshAll()
    for _, b in ipairs(buttons) do RefreshButton(b) end
end

-- Cooldowns only concern the spell buttons (the only ones with an animation).
local function RefreshSpells()
    for _, b in ipairs(buttons) do
        if b.kind == "spell" then RefreshButton(b) end
    end
end

local function MakeButton(parent, kind, id, macro)
    local b = CreateFrame("Button", "MatchViewerLogUtil" .. id, parent, "SecureActionButtonTemplate, BackdropTemplate")
    b:SetSize(BTN, BTN)
    b:RegisterForClicks("AnyUp", "AnyDown")
    b.kind, b.id = kind, id

    if macro then
        -- Spell outside the spellbook (cannot be cast by name): goes through the
        -- command.
        b:SetAttribute("type", "macro")
        b:SetAttribute("macrotext", macro)
    elseif kind == "spell" then
        b:SetAttribute("type", "spell")
        b:SetAttribute("spell", SpellName(id) or id)
    elseif kind == "safari" then
        -- Toggle through a macro (macrotext set by UpdateSafari).
        b:SetAttribute("type", "macro")
    else
        b:SetAttribute("type", "item")
        b:SetAttribute("item", "item:" .. id)
    end

    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 1, 1, 0.12)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    b.count:SetPoint("BOTTOMRIGHT", 0, 1)

    -- Safari Hat "active" arrow (shown by UpdateSafari when the buff is there).
    if kind == "safari" then
        b.arrow = b:CreateTexture(nil, "OVERLAY")
        b.arrow:SetTexture("Interface\\Buttons\\Arrow-Up-Up")
        b.arrow:SetSize(24, 24)
        b.arrow:SetPoint("CENTER", b, "CENTER", 0, 0)
        b.arrow:Hide()
    end

    -- Blizzard cooldown animation (revive spell).
    if kind == "spell" then
        b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
        b.cd:SetAllPoints(b.icon)
        b.cd:SetDrawEdge(true)
    end

    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        if self.kind == "spell" then GameTooltip:SetSpellByID(self.id)
        else GameTooltip:SetItemByID(self.id) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

local function DoBuild()
    if built then return end
    local anchor = ns.Frame and ns.Frame.frame and ns.Frame.frame.utilityAnchor
    if not anchor then return end
    built = true

    bar = CreateFrame("Frame", nil, ns.Frame.frame)
    bar:SetHeight(BTN)
    bar:SetAllPoints(anchor)

    -- Left group (display order) and right group (the last of the list is stuck to the
    -- right edge: the rightmost of all).
    local leftDefs = {
        { kind = "spell",  id = REVIVE_SPELL },
        { kind = "item",   id = STONE_ITEM },
        { kind = "item",   id = TRAIN_ITEM },
        { kind = "item",   id = BANDAGE_ITEM },
        { kind = "safari", id = SAFARI_TOY },
        { kind = "item",   id = TREAT_ITEM },
        { kind = "item",   id = TREAT_LESSER },
    }
    local rightDefs = {
        { kind = "spell",  id = SUMMON_SPELL, macro = "/randomfavoritepet" },
    }
    local prev
    for _, d in ipairs(leftDefs) do
        local b = MakeButton(bar, d.kind, d.id)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", GAP, 0) else b:SetPoint("LEFT", bar, "LEFT", 0, 0) end
        buttons[#buttons + 1], prev = b, b
        if d.kind == "safari" then safariBtn = b end
    end
    prev = nil
    for i = #rightDefs, 1, -1 do
        local d = rightDefs[i]
        local b = MakeButton(bar, d.kind, d.id, d.macro)
        if prev then b:SetPoint("RIGHT", prev, "LEFT", -GAP, 0) else b:SetPoint("RIGHT", bar, "RIGHT", 0, 0) end
        buttons[#buttons + 1], prev = b, b
    end
    RefreshAll()
end

-- Built out of combat (secure buttons cannot be created/configured in combat).
local function BuildWhenSafe()
    if built then return end
    if InCombatLockdown() then
        ns.RegisterWowEvent("PLAYER_REGEN_ENABLED", BuildWhenSafe)
        return
    end
    DoBuild()
end

ns.On("MVL_FRAME_READY", BuildWhenSafe)
ns.On("MVL_FRAME_SHOW", function() if built then RefreshAll() end end)
ns.RegisterWowEvent("BAG_UPDATE_DELAYED", function() if built then RefreshAll() end end, true)
ns.RegisterWowEvent("SPELLS_CHANGED", function() if built then RefreshAll() end end, true)
-- Revive spell cooldown: refresh the animation.
ns.RegisterWowEvent("SPELL_UPDATE_COOLDOWN", function() if built then RefreshSpells() end end, true)
-- Hat buff added/removed: update the toggle.
ns.RegisterWowUnitEvent("UNIT_AURA", "player", function()
    if safariBtn then UpdateSafari(safariBtn) end
end, true)
-- Leaving combat: (re)set the toggle macro that was blocked in combat.
ns.RegisterWowEvent("PLAYER_REGEN_ENABLED", function() if safariBtn then UpdateSafari(safariBtn) end end, true)
