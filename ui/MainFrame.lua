local addonName, ns = ...

-- ====================================================
-- MAINFRAME: MatchViewerLog window (custom code + Blizzard textures). No portrait.
-- Creates the window and its 3 columns, exposes ns.Frame + ns.EnsureFrame, then fires
-- MVL_FRAME_READY. The "journal takeover" mode is handled by hook/JournalTakeover.lua;
-- this file only makes the window.
-- ====================================================

ns.RegisterModule("MainFrame", {})

local WIDTH, HEIGHT = 956, 560
-- Left and center columns are wide enough for most pet names.
local LEFT_W, CENTER_W = 324, 266
local frame

ns.Frame = ns.Frame or {}

local function Darken(inset)
    if not inset or ns.Style.IsBlizzard() then return end   -- Blizzard: native inset background
    local t = inset:CreateTexture(nil, "BACKGROUND", nil, 6)
    t:SetAllPoints(inset)
    t:SetColorTexture(0.04, 0.04, 0.05, 0.94)
end

local function Build()
    if frame then return frame end

    -- If a companion injected modes into the right panel (e.g. MatchScriptViewerLog),
    -- widen it to give its buttons some room.
    local extraModes = ns.rightPanelExtraModes and #ns.rightPanelExtraModes or 0
    local width = WIDTH + (extraModes > 0 and 170 or 0)

    frame = CreateFrame("Frame", "MatchViewerLogFrame", UIParent, "ButtonFrameTemplate")
    frame.__journalMode = true   -- always an overlay of the Codex (no standalone mode)
    frame:SetSize(width, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)

    -- Drag area = only the top bar (not the whole window). Inset on the right to keep
    -- the template's CloseButton clickable.
    local dragBar = CreateFrame("Frame", nil, frame)
    dragBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
    dragBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -30, -4)
    dragBar:SetHeight(18)
    dragBar:EnableMouse(true)
    dragBar:RegisterForDrag("LeftButton")
    -- Moving: in journal mode the window is anchored to CollectionsJournal, so we move
    -- the Codex (MVL follows). Outside the journal, we move the window.
    dragBar:SetScript("OnDragStart", function()
        if frame.__journalMode then
            if CollectionsJournal then
                CollectionsJournal:SetMovable(true)
                CollectionsJournal:SetClampedToScreen(true)
                CollectionsJournal:StartMoving()
            end
        else
            frame:StartMoving()
        end
    end)
    dragBar:SetScript("OnDragStop", function()
        if frame.__journalMode then
            if CollectionsJournal then CollectionsJournal:StopMovingOrSizing() end
        else
            frame:StopMovingOrSizing()
        end
    end)
    -- Not in UISpecialFrames: the window is an OVERLAY of the Codex (it does not hide
    -- PetJournal). Escape closes the Codex natively, and our window follows through
    -- JournalTakeover (Update on PetJournal visibility).

    -- No portrait, no internal inset from the template (we have our own).
    if ButtonFrameTemplate_HidePortrait then ButtonFrameTemplate_HidePortrait(frame) end
    if frame.Inset then frame.Inset:Hide() end
    if frame.SetTitle then
        local name = ns.L("ADDON_NAME")
        if not ns.Style.IsBlizzard() then name = "|cff4da6ff" .. name .. "|r" end
        local function UpdateTitle()
            local author = ns.Options.Get("showAuthor") and (" |cffff40a0" .. ns.L("BY_AUTHOR") .. "|r") or ""
            frame:SetTitle(name .. author)
        end
        ns.On("MVL_OPTIONS_CHANGED", UpdateTitle)
        UpdateTitle()
    end

    -- Close: in journal mode, close the collections window.
    if frame.CloseButton then
        frame.CloseButton:SetScript("OnClick", function()
            if frame.__journalMode and CollectionsJournal then
                HideUIPanel(CollectionsJournal)
            else
                frame:Hide()
            end
        end)
    end

    -- General dark background.
    if not ns.Style.IsBlizzard() then
        local bg = frame:CreateTexture(nil, "BACKGROUND")
        bg:SetPoint("TOPLEFT", 6, -22)
        bg:SetPoint("BOTTOMRIGHT", -6, 6)
        bg:SetColorTexture(0.03, 0.03, 0.04, 1)
    end

    -- "Total Pets 1255".
    local totalBox = CreateFrame("Frame", nil, frame, "InsetFrameTemplate3")
    totalBox:SetSize(150, 20)
    totalBox:SetPoint("TOPLEFT", 10, -26)
    local totalFS = totalBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    totalFS:SetPoint("CENTER")
    frame.totalFS = totalFS
    frame.totalBox = totalBox   -- hover: see CollectionStats

    -- "Uniques 900": distinct species owned, right of the total.
    local uniqueBox = CreateFrame("Frame", nil, frame, "InsetFrameTemplate3")
    uniqueBox:SetSize(150, 20)
    uniqueBox:SetPoint("LEFT", totalBox, "RIGHT", 6, 0)
    local uniqueFS = uniqueBox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    uniqueFS:SetPoint("CENTER")
    frame.uniqueFS = uniqueFS
    frame.uniqueBox = uniqueBox

    -- 3 columns. Rebalanced widths: left and center narrower to give room to the right
    -- column (teams), which takes all the rest.
    local left = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
    left:SetPoint("TOPLEFT", 10, -52)
    left:SetPoint("BOTTOMLEFT", 10, 34)
    left:SetWidth(LEFT_W)

    local center = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
    center:SetPoint("TOPLEFT", left, "TOPRIGHT", 6, 0)
    center:SetPoint("BOTTOMLEFT", left, "BOTTOMRIGHT", 6, 0)
    center:SetWidth(CENTER_W)

    local right = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
    right:SetPoint("TOPLEFT", center, "TOPRIGHT", 6, 0)
    right:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -52)
    right:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 34)

    Darken(left); Darken(center); Darken(right)
    ns.Style.FillColumn(left); ns.Style.FillColumn(right)
    -- Blizzard: the center takes the card color (no visible separation).
    if ns.Style.IsBlizzard() then
        local t = center:CreateTexture(nil, "BACKGROUND", nil, 6)
        t:SetAllPoints(center)
        t:SetColorTexture(unpack(ns.Style.COL.slot))
    end

    -- Achievements: in the middle of the top row (filled by AchievementButton).
    local achievBox = CreateFrame("Frame", nil, frame, "InsetFrameTemplate3")
    achievBox:SetSize(64, 20)
    achievBox:SetPoint("TOP", frame, "TOP", 0, -26)
    frame.achievBox = achievBox

    -- Utility buttons area: above the right panel.
    local util = CreateFrame("Frame", nil, frame)
    util:SetHeight(26)
    util:SetPoint("BOTTOMLEFT", right, "TOPLEFT", 0, 2)
    util:SetPoint("BOTTOMRIGHT", right, "TOPRIGHT", 0, 2)
    frame.utilityAnchor = util

    ns.Frame.frame  = frame
    ns.Frame.left   = left
    ns.Frame.center = center
    ns.Frame.right  = right

    frame:HookScript("OnShow", function() ns.Fire("MVL_FRAME_SHOW") end)
    frame:HookScript("OnHide", function() ns.Fire("MVL_FRAME_HIDE") end)
    ns.Fire("MVL_FRAME_READY")
    frame:Hide()  -- hidden until opened
    return frame
end

-- Builds (if needed) and returns the window.
function ns.EnsureFrame()
    return Build()
end

local function UpdateTotal()
    if not frame or not frame.totalFS then return end
    -- A single pass over the journal: total owned (duplicates included) + distinct
    -- species owned (no dedicated Blizzard API).
    local numPets, numOwned = C_PetJournal.GetNumPets()
    frame.totalFS:SetText(ns.L("TOTAL_PETS") .. " |cffffffff" .. (numOwned or 0) .. "|r")
    if frame.uniqueFS then
        local seen, unique = {}, 0
        for i = 1, (numPets or 0) do
            local _, speciesID, isOwned = C_PetJournal.GetPetInfoByIndex(i)
            if isOwned and speciesID and not seen[speciesID] then
                seen[speciesID] = true
                unique = unique + 1
            end
        end
        frame.uniqueFS:SetText(ns.L("UNIQUE_PETS") .. " |cffffffff" .. unique .. "|r")
    end
end

ns.On("MVL_FRAME_SHOW", UpdateTotal)
ns.On("MVL_JOURNAL_HEALED", UpdateTotal)
