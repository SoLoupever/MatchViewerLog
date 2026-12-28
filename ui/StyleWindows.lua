local addonName, ns = ...

-- ====================================================
-- STYLEWINDOWS: dialog window, icon frame, code box (ns.Style).
-- ====================================================

local Style = ns.Style
local COL = Style.COL
local IsBlizz = Style.IsBlizzard
local TryTemplate = Style.TryTemplate

---- dialog window ----
local WINDOW_BORDER = { 0.29, 0.27, 0.33, 1 }

-- Modern Blizzard dialog background: FlatPanel flat fill + metal border.
local function ModernBackground(f)
    local bg = TryTemplate("Frame", f, "FlatPanelBackgroundTemplate")
    local border = bg and TryTemplate("Frame", f, "DialogBorderNoCenterTemplate")
    if not border then return false end
    bg:SetFrameLevel(f:GetFrameLevel())
    bg:SetPoint("TOPLEFT", 7, -7); bg:SetPoint("BOTTOMRIGHT", -7, 7)
    -- Extra opacity, under Blizzard's translucent background.
    local dim = bg:CreateTexture(nil, "BACKGROUND", nil, -8)
    dim:SetPoint("TOPLEFT", 3, -3); dim:SetPoint("BOTTOMRIGHT", -3, 3)
    dim:SetColorTexture(0.04, 0.04, 0.05, 0.75)
    return true
end

-- Movable window (Escape closes it). f:SetTitle(text), f.body (content), f.top /
-- f.footer (content margins), f.footerY (bottom anchor).
function Style.Window(name, w, contentH)
    local f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    local modern = IsBlizz() and ModernBackground(f)
    if not modern then Style.Paint(f, COL.bg, WINDOW_BORDER, true) end
    f.top, f.footer, f.footerY = 68, 50, 14

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", 18, -18)
    f.SetTitle = function(_, t) title:SetText(t) end

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -12, -12)
    close:SetScript("OnClick", function() f:Hide() end)

    local line = f:CreateTexture(nil, "ARTWORK")
    local inset = modern and 10 or 1
    line:SetHeight(1)
    line:SetPoint("TOPLEFT", inset, -56); line:SetPoint("TOPRIGHT", -inset, -56)
    line:SetColorTexture(unpack(WINDOW_BORDER))
    f:SetSize(w, f.top + contentH + f.footer)
    f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:SetToplevel(true)
    f:EnableMouse(true); f:SetMovable(true); f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
    tinsert(UISpecialFrames, name)
    f.body = CreateFrame("Frame", nil, f)
    f.body:SetAllPoints()
    f:Hide()
    return f
end

-- Framed icon: f.icon, f:SetColor(r, g, b).
function Style.IconFrame(parent, size)
    local f
    if IsBlizz() then
        f = CreateFrame("Frame", nil, parent)
        f.icon = f:CreateTexture(nil, "ARTWORK")
        f.icon:SetAllPoints()
        local bd = f:CreateTexture(nil, "OVERLAY")
        bd:SetAllPoints(); bd:SetTexture("Interface\\Common\\WhiteIconFrame")
        function f:SetColor(r, g, b) bd:SetVertexColor(r, g, b) end
    else
        f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
        Style.Paint(f, COL.slot, COL.edge, true)
        f.icon = f:CreateTexture(nil, "ARTWORK")
        f.icon:SetPoint("TOPLEFT", 1, -1); f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
        function f:SetColor(r, g, b) self:SetBackdropBorderColor(r, g, b, 1) end
    end
    f:SetSize(size, size)
    return f
end

-- Frame of a copyable code.
function Style.CodeBox(parent)
    return Style.Box(parent, COL.input, { 0.78, 0.63, 0.28, 1 })
end
