local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.ptBR = {

    MODE_SCRIPT         = "Script",

    -- Battle button.
    BTN_NO_SCRIPT       = "Sem script",
    BTN_TOOLTIP_TITLE   = "Match Script",
    BTN_TOOLTIP_LEFT    = "Pressione para executar a próxima ação do script da equipe carregada.",

    -- Script state label.
    STEP_CODE_READY     = "Script pronto",

    -- Code editor.
    CODE_TITLE          = "Código: %s",
    CODE_SAVE           = "Salvar",
    CODE_SAVED          = "Script salvo.",
    CODE_ERROR          = "Erro no script",
    CODE_DELETE         = "Excluir",
    CODE_DELETE_CONFIRM = "Excluir o script da equipe \"%s\"?",
    CODE_DELETED        = "Script excluído.",

    -- Button row + import.
    SCRIPT_SAVE_BTN     = "Salvar",
    SCRIPT_KIND_CODE    = "Código",
    SCRIPT_IMPORT_TD    = "Importar Rematch",
    DEPLOY_BTN          = "Equipar",
    DEPLOY_DONE         = "Equipe equipada: %s (mascotes + habilidades equipados).",
    DEPLOY_NO_TEAM      = "Nenhuma equipe carregada para equipar.",
    DEPLOY_IN_COMBAT    = "Não é possível equipar durante a batalha. Equipe antes de iniciar o combate.",
    DEPLOY_FAILED       = "Falha ao equipar.",

    -- Editor.
    EDIT_NO_TEAM        = "Carregue uma equipe no MatchViewerLog para editar seu script.",

    -- Right panel script mode.
    SCRIPT_TEAMS_MENU   = "Equipes com script (%d)",
    SCRIPT_NO_TEAMS     = "Nenhuma equipe com script ainda",
    SCRIPT_HINT_LOAD    = "Carregue uma equipe para criar ou editar seu script.",
    SCRIPT_HINT_EMPTY   = "Escreva o código abaixo para criar o script desta equipe.",

    -- Battle key option (Options panel).
    OPTKEY_LABEL        = "Tecla do script de batalha",
    OPTKEY_PRESS        = "Pressione uma tecla... (Esc para cancelar)",
    OPTKEY_TIP          = "Clique e pressione a tecla que executará o próximo passo do script durante uma batalha de mascotes.",

    -- Slash.
    SLASH_KEY_SET       = "tecla definida como %s",
    SLASH_KEY_CURRENT   = "tecla atual: %s",
    SLASH_HELP          = "/msvl import (scripts Rematch), /msvl key <KEY>, /msvl debug.",
    SLASH_DEBUG_ON      = "debug: ativado",
    SLASH_DEBUG_OFF     = "debug: desativado",

    -- Battle recording.
    REC_TIP_TITLE       = "Gravar uma batalha",
    REC_TIP_OFF         = "Clique para gravar as próximas batalhas de mascotes (log + conversão em script).",
    REC_TIP_ON          = "Gravação ativa. Clique para parar.",
    REC_WIN_TITLE       = "Log da batalha",
    REC_ASK             = "Converter esta batalha em um script para \"%s\"?",
    REC_ASK_REPLACE     = "Substituir o script atual de \"%s\" por esta batalha?",
    REC_CONVERT         = "Converter",
    REC_REPLACE         = "Substituir",
    REC_DISMISS         = "Dispensar",
    REC_CONVERTED       = "Script criado para \"%s\" (%d ações).",
    REC_CONVERT_ERR     = "Falha na conversão: %s",
    REC_NO_TEAM         = "Nenhuma equipe carregada: não é possível converter.",
    REC_NO_ACTION       = "Nenhuma ação gravada.",

    -- Battle log lines.
    LOG_SIDE_ALLY       = "Você",
    LOG_SIDE_ENEMY      = "Inimigo",
    LOG_SIDE_WEATHER    = "Clima",
    LOG_PET_ENTRY       = "%s (nív. %d, %d PV)",
    LOG_ROUND           = "|cffffd100Rodada %d|r",
    LOG_ACT_ABILITY     = "%s usa %s",
    LOG_ACT_TRAP        = "Armadilha lançada",
    LOG_ACT_SKIP        = "Turno ignorado",
    LOG_SWITCH_IN       = "%s entra na batalha",
    LOG_DAMAGE          = "%s perde %d PV",
    LOG_HEAL            = "%s recupera %d PV",
    LOG_AURA_ON         = "Efeito %s em %s",
    LOG_AURA_OFF        = "Efeito %s terminou em %s",
    LOG_AURA_UNKNOWN    = "?",
    LOG_LEVEL           = "%s alcança o nível %d",
    LOG_XP              = "%s ganha %d XP",
    LOG_CAPTURED        = "%s capturado",
    LOG_STATUS_PET      = "%s %d/%d PV",
    LOG_STATUS          = "|cff909090Fim da rodada - você: %s | inimigo: %s|r",
    LOG_WIN             = "|cff40ff40Vitória|r",
    LOG_LOSS            = "|cffff6060Derrota|r",
    LOG_END             = "Batalha encerrada",
}
