local _, ns = ...
local melee = ns.melee

-- Defaults
local DEFAULT_SIZE    = 47
local DEFAULT_YOFFSET = -75
local icons = ns.icons
local SECOND_ARROW_OVERLAP_FACTOR = 0.9
local SECOND_ARROW_WIDTH_FACTOR = 0.45
local SECOND_ARROW_HEIGHT_FACTOR = 1.1

local function GetSecondArrowYOffset(size)
    local s = size or DEFAULT_SIZE
    -- Scale overlap with marker size so both arrows remain visually attached.
    return math.floor((s * SECOND_ARROW_OVERLAP_FACTOR) + 0.5)
end

-- Fit the preview to the rotated arrow, including the offset of its second copy.
-- Both textures share the same angle. Rotation 0 in the gallery already includes
-- the original atlas's quarter turn, so the narrow side is vertical.
function ns.ArrowPreviewBounds(size,rotation,double)
    local angle=icons.byID.original.angle+math.rad(rotation)
    local c,s=math.abs(math.cos(angle)),math.abs(math.sin(angle))
    local top=size*(.5*c+.25*s)
    local bottom=top
    local halfWidth=size*(.25*c+.5*s)
    if double then
        local w,h=size*SECOND_ARROW_WIDTH_FACTOR/2,size*SECOND_ARROW_HEIGHT_FACTOR/2
        local center=size*(.5-SECOND_ARROW_OVERLAP_FACTOR)+h
        local halfHeight=h*c+w*s
        top=math.max(top,halfHeight-center)
        bottom=math.max(bottom,halfHeight+center)
        halfWidth=math.max(halfWidth,w*c+h*s)
    end
    return top,bottom,halfWidth
end

-- Use the same dimensions for layout and for fitting the preview.
local SECOND_SCALE, OVERLAP = .88, .12
local function IconSide(size,double)
    return size*(double and .60 or .82)
end

function ns.IconPreviewBounds(icon,size,rotation,double)
    local side=IconSide(size,double)
    local angle=icon.angle+math.rad(rotation)
    local c,s=math.cos(angle),math.sin(angle)
    local radius=side*(math.abs(c)+math.abs(s))*.5
    local top,bottom,halfWidth=radius,radius,radius
    if icon.strokes then
        -- The open shapes can be much shorter than their square frame.
        top,bottom,halfWidth=0,0,0
        for _,line in ipairs(icon.strokes) do
            for i=1,3,2 do
                local x,y=line[i]*c-line[i+1]*s,line[i]*s+line[i+1]*c
                top=math.max(top,y)
                bottom=math.max(bottom,-y)
                halfWidth=math.max(halfWidth,math.abs(x))
            end
        end
        local cap=math.max(1,side*.08)/math.sqrt(2)
        top,bottom,halfWidth=top*side+cap,bottom*side+cap,halfWidth*side+cap
    end
    if double then
        local drop=side*(.5-OVERLAP+SECOND_SCALE*.5)
        bottom=drop+bottom*SECOND_SCALE
    end
    return top,bottom,halfWidth
end

-- Zoom offset calibration (hyperbolic curve: a/zoom + b)
-- Fitted on 4 real in-game data points:
--   zoom 27.5 -> -85.6  |  zoom 21.5 -> -104.4
--   zoom 12.5 -> -175.0 |  zoom  6.5 -> -318.8
local ZOOM_MIN         = 4.5
local HYPERBOLA_A      = -1989.9531
local HYPERBOLA_B      = -13.3723

local function InitializeDB()
    if type(CharacterMarkerDB) ~= "table" then CharacterMarkerDB = {} end
    icons.Migrate(CharacterMarkerDB)
    if CharacterMarkerDB.size == nil then CharacterMarkerDB.size = DEFAULT_SIZE end
    if CharacterMarkerDB.xOffset == nil then CharacterMarkerDB.xOffset = 0 end
    if CharacterMarkerDB.yOffset == nil then CharacterMarkerDB.yOffset = 0 end
    if CharacterMarkerDB.enabled == nil then CharacterMarkerDB.enabled = true end
    if CharacterMarkerDB.onlyCombat == nil then CharacterMarkerDB.onlyCombat = false end
    if CharacterMarkerDB.autoOffset == nil then CharacterMarkerDB.autoOffset = true end
    if CharacterMarkerDB.mountOffset == nil then CharacterMarkerDB.mountOffset = 0 end
    if CharacterMarkerDB.useCustomColor == nil then CharacterMarkerDB.useCustomColor = false end
    if CharacterMarkerDB.customColor == nil then CharacterMarkerDB.customColor = { r=1, g=1, b=1 } end
    if CharacterMarkerDB.doubleArrow == nil then CharacterMarkerDB.doubleArrow = false end
    if CharacterMarkerDB.useSecondCustomColor == nil then CharacterMarkerDB.useSecondCustomColor = false end
    if CharacterMarkerDB.secondCustomColor == nil then CharacterMarkerDB.secondCustomColor = { r=1, g=1, b=1 } end
