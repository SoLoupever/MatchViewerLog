local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.zhCN = {

    MODE_SCRIPT         = "脚本",

    -- Battle button.
    BTN_NO_SCRIPT       = "无脚本",
    BTN_TOOLTIP_TITLE   = "Match Script",
    BTN_TOOLTIP_LEFT    = "按下以执行已加载队伍脚本的下一个动作。",

    -- Script state label.
    STEP_CODE_READY     = "脚本就绪",

    -- Code editor.
    CODE_TITLE          = "代码：%s",
    CODE_SAVE           = "保存",
    CODE_SAVED          = "脚本已保存。",
    CODE_ERROR          = "脚本错误",
    CODE_DELETE         = "删除",
    CODE_DELETE_CONFIRM = "删除队伍\"%s\"的脚本？",
    CODE_DELETED        = "脚本已删除。",

    -- Button row + import.
    SCRIPT_SAVE_BTN     = "保存",
    SCRIPT_KIND_CODE    = "代码",
    SCRIPT_IMPORT_TD    = "导入 Rematch",
    DEPLOY_BTN          = "部署",
    DEPLOY_DONE         = "队伍已部署：%s（宠物与技能已装备）。",
    DEPLOY_NO_TEAM      = "没有可部署的已加载队伍。",
    DEPLOY_IN_COMBAT    = "战斗中无法部署。请在开始战斗前部署。",
    DEPLOY_FAILED       = "部署失败。",

    -- Editor.
    EDIT_NO_TEAM        = "请在 MatchViewerLog 中加载一支队伍以编辑其脚本。",

    -- Right panel script mode.
    SCRIPT_TEAMS_MENU   = "脚本队伍 (%d)",
    SCRIPT_NO_TEAMS     = "暂无带脚本的队伍",
    SCRIPT_HINT_LOAD    = "加载一支队伍以创建或编辑其脚本。",
    SCRIPT_HINT_EMPTY   = "在下方编写脚本代码，为此队伍创建脚本。",

    -- Battle key option (Options panel).
    OPTKEY_LABEL        = "战斗脚本按键",
    OPTKEY_PRESS        = "请按下按键...（按 Esc 取消）",
    OPTKEY_TIP          = "点击后，按下在宠物对战中执行下一步脚本的按键。",

    -- Slash.
    SLASH_KEY_SET       = "按键已设置为 %s",
    SLASH_KEY_CURRENT   = "当前按键：%s",
    SLASH_HELP          = "/msvl import（Rematch 脚本）、/msvl key <KEY>、/msvl debug。",
    SLASH_DEBUG_ON      = "调试：开",
    SLASH_DEBUG_OFF     = "调试：关",

    -- Battle recording.
    REC_TIP_TITLE       = "录制战斗",
    REC_TIP_OFF         = "点击录制接下来的宠物对战（日志 + 转换为脚本）。",
    REC_TIP_ON          = "正在录制。点击停止。",
    REC_WIN_TITLE       = "战斗日志",
    REC_ASK             = "将此战斗转换为\"%s\"的脚本？",
    REC_ASK_REPLACE     = "用此战斗替换\"%s\"的当前脚本？",
    REC_CONVERT         = "转换",
    REC_REPLACE         = "替换",
    REC_DISMISS         = "关闭",
    REC_CONVERTED       = "已为\"%s\"创建脚本（%d个动作）。",
    REC_CONVERT_ERR     = "转换失败：%s",
    REC_NO_TEAM         = "未加载队伍：无法转换。",
    REC_NO_ACTION       = "未录制到动作。",

    -- Battle log lines.
    LOG_SIDE_ALLY       = "我方",
    LOG_SIDE_ENEMY      = "敌方",
    LOG_SIDE_WEATHER    = "天气",
    LOG_PET_ENTRY       = "%s（%d级，%d生命值）",
    LOG_ROUND           = "|cffffd100第%d回合|r",
    LOG_ACT_ABILITY     = "%s使用了%s",
    LOG_ACT_TRAP        = "投出了陷阱",
    LOG_ACT_SKIP        = "跳过回合",
    LOG_SWITCH_IN       = "%s加入战斗",
    LOG_DAMAGE          = "%s损失%d点生命值",
    LOG_HEAL            = "%s恢复%d点生命值",
    LOG_AURA_ON         = "效果%s作用于%s",
    LOG_AURA_OFF        = "效果%s在%s身上结束",
    LOG_AURA_UNKNOWN    = "?",
    LOG_LEVEL           = "%s升到%d级",
    LOG_XP              = "%s获得%d点经验值",
    LOG_CAPTURED        = "已捕获%s",
    LOG_STATUS_PET      = "%s %d/%d生命值",
    LOG_STATUS          = "|cff909090回合结束 - 我方：%s | 敌方：%s|r",
    LOG_WIN             = "|cff40ff40胜利|r",
    LOG_LOSS            = "|cffff6060失败|r",
    LOG_END             = "战斗结束",
}
