local addonName, ns = ...

-- ====================================================
-- JOURNALTAKEOVER: overlays the MatchViewerLog window ON TOP of the Blizzard journal
-- (PetMatch approach), WITHOUT ever hiding PetJournal or touching the opening/closing of
-- the Codex. Our window is a CHILD of PetJournal, so its visibility AUTOMATICALLY
-- follows the Codex (pet tab active). No deferred Show/Hide: that is what used to cause
-- one frame of the Blizzard Codex to flash before the overlay appeared. The native
-- Shift+P works first time, Escape closes the Codex normally, and switching tabs
-- hides/shows the overlay with no side effect.
-- ====================================================

ns.RegisterModule("JournalTakeover", {})

local EXTRA_RIGHT = 160  -- the teams column overflows to the right of the Codex
local COVER = 6          -- covers the frame recolored by a skin (Elsmere)

local installed = false

-- Anchor and show our window only once, in a safe context (outside the secure stack of
-- the panel manager): visibility then follows the parent.
local function Install()
    if installed or not (PetJournal and CollectionsJournal) then return end

    local f = ns.EnsureFrame()
    if not f then return end
    installed = true

    -- Child of PetJournal (visible only on the pet tab), anchored on the outer frame for
    -- position/size, above the Blizzard content.
    f:SetParent(PetJournal)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",     CollectionsJournal, "TOPLEFT",     -COVER, COVER)
    f:SetPoint("BOTTOMRIGHT", CollectionsJournal, "BOTTOMRIGHT", EXTRA_RIGHT, -COVER)
    f:SetFrameStrata(CollectionsJournal:GetFrameStrata())
    f:SetFrameLevel(CollectionsJournal:GetFrameLevel() + 600)
    f.__journalMode = true

    -- Shown only once: actual visibility now follows PetJournal. Unless the player chose
    -- the Blizzard journal (hook/JournalSwitch).
    if not ns.Options.Get("blizzardJournal") then f:Show() end
end

if C_AddOns and C_AddOns.IsAddOnLoaded("Blizzard_Collections") and _G.PetJournal then
    C_Timer.After(0, Install)
else
    ns.RegisterWowEvent("ADDON_LOADED", function(loaded)
        if loaded == "Blizzard_Collections" then C_Timer.After(0, Install) end
    end)
end
