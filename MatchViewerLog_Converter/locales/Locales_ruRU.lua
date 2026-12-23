local addonName, ns = ...

ns._locales = ns._locales or {}
ns._locales.ruRU = {
    -- Rematch import (teams / categories).
    IMPORT_DONE         = "Команд импортировано: %d (категорий: %d)",
    IMPORT_QUEUE_DONE   = "Питомцев добавлено в очередь прокачки: %d",
    IMPORT_NO_SOURCE    = "Источник не загружен. Включите Rematch, /reload, затем /mvl import.",

    -- tdBattlePetScript import (scripts).
    IMPORT_TD_NO_SOURCE = "tdBattlePetScript не найден (включите его, /reload).",
    IMPORT_TD_NO_TEAMS  = "Нет команд MVL. Сначала откройте MatchViewerLog.",
    IMPORT_TD_DONE      = "Скриптов импортировано: сопоставлено %d из %d (без команды: %d).",
    IMPORT_TD_ERRORS    = "Скриптов с синтаксическими ошибками: %d (проверьте).",

    PROMPT_TEAMS   = "Rematch: найдено команд: %d.",
    PROMPT_SCRIPTS = "Из них со скриптом: %d.",
    PROMPT_ASK     = "Импортировать их в MatchViewerLog?\n(Позже: /mvl import)",
}
