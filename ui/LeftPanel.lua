local addonName, ns = ...

-- ====================================================
-- LEFTPANEL: left column: search + pet list (portrait, level, name, breed, type icon).
-- Scrolling list (FauxScrollFrame) fed by C_PetJournal, filtered by the search and by
-- TypeBar (through ROSTER_REFRESH).
-- ====================================================

ns.RegisterModule("LeftPanel", {})

local ROW_H = 34          -- list step (row + spacing)
local COL = ns.Style.COL
local rows, scroll, search = {}, nil, nil

-- Ordered list (indices), cached. Recomputed only when the roster, the search or a
-- filter changes (not on every scroll): the whole roster is sorted.
local orderedCache, orderedDirty = nil, true

-- Builds the list: applies the filters (level ns.LevelFilter + duplicates
-- ns.DupeFilter), then sorts with ns.PetSort (chosen order, favorites first). A single
-- pass over the journal: duplicate counts are tallied in the same pass (the filter is
-- applied afterwards, with complete counts).
local function BuildOrdered()
    local total = C_PetJournal.GetNumPets() or 0
    local lf, df = ns.LevelFilter, ns.DupeFilter
    local sortMode = ns.PetSort.Current()
    local ext = ns.PetListExt.GetSort(sortMode)
    local dupe = df and {} or nil
    local list = {}
    for i = 1, total do
        local _, speciesID, isOwned, _, level = C_PetJournal.GetPetInfoByIndex(i)
        if df and isOwned and speciesID then dupe[speciesID] = (dupe[speciesID] or 0) + 1 end
        local ok = true
        if lf then
            if not isOwned or not level then ok = false
            elseif lf == "max" then ok = level >= ns.MAX_PET_LEVEL
            else ok = level < ns.MAX_PET_LEVEL end
        end
        if ok then list[#list + 1] = ns.PetSort.Entry(i, sortMode, ext) end
    end
    if df then
        local kept = {}
        for _, e in ipairs(list) do
            if e.owned and e.species and (dupe[e.species] or 0) > 1 then kept[#kept + 1] = e end
        end
        list = kept
    end
    ns.PetSort.Apply(list, sortMode)
    local out = {}
    for k, v in ipairs(list) do out[k] = v.idx end
    return out
end

local function OrderedIndices()
    if orderedDirty or not orderedCache then
        orderedCache = BuildOrdered()
        orderedDirty = false
    end
    return orderedCache
end

-- Two lines if a companion provides text: the chain anchored on row.level (type, breed,
-- badge) moves up with it.
local function SetRowInfo(row, text)
    local two = text ~= nil
    if row.twoLines ~= two then
        row.twoLines = two
        local y = two and 6 or 0
        row.level:SetPoint("RIGHT", -4, y)
        row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, y)
        row.info:SetShown(two)
    end
    if two then row.info:SetText(text) end
end

local function UpdateList()
    if not scroll then return end
    local list = OrderedIndices()
    local num = #list
    local offset = FauxScrollFrame_GetOffset(scroll)

    -- Number of rows that REALLY fit in the area: avoids a row overflowing under the
    -- inset (over the Summon button).
    local h = scroll:GetHeight()
    local maxRows = (h and h > 0) and math.max(1, math.floor(h / ROW_H)) or #rows
    if maxRows > #rows then maxRows = #rows end

    for line = 1, #rows do
        local row = rows[line]
        local pos = offset + line
        if line <= maxRows and pos <= num then
            local idx = list[pos]
            local petID, speciesID, isOwned, customName, level, favorite, _, name, icon, petType =
                C_PetJournal.GetPetInfoByIndex(idx)
            local wrapped = (petID and ns.PetUnwrap.Needs(petID)) and true or false
            row.icon:SetTexture(wrapped and ns.PetUnwrap.Icon() or icon)
            row.icon:SetDesaturated(not isOwned)
            row.gift:SetShown(wrapped)
            row.fav:SetShown(favorite and isOwned)
            row.name:SetText(ns.Options.DisplayName(customName, name, petID, speciesID) or "")
            -- Name color by rarity (rare blue, uncommon green, etc.).
            local q
            if isOwned then
                local _, _, _, _, rarity = C_PetJournal.GetPetStats(petID)
                q = rarity and ITEM_QUALITY_COLORS[rarity - 1]
            end
            if q then row.name:SetTextColor(q.r, q.g, q.b)
            else row.name:SetTextColor(isOwned and 0.9 or 0.5, isOwned and 0.9 or 0.5, isOwned and 0.9 or 0.5) end
            local selOn = (ns.selectedPetID ~= nil and petID == ns.selectedPetID)
                or (ns.selectedSpecies ~= nil and not petID and speciesID == ns.selectedSpecies)
            local typeTex = ns.TypeIcon(petType)
            if not ns.Style.UpdateRoster(row, selOn) then
                row:SetBackdropBorderColor(selOn and 1 or 0, selOn and 0.82 or 0, 0, selOn and 1 or 0)
            end
            row.level:SetText(level and ("|cffffd200" .. level .. "|r") or "")
            if typeTex then
                row.typeIcon:SetTexture(typeTex)
                row.typeIcon:Show()
            else
                row.typeIcon:Hide()
            end
            local breed = isOwned and ns.Breed and ns.Breed.GetForPetID(petID)
            row.breed:SetText(breed and ("|cff9a9aa6" .. breed .. "|r") or "")
            row.team:SetPetID(isOwned and petID or nil)
            SetRowInfo(row, ns.PetListExt.HasInfo() and ns.PetListExt.GetInfo(petID, speciesID) or nil)
            row.petID = petID
            row.species = speciesID
            row.owned = isOwned
            row:Show()
        else
            row:Hide()
        end
    end

    FauxScrollFrame_Update(scroll, num, maxRows, ROW_H)
end

-- Brings a pet into the visible area and refreshes (used when a selection comes from
-- outside, e.g. a click on the Blizzard toast).
function ns.MVL_RevealPet(petID)
    if not scroll or type(petID) ~= "string" then return end
    local list = OrderedIndices()
    local num = #list
    local pos
    for p = 1, num do
        if C_PetJournal.GetPetInfoByIndex(list[p]) == petID then pos = p; break end
    end
    if not pos then return end
    local h = scroll:GetHeight()
    local maxRows = (h and h > 0) and math.max(1, math.floor(h / ROW_H)) or #rows
    local offset = FauxScrollFrame_GetOffset(scroll)
    if pos <= offset or pos > offset + maxRows then
        local newOffset = math.min(math.max(0, pos - 1), math.max(0, num - maxRows))
        FauxScrollFrame_SetOffset(scroll, newOffset)
    end
    UpdateList()
end

local function Build()
    local left = ns.Frame and ns.Frame.left
    if not left or scroll then return end

    search = ns.Widgets.MakeSearchBox(left, ns.L("SEARCH_PETS"), function(text)
        ns.petSearchText = text   -- remembered to restore after a full scan
        C_PetJournal.SetSearchFilter(text)
    end)
    search:SetHeight(24)
    search:SetPoint("TOPLEFT", 8, -8)
    search:SetPoint("TOPRIGHT", -8, -8)
    ns.Frame.search = search

    -- Separator between the filters (TypeBar) and the list.
    local sep = left:CreateTexture(nil, "ARTWORK")
    sep:SetColorTexture(unpack(COL.edge))
    sep:SetPoint("TOPLEFT", 8, -88); sep:SetPoint("TOPRIGHT", -8, -88); sep:SetHeight(1)

    scroll = CreateFrame("ScrollFrame", "MatchViewerLogRosterScroll", left, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -96)
    scroll:SetPoint("BOTTOMRIGHT", -ns.Style.SCROLL_INSET, 6)
    scroll:SetScript("OnVerticalScroll", function(self, o)
        FauxScrollFrame_OnVerticalScroll(self, o, ROW_H, UpdateList)
    end)
    ns.ScrollSkin.Apply(scroll)

    local ROW_GAP = ns.Style.IsBlizzard() and 2 or 0
    local visible = math.floor(500 / ROW_H) + 1
    for i = 1, visible do
        local row = CreateFrame("Button", nil, left, "BackdropTemplate")
        row:SetHeight(ROW_H - ROW_GAP)
        row:SetBackdrop({ edgeFile = ns.Style.WHITE, edgeSize = 1 })
        row:SetBackdropBorderColor(0, 0, 0, 0)
        if i == 1 then
            row:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
            row:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 0, 0)
        else
            row:SetPoint("TOPLEFT", rows[i - 1], "BOTTOMLEFT", 0, -ROW_GAP)
            row:SetPoint("TOPRIGHT", rows[i - 1], "BOTTOMRIGHT", 0, -ROW_GAP)
        end

        ns.Style.DecorateRoster(row)
        ns.Style.RowHighlight(row)

        -- Left click: select. Right click: menu (summon/favorite/cage/rename).
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", function(self, button)
            if not self.petID then
                -- Uncollected pet: left click pins its "species" card (you can then
                -- hover the abilities to read what they do).
                if button ~= "RightButton" and self.species then ns.SetSelectedSpecies(self.species) end
                return
            end
            -- A stone/bandage is being targeted (addon button OR bag item): left click =
            -- apply it to this pet.
            if button ~= "RightButton" and SpellIsTargeting() and self.owned
               and C_PetJournal.SpellTargetBattlePet then
                C_PetJournal.SpellTargetBattlePet(self.petID)
                return
            end
            if button == "RightButton" then
                if ns.PetMenu then ns.PetMenu.Open(self, self.petID) end
            else
                ns.SetSelectedPet(self.petID)
            end
        end)

        -- Hover: custom card (3D render + info).
        row:SetScript("OnEnter", function(self)
            if self.petID and ns.PetCard then
                ns.PetCard.ShowFor(self, self.petID)
            elseif self.species and ns.PetCard then
                ns.PetCard.ShowForSpecies(self, self.species)   -- uncollected pet
            end
        end)
        row:SetScript("OnLeave", function() if ns.PetCard then ns.PetCard.OnLeave() end end)

        -- Drag a pet to a center slot.
        row:RegisterForDrag("LeftButton")
        row:SetScript("OnDragStart", function(self)
            if self.petID and C_PetJournal.PickupPet then C_PetJournal.PickupPet(self.petID) end
        end)

        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(28, 28); row.icon:SetPoint("LEFT", 4, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        -- Favorite star (same atlas as the Blizzard journal), as a badge on the
        -- portrait.
        row.fav = row:CreateTexture(nil, "OVERLAY")
        row.fav:SetAtlas("PetJournal-FavoritesIcon")
        row.fav:SetSize(14, 14)
        row.fav:SetPoint("CENTER", row.icon, "TOPLEFT", 3, -3)
        row.fav:Hide()

        -- "New" glow (gift to unwrap), behind the portrait.
        row.gift = row:CreateTexture(nil, "BACKGROUND")
        row.gift:SetAtlas("collections-newglow")
        row.gift:SetPoint("TOPLEFT", row.icon, "TOPLEFT", -6, 6)
        row.gift:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 6, -6)
        row.gift:Hide()

        -- Level: right of the type (rightmost element of the row).
        row.level = row:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        row.level:SetWidth(20); row.level:SetJustifyH("CENTER")
        row.level:SetPoint("RIGHT", -4, 0)

        row.typeIcon = row:CreateTexture(nil, "OVERLAY")
        row.typeIcon:SetSize(16, 16)
        row.typeIcon:SetPoint("RIGHT", row.level, "LEFT", -2, 0)
        -- Sharp icon: sub-region of the PetIcon-* atlas (same TexCoords as Blizzard's
        -- pet card). Without this the whole atlas shows.
        row.typeIcon:SetTexCoord(unpack(ns.Style.TYPE_COORDS))

        -- Fixed width: the "team" badge stays aligned from one row to the next.
        row.breed = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.breed:SetWidth(ns.Breed.IsAvailable() and 24 or 1); row.breed:SetJustifyH("RIGHT")
        row.breed:SetPoint("RIGHT", row.typeIcon, "LEFT", -4, 0)

        -- "Already in a team" badge; relays the hover to the row (PetCard).
        row.team = ns.PetTeamBadge.Create(row, 14, "ANCHOR_LEFT",
            function() local f = row:GetScript("OnEnter"); if f then f(row) end end,
            function() local f = row:GetScript("OnLeave"); if f then f(row) end end)
        row.team:SetPoint("RIGHT", row.breed, "LEFT", -3, 0)

        row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
        -- Bounded to the left of the team badge: long names are truncated ("...")
        -- instead of overflowing on it.
        row.name:SetPoint("RIGHT", row.team, "LEFT", -3, 0)
        row.name:SetJustifyH("LEFT"); row.name:SetWordWrap(false)

        row.info = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.info:SetPoint("LEFT", row.icon, "RIGHT", 6, -7)
        row.info:SetPoint("RIGHT", -4, -7)
        row.info:SetJustifyH("LEFT"); row.info:SetWordWrap(false)
        row.info:Hide()
        row.twoLines = false

        rows[i] = row
    end

    UpdateList()