end

-- Official WoW class colors (exact 0.0-1.0 values)
local CLASS_COLORS = {
    WARRIOR     = { r=0.78, g=0.61, b=0.43 },  -- #C69B6D
    PALADIN     = { r=0.96, g=0.55, b=0.73 },  -- #F48CBA
    HUNTER      = { r=0.67, g=0.83, b=0.45 },  -- #AAD372
    ROGUE       = { r=1.00, g=0.96, b=0.41 },  -- #FFF468
    PRIEST      = { r=1.00, g=1.00, b=1.00 },  -- #FFFFFF
    DEATHKNIGHT = { r=0.77, g=0.12, b=0.23 },  -- #C41E3A
    SHAMAN      = { r=0.00, g=0.44, b=0.87 },  -- #0070DD
    MAGE        = { r=0.25, g=0.78, b=0.92 },  -- #3FC7EB
    WARLOCK     = { r=0.53, g=0.53, b=0.93 },  -- #8788EE
    MONK        = { r=0.00, g=1.00, b=0.60 },  -- #00FF98
    DRUID       = { r=1.00, g=0.49, b=0.04 },  -- #FF7C0A
    DEMONHUNTER = { r=0.64, g=0.19, b=0.79 },  -- #A330C9
    EVOKER      = { r=0.20, g=0.58, b=0.50 },  -- #33937F
}

local marker = nil
local zoomTicker = nil

local function GetClassColor()
    local _, classToken = UnitClass("player")
    if not classToken then return 1, 1, 1 end
    
    local src = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classToken])
             or (RAID_CLASS_COLORS   and RAID_CLASS_COLORS[classToken])
             or CLASS_COLORS[classToken]
             or { r=1, g=1, b=1 }
    
    -- Ensure we always return valid numbers
    return (src.r or 1), (src.g or 1), (src.b or 1)
end

-- Calculate offset based on current zoom (calibrated hyperbolic curve)
local function CalcOffsetFromZoom()
    local zoom = GetCameraZoom() or ZOOM_MIN
    zoom = math.max(zoom, ZOOM_MIN)
    return HYPERBOLA_A / zoom + HYPERBOLA_B
end

local function Coordinates(frame)
    local xOffset = CharacterMarkerDB.xOffset or 0
    local mountDelta = IsMounted() and (CharacterMarkerDB.mountOffset or 0) or 0
    local yOffset
    if CharacterMarkerDB.autoOffset then
        yOffset = CalcOffsetFromZoom() + (CharacterMarkerDB.yOffset or 0) + mountDelta
    else
        yOffset = (CharacterMarkerDB.yOffset or DEFAULT_YOFFSET) + mountDelta
    end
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
    if marker and marker:IsShown() then ns.Position(marker) end
    icons.Reposition()
end

function ns.SyncPosition()
    RepositionMarker()
    if not CharacterMarkerDB.autoOffset or not (icons.Testing() or (marker and marker:IsShown())) then
        if zoomTicker then zoomTicker:Cancel(); zoomTicker = nil end
        return
    end
    if zoomTicker then return end
    -- Update position 2 times per second while the addon is active
    zoomTicker = C_Timer.NewTicker(0.5, RepositionMarker)
end

function ns.CreateMarker(parent, name)
    local f = CreateFrame("Frame", name, parent)
    f:EnableMouse(false)
    f.tex = f:CreateTexture(nil, "ARTWORK")
    f.tex:SetAllPoints(f)
    f.tex2 = f:CreateTexture(nil, "ARTWORK")
    return f
end

