local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.zhTW = {
    -- Rematch import (teams / categories).
    IMPORT_DONE         = "已匯入%d支隊伍（%d個分類）",
    IMPORT_QUEUE_DONE   = "已將%d隻寵物加入練等佇列",
    IMPORT_NO_SOURCE    = "未載入來源。請啟用 Rematch，/reload，然後輸入 /mvl import。",

    -- tdBattlePetScript import (scripts).
    IMPORT_TD_NO_SOURCE = "找不到 tdBattlePetScript（請啟用並 /reload）。",
    IMPORT_TD_NO_TEAMS  = "沒有 MVL 隊伍。請先開啟 MatchViewerLog。",
    IMPORT_TD_DONE      = "腳本已匯入：%d/%d相符（%d無對應隊伍）。",
    IMPORT_TD_ERRORS    = "%d個腳本有語法錯誤（請檢查）。",

    PROMPT_TEAMS   = "Rematch：找到%d支隊伍。",
    PROMPT_SCRIPTS = "其中%d支帶有腳本。",
    PROMPT_ASK     = "要匯入到 MatchViewerLog 嗎？\n（稍後可用：/mvl import）",
}
