local addonName, ns = ...

-- ====================================================
-- SCROLLSKIN: restyles the classic scroll bars (Faux/UIPanel) into a thin, flat, modern
-- version: arrows hidden, discreet rail, light blue thumb. A single entry point:
-- ns.ScrollSkin.Apply(scrollFrame).
-- ====================================================

local Skin = ns.RegisterModule("ScrollSkin", {})
ns.ScrollSkin = Skin

-- Light blue (requested color): thumb at rest / on hover, and rail.
local THUMB    = { 0.38, 0.70, 1.00, 0.90 }
local THUMB_HL = { 0.60, 0.85, 1.00, 1.00 }
local TRACK    = { 0.16, 0.22, 0.32, 0.55 }

local WHITE = "Interface\\Buttons\\WHITE8x8"

local function hideButton(btn)
    if not btn then return end
    btn:SetAlpha(0)
    btn:EnableMouse(false)
    btn:SetSize(1, 1)
end

-- Skins a bar (Slider UIPanelScrollBarTemplate). scroll = the parent ScrollFrame, to
-- stretch the rail over the whole height. Idempotent.
function Skin.Bar(bar, scroll)
    if not bar or bar._mvlSkinned then return end
    if ns.Style.IsBlizzard() then return end   -- Blizzard theme: native bar
    bar._mvlSkinned = true

    -- Up/down arrows: erased (FauxScrollFrame_Update only does Enable/Disable, never
    -- Show nor retexture, so alpha 0 holds).
    hideButton(bar.ScrollUpButton)
    hideButton(bar.ScrollDownButton)

    -- Thin rail over the whole height, against the right edge of the content.
    if scroll then
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 4, 0)
        bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 4, 0)
    end
    bar:SetWidth(8)

    if not bar._mvlTrack then
        local track = bar:CreateTexture(nil, "BACKGROUND")
        track:SetTexture(WHITE)
        track:SetVertexColor(TRACK[1], TRACK[2], TRACK[3], TRACK[4])
        track:SetWidth(4)
        track:SetPoint("TOP", bar, "TOP", 0, -2)
        track:SetPoint("BOTTOM", bar, "BOTTOM", 0, 2)
        bar._mvlTrack = track
    end

    -- Thumb: thin light blue block (not the original textured button).
    local thumb = bar.GetThumbTexture and bar:GetThumbTexture() or bar.ThumbTexture
    if thumb then
        thumb:SetTexture(WHITE)
        thumb:SetTexCoord(0, 1, 0, 1)
        thumb:SetVertexColor(THUMB[1], THUMB[2], THUMB[3], THUMB[4])
        thumb:SetWidth(6)
        bar._mvlThumb = thumb
    end

    -- Hover: the thumb gets lighter.
    bar:HookScript("OnEnter", function()
        if bar._mvlThumb then bar._mvlThumb:SetVertexColor(THUMB_HL[1], THUMB_HL[2], THUMB_HL[3], THUMB_HL[4]) end
    end)
    bar:HookScript("OnLeave", function()
        if bar._mvlThumb then bar._mvlThumb:SetVertexColor(THUMB[1], THUMB[2], THUMB[3], THUMB[4]) end
    end)
end

-- Entry point: from a ScrollFrame (Faux or UIPanel), finds its bar (parentKey ScrollBar,
-- or <name>ScrollBar) and skins it.
function Skin.Apply(scroll)
    if not scroll then return end
    local name = scroll.GetName and scroll:GetName()
    local bar = scroll.ScrollBar or (name and _G[name .. "ScrollBar"]) or nil
    Skin.Bar(bar, scroll)
end