-- Use only the icon's alpha for the outline. Tinting the atlas itself
-- multiplies the desired color by its dark shadow on every shifted copy.
local function SetOutline(parent, tex, color, width)
    if not color then
        if tex.rim then
            for _, edge in ipairs(tex.rim) do edge:Hide() end
        end
        return
    end
    if not tex.rim then
        tex.rim = {}
        for i=1,8 do
            local edge = parent:CreateTexture(nil, "BORDER")
            local mask = parent:CreateMaskTexture()
            mask:SetAllPoints(edge)
            edge:AddMaskTexture(mask)
            edge.cmMask = mask
            tex.rim[i] = edge
        end
    end
    local atlas = tex:GetAtlas()
    local file = not atlas and tex:GetTexture()
    local rotation = tex:GetRotation() or 0
    for i, edge in ipairs(tex.rim) do
        local mask = edge.cmMask
        edge:SetColorTexture(color.r, color.g, color.b, 1)
        if edge.cmSource ~= (atlas or file) then
            if atlas then
                mask:SetAtlas(atlas, false)
            else
                mask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                mask:SetTexCoord(0,1,0,1)
            end
            edge.cmSource = atlas or file
            edge.cmAngle = nil
        end
        if edge.cmAngle ~= rotation then
            mask:SetRotation(rotation)
            edge:SetRotation(rotation)
            edge.cmAngle = rotation
        end
        if edge.cmWidth ~= width then
            local angle = i * math.pi / 4
            local x,y = width * math.cos(angle), width * math.sin(angle)
            edge:ClearAllPoints()
            edge:SetPoint("TOPLEFT", tex, "TOPLEFT", x, y)
            edge:SetPoint("BOTTOMRIGHT", tex, "BOTTOMRIGHT", x, y)
            edge.cmWidth = width
        end
        edge:Show()
    end
end

local function PaintMarker(f, tex, icon, rotation, size, base, rim, width)
    local r,g,b
    if base then r,g,b = base.r,base.g,base.b
    else r,g,b = GetClassColor() end
    icons.Paint(f,tex,icon,rotation,size,rim,width,r,g,b)
    SetOutline(f,tex,not icon.strokes and rim,width)
end

function ns.Draw(f, state, scale, style, mode, double)
    local db, p = CharacterMarkerDB, melee.profile
    style = style or db.iconStyle or icons.default
    local icon = icons.Get(style.id)
    if style.x then f.iconX,f.iconY = style.x,style.y
    else f.iconX,f.iconY = icons.Offset(icon.id) end
    if double == nil then double = db.doubleArrow end
    local h = db.size * (scale or 1) * style.percent / 100
    local side = IconSide(h,double)
    if f.layoutIcon ~= icon or f.layoutHeight ~= h or f.layoutDouble ~= double then
        f.layoutIcon, f.layoutHeight, f.layoutDouble = icon, h, double
        f.tex2:ClearAllPoints()
        if icon.id == "original" then
            -- Preserve the exact 1.8 marker footprint.
            f:SetSize(h/2, h)
            f.tex2:SetPoint("TOP", f.tex, "BOTTOM", 0, GetSecondArrowYOffset(h))
            f.tex2:SetSize(h * SECOND_ARROW_WIDTH_FACTOR, h * SECOND_ARROW_HEIGHT_FACTOR)
        else
            f:SetSize(side, side)
            f.tex2:SetPoint("TOP", f.tex, "BOTTOM", 0, side*OVERLAP)
            f.tex2:SetSize(side*SECOND_SCALE, side*SECOND_SCALE)
        end
    end
    local tint = melee.Tint(state)
    local rim = p.border and tint
    local width = p.width * (scale or 1)
    local base = db.useCustomColor and db.customColor
    if not p.border and tint then base = tint end
    if mode then
        rim = icons.Border(mode)
        if mode == "class" then base = nil end
    end
    PaintMarker(f,f.tex,icon,style.rotation,side,base,rim,width)
    if double then
        f.tex2:Show()
        local second = db.useSecondCustomColor and db.secondCustomColor or base
        PaintMarker(f,f.tex2,icon,style.rotation,side*SECOND_SCALE,second,rim,width)
    else
        f.tex2:Hide()
        icons.HideStrokes(f.tex2)
        SetOutline(f,f.tex2,nil,width)
    end
end

local function ResizeMarker()
    if marker then ns.Draw(marker, melee.state) end
end
ns.Redraw = ResizeMarker

local function Enable()
    if not marker then
        marker = ns.CreateMarker(UIParent, "CharacterMarkerFrame")
        CharacterMarkerFrame = marker
        marker:SetFrameStrata("BACKGROUND")
        marker:SetFrameLevel(1)
    end
    marker:Show()
    local before = melee.state
    melee.Sync()
    -- A state transition already redrew the marker in Publish.
    if before == melee.state then ResizeMarker() end
    ns.SyncPosition()
end

local function Disable()
    if marker then marker:Hide() end
    melee.Sync()
    ns.SyncPosition()
end

