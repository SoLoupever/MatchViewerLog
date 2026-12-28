local addonName, ns = ...

-- /mvl: opens the Codex on the pets tab. /mvl debug: toggles debug.

SLASH_MATCHVIEWERLOG1 = "/mvl"
SLASH_MATCHVIEWERLOG2 = "/matchviewerlog"

-- Opens/closes the Codex on the pets tab: the Blizzard journal is what opens, and
-- JournalTakeover puts MatchViewerLog in its place. No standalone window: a single
-- window, the Codex one.
local function OpenPetJournal()
    if CollectionsJournal and CollectionsJournal:IsShown() then
        HideUIPanel(CollectionsJournal)
    elseif ToggleCollectionsJournal then
        ToggleCollectionsJournal(COLLECTIONS_JOURNAL_TAB_INDEX_PETS or 2)
    end
end

SlashCmdList["MATCHVIEWERLOG"] = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")

    if msg == "debug" then
        ns.DB.settings.debug = not ns.DB.settings.debug
        print("|cff4da6ffMatchViewerLog|r "
            .. ns.L(ns.DB.settings.debug and "SLASH_DEBUG_ON" or "SLASH_DEBUG_OFF"))
        return
    end

    if msg == "journal" then
        local F = ns.modules.JournalFilters; if F then F.Diagnose() end
        return
    end

    if msg == "import" then
        -- The Rematch import lives in MatchViewerLog_Converter (dependency).
        if MatchViewerLog_Converter then
            MatchViewerLog_Converter.Diagnose()
            MatchViewerLog_Converter.ImportRematch(true)
        end
        return
    end

    OpenPetJournal()
end
