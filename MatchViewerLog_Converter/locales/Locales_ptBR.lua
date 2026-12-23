local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.ptBR = {
    -- Rematch import (teams / categories).
    IMPORT_DONE         = "%d equipes importadas (%d categorias)",
    IMPORT_QUEUE_DONE   = "%d mascotes adicionados à fila de evolução",
    IMPORT_NO_SOURCE    = "Nenhuma fonte carregada. Ative o Rematch, /reload e depois /mvl import.",

    -- tdBattlePetScript import (scripts).
    IMPORT_TD_NO_SOURCE = "tdBattlePetScript não encontrado (ative-o, /reload).",
    IMPORT_TD_NO_TEAMS  = "Nenhuma equipe MVL. Abra o MatchViewerLog primeiro.",
    IMPORT_TD_DONE      = "Scripts importados: %d associados de %d (%d sem equipe).",
    IMPORT_TD_ERRORS    = "%d script(s) com erros de sintaxe (verifique).",

    PROMPT_TEAMS   = "Rematch: %d equipe(s) encontrada(s).",
    PROMPT_SCRIPTS = "Sendo %d com script.",
    PROMPT_ASK     = "Importar para o MatchViewerLog?\n(Mais tarde: /mvl import)",
}
