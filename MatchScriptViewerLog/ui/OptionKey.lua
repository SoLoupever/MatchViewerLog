local addonName, ns = ...

-- ====================================================
-- OPTIONKEY: options control (injected into MVL's Options panel) to choose the key that
-- triggers the script action in battle. Click = listen for the next key pressed. Writes
-- ns.DB.settings.key and fires MSVL_KEY_CHANGED (the BattleButton rebinds). No parallel
-- system: it goes through MVL's RegisterOptionControl extension point.
-- ====================================================

ns.RegisterModule("OptionKey", {})

local DEFAULT_KEY = "A"
-- Modifiers alone: wait for the real key (they are not captured).
local IGNORE = {
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
    LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true,
}

local frame, keyBtn, listening

local function CurrentKey()
    return (ns.DB and ns.DB.settings and ns.DB.settings.key) or DEFAULT_KEY
end

local function ShowKey()
    if not keyBtn then return end
    keyBtn.fs:SetText(listening and ns.L("OPTKEY_PRESS") or CurrentKey())
    keyBtn:SetActive(listening)
end

local function StopListening()
    listening = false
    if keyBtn then
        keyBtn:EnableKeyboard(false)
        keyBtn:SetPropagateKeyboardInput(true)
    end
    ShowKey()
end

local function SetKey(key)
    if not (ns.DB and ns.DB.settings) then return end
    ns.DB.settings.key = key
    ns.Fire("MSVL_KEY_CHANGED")
end

local function Build(parent)
    if frame then return frame end
    frame = CreateFrame("Frame", nil, parent)
    frame:SetHeight(44)

    local lbl = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lbl:SetPoint("TOPLEFT", 2, 0); lbl:SetText(ns.L("OPTKEY_LABEL"))

    keyBtn = ns.MVL.Button(frame, "", 100, 22, {
        bg = { 0.12, 0.12, 0.16, 1 }, border = { 0.40, 0.30, 0.55, 1 },
        activeBg = { 0.12, 0.12, 0.16, 1 }, activeBorder = { 1, 0.82, 0, 1 },
    })
    keyBtn:SetPoint("TOPLEFT", lbl, "BOTTOMLEFT", 0, -4)
    keyBtn:SetPoint("RIGHT", frame, "RIGHT", -2, 0)
    -- Idle state: no keyboard capture (Escape must close the window).
    keyBtn:EnableKeyboard(false)
    keyBtn:SetPropagateKeyboardInput(true)
    keyBtn.fs = keyBtn.text

    keyBtn:SetScript("OnClick", function(self)
        if listening then StopListening(); return end
        listening = true
        self:EnableKeyboard(true)
        self:SetPropagateKeyboardInput(false)
        ShowKey()
    end)
    keyBtn:SetScript("OnKeyDown", function(self, key)
        if not listening then self:SetPropagateKeyboardInput(true); return end
        if key == "ESCAPE" then
            -- Cancels listening AND lets Escape close the window (propagates).
            self:SetPropagateKeyboardInput(true)
            listening = false
            ShowKey()
            C_Timer.After(0, function() if keyBtn then keyBtn:EnableKeyboard(false) end end)
            return
        end
        if IGNORE[key] then return end
        -- Modifier order expected by WoW bindings: ALT-CTRL-SHIFT-.
        local combo = ""
        if IsAltKeyDown() then combo = combo .. "ALT-" end
        if IsControlKeyDown() then combo = combo .. "CTRL-" end
        if IsShiftKeyDown() then combo = combo .. "SHIFT-" end
        SetKey(combo .. key)
        StopListening()
    end)
    keyBtn:SetScript("OnHide", function() if listening then StopListening() end end)
    keyBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(ns.L("OPTKEY_LABEL"), 0.8, 0.5, 1)
        GameTooltip:AddLine(ns.L("OPTKEY_TIP"), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    keyBtn:SetScript("OnLeave", GameTooltip_Hide)

    ShowKey()
    return frame
end

-- Registers in MVL's Options panel (existing extension point).
if ns.MVL and ns.MVL.RegisterOptionControl then
    ns.MVL.RegisterOptionControl({ build = Build, sync = ShowKey })
end
