local _, ns = ...
local icons = ns.icons
local zoomTicker

-- Zoom offset calibration (hyperbolic curve: a/zoom + b)
-- Fitted on 4 real in-game data points:
--   zoom 27.5 -> -85.6  |  zoom 21.5 -> -104.4
--   zoom 12.5 -> -175.0 |  zoom  6.5 -> -318.8
local ZOOM_MIN         = 4.5
local HYPERBOLA_A      = -1989.9531
local HYPERBOLA_B      = -13.3723

-- Calculate offset based on current zoom (calibrated hyperbolic curve)
local function CalcOffsetFromZoom()
    local zoom = GetCameraZoom() or ZOOM_MIN
    zoom = math.max(zoom, ZOOM_MIN)
    return HYPERBOLA_A / zoom + HYPERBOLA_B
end

local function Coordinates(frame)
    local xOffset = CharacterMarkerDB.xOffset or 0
    local mountDelta = IsMounted() and (CharacterMarkerDB.mountOffset or 0) or 0
    local auto = CharacterMarkerDB.autoOffset and CalcOffsetFromZoom() or 0
    local yOffset = auto + CharacterMarkerDB.yOffset + mountDelta
    return xOffset+(frame.iconX or 0), yOffset+(frame.iconY or 0)
end

function ns.Position(frame)
    local x,y = Coordinates(frame)
    if x == frame.lastX and y == frame.lastY then return end
    frame.lastX,frame.lastY = x,y
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", x, y)
end

local function RepositionMarker()
    local marker = CharacterMarkerFrame
    if marker and marker:IsShown() then ns.Position(marker) end
    icons.Reposition()
end

function ns.SyncPosition()
    local marker = CharacterMarkerFrame
    RepositionMarker()
    if not CharacterMarkerDB.autoOffset or not (icons.Testing() or (marker and marker:IsShown())) then
        if zoomTicker then zoomTicker:Cancel(); zoomTicker = nil end
        return
    end
    if zoomTicker then return end
    -- Update position 2 times per second while the addon is active
    zoomTicker = C_Timer.NewTicker(0.5, RepositionMarker)
end

function ns.PrintPosition(marker)
    if marker then
        print("|cFF00FFFF[CMarker]|r autoOffset:", tostring(CharacterMarkerDB.autoOffset))
        print("|cFF00FFFF[CMarker]|r current zoom:", GetCameraZoom())
        print("|cFF00FFFF[CMarker]|r auto offset:", CalcOffsetFromZoom())
        print("|cFF00FFFF[CMarker]|r manual delta:", CharacterMarkerDB.yOffset or 0)
        local _, totalY = Coordinates(marker)
        print("|cFF00FFFF[CMarker]|r total offset:", totalY)
        print("|cFF00FFFF[CMarker]|r combatOnly:", tostring(CharacterMarkerDB.onlyCombat))
        local point, _, rpoint, x, y = marker:GetPoint(1)
        print("|cFF00FFFF[CMarker]|r GetPoint:", tostring(point), tostring(rpoint), "x="..tostring(x), "y="..tostring(y))
    else
        print("|cFF00FFFF[CMarker]|r Marker does not exist yet")
    end
end
