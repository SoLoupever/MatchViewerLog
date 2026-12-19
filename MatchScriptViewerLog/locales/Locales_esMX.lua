local addonName, ns = ...

ns._locales = ns._locales or {}
ns._locales.esMX = {

    MODE_SCRIPT         = "Script",

    -- Battle button.
    BTN_NO_SCRIPT       = "Sin script",
    BTN_TOOLTIP_TITLE   = "Match Script",
    BTN_TOOLTIP_LEFT    = "Presiona para ejecutar la siguiente acción del script del equipo cargado.",

    -- Script state label.
    STEP_CODE_READY     = "Script listo",

    -- Code editor.
    CODE_TITLE          = "Código: %s",
    CODE_SAVE           = "Guardar",
    CODE_SAVED          = "Script guardado.",
    CODE_ERROR          = "Error de script",
    CODE_DELETE         = "Borrar",
    CODE_DELETE_CONFIRM = "¿Borrar el script del equipo \"%s\"?",
    CODE_DELETED        = "Script eliminado.",

    -- Button row + import.
    SCRIPT_SAVE_BTN     = "Guardar",
    SCRIPT_KIND_CODE    = "Código",
    SCRIPT_IMPORT_TD    = "Importar Rematch",
    DEPLOY_BTN          = "Desplegar",
    DEPLOY_DONE         = "Equipo desplegado: %s (mascotas y habilidades equipadas).",
    DEPLOY_NO_TEAM      = "No hay ningún equipo cargado para desplegar.",
    DEPLOY_IN_COMBAT    = "No se puede desplegar durante un duelo. Despliega antes de empezar el combate.",
    DEPLOY_FAILED       = "Error al desplegar.",

    -- Editor.
    EDIT_NO_TEAM        = "Carga un equipo en MatchViewerLog para editar su script.",

    -- Right panel script mode.
    SCRIPT_TEAMS_MENU   = "Equipos con script (%d)",
    SCRIPT_NO_TEAMS     = "Aún no hay equipos con script",
    SCRIPT_HINT_LOAD    = "Carga un equipo para crear o editar su script.",
    SCRIPT_HINT_EMPTY   = "Escribe el código del script abajo para crear el script de este equipo.",

    -- Battle key option (Options panel).
    OPTKEY_LABEL        = "Tecla del script de duelo",
    OPTKEY_PRESS        = "Presiona una tecla... (Escape para cancelar)",
    OPTKEY_TIP          = "Haz clic y presiona la tecla que ejecutará el siguiente paso del script durante un duelo de mascotas.",

    -- Slash.
    SLASH_KEY_SET       = "tecla asignada: %s",
    SLASH_KEY_CURRENT   = "tecla actual: %s",
    SLASH_HELP          = "/msvl import (scripts de Rematch), /msvl key <TECLA>, /msvl debug.",
    SLASH_DEBUG_ON      = "debug: activado",
    SLASH_DEBUG_OFF     = "debug: desactivado",

    -- Battle recording.
    REC_TIP_TITLE       = "Grabar un duelo",
    REC_TIP_OFF         = "Haz clic para grabar los próximos duelos de mascotas (registro + conversión a script).",
    REC_TIP_ON          = "Grabación activada. Haz clic para detenerla.",
    REC_WIN_TITLE       = "Registro del duelo",
    REC_ASK             = "¿Convertir este duelo en un script para \"%s\"?",
    REC_ASK_REPLACE     = "¿Reemplazar el script actual de \"%s\" por este duelo?",
    REC_CONVERT         = "Convertir",
    REC_REPLACE         = "Reemplazar",
    REC_DISMISS         = "Descartar",
    REC_CONVERTED       = "Script creado para \"%s\" (%d acciones).",
    REC_CONVERT_ERR     = "Error de conversión: %s",
    REC_NO_TEAM         = "No hay ningún equipo cargado: no se puede convertir.",
    REC_NO_ACTION       = "No se ha grabado ninguna acción.",

    -- Battle log lines.
    LOG_SIDE_ALLY       = "Tú",
    LOG_SIDE_ENEMY      = "Enemigo",
    LOG_SIDE_WEATHER    = "Clima",
    LOG_PET_ENTRY       = "%s (niv. %d, %d PS)",
    LOG_ROUND           = "|cffffd100Ronda %d|r",
    LOG_ACT_ABILITY     = "%s usa %s",
    LOG_ACT_TRAP        = "Trampa lanzada",
    LOG_ACT_SKIP        = "Turno omitido",
    LOG_SWITCH_IN       = "%s entra en el duelo",
    LOG_DAMAGE          = "%s pierde %d PS",
    LOG_HEAL            = "%s cura %d PS",
    LOG_AURA_ON         = "Efecto %s en %s",
    LOG_AURA_OFF        = "Efecto %s terminado en %s",
    LOG_AURA_UNKNOWN    = "?",
    LOG_LEVEL           = "%s alcanza el nivel %d",
    LOG_XP              = "%s gana %d XP",
    LOG_CAPTURED        = "%s capturada",
    LOG_STATUS_PET      = "%s %d/%d PS",
    LOG_STATUS          = "|cff909090Fin de la ronda - tú: %s | enemigo: %s|r",
    LOG_WIN             = "|cff40ff40Victoria|r",
    LOG_LOSS            = "|cffff6060Derrota|r",
    LOG_END             = "Duelo terminado",
}
