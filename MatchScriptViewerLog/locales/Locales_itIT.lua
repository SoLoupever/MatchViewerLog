local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.itIT = {

    MODE_SCRIPT         = "Script",

    -- Battle button.
    BTN_NO_SCRIPT       = "Nessuno script",
    BTN_TOOLTIP_TITLE   = "Match Script",
    BTN_TOOLTIP_LEFT    = "Premi per eseguire la prossima azione dello script della squadra caricata.",

    -- Script state label.
    STEP_CODE_READY     = "Script pronto",

    -- Code editor.
    CODE_TITLE          = "Codice: %s",
    CODE_SAVE           = "Salva",
    CODE_SAVED          = "Script salvato.",
    CODE_ERROR          = "Errore dello script",
    CODE_DELETE         = "Elimina",
    CODE_DELETE_CONFIRM = "Eliminare lo script della squadra \"%s\"?",
    CODE_DELETED        = "Script eliminato.",

    -- Button row + import.
    SCRIPT_SAVE_BTN     = "Salva",
    SCRIPT_KIND_CODE    = "Codice",
    SCRIPT_IMPORT_TD    = "Importa Rematch",
    DEPLOY_BTN          = "Schiera",
    DEPLOY_DONE         = "Squadra schierata: %s (mascotte + abilità equipaggiate).",
    DEPLOY_NO_TEAM      = "Nessuna squadra caricata da schierare.",
    DEPLOY_IN_COMBAT    = "Impossibile schierare durante lo scontro. Schiera prima di iniziare.",
    DEPLOY_FAILED       = "Schieramento non riuscito.",

    -- Editor.
    EDIT_NO_TEAM        = "Carica una squadra in MatchViewerLog per modificarne lo script.",

    -- Right panel script mode.
    SCRIPT_TEAMS_MENU   = "Squadre con script (%d)",
    SCRIPT_NO_TEAMS     = "Nessuna squadra con script",
    SCRIPT_HINT_LOAD    = "Carica una squadra per creare o modificare il suo script.",
    SCRIPT_HINT_EMPTY   = "Scrivi qui sotto il codice per creare lo script di questa squadra.",

    -- Battle key option (Options panel).
    OPTKEY_LABEL        = "Tasto script di combattimento",
    OPTKEY_PRESS        = "Premi un tasto... (Esc per annullare)",
    OPTKEY_TIP          = "Clicca, poi premi il tasto che eseguirà il prossimo passo dello script durante un combattimento tra mascotte.",

    -- Slash.
    SLASH_KEY_SET       = "tasto impostato su %s",
    SLASH_KEY_CURRENT   = "tasto attuale: %s",
    SLASH_HELP          = "/msvl import (script Rematch), /msvl key <KEY>, /msvl debug.",
    SLASH_DEBUG_ON      = "debug: attivo",
    SLASH_DEBUG_OFF     = "debug: disattivo",

    -- Battle recording.
    REC_TIP_TITLE       = "Registra uno scontro",
    REC_TIP_OFF         = "Clicca per registrare i prossimi scontri tra mascotte (log + conversione in script).",
    REC_TIP_ON          = "Registrazione attiva. Clicca per fermare.",
    REC_WIN_TITLE       = "Registro dello scontro",
    REC_ASK             = "Convertire questo scontro in uno script per \"%s\"?",
    REC_ASK_REPLACE     = "Sostituire lo script attuale di \"%s\" con questo scontro?",
    REC_CONVERT         = "Converti",
    REC_REPLACE         = "Sostituisci",
    REC_DISMISS         = "Chiudi",
    REC_CONVERTED       = "Script creato per \"%s\" (%d azioni).",
    REC_CONVERT_ERR     = "Conversione non riuscita: %s",
    REC_NO_TEAM         = "Nessuna squadra caricata: impossibile convertire.",
    REC_NO_ACTION       = "Nessuna azione registrata.",

    -- Battle log lines.
    LOG_SIDE_ALLY       = "Tu",
    LOG_SIDE_ENEMY      = "Nemico",
    LOG_SIDE_WEATHER    = "Clima",
    LOG_PET_ENTRY       = "%s (liv. %d, %d PS)",
    LOG_ROUND           = "|cffffd100Round %d|r",
    LOG_ACT_ABILITY     = "%s usa %s",
    LOG_ACT_TRAP        = "Trappola lanciata",
    LOG_ACT_SKIP        = "Turno saltato",
    LOG_SWITCH_IN       = "%s entra in battaglia",
    LOG_DAMAGE          = "%s perde %d PS",
    LOG_HEAL            = "%s recupera %d PS",
    LOG_AURA_ON         = "Effetto %s su %s",
    LOG_AURA_OFF        = "Effetto %s terminato su %s",
    LOG_AURA_UNKNOWN    = "?",
    LOG_LEVEL           = "%s raggiunge il livello %d",
    LOG_XP              = "%s ottiene %d PE",
    LOG_CAPTURED        = "%s catturata",
    LOG_STATUS_PET      = "%s %d/%d PS",
    LOG_STATUS          = "|cff909090Fine del round - tu: %s | nemico: %s|r",
    LOG_WIN             = "|cff40ff40Vittoria|r",
    LOG_LOSS            = "|cffff6060Sconfitta|r",
    LOG_END             = "Scontro terminato",
}
