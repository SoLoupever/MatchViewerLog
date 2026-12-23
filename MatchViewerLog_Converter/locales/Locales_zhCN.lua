local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.zhCN = {
    -- Rematch import (teams / categories).
    IMPORT_DONE         = "已导入%d支队伍（%d个分类）",
    IMPORT_QUEUE_DONE   = "已将%d只宠物添加到练级队列",
    IMPORT_NO_SOURCE    = "未加载来源。请启用 Rematch，/reload，然后输入 /mvl import。",

    -- tdBattlePetScript import (scripts).
    IMPORT_TD_NO_SOURCE = "未找到 tdBattlePetScript（请启用并 /reload）。",
    IMPORT_TD_NO_TEAMS  = "没有 MVL 队伍。请先打开 MatchViewerLog。",
    IMPORT_TD_DONE      = "脚本已导入：%d/%d匹配（%d无对应队伍）。",
    IMPORT_TD_ERRORS    = "%d个脚本存在语法错误（请检查）。",

    PROMPT_TEAMS   = "Rematch：找到%d支队伍。",
    PROMPT_SCRIPTS = "其中%d支带有脚本。",
    PROMPT_ASK     = "要导入到 MatchViewerLog 吗？\n（稍后可用：/mvl import）",
}
