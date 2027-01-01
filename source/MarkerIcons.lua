-- Keep IDs stable across translations.
local _, ns = ...
local icons = { list = {}, byID = {} }
ns.icons = icons
icons.default = { id="original", rotation=0, percent=100 }
local L = ns.L
local function Add(id, name, atlas, degrees, strokes)
    local icon = { id=id, name=name, atlas=atlas,
        strokes=strokes, angle=math.rad(degrees or 0) }
    icons.list[#icons.list+1] = icon
    icons.byID[id] = icon
end

Add("original", L.ICON_ORIGINAL, "CovenantSanctum-Renown-Arrow-Depressed", 270)
Add("chevron", L.ICON_CHEVRON, "common-dropdown-icon-next", 90)
Add("double", L.ICON_DOUBLE, "CovenantSanctum-Renown-DoubleArrow", 270)
Add("tutorial", L.ICON_TUTORIAL, "NPE_ArrowDown", 180)
Add("forward", L.ICON_FORWARD, "common-icon-forwardarrow", 90)
Add("map", L.ICON_MAP, "UI-WorldMapArrow")
Add("upgrade", L.ICON_UPGRADE, "bags-greenarrow")
Add("pin", L.ICON_PIN, "Waypoint-MapPin-Tracked")
Add("threat", L.ICON_THREAT, "Ping_Marker_Icon_Threat")
Add("ring", L.ICON_RING, "Artifacts-PerkRing-Final")
Add("sight", L.ICON_SIGHT, "cursor_crosshairs_48")
Add("plus", L.ICON_PLUS, "common-icon-redx", 45)
function icons.AddShape(id, name, strokes)
    Add(id, name, nil, 0, strokes)
end

function icons.Source(icon)
    return icon.atlas or icon.texture or ("CharPosition · "..L.CUSTOM_DESIGN)
end

-- Keep scale, rotation and unrelated favorites when upgrading from the first gallery.
local retired = {"star","circle","diamond","triangle","moon","square","cross","skull"}
function icons.Migrate(db)
    for _,id in ipairs(retired) do
        if db.iconStyle and db.iconStyle.id == id then db.iconStyle.id = "original" end
        if db.iconFavorites then db.iconFavorites[id] = nil end
    end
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

function icons.Offset(id)
    local offsets = CharacterMarkerDB.iconOffsets
    local offset = offsets and offsets[id]
    if offset then return offset.x,offset.y end
    return 0,0
end

function icons.Style()
    local saved = CharacterMarkerDB.iconStyle or {}
    local id = icons.Get(saved.id).id
    local x,y = icons.Offset(id)
    return { id=id, rotation=saved.rotation or 0, percent=saved.percent or 100, x=x, y=y }
end

-- The transparent texture anchors custom strokes, including the second marker.
function icons.Paint(parent, tex, icon, rotation, size, rim, width, r, g, b)
    if icon.strokes then
        if tex.cmIcon ~= icon then
            tex:SetTexture(nil)
            tex:SetRotation(0)
            tex.cmIcon, tex.cmRotation = icon, nil
        end
        icons.DrawStrokes(parent,tex,icon.strokes,rotation,size,rim,width,r,g,b)
        return
    end
    if tex.cmIcon ~= icon then
        icons.HideStrokes(tex)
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
    tex:SetVertexColor(r,g,b)
end

-- Preview options are transient and never modify range profiles or base colors.
function icons.Border(mode) return ns.colors[mode] end

-- All markers share the same origin below the boots. Fit their artwork
-- to the remaining space without moving the origin or changing saved offsets.
local PREVIEW_FEET_Y = -69

function ns.DrawPreview(preview,state,style,mode,double)
    local size = CharacterMarkerDB.size*style.percent/100
    local anchor = preview.playerVisible and PREVIEW_FEET_Y or 0
    local tall = double and style.id~="original"
    local top,bottom,halfWidth = size*.5,size*(tall and .78 or double and .70 or .5),size*.5
    local limit=86
    if preview.playerVisible then
        local icon=icons.Get(style.id)
        if icon.id=="original" then
            top,bottom,halfWidth=ns.ArrowPreviewBounds(size,style.rotation,double)
        else
            top,bottom,halfWidth=ns.IconPreviewBounds(icon,size,style.rotation,double)
            local _,height=preview.sample:GetSize()
            local border=ns.range.profile.width
            limit=height*.5-1-border*(icon.strokes and math.sqrt(2) or 1)
        end
    end
    local scale = math.min(1,(limit-anchor)/math.max(1,top+style.y),
        (limit+anchor)/math.max(1,bottom-style.y),112/(halfWidth+math.abs(style.x)))
    preview:ClearAllPoints()
    preview:SetPoint("CENTER",preview.sample,"CENTER",style.x*scale,anchor+style.y*scale)
    ns.Draw(preview,state,scale,style,mode,double)
    return scale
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
    ns.SyncPosition()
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
    if expiry then
        ns.Draw(trial, "off", 1, style, mode, double)
        ns.Position(trial)
        return
    end
    if not trial then
        trial = ns.CreateMarker(UIParent)
        trial:Hide()
        trial:SetFrameStrata("MEDIUM")
    end
    ns.Draw(trial, "off", 1, style, mode, double)
    if CharacterMarkerFrame then
        previousAlpha = CharacterMarkerFrame:GetAlpha()
        CharacterMarkerFrame:SetAlpha(0)
    end
    trial:Show()
    expiry = C_Timer.NewTimer(10, function()
        icons.Stop()
        ns.SyncOptions()
    end)
    ns.SyncPosition()
end

function icons.Testing() return expiry ~= nil end
