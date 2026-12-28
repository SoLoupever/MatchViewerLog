local addonName, ns = ...

-- ====================================================
-- STYLEART: card and panel artwork, pet type colors (ns.Style).
-- ====================================================

local Style = ns.Style
local COL = Style.COL
local IsBlizz = Style.IsBlizzard

-- Pet card background (Blizzard theme): PetBattles\PetJournal texture + type pattern.
local SLOT_TINT = {
    leveling = { 0.5, 0.75, 1 }, random = { 0.5, 1, 0.5 }, ignored = { 1, 0.5, 0.5 },
}
local SLOT_DIM = 0.5
function Style.SlotArt(frame)
    if not IsBlizz() then return end
    frame.back = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    frame.back:SetPoint("TOPLEFT", 3, -3); frame.back:SetPoint("BOTTOMRIGHT", -3, 3)
    frame.back:SetTexture("Interface\\PetBattles\\PetJournal")
    frame.back:SetTexCoord(0, 0.44296875, 0.484375, 0.59375)
    frame.decal = frame:CreateTexture(nil, "BORDER")
    frame.decal:SetSize(77, 77); frame.decal:SetPoint("TOPRIGHT", -4, -4)
    frame.decal:SetTexCoord(0.03125, 0.84375, 0, 0.421875)
    frame.decal:SetAlpha(0.4)
    frame.decal:Hide()
end

-- Background of the team name bar (Blizzard theme): strip of _PetJournalHorizTile
-- (64x128, rows 30-56), darkened like the cards.
local TEAMBAR_TEX = "Interface\\PetBattles\\_PetJournalHorizTile"
local TEAMBAR_DIM = 0.7
function Style.TeamBarArt(bar)
    if not IsBlizz() then return end
    local t = bar:CreateTexture(nil, "BACKGROUND", nil, 1)
    t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1)
    t:SetTexture(TEAMBAR_TEX)
    t:SetTexCoord(0, 1, 30 / 128, 56 / 128)
    t:SetDesaturated(true)
    t:SetVertexColor(TEAMBAR_DIM, TEAMBAR_DIM, TEAMBAR_DIM * 1.1)
    bar.back = t
end

-- 512x1024 texture; used area (px) and icon notch: center + inner opening.
local TEX_W, TEX_H = 512, 1024
local REG_X, REG_Y, REG_W, REG_H = 0, 496, 226, 112
local FRM_CX, FRM_CY, FRM_IN = 30.5, 33.3, 35
-- Uniform scale (no distortion): the area is cropped to fill the card, then the icon is
-- placed in the notch. Returns the x offset of the icon (nil outside Blizzard).
function Style.PlaceSlotIcon(frame, iconBtn, w, h)
    if not frame.back then return nil end
    local iw, ih = w - 6, h - 6
    local s = math.max(iw / REG_W, ih / REG_H)
    frame.back:SetTexCoord(REG_X / TEX_W, (REG_X + iw / s) / TEX_W, REG_Y / TEX_H, (REG_Y + ih / s) / TEX_H)
    local size = FRM_IN * s
    local x = 3 + FRM_CX * s - size / 2
    iconBtn:ClearAllPoints()
    iconBtn:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -(3 + FRM_CY * s - size / 2))
    iconBtn:SetSize(size, size)
    return x
end

-- kind: nil (normal) | "leveling" | "random" | "ignored"; petType: pattern (optional).
function Style.SetSlotArt(frame, kind, petType)
    if not frame.back then return end
    local c = SLOT_TINT[kind]
    -- Always desaturated and darkened: the pattern remains, but the color matches the
    -- rest of the theme.
    frame.back:SetDesaturated(true)
    local k = SLOT_DIM
    if c then frame.back:SetVertexColor(c[1] * k, c[2] * k, c[3] * k)
    else frame.back:SetVertexColor(k, k, k * 1.1) end
    local tex = petType and GetPetTypeTexture and GetPetTypeTexture(petType)
    if tex then frame.decal:SetTexture(tex); frame.decal:Show() else frame.decal:Hide() end
end

-- Accent color by pet type (index = petType 1..10).
Style.TYPE_COL = {
    [1] = { 0.45, 0.65, 0.95, 1 }, [2] = { 0.40, 0.80, 0.45, 1 }, [3] = { 0.75, 0.80, 0.95, 1 },
    [4] = { 0.70, 0.45, 0.85, 1 }, [5] = { 0.80, 0.70, 0.55, 1 }, [6] = { 0.55, 0.45, 0.95, 1 },
    [7] = { 0.95, 0.55, 0.25, 1 }, [8] = { 0.90, 0.75, 0.30, 1 }, [9] = { 0.35, 0.75, 0.95, 1 },
    [10] = { 0.75, 0.75, 0.80, 1 },
}

-- Texcoords of the sharp type icon (sub-region of the PetIcon-* atlas).
Style.TYPE_COORDS = { 0.796875, 0.4921875, 0.50390625, 0.65625 }

-- Panel tinted by type. MVL: flat fill + 2px border; Blizzard: tooltip frame + Journal
-- card background.
local TYPE_BACKDROP = { bgFile = Style.WHITE, edgeFile = Style.WHITE, edgeSize = 2 }
local TYPE_BACKDROP_BLIZZ = {
    bgFile = Style.WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local DECAL_COORDS = { 0.03125, 0.84375, 0, 0.421875 }

function Style.TypePanel(f, decalSize)
    f:SetBackdrop(IsBlizz() and TYPE_BACKDROP_BLIZZ or TYPE_BACKDROP)
    if IsBlizz() then
        f.back = f:CreateTexture(nil, "BACKGROUND", nil, 1)
        f.back:SetPoint("TOPLEFT", 4, -4); f.back:SetPoint("BOTTOMRIGHT", -4, 4)
        f.back:SetAtlas("PetJournal-PetCard-BG")
        f.back:SetDesaturated(true)
    end
    f.decal = f:CreateTexture(nil, "ARTWORK", nil, -1)
    f.decal:SetSize(decalSize, decalSize); f.decal:SetPoint("CENTER", 0, -20)
end

-- petType nil (any type): gold border, no pattern.
function Style.SetTypePanel(f, petType)
    local c = Style.TYPE_COL[petType] or COL.gold
    f:SetBackdropColor(unpack(COL.bg))
    f:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    if f.back then f.back:SetVertexColor(c[1] * 0.45, c[2] * 0.45, c[3] * 0.45) end
    local tex = ns.TypeIcon(petType)
    f.decal:SetShown(tex ~= nil)
    if not tex then return end
    f.decal:SetTexture(tex)
    f.decal:SetTexCoord(unpack(DECAL_COORDS))
    if f.back then
        f.decal:SetAlpha(0.35)
    else
        f.decal:SetDesaturated(true)
        f.decal:SetVertexColor(c[1], c[2], c[3])
        f.decal:SetAlpha(0.14)
    end
end