-- Cosmetic edits never change range subscriptions or sample a unit.
function ns.Apply(change)
    if change == "position" then
        ns.SyncPosition()
    elseif change == "appearance" or change == "icon" then
        if marker and marker:IsShown() then ResizeMarker() end
        if change == "icon" then ns.SyncPosition() end
    elseif change == "range" then
        local before = melee.state
        melee.Sync()
        if before == melee.state and marker and marker:IsShown() then ResizeMarker() end
    elseif CharacterMarkerDB.enabled and (not CharacterMarkerDB.onlyCombat or InCombatLockdown()) then
        Enable()
    else
        Disable()
    end
    if ns.SyncOptions then ns.SyncOptions() end
end

function ns.ResetGeneral()
    local favorites = CharacterMarkerDB.iconFavorites
    wipe(CharacterMarkerDB)
    CharacterMarkerDB.iconFavorites = favorites
    InitializeDB()
end

local ev = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_LOGOUT",
    "PLAYER_SPECIALIZATION_CHANGED"}) do ev:RegisterEvent(event) end

ev:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGOUT" then icons.Stop(); Disable(); return end
    if event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
        RepositionMarker()
        return
    end
    if event == "PLAYER_SPECIALIZATION_CHANGED" and unit ~= "player" then return end
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_SPECIALIZATION_CHANGED" then
        InitializeDB()
        melee.Initialize()
    end
    if melee.profile then ns.Apply() end
end)

-- Slash commands
SLASH_CMARKER1 = "/cmarker"
SlashCmdList["CMARKER"] = function(input)
    local msg = (input or ""):match("^%s*(.-)%s*$"):lower()

    if msg == "on" then
        CharacterMarkerDB.enabled = true
        ns.Apply()
        print("|cFF00FFFF[CMarker]|r Enabled")

    elseif msg == "off" then
        CharacterMarkerDB.enabled = false
        Disable()
        print("|cFF00FFFF[CMarker]|r Disabled")

    elseif msg == "combat" then
        CharacterMarkerDB.onlyCombat = not CharacterMarkerDB.onlyCombat
        ns.Apply()
        print("|cFF00FFFF[CMarker]|r Combat only:", CharacterMarkerDB.onlyCombat and "ON" or "OFF")

    elseif msg == "auto" then
        CharacterMarkerDB.autoOffset = not CharacterMarkerDB.autoOffset
        ns.SyncPosition()
        print("|cFF00FFFF[CMarker]|r Auto offset:", CharacterMarkerDB.autoOffset and "ON" or "OFF")

    elseif msg:match("^size%s+%d+") then
        local n = tonumber(msg:match("%d+"))
        if n and n >= 10 and n <= 200 then
            CharacterMarkerDB.size = n
            ResizeMarker()
            print("|cFF00FFFF[CMarker]|r Size:", n, "(default: "..DEFAULT_SIZE..")")
        else
            print("|cFF00FFFF[CMarker]|r Size must be between 10 and 200")
        end

    elseif msg:match("^offset%s+") then
        local n = tonumber(msg:match("offset%s+(%-?%d+)"))
        if n then
            CharacterMarkerDB.yOffset = n
            RepositionMarker()
            if CharacterMarkerDB.autoOffset then
                print("|cFF00FFFF[CMarker]|r Offset delta:", n, "(added on top of auto)")
            else
                print("|cFF00FFFF[CMarker]|r Offset:", n)
            end
        else
            print("|cFF00FFFF[CMarker]|r Usage: /cmarker offset -80")
        end

    elseif msg == "pos" then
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

    elseif msg == "reset" then
        ns.ResetGeneral()
        melee.Reset()
        ns.Apply()
        print("|cFF00FFFF[CMarker]|r Settings reset to defaults")

    else
        print("|cFF00FFFF[CMarker]|r Commands:")
        print("  /cmarker on / off")
        print("  /cmarker combat           (toggle combat only mode)")
        print("  /cmarker auto             (toggle automatic zoom-based offset, on by default)")
        print("  /cmarker size <10-200>    (default: "..DEFAULT_SIZE..")")
        print("  /cmarker offset <number>  (manual offset / delta when auto is on)")
        print("  /cmarker pos              (diagnostics)")
        print("  /cmarker reset")
    end

    if ns.SyncOptions then ns.SyncOptions() end
    local eb = (SELECTED_CHAT_FRAME and SELECTED_CHAT_FRAME.editBox) or ChatFrame1EditBox
    if eb and eb.IsShown and eb:IsShown() then
        eb:ClearFocus(); eb:SetText(""); eb:Hide()
    end
end
