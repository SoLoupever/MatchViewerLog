local addonName, ns = ...

-- Fallback table (base). ns.L uses it when the client locale lacks a key.
ns._locales = ns._locales or {}
ns._locales.koKR = {
    -- Rematch import (teams / categories).
    IMPORT_DONE         = "팀 %d개 가져옴 (카테고리 %d개)",
    IMPORT_QUEUE_DONE   = "애완동물 %d마리를 레벨업 대기열에 추가함",
    IMPORT_NO_SOURCE    = "불러온 소스가 없습니다. Rematch를 활성화하고 /reload 후 /mvl import를 입력하세요.",

    -- tdBattlePetScript import (scripts).
    IMPORT_TD_NO_SOURCE = "tdBattlePetScript를 찾을 수 없습니다 (활성화 후 /reload).",
    IMPORT_TD_NO_TEAMS  = "MVL 팀이 없습니다. 먼저 MatchViewerLog를 여세요.",
    IMPORT_TD_DONE      = "스크립트 가져옴: %d/%d개 일치 (팀 없음 %d개).",
    IMPORT_TD_ERRORS    = "구문 오류가 있는 스크립트 %d개 (확인해 주세요).",

    PROMPT_TEAMS   = "Rematch: 팀 %d개를 찾았습니다.",
    PROMPT_SCRIPTS = "그중 %d개에 스크립트가 있습니다.",
    PROMPT_ASK     = "MatchViewerLog로 가져오시겠습니까?\n(나중에: /mvl import)",
}
