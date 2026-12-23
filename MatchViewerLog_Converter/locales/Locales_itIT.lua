local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.itIT = {
    -- Rematch import (teams / categories).
    IMPORT_DONE         = "%d squadre importate (%d categorie)",
    IMPORT_QUEUE_DONE   = "%d mascotte aggiunte alla coda di livellamento",
    IMPORT_NO_SOURCE    = "Nessuna fonte caricata. Attiva Rematch, /reload, poi /mvl import.",

    -- tdBattlePetScript import (scripts).
    IMPORT_TD_NO_SOURCE = "tdBattlePetScript non trovato (attivalo, /reload).",
    IMPORT_TD_NO_TEAMS  = "Nessuna squadra MVL. Apri prima MatchViewerLog.",
    IMPORT_TD_DONE      = "Script importati: %d abbinati su %d (%d senza squadra).",
    IMPORT_TD_ERRORS    = "%d script con errori di sintassi (da controllare).",

    PROMPT_TEAMS   = "Rematch: %d squadra/e trovata/e.",
    PROMPT_SCRIPTS = "Di cui %d con uno script.",
    PROMPT_ASK     = "Importarle in MatchViewerLog?\n(Più tardi: /mvl import)",
}
