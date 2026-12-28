local addonName, ns = ...

-- Right-click menu of a center slot: choice of the random type.

local RandomMenu = ns.RegisterModule("RandomMenu", {})
ns.RandomMenu = RandomMenu

local function AddType(root, slot, kind, label)
    root:CreateButton(label, function()
        if ns.RandomLevelDialog then ns.RandomLevelDialog.Open(slot, kind, label) end
    end)
end

function RandomMenu.Open(owner, slot)
    if not (ns.Teams and MenuUtil and MenuUtil.CreateContextMenu) then return end

    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:SetTag("MVL_RANDOM_MENU")
        root:CreateTitle(ns.L("RAND_TITLE"))
        AddType(root, slot, 0, ns.L("RAND_ANY_TYPE"))
        for t = 1, ns.NUM_PET_TYPES do
            AddType(root, slot, t, _G["BATTLE_PET_NAME_" .. t] or ("#" .. t))
        end
        root:CreateButton(ns.L("SLOT_RANDOM_XP"), function()
            ns.Teams.SetRandom(slot, ns.RANDOM_XP)
        end)
        if ns.Teams.GetRandomType(slot) then
            root:CreateDivider()
            root:CreateButton(ns.L("RAND_REMOVE"), function() ns.Teams.SetRandom(slot, nil) end)
        end
    end)
end
