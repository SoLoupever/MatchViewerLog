local addonName, ns = ...

-- ====================================================
-- EVENTS: internal bus (ns.On / ns.Fire) and single facade for WoW events
-- (ns.RegisterWowEvent). A single listening frame: no scattered
-- CreateFrame:RegisterEvent. A subscriber's errors are isolated (xpcall) so they do not
-- break the others (no domino effect), and go to the game's error handler.
-- ====================================================

local bus = {}

-- Called from inside xpcall, so the error handler still sees the failing stack.
local function ReportError(err)
    return geterrorhandler()(err)
end

function ns.On(evt, fn)
    bus[evt] = bus[evt] or {}
    table.insert(bus[evt], fn)
end

function ns.Fire(evt, ...)
    local list = bus[evt]
    if not list then return end
    for _, fn in ipairs(list) do
        xpcall(fn, ReportError, ...)
    end
end

-- Window state: "visibleOnly" handlers only run while it is open (refreshes are redone
-- on MVL_FRAME_SHOW anyway).
local shown = false
ns.On("MVL_FRAME_SHOW", function() shown = true end)
ns.On("MVL_FRAME_HIDE", function() shown = false end)
function ns.IsFrameShown() return shown end

-- Groups a burst of calls into a single deferred pass (fn without argument).
function ns.Coalesce(fn, delay)
    local pending = false
    local function run() pending = false; fn() end
    return function()
        if pending then return end
        pending = true
        C_Timer.After(delay or 0.1, run)
    end
end

-- WoW event facade. visibleOnly: ignores the event while the window is closed.
local wowFrame    = CreateFrame("Frame")
local wowHandlers = {}

local function Dispatch(evt, ...)
    local list = wowHandlers[evt]
    if not list then return end
    for i = 1, #list do
        local h = list[i]
        if shown or not h.visibleOnly then
            xpcall(h.fn, ReportError, ...)
        end
    end
end

function ns.RegisterWowEvent(evt, fn, visibleOnly)
    if not wowHandlers[evt] then
        wowHandlers[evt] = {}
        pcall(wowFrame.RegisterEvent, wowFrame, evt)
    end
    table.insert(wowHandlers[evt], { fn = fn, visibleOnly = visibleOnly })
end

wowFrame:SetScript("OnEvent", function(_, evt, ...) Dispatch(evt, ...) end)

-- Event filtered on a unit (RegisterUnitEvent): avoids receiving UNIT_AURA and co for
-- every unit. Dedicated frame: a RegisterEvent on the same frame would cancel the
-- filter.
local unitFrame = CreateFrame("Frame")
unitFrame:SetScript("OnEvent", function(_, evt, ...) Dispatch(evt, ...) end)

function ns.RegisterWowUnitEvent(evt, unit, fn, visibleOnly)
    if not wowHandlers[evt] then
        wowHandlers[evt] = {}
        pcall(unitFrame.RegisterUnitEvent, unitFrame, evt, unit)
    end
    table.insert(wowHandlers[evt], { fn = fn, visibleOnly = visibleOnly })
end
