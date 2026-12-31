-- Only Blizzard atlases and built-in textures. IDs are stable across translations.
local _, ns = ...
local icons = { list = {}, byID = {} }
ns.icons = icons
icons.default = { id="original", rotation=0, percent=100 }
local spanish = GetLocale()=="esES" or GetLocale()=="esMX"
local function Add(id, es, en, atlas, degrees, texture)
    local icon = { id=id, name=spanish and es or en, atlas=atlas,
        texture=texture, angle=math.rad(degrees or 0) }
    icons.list[#icons.list+1] = icon
    icons.byID[id] = icon
end

Add("original", "Flecha original", "Original arrow", "CovenantSanctum-Renown-Arrow-Depressed", 270)
Add("chevron", "Ángulo", "Chevron", "common-dropdown-icon-next", 90)
Add("double", "Ángulo doble", "Double chevron", "CovenantSanctum-Renown-DoubleArrow", 270)
Add("tutorial", "Tutorial", "Tutorial", "NPE_ArrowDown", 180)
Add("forward", "Avance", "Forward", "common-icon-forwardarrow", 90)
Add("map", "Flecha del mapa", "Map arrow", "UI-WorldMapArrow")
Add("upgrade", "Mejora", "Upgrade", "bags-greenarrow")
Add("pin", "Punto de ruta", "Waypoint", "Waypoint-MapPin-Tracked")
Add("threat", "Peligro", "Threat", "Ping_Marker_Icon_Threat")
Add("ring", "Anillo", "Ring", "Artifacts-PerkRing-Final")
Add("sight", "Mira", "Crosshair", "cursor_crosshairs_48")
Add("plus", "Cruz", "Plus", "common-icon-redx", 45)
local marks = {
    {"star","Estrella","Star"}, {"circle","Círculo","Circle"}, {"diamond","Rombo","Diamond"},
    {"triangle","Triángulo","Triangle"}, {"moon","Luna","Moon"}, {"square","Cuadrado","Square"},
    {"cross","Aspa","Cross"}, {"skull","Calavera","Skull"},
}
for index, mark in ipairs(marks) do
    Add(mark[1],mark[2],mark[3],nil,0,"Interface\\TargetingFrame\\UI-RaidTargetingIcon_"..index)
end

local fallback = "Interface\\Buttons\\Arrow-Down-Up"
local function Resolve(icon)
    if icon.checked then return icon.available end
    icon.checked = true
    if icon.atlas then
        local ok, info = pcall(C_Texture and C_Texture.GetAtlasInfo, icon.atlas)
        if not ok or not info then
            if icon.id ~= "original" then return false end
            icon.atlas, icon.texture = nil, fallback
        end
    end
    icon.available = true
    return true
end

function icons.Get(id)
    local icon = icons.byID[id]
    if icon and Resolve(icon) then return icon end
    Resolve(icons.list[1])
    return icons.list[1]
end

function icons.Style()
    local saved = CharacterMarkerDB.iconStyle or {}
    return { id=icons.Get(saved.id).id, rotation=saved.rotation or 0, percent=saved.percent or 100 }
end

-- Cache each texture independently. A change of atlas must also change
-- the eight copies behind it that draw the outline.
function icons.Paint(tex, icon, rotation)
    if tex.cmIcon ~= icon then
        if icon.atlas then
            tex:SetAtlas(icon.atlas, false)
        else
            tex:SetTexture(icon.texture)
            tex:SetTexCoord(0,1,0,1)
        end
        tex:SetDesaturated(true)
        tex.cmIcon, tex.cmRotation = icon, nil
    end
    if tex.cmRotation ~= rotation then
        tex:SetRotation(icon.angle + math.rad(rotation))
        tex.cmRotation = rotation
    end
end

-- Preview options are transient and never modify range profiles or base colors.
local colors = {
    gold = {r=1,g=.8,b=0}, green = {r=.15,g=1,b=.25}, red = {r=1,g=.15,b=.15},
}
function icons.Border(mode) return colors[mode] end

function ns.PreviewScale(style,double)
    local limit = double and style.id~="original" and 96 or 142
    return math.min(1,limit/(CharacterMarkerDB.size*style.percent/100))
end

local trial, expiry, previousAlpha
function icons.Reposition()
    if expiry then ns.Position(trial) end
end

function icons.Stop()
    if not expiry then return end
    expiry:Cancel()
    expiry = nil
    trial:Hide()
    if previousAlpha then
        CharacterMarkerFrame:SetAlpha(previousAlpha)
        previousAlpha = nil
    end
end

local guard = CreateFrame("Frame")
guard:RegisterEvent("PLAYER_REGEN_DISABLED")
guard:RegisterEvent("PLAYER_LEAVING_WORLD")
guard:SetScript("OnEvent", icons.Stop)

function icons.Try(style,mode,double)
    if InCombatLockdown() then return end
    icons.Stop()
    if not trial then
        trial = ns.CreateMarker(UIParent)
        trial:Hide()
        trial:SetFrameStrata("MEDIUM")
    end
    ns.Draw(trial, "off", 1, style, mode, double)
    ns.Position(trial)
    if CharacterMarkerFrame then
        previousAlpha = CharacterMarkerFrame:GetAlpha()
        CharacterMarkerFrame:SetAlpha(0)
    end
    trial:Show()
    expiry = C_Timer.NewTimer(10, function()
        icons.Stop()
        ns.SyncOptions()
    end)
end

function icons.Testing() return expiry ~= nil end
