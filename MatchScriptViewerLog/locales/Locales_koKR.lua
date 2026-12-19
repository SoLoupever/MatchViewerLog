local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.koKR = {

    MODE_SCRIPT         = "스크립트",

    -- Battle button.
    BTN_NO_SCRIPT       = "스크립트 없음",
    BTN_TOOLTIP_TITLE   = "Match Script",
    BTN_TOOLTIP_LEFT    = "눌러서 불러온 팀 스크립트의 다음 동작을 실행합니다.",

    -- Script state label.
    STEP_CODE_READY     = "스크립트 준비됨",

    -- Code editor.
    CODE_TITLE          = "코드: %s",
    CODE_SAVE           = "저장",
    CODE_SAVED          = "스크립트를 저장했습니다.",
    CODE_ERROR          = "스크립트 오류",
    CODE_DELETE         = "삭제",
    CODE_DELETE_CONFIRM = "\"%s\" 팀의 스크립트를 삭제할까요?",
    CODE_DELETED        = "스크립트를 삭제했습니다.",

    -- Button row + import.
    SCRIPT_SAVE_BTN     = "저장",
    SCRIPT_KIND_CODE    = "코드",
    SCRIPT_IMPORT_TD    = "Rematch 가져오기",
    DEPLOY_BTN          = "배치",
    DEPLOY_DONE         = "팀 배치 완료: %s (애완동물 + 기술 장착).",
    DEPLOY_NO_TEAM      = "배치할 팀이 불러와져 있지 않습니다.",
    DEPLOY_IN_COMBAT    = "전투 중에는 배치할 수 없습니다. 전투를 시작하기 전에 배치하세요.",
    DEPLOY_FAILED       = "배치에 실패했습니다.",

    -- Editor.
    EDIT_NO_TEAM        = "스크립트를 편집하려면 MatchViewerLog에서 팀을 불러오세요.",

    -- Right panel script mode.
    SCRIPT_TEAMS_MENU   = "스크립트 팀 (%d)",
    SCRIPT_NO_TEAMS     = "스크립트가 있는 팀이 아직 없습니다",
    SCRIPT_HINT_LOAD    = "스크립트를 만들거나 편집하려면 팀을 불러오세요.",
    SCRIPT_HINT_EMPTY   = "아래에 스크립트 코드를 작성하여 이 팀의 스크립트를 만드세요.",

    -- Battle key option (Options panel).
    OPTKEY_LABEL        = "전투 스크립트 키",
    OPTKEY_PRESS        = "키를 누르세요... (취소: Esc)",
    OPTKEY_TIP          = "클릭한 후, 애완동물 대전 중 다음 스크립트 단계를 실행할 키를 누르세요.",

    -- Slash.
    SLASH_KEY_SET       = "키가 %s(으)로 설정됨",
    SLASH_KEY_CURRENT   = "현재 키: %s",
    SLASH_HELP          = "/msvl import (Rematch 스크립트), /msvl key <KEY>, /msvl debug.",
    SLASH_DEBUG_ON      = "디버그: 켜짐",
    SLASH_DEBUG_OFF     = "디버그: 꺼짐",

    -- Battle recording.
    REC_TIP_TITLE       = "전투 기록",
    REC_TIP_OFF         = "클릭하여 다음 애완동물 대전을 기록합니다 (로그 + 스크립트 변환).",
    REC_TIP_ON          = "기록 중입니다. 클릭하여 중지합니다.",
    REC_WIN_TITLE       = "전투 로그",
    REC_ASK             = "이 전투를 \"%s\"의 스크립트로 변환할까요?",
    REC_ASK_REPLACE     = "\"%s\"의 현재 스크립트를 이 전투로 교체할까요?",
    REC_CONVERT         = "변환",
    REC_REPLACE         = "교체",
    REC_DISMISS         = "닫기",
    REC_CONVERTED       = "\"%s\"의 스크립트를 만들었습니다 (동작 %d개).",
    REC_CONVERT_ERR     = "변환 실패: %s",
    REC_NO_TEAM         = "불러온 팀이 없어 변환할 수 없습니다.",
    REC_NO_ACTION       = "기록된 동작이 없습니다.",

    -- Battle log lines.
    LOG_SIDE_ALLY       = "아군",
    LOG_SIDE_ENEMY      = "적",
    LOG_SIDE_WEATHER    = "날씨",
    LOG_PET_ENTRY       = "%s (%d레벨, 생명력 %d)",
    LOG_ROUND           = "|cffffd100%d라운드|r",
    LOG_ACT_ABILITY     = "%s이(가) %s 사용",
    LOG_ACT_TRAP        = "덫 던짐",
    LOG_ACT_SKIP        = "턴 넘김",
    LOG_SWITCH_IN       = "%s 전투 참가",
    LOG_DAMAGE          = "%s 생명력 %d 감소",
    LOG_HEAL            = "%s 생명력 %d 회복",
    LOG_AURA_ON         = "효과 %s이(가) %s에게 적용됨",
    LOG_AURA_OFF        = "효과 %s이(가) %s에게서 종료됨",
    LOG_AURA_UNKNOWN    = "?",
    LOG_LEVEL           = "%s %d레벨 달성",
    LOG_XP              = "%s 경험치 %d 획득",
    LOG_CAPTURED        = "%s 포획",
    LOG_STATUS_PET      = "%s 생명력 %d/%d",
    LOG_STATUS          = "|cff909090라운드 종료 - 아군: %s | 적: %s|r",
    LOG_WIN             = "|cff40ff40승리|r",
    LOG_LOSS            = "|cffff6060패배|r",
    LOG_END             = "전투 종료",
}
