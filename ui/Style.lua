local addonName, ns = ...

-- ====================================================
-- STYLE: palette + small shared visual helpers (flat background, flat button, round
-- icon). Panels no longer have duplicated color literals: they read ns.Style.COL. Single
-- point of the theme (ns.Theme): the factories (Button, Paint, Box, Picker, ...) produce
-- the MVL or Blizzard look. The theme is frozen at load: no theme test in the UI
-- modules.
-- ====================================================

local Style = ns.RegisterModule("Style", {})
ns.Style = Style

Style.WHITE = "Interface\\Buttons\\WHITE8x8"

Style.COL = {
    bg      = { 0.030, 0.030, 0.038, 1 },   -- window background
    panel   = { 0.026, 0.026, 0.032, 1 },   -- column background
    card    = { 0.050, 0.050, 0.060, 1 },   -- rows / cards
    border  = { 0.40, 0.33, 0.17, 1 },      -- outer frame, fields
    edge    = { 0.21, 0.18, 0.10, 1 },      -- discreet border
    gold    = { 1.00, 0.82, 0.00, 1 },
    text    = { 0.90, 0.90, 0.92, 1 },
    dim     = { 0.62, 0.62, 0.67, 1 },
    blue    = { 0.30, 0.55, 0.90, 1 },
    navy    = { 0.05, 0.09, 0.17, 1 },
    input   = { 0.04, 0.04, 0.05, 1 },      -- search field
    slot    = { 0.04, 0.04, 0.05, 1 },      -- center cards, target
    flyout  = { 0.04, 0.04, 0.05, 0.98 },   -- ability choice menu
    team    = { 0.12, 0.09, 0.09, 1 },      -- team name bar
    teamBd  = { 0.45, 0.20, 0.20, 1 },
    pill    = { 0.05, 0.16, 0.08, 1 },      -- type/level badge (PetCard)
    pillBd  = { 0.20, 0.50, 0.25, 1 },
}
local COL = Style.COL

-- Blizzard theme palette: applied in place on COL (modules keep the same table
-- reference).
local BLIZZ_COL = {
    bg      = { 0.08, 0.08, 0.10, 1 },
    panel   = { 0.06, 0.06, 0.08, 0.96 },
    card    = { 0.10, 0.10, 0.12, 0.95 },
    border  = { 0.80, 0.80, 0.80, 1 },
    edge    = { 0.55, 0.55, 0.55, 1 },
    text    = { 1, 1, 1, 1 },
    input   = { 0.06, 0.06, 0.08, 0.96 },
    slot    = { 0.08, 0.08, 0.10, 1 },
    flyout  = { 0.06, 0.06, 0.08, 0.98 },
    team    = { 0.08, 0.08, 0.10, 1 },
    teamBd  = { 0.80, 0.80, 0.80, 1 },
    column  = { 0.03, 0.03, 0.04, 1 },
    pill    = { 0.10, 0.10, 0.12, 0.95 },
    pillBd  = { 0.80, 0.80, 0.80, 1 },
}

local function IsBlizz() return ns.Theme and ns.Theme.IsBlizzard() end
Style.IsBlizzard = IsBlizz

-- Right margin reserved for the scroll bar (native = wider).
Style.SCROLL_INSET = 18

-- Title font: blue (MVL) or golden Blizzard font (Blizzard theme).
local titleFont = CreateFont("MatchViewerLogTitleFont")
titleFont:SetFont(STANDARD_TEXT_FONT, 17, "")
titleFont:SetTextColor(0.30, 0.55, 0.90)
Style.TITLE_FONT = "MatchViewerLogTitleFont"

-- Switches the palette/font once SavedVariables are loaded.
ns.On("DB_READY", function()
    if not IsBlizz() then return end
    for k, v in pairs(BLIZZ_COL) do COL[k] = v end
    titleFont:CopyFontObject("GameFontNormalLarge")
    Style.SCROLL_INSET = 26
end)

local function Tint(c, f, a)
    return { c[1] * f, c[2] * f, c[3] * f, a or 1 }
end
Style.Tint = Tint

local FLAT_BACKDROP = { bgFile = Style.WHITE, edgeFile = Style.WHITE, edgeSize = 1 }
local BLIZZ_BACKDROP = {
    bgFile = Style.WHITE,   -- opaque flat fill (the tooltip texture is translucent)
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
}
function Style.Backdrop() return IsBlizz() and BLIZZ_BACKDROP or FLAT_BACKDROP end

-- Background + border on a BackdropTemplate frame (flat 1px, or Blizzard tooltip frame).
-- flat = true: 1px border even in the Blizzard theme (small frames, e.g. icons).
function Style.Paint(f, bg, border, flat)
    f:SetBackdrop(flat and FLAT_BACKDROP or Style.Backdrop())
    f:SetBackdropColor(unpack(bg or COL.card))
    f:SetBackdropBorderColor(unpack(border or COL.edge))
end

function Style.Box(parent, bg, border)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Style.Paint(f, bg, border)
    return f
end

-- Creates a frame from a Blizzard template; nil if the template is missing (the button
-- then falls back to the flat look, without error).
local function TryTemplate(kind, parent, template, name)
    local ok, f = pcall(CreateFrame, kind, name, parent, template)
    return ok and f or nil
end
Style.TryTemplate = TryTemplate

-- Expand/collapse icon of a list row.
function Style.SetFoldIcon(tex, open)
    if IsBlizz() then
        tex:SetTexture(open and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
        tex:SetTexCoord(0, 1, 0, 1)
    else
        tex:SetAtlas(open and "housing-floor-arrow-down-default" or "housing-floor-arrow-up-default")
    end
end

-- Hover highlight of a list row.
function Style.RowHighlight(row)
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    if IsBlizz() then
        hl:SetAtlas("PetList-ButtonHighlight")
        hl:SetBlendMode("ADD")
    else
        hl:SetColorTexture(1, 1, 1, 0.08)
    end
    return hl
end

-- List row background like the Blizzard Journal (native PetList-* atlases). MVL theme:
-- nothing (nil), the background stays the column's.
function Style.RowBackground(row)
    if not IsBlizz() then return nil end
    local bg = row:CreateTexture(nil, "BACKGROUND", nil, -1)
    bg:SetAllPoints(); bg:SetAtlas("PetList-ButtonBackground")
    return bg
end

-- Pet list row: native background + selection.
function Style.DecorateRoster(row)
    if not IsBlizz() then return end
    row.bgTex = Style.RowBackground(row)
    row.sel = row:CreateTexture(nil, "OVERLAY")
    row.sel:SetAllPoints(); row.sel:SetAtlas("PetList-ButtonSelect"); row.sel:Hide()
end

-- Returns true if the theme handles the selection (otherwise the caller keeps its gold
-- border).
function Style.UpdateRoster(row, selected)
    if not row.sel then return false end
    row.sel:SetShown(selected)
    return true
end

-- Plain background of the left/right columns (Blizzard theme): same black as the list
-- bars.
function Style.FillColumn(col)
    if not IsBlizz() then return end
    local t = col:CreateTexture(nil, "BACKGROUND", nil, 6)
    t:SetAllPoints(col)
    t:SetColorTexture(unpack(COL.column))
end

-- Makes a texture circular (mask). Call once at creation: SetTexture/SetTexCoord remain
-- usable afterwards.
function Style.Round(tex, owner)
    local m = (owner or tex:GetParent()):CreateMaskTexture()
    m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(tex)
    tex:AddMaskTexture(m)
    return tex
end
