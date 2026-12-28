local addonName, ns = ...

-- ====================================================
-- WIDGETS: small UI components reused by several panels (previously copy-pasted between
-- LeftPanel and RightPanel).
-- ====================================================

local Widgets = ns.RegisterModule("Widgets", {})
ns.Widgets = Widgets

-- Search bar with a square gold border (magnifier + prompt text). onChanged(text) is
-- called on every keystroke. Returns the EditBox.
function Widgets.MakeSearchBox(parent, placeholder, onChanged)
    -- Blizzard theme: native SearchBoxTemplate (magnifier, cross and prompt text
    -- included).
    if ns.Style.IsBlizzard() then
        local sb = ns.Style.TryTemplate("EditBox", parent, "SearchBoxTemplate")
        if sb then
            sb:SetAutoFocus(false)
            if sb.Instructions then sb.Instructions:SetText(placeholder or "") end
            sb:HookScript("OnTextChanged", function(self)
                if onChanged then onChanged(self:GetText() or "") end
            end)
            return sb
        end
    end
    local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    e:SetAutoFocus(false); e:SetFontObject("GameFontHighlightSmall")
    e:SetTextInsets(22, 20, 2, 2)
    ns.Style.Paint(e, ns.Style.COL.input, ns.Style.COL.border)
    local ic = e:CreateTexture(nil, "OVERLAY")
    ic:SetSize(14, 14); ic:SetPoint("LEFT", 5, 0)
    ic:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
    local ph = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 24, 0); ph:SetText(placeholder or "")
    -- Clear cross: visible only when there is text.
    local clr = CreateFrame("Button", nil, e)
    clr:SetSize(16, 16); clr:SetPoint("RIGHT", -4, 0); clr:Hide()
    local ct = clr:CreateTexture(nil, "ARTWORK")
    ct:SetAllPoints(); ct:SetAtlas("common-search-clearbutton"); ct:SetAlpha(0.6)
    clr:SetScript("OnEnter", function() ct:SetAlpha(1) end)
    clr:SetScript("OnLeave", function() ct:SetAlpha(0.6) end)
    clr:SetScript("OnClick", function() e:SetText(""); e:ClearFocus() end)
    e:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    e:SetScript("OnTextChanged", function(self)
        local empty = (self:GetText() or "") == ""
        ph:SetShown(empty); clr:SetShown(not empty)
        if onChanged then onChanged(self:GetText() or "") end
    end)
    return e
end
