local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.zhTW = {

    MODE_SCRIPT         = "腳本",

    -- Battle button.
    BTN_NO_SCRIPT       = "無腳本",
    BTN_TOOLTIP_TITLE   = "Match Script",
    BTN_TOOLTIP_LEFT    = "按下以執行已載入隊伍腳本的下一個動作。",

    -- Script state label.
    STEP_CODE_READY     = "腳本就緒",

    -- Code editor.
    CODE_TITLE          = "代碼：%s",
    CODE_SAVE           = "儲存",
    CODE_SAVED          = "腳本已儲存。",
    CODE_ERROR          = "腳本錯誤",
    CODE_DELETE         = "刪除",
    CODE_DELETE_CONFIRM = "刪除隊伍\"%s\"的腳本？",
    CODE_DELETED        = "腳本已刪除。",

    -- Button row + import.
    SCRIPT_SAVE_BTN     = "儲存",
    SCRIPT_KIND_CODE    = "代碼",
    SCRIPT_IMPORT_TD    = "匯入 Rematch",
    DEPLOY_BTN          = "部署",
    DEPLOY_DONE         = "隊伍已部署：%s（寵物與技能已裝備）。",
    DEPLOY_NO_TEAM      = "沒有可部署的已載入隊伍。",
    DEPLOY_IN_COMBAT    = "戰鬥中無法部署。請在開始戰鬥前部署。",
    DEPLOY_FAILED       = "部署失敗。",

    -- Editor.
    EDIT_NO_TEAM        = "請在 MatchViewerLog 中載入一支隊伍以編輯其腳本。",

    -- Right panel script mode.
    SCRIPT_TEAMS_MENU   = "腳本隊伍 (%d)",
    SCRIPT_NO_TEAMS     = "尚無附有腳本的隊伍",
    SCRIPT_HINT_LOAD    = "載入一支隊伍以建立或編輯其腳本。",
    SCRIPT_HINT_EMPTY   = "在下方撰寫腳本代碼，為此隊伍建立腳本。",

    -- Battle key option (Options panel).
    OPTKEY_LABEL        = "戰鬥腳本按鍵",
    OPTKEY_PRESS        = "請按下按鍵...（按 Esc 取消）",
    OPTKEY_TIP          = "點擊後，按下在寵物對戰中執行下一步腳本的按鍵。",

    -- Slash.
    SLASH_KEY_SET       = "按鍵已設定為 %s",
    SLASH_KEY_CURRENT   = "目前按鍵：%s",
    SLASH_HELP          = "/msvl import（Rematch 腳本）、/msvl key <KEY>、/msvl debug。",
    SLASH_DEBUG_ON      = "除錯：開",
    SLASH_DEBUG_OFF     = "除錯：關",

    -- Battle recording.
    REC_TIP_TITLE       = "錄製戰鬥",
    REC_TIP_OFF         = "點擊錄製接下來的寵物對戰（記錄 + 轉換為腳本）。",
    REC_TIP_ON          = "正在錄製。點擊停止。",
    REC_WIN_TITLE       = "戰鬥記錄",
    REC_ASK             = "將此戰鬥轉換為\"%s\"的腳本？",
    REC_ASK_REPLACE     = "以此戰鬥取代\"%s\"的目前腳本？",
    REC_CONVERT         = "轉換",
    REC_REPLACE         = "取代",
    REC_DISMISS         = "關閉",
    REC_CONVERTED       = "已為\"%s\"建立腳本（%d個動作）。",
    REC_CONVERT_ERR     = "轉換失敗：%s",
    REC_NO_TEAM         = "未載入隊伍：無法轉換。",
    REC_NO_ACTION       = "未錄製到動作。",

    -- Battle log lines.
    LOG_SIDE_ALLY       = "我方",
    LOG_SIDE_ENEMY      = "敵方",
    LOG_SIDE_WEATHER    = "天氣",
    LOG_PET_ENTRY       = "%s（%d級，%d生命力）",
    LOG_ROUND           = "|cffffd100第%d回合|r",
    LOG_ACT_ABILITY     = "%s使用了%s",
    LOG_ACT_TRAP        = "投出了陷阱",
    LOG_ACT_SKIP        = "跳過回合",
    LOG_SWITCH_IN       = "%s加入戰鬥",
    LOG_DAMAGE          = "%s損失%d點生命力",
    LOG_HEAL            = "%s恢復%d點生命力",
    LOG_AURA_ON         = "效果%s作用於%s",
    LOG_AURA_OFF        = "效果%s在%s身上結束",
    LOG_AURA_UNKNOWN    = "?",
    LOG_LEVEL           = "%s升到%d級",
    LOG_XP              = "%s獲得%d點經驗值",
    LOG_CAPTURED        = "已捕捉%s",
    LOG_STATUS_PET      = "%s %d/%d生命力",
    LOG_STATUS          = "|cff909090回合結束 - 我方：%s | 敵方：%s|r",
    LOG_WIN             = "|cff40ff40勝利|r",
    LOG_LOSS            = "|cffff6060落敗|r",
    LOG_END             = "戰鬥結束",
}
