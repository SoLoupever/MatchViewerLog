local addonName, ns = ...

-- ====================================================
-- STYLEBUTTONS: buttons, pickers, check boxes (ns.Style).
-- ====================================================

local Style = ns.Style
local COL = Style.COL
local IsBlizz = Style.IsBlizzard
local TryTemplate, Tint = Style.TryTemplate, Style.Tint

-- Keeps a button label inside the button: smaller text first (down to 75 %),
-- then "..." with the full label in a tooltip.
local function FitLabel(b)
    local fs = b.text
    local w = b:GetWidth()
    if not (fs and w and w > 12) then return end
    if #(fs:GetText() or "") <= 2 then return end   -- "X", "1": nothing to fit
    fs:SetWordWrap(false)
    fs:SetWidth(0)
    if fs.SetTextScale then fs:SetTextScale(1) end
    local need = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
    local room = w - 10
    if need <= room then return end
    if fs.SetTextScale then fs:SetTextScale(math.max(0.75, room / need)) end
    fs:SetWidth(room)
end

local function AutoFit(b)
    if not b.text then return b end
    b:HookScript("OnSizeChanged", FitLabel)
    b:HookScript("OnShow", FitLabel)
    local setText = b.SetText
    b.SetText = function(self, t) setText(self, t); FitLabel(self) end
    b:HookScript("OnEnter", function(self)
        if self.text:IsTruncated() and GameTooltip:GetOwner() ~= self then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.text:GetText())
            GameTooltip:Show()
            self.fitTip = true
        end
    end)
    b:HookScript("OnLeave", function(self)
        if self.fitTip then self.fitTip = nil; GameTooltip:Hide() end
    end)
    FitLabel(b)
    return b
end

-- Blizzard button (UIPanelButtonTemplate). Same methods as the flat button.
local function BlizzButton(parent, label, w, h, spec)
    local b = TryTemplate("Button", parent, "UIPanelButtonTemplate", spec and spec.name)
    if not b then return nil end
    b:SetSize(w or 80, math.max(h or 22, 22))
    -- spec.small: smaller font for narrow buttons (the label does not overflow).
    if spec and spec.small then
        b:SetNormalFontObject("GameFontNormalSmall")
        b:SetHighlightFontObject("GameFontHighlightSmall")
        b:SetDisabledFontObject("GameFontDisableSmall")
    end
    b:SetText(label or "")
    b.text = b:GetFontString()
    function b:SetActive(on)
        self.active = on and true or false
        if on then self:LockHighlight() else self:UnlockHighlight() end
        self:SetButtonState(on and "PUSHED" or "NORMAL", on and true or false)
    end
    return AutoFit(b)
end

-- Flat button. spec: bg, border, text, hover, activeBg, activeBorder, activeText, font,
-- name (global name), small. b:SetActive(on) toggles the "active" state. Blizzard theme:
-- native button, spec ignored.
function Style.Button(parent, label, w, h, spec)
    if IsBlizz() then
        local nb = BlizzButton(parent, label, w, h, spec)
        if nb then return nb end
    end
    spec = spec or {}
    local b = CreateFrame("Button", spec.name, parent, "BackdropTemplate")
    b:SetSize(w or 80, h or 24)
    b.spec = {
        bg = spec.bg or COL.card, border = spec.border or COL.edge,
        text = spec.text or COL.text, hover = spec.hover or COL.gold,
        activeBg = spec.activeBg or spec.bg or COL.card,
        activeBorder = spec.activeBorder or spec.border or COL.edge,
        activeText = spec.activeText or spec.text or COL.text,
    }
    b.text = b:CreateFontString(nil, "OVERLAY", spec.font or "GameFontHighlightSmall")
    b.text:SetPoint("CENTER")
    b.text:SetText(label or "")
    b.SetText = function(self, t) self.text:SetText(t) end

    function b:Paint()
        local s = self.spec
        local on = self.active
        local bg, bd, tx = on and s.activeBg or s.bg, on and s.activeBorder or s.border, on and s.activeText or s.text
        if self.hovered then bd = s.hover end
        self:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
        self:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4] or 1)
        self.text:SetTextColor(tx[1], tx[2], tx[3])
    end
    function b:SetActive(on)
        self.active = on and true or false
        self:Paint()
    end

    b:SetBackdrop({ bgFile = Style.WHITE, edgeFile = Style.WHITE, edgeSize = 1 })
    b:HookScript("OnEnter", function(self) self.hovered = true; self:Paint() end)
    b:HookScript("OnLeave", function(self) self.hovered = false; self:Paint() end)
    b:Paint()
    return AutoFit(b)
end

-- Drop-down picker: button + label b.fs + arrow. The menu is handled by the caller.
function Style.Picker(parent)
    local b = IsBlizz() and TryTemplate("Button", parent, "UIPanelButtonTemplate") or nil
    if b then
        b:SetHeight(24)
    else
        b = CreateFrame("Button", nil, parent, "BackdropTemplate")
        b:SetHeight(22)
        Style.Paint(b, { 0.12, 0.12, 0.16, 1 }, { 0.4, 0.4, 0.5, 1 })
    end
    b.fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.fs:SetPoint("LEFT", 8, 0); b.fs:SetPoint("RIGHT", -20, 0)
    b.fs:SetJustifyH("LEFT"); b.fs:SetWordWrap(false)
    local arrow = b:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(12, 12); arrow:SetPoint("RIGHT", -6, 0)
    if IsBlizz() then arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    else arrow:SetAtlas("housing-floor-arrow-down-default") end
    return b
end

-- Toggle button: Style.SetToggle(b, on, color).
function Style.ToggleButton(parent, label, w, h)
    local b = Style.Button(parent, label, w, h, { bg = Tint(COL.card, 1, 0.85), font = "GameFontHighlight" })
    if not b.spec then
        b.mark = b:CreateTexture(nil, "OVERLAY")
        b.mark:SetAllPoints(); b.mark:SetAtlas("PetList-ButtonSelect")
        b.mark:SetBlendMode("ADD"); b.mark:Hide()
    end
    return b
end

function Style.SetToggle(b, on, color)
    if b.spec then
        b.spec.activeBg, b.spec.activeBorder, b.spec.activeText = color, color, COL.bg
    else
        b.mark:SetShown(on)
    end
    b:SetActive(on)
end

function Style.CloseButton(parent, size)
    local b = IsBlizz() and TryTemplate("Button", parent, "UIPanelCloseButton")
    if b then
        b:SetSize(size, size)
    else
        b = Style.Button(parent, "X", size, size, { text = COL.gold, font = "GameFontNormalLarge" })
    end
    b:SetScript("OnClick", function() parent:Hide() end)
    return b
end

-- Check box with label b.text.
function Style.CheckBox(parent, label)
    local b = IsBlizz() and TryTemplate("CheckButton", parent, "UICheckButtonTemplate") or nil
    if b then
        b:SetSize(22, 22)
    else
        b = CreateFrame("CheckButton", nil, parent, "BackdropTemplate")
        b:SetSize(18, 18)
        Style.Paint(b, COL.input, COL.dim, true)
        local mark = b:CreateTexture(nil, "OVERLAY")
        mark:SetPoint("CENTER"); mark:SetSize(16, 16); mark:SetAtlas("common-icon-checkmark")
        b:SetCheckedTexture(mark)
    end
    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT", b, "RIGHT", 6, 0)
    b.text:SetJustifyH("LEFT"); b.text:SetWordWrap(false)
    b.text:SetText(label or "")
    return b
end
