local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.deDE = {
    -- Rematch import (teams / categories).
    IMPORT_DONE         = "%d Teams importiert (%d Kategorien)",
    IMPORT_QUEUE_DONE   = "%d Haustiere zur Level-Warteschlange hinzugefügt",
    IMPORT_NO_SOURCE    = "Keine Quelle geladen. Rematch aktivieren, /reload, dann /mvl import.",

    -- tdBattlePetScript import (scripts).
    IMPORT_TD_NO_SOURCE = "tdBattlePetScript nicht gefunden (aktivieren, /reload).",
    IMPORT_TD_NO_TEAMS  = "Keine MVL-Teams. Öffne zuerst MatchViewerLog.",
    IMPORT_TD_DONE      = "Skripte importiert: %d von %d zugeordnet (%d ohne Team).",
    IMPORT_TD_ERRORS    = "%d Skript(e) mit Syntaxfehlern (bitte prüfen).",

    PROMPT_TEAMS   = "Rematch: %d Team(s) gefunden.",
    PROMPT_SCRIPTS = "Davon %d mit Skript.",
    PROMPT_ASK     = "In MatchViewerLog importieren?\n(Später: /mvl import)",
}
