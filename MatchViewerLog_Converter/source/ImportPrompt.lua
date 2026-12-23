local addonName, ns = ...

-- Demande l'accord avant le premier import Rematch.

local MVL    = ns.MVL
local Import = ns.modules.Import
local DIALOG = "MATCHVIEWERLOG_REMATCH_IMPORT"

local function Accept()
    local categories, teams = Import.Run(false)
    print("|cff4da6ffMatchViewerLog|r " .. ns.L("IMPORT_DONE"):format(teams, categories))
    -- Scripts apres les equipes (rattachement), seulement si MSVL est la.
    if ns.API.ImportTd and _G.TD_DB_BATTLEPETSCRIPT_GLOBAL then ns.API.ImportTd(true) end
end

StaticPopupDialogs[DIALOG] = {
    text = "%s",
    button1 = YES,
    button2 = NO,
    OnAccept = function() Accept() end,
    OnCancel = function(_, _, reason)
        if reason == "clicked" then Import.SetChoice("no") end
    end,
    timeout = 0,
    whileDead = true,
    preferredIndex = 3,
}

local function Prompt()
    if Import.Choice() or StaticPopup_Visible(DIALOG) then return end
    local teams = Import.Count()
    if teams == 0 then return end

    local lines = { ns.L("PROMPT_TEAMS"):format(teams) }
    local scripts = ns.modules.ImportTd
    if scripts then lines[#lines + 1] = ns.L("PROMPT_SCRIPTS"):format(scripts.Count()) end
    lines[#lines + 1] = "\n" .. ns.L("PROMPT_ASK")
    StaticPopup_Show(DIALOG, table.concat(lines, "\n"))
end

MVL.On("MVL_FRAME_SHOW", Prompt)
