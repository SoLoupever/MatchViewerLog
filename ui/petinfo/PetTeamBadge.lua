local addonName, ns = ...

-- ====================================================
-- PETTEAMBADGE: "pet already in a team" badge + tooltip listing the teams (name +
-- category). Reused by the left list and the PetCard.
-- ====================================================

local Badge = ns.RegisterModule("PetTeamBadge", {})
ns.PetTeamBadge = Badge

local ICON = 613074   -- tracking_wildpet
local MAX_LINES = 12

local function CatInfo(t)
    local c = ns.Cats and t.category and ns.Cats.GetByID(t.category)
    local name = ns.Cats.DisplayName(c)
    local color = c and c.color or "9d9d9d"
    return name, color
end

local function ShowTip(self)
    local list = self.petID and ns.PetTeams.Get(self.petID)
    if not list or #list == 0 then return end
    GameTooltip:SetOwner(self, self.tipAnchor)
    GameTooltip:AddLine(ns.L("PETTEAM_TITLE"):format(#list), 1, 0.82, 0)
    for i = 1, math.min(#list, MAX_LINES) do
        local t = list[i]
        local cname, ccol = CatInfo(t)
        GameTooltip:AddDoubleLine(t.name or "?", "|cff" .. ccol .. cname .. "|r", 1, 1, 1)
    end
    if #list > MAX_LINES then
        GameTooltip:AddLine(ns.L("PETTEAM_MORE"):format(#list - MAX_LINES), 0.7, 0.7, 0.7)
    end
    GameTooltip:Show()
end

-- Relays a script of the badge to its parent (the row or the card).
local function Forward(script)
    return function(self, ...)
        local p = self:GetParent()
        local f = p and p:GetScript(script)
        if f then f(p, ...) end
    end
end

-- tipAnchor: GameTooltip anchor. onEnter/onLeave: optional relays (e.g. keep the PetCard
-- open while the mouse is over the badge).
function Badge.Create(parent, size, tipAnchor, onEnter, onLeave)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.tipAnchor = tipAnchor
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.tex:SetTexture(ICON)
    -- SetPropagateMouseClicks is protected in combat: relay by hand.
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick", Forward("OnClick"))
    b:SetScript("OnDragStart", Forward("OnDragStart"))
    b:SetScript("OnEnter", function(self)
        if onEnter then onEnter() end
        ShowTip(self)
    end)
    b:SetScript("OnLeave", function()
        GameTooltip:Hide()
        if onLeave then onLeave() end
    end)
    b:Hide()

    -- petID nil/unused -> hidden.
    function b:SetPetID(petID)
        self.petID = petID
        self:SetShown(petID ~= nil and #ns.PetTeams.Get(petID) > 0)
    end
    return b
end
