local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.deDE = {

    MODE_SCRIPT         = "Skript",

    -- Battle button.
    BTN_NO_SCRIPT       = "Kein Skript",
    BTN_TOOLTIP_TITLE   = "Match-Skript",
    BTN_TOOLTIP_LEFT    = "Drücken, um die nächste Aktion des Skripts des geladenen Teams auszuführen.",

    -- Script state label.
    STEP_CODE_READY     = "Skript bereit",

    -- Code editor.
    CODE_TITLE          = "Code: %s",
    CODE_SAVE           = "Speichern",
    CODE_SAVED          = "Skript gespeichert.",
    CODE_ERROR          = "Skriptfehler",
    CODE_DELETE         = "Löschen",
    CODE_DELETE_CONFIRM = "Das Skript des Teams \"%s\" löschen?",
    CODE_DELETED        = "Skript gelöscht.",

    -- Button row + import.
    SCRIPT_SAVE_BTN     = "Speichern",
    SCRIPT_KIND_CODE    = "Code",
    SCRIPT_IMPORT_TD    = "Rematch importieren",
    DEPLOY_BTN          = "Einsetzen",
    DEPLOY_DONE         = "Team eingesetzt: %s (Haustiere + Fähigkeiten ausgerüstet).",
    DEPLOY_NO_TEAM      = "Kein geladenes Team zum Einsetzen.",
    DEPLOY_IN_COMBAT    = "Im Kampf nicht möglich. Setze das Team vor Kampfbeginn ein.",
    DEPLOY_FAILED       = "Einsetzen fehlgeschlagen.",

    -- Editor.
    EDIT_NO_TEAM        = "Lade ein Team in MatchViewerLog, um sein Skript zu bearbeiten.",

    -- Right panel script mode.
    SCRIPT_TEAMS_MENU   = "Teams mit Skript (%d)",
    SCRIPT_NO_TEAMS     = "Noch kein Team mit Skript",
    SCRIPT_HINT_LOAD    = "Lade ein Team, um sein Skript zu erstellen oder zu bearbeiten.",
    SCRIPT_HINT_EMPTY   = "Schreibe unten den Skriptcode, um das Skript dieses Teams zu erstellen.",

    -- Battle key option (Options panel).
    OPTKEY_LABEL        = "Taste für Kampfskript",
    OPTKEY_PRESS        = "Taste drücken... (Escape zum Abbrechen)",
    OPTKEY_TIP          = "Klicken, dann die Taste drücken, die im Haustierkampf den nächsten Skriptschritt ausführt.",

    -- Slash.
    SLASH_KEY_SET       = "Taste festgelegt auf %s",
    SLASH_KEY_CURRENT   = "aktuelle Taste: %s",
    SLASH_HELP          = "/msvl import (Rematch-Skripte), /msvl key <KEY>, /msvl debug.",
    SLASH_DEBUG_ON      = "Debug: an",
    SLASH_DEBUG_OFF     = "Debug: aus",

    -- Battle recording.
    REC_TIP_TITLE       = "Kampf aufzeichnen",
    REC_TIP_OFF         = "Klicken, um die nächsten Haustierkämpfe aufzuzeichnen (Protokoll + Umwandlung in Skript).",
    REC_TIP_ON          = "Aufzeichnung läuft. Klicken zum Beenden.",
    REC_WIN_TITLE       = "Kampfprotokoll",
    REC_ASK             = "Diesen Kampf in ein Skript für \"%s\" umwandeln?",
    REC_ASK_REPLACE     = "Das aktuelle Skript von \"%s\" durch diesen Kampf ersetzen?",
    REC_CONVERT         = "Umwandeln",
    REC_REPLACE         = "Ersetzen",
    REC_DISMISS         = "Verwerfen",
    REC_CONVERTED       = "Skript für \"%s\" erstellt (%d Aktionen).",
    REC_CONVERT_ERR     = "Umwandlung fehlgeschlagen: %s",
    REC_NO_TEAM         = "Kein Team geladen: Umwandlung nicht möglich.",
    REC_NO_ACTION       = "Keine Aktion aufgezeichnet.",

    -- Battle log lines.
    LOG_SIDE_ALLY       = "Du",
    LOG_SIDE_ENEMY      = "Gegner",
    LOG_SIDE_WEATHER    = "Wetter",
    LOG_PET_ENTRY       = "%s (Stufe %d, %d LP)",
    LOG_ROUND           = "|cffffd100Runde %d|r",
    LOG_ACT_ABILITY     = "%s setzt %s ein",
    LOG_ACT_TRAP        = "Falle geworfen",
    LOG_ACT_SKIP        = "Zug übersprungen",
    LOG_SWITCH_IN       = "%s betritt den Kampf",
    LOG_DAMAGE          = "%s verliert %d LP",
    LOG_HEAL            = "%s heilt %d LP",
    LOG_AURA_ON         = "Effekt %s auf %s",
    LOG_AURA_OFF        = "Effekt %s auf %s beendet",
    LOG_AURA_UNKNOWN    = "?",
    LOG_LEVEL           = "%s erreicht Stufe %d",
    LOG_XP              = "%s erhält %d EP",
    LOG_CAPTURED        = "%s gefangen",
    LOG_STATUS_PET      = "%s %d/%d LP",
    LOG_STATUS          = "|cff909090Rundenende - du: %s | Gegner: %s|r",
    LOG_WIN             = "|cff40ff40Sieg|r",
    LOG_LOSS            = "|cffff6060Niederlage|r",
    LOG_END             = "Kampf beendet",
}
