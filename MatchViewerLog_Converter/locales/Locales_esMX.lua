local addonName, ns = ...

ns._locales = ns._locales or {}
ns._locales.esMX = {
    -- Rematch import (teams / categories).
    IMPORT_DONE         = "%d equipos importados (%d categorías)",
    IMPORT_QUEUE_DONE   = "%d mascotas agregadas a la cola de subida de nivel",
    IMPORT_NO_SOURCE    = "No hay ninguna fuente cargada. Activa Rematch, /reload y luego /mvl import.",

    -- tdBattlePetScript import (scripts).
    IMPORT_TD_NO_SOURCE = "No se encuentra tdBattlePetScript (actívalo y haz /reload).",
    IMPORT_TD_NO_TEAMS  = "No hay equipos de MVL. Abre MatchViewerLog primero.",
    IMPORT_TD_DONE      = "Scripts importados: %d coinciden de %d (%d sin equipo).",
    IMPORT_TD_ERRORS    = "%d script(s) con errores de sintaxis (revísalos).",

    PROMPT_TEAMS   = "Rematch: %d equipo(s) encontrado(s).",
    PROMPT_SCRIPTS = "De ellos, %d con script.",
    PROMPT_ASK     = "¿Importarlos a MatchViewerLog?\n(Más tarde: /mvl import)",
}