end

-- The order/filters/search changed: invalidate the order cache, then refresh.
-- (PET_SELECTED only changes the highlight: no invalidation.) Coalesced: the search
-- fires PET_JOURNAL_LIST_UPDATE on every keystroke, and a type change fires
-- ROSTER_REFRESH + PET_JOURNAL_LIST_UPDATE. These bursts are grouped into a single full
-- re-sort instead of one per event.
local invalidatePending = false
local function Invalidate()
    if not ns.IsFrameShown() then orderedDirty = true; return end
    if invalidatePending then return end
    invalidatePending = true
    C_Timer.After(0.1, function()
        invalidatePending = false
        orderedDirty = true
        UpdateList()
    end)
end

ns.On("MVL_FRAME_READY", Build)
ns.On("MVL_FRAME_SHOW", UpdateList)
ns.On("ROSTER_REFRESH", Invalidate)
local function UpdateIfShown() if ns.IsFrameShown() then UpdateList() end end
ns.On("PET_SELECTED", UpdateIfShown)
ns.On("TEAMS_CHANGED", UpdateIfShown)
ns.On("PET_UNWRAPPED", Invalidate)
ns.On("PET_LIST_EXT_CHANGED", Invalidate)
ns.RegisterWowEvent("PET_JOURNAL_LIST_UPDATE", Invalidate)
