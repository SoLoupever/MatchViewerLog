local addonName, ns = ...

ns._locales = ns._locales or {}
ns._locales.ruRU = {

    MODE_SCRIPT         = "Скрипт",

    -- Battle button.
    BTN_NO_SCRIPT       = "Нет скрипта",
    BTN_TOOLTIP_TITLE   = "Match Script",
    BTN_TOOLTIP_LEFT    = "Нажмите, чтобы выполнить следующее действие скрипта загруженной команды.",

    -- Script state label.
    STEP_CODE_READY     = "Скрипт готов",

    -- Code editor.
    CODE_TITLE          = "Код: %s",
    CODE_SAVE           = "Сохранить",
    CODE_SAVED          = "Скрипт сохранен.",
    CODE_ERROR          = "Ошибка скрипта",
    CODE_DELETE         = "Удалить",
    CODE_DELETE_CONFIRM = "Удалить скрипт команды \"%s\"?",
    CODE_DELETED        = "Скрипт удален.",

    -- Button row + import.
    SCRIPT_SAVE_BTN     = "Сохранить",
    SCRIPT_KIND_CODE    = "Код",
    SCRIPT_IMPORT_TD    = "Импорт Rematch",
    DEPLOY_BTN          = "Выставить",
    DEPLOY_DONE         = "Команда выставлена: %s (питомцы и способности выбраны).",
    DEPLOY_NO_TEAM      = "Нет загруженной команды для выставления.",
    DEPLOY_IN_COMBAT    = "Нельзя выставить команду во время битвы. Сделайте это до начала боя.",
    DEPLOY_FAILED       = "Не удалось выставить команду.",

    -- Editor.
    EDIT_NO_TEAM        = "Загрузите команду в MatchViewerLog, чтобы изменить ее скрипт.",

    -- Right panel script mode.
    SCRIPT_TEAMS_MENU   = "Команды со скриптом (%d)",
    SCRIPT_NO_TEAMS     = "Команд со скриптом пока нет",
    SCRIPT_HINT_LOAD    = "Загрузите команду, чтобы создать или изменить ее скрипт.",
    SCRIPT_HINT_EMPTY   = "Напишите код скрипта ниже, чтобы создать скрипт этой команды.",

    -- Battle key option (Options panel).
    OPTKEY_LABEL        = "Клавиша скрипта битвы",
    OPTKEY_PRESS        = "Нажмите клавишу... (Escape для отмены)",
    OPTKEY_TIP          = "Нажмите здесь, затем клавишу, которая будет выполнять следующий шаг скрипта во время битвы питомцев.",

    -- Slash.
    SLASH_KEY_SET       = "клавиша назначена: %s",
    SLASH_KEY_CURRENT   = "текущая клавиша: %s",
    SLASH_HELP          = "/msvl import (скрипты Rematch), /msvl key <КЛАВИША>, /msvl debug.",
    SLASH_DEBUG_ON      = "отладка: вкл.",
    SLASH_DEBUG_OFF     = "отладка: выкл.",

    -- Battle recording.
    REC_TIP_TITLE       = "Запись битвы",
    REC_TIP_OFF         = "Нажмите, чтобы записать следующие битвы питомцев (журнал + преобразование в скрипт).",
    REC_TIP_ON          = "Запись включена. Нажмите, чтобы остановить.",
    REC_WIN_TITLE       = "Журнал битвы",
    REC_ASK             = "Преобразовать эту битву в скрипт для \"%s\"?",
    REC_ASK_REPLACE     = "Заменить текущий скрипт \"%s\" этой битвой?",
    REC_CONVERT         = "Преобразовать",
    REC_REPLACE         = "Заменить",
    REC_DISMISS         = "Закрыть",
    REC_CONVERTED       = "Скрипт для \"%s\" создан (действий: %d).",
    REC_CONVERT_ERR     = "Ошибка преобразования: %s",
    REC_NO_TEAM         = "Команда не загружена: преобразование невозможно.",
    REC_NO_ACTION       = "Действий не записано.",

    -- Battle log lines.
    LOG_SIDE_ALLY       = "Вы",
    LOG_SIDE_ENEMY      = "Враг",
    LOG_SIDE_WEATHER    = "Погода",
    LOG_PET_ENTRY       = "%s (ур. %d, здоровье: %d)",
    LOG_ROUND           = "|cffffd100Раунд %d|r",
    LOG_ACT_ABILITY     = "%s: %s",
    LOG_ACT_TRAP        = "Ловушка брошена",
    LOG_ACT_SKIP        = "Ход пропущен",
    LOG_SWITCH_IN       = "%s вступает в битву",
    LOG_DAMAGE          = "%s теряет здоровье: %d",
    LOG_HEAL            = "%s восстанавливает здоровье: %d",
    LOG_AURA_ON         = "Эффект %s на %s",
    LOG_AURA_OFF        = "Эффект %s закончился на %s",
    LOG_AURA_UNKNOWN    = "?",
    LOG_LEVEL           = "%s достигает уровня %d",
    LOG_XP              = "%s получает опыт: %d",
    LOG_CAPTURED        = "%s пойман",
    LOG_STATUS_PET      = "%s: %d/%d",
    LOG_STATUS          = "|cff909090Конец раунда - вы: %s | враг: %s|r",
    LOG_WIN             = "|cff40ff40Победа|r",
    LOG_LOSS            = "|cffff6060Поражение|r",
    LOG_END             = "Битва окончена",
}
