local _,ns = ...
local icons = ns.icons

-- Create the grid only on the first visit to the gallery.
function ns.BuildGallery(root, preview, Label, Button, Slider, L, refresh)
    local page = CreateFrame("Frame",nil,root)
    page:SetAllPoints(root)
    local draft, mode, double, favoritesOnly
    local tiles = {}
    local function Reload()
        icons.Stop()
        draft = icons.Style()
        mode, double = "normal", CharacterMarkerDB.doubleArrow
    end
    Reload()

    local function Update()
        if icons.Testing() then icons.Try(draft,mode,double) end
        refresh()
    end
    local function Change(fn)
        return function() fn(); Update() end
    end

    local count = Label(page,16,82,"","GameFontNormal",165)
    local filter = Button(page,179,75,108,"",function()
        favoritesOnly = not favoritesOnly
        refresh()
    end)
    for i=1,#icons.list do
        local tile = CreateFrame("Button",nil,page)
        tile:SetSize(51,40)
        tile:SetPoint("TOPLEFT",15+((i-1)%5)*55,-105-math.floor((i-1)/5)*44)
        tile.bg = tile:CreateTexture(nil,"BACKGROUND")
        tile.bg:SetAllPoints(tile)
        tile.image = tile:CreateTexture(nil,"ARTWORK")
        tile.image:SetPoint("CENTER")
        tile.badge = tile:CreateTexture(nil,"OVERLAY")
        tile.badge:SetPoint("TOPRIGHT",-3,-3)
        tile.badge:SetSize(8,4)
        tile.badge:SetColorTexture(1,.8,0,1)
        tile:SetScript("OnClick",Change(function()
            if draft.id~=tile.icon.id then
                draft.id=tile.icon.id
                draft.x,draft.y=icons.Offset(draft.id)
            end
        end))
        tile:SetScript("OnEnter",function(self)
            self.bg:SetColorTexture(.3,.35,.42,1)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(self.icon.name)
            GameTooltip:AddLine(icons.Source(self.icon),1,1,1,true)
            GameTooltip:Show()
        end)
        tile:SetScript("OnLeave",function(self)
            GameTooltip:Hide()
            self.bg:SetColorTexture(unpack(self.bgColor))
        end)
        tiles[i]=tile
    end
    local empty = Label(page,23,145,L("Aún no tienes favoritos. Vuelve a Todos y marca un icono.",
        "No favorites yet. Switch to All and mark an icon."),"GameFontHighlight",248)
    local name = Label(page,16,288,"","GameFontNormal",272)
    local asset = Label(page,16,307,"","GameFontHighlightSmall",272)
    local favorite = Button(page,15,343,160,"",function()
        local db = CharacterMarkerDB
        db.iconFavorites = db.iconFavorites or {}
        local fav = db.iconFavorites
        fav[draft.id] = not fav[draft.id] or nil
        refresh()
    end)
    Button(page,179,343,108,L("Original","Original"),Change(function()
        draft={id="original",percent=100,rotation=0,x=0,y=0}
        favoritesOnly=false
    end))
    Slider(page,18,379,124,L("Escala (%)","Scale (%)"),50,150,
        function() return draft.percent end,function(value) draft.percent=value; Update() end)
    Slider(page,159,379,124,L("Rotación (°)","Rotation (°)"),0,359,
        function() return draft.rotation end,function(value) draft.rotation=value; Update() end)
    Slider(page,18,423,124,L("Offset X","Offset X"),-60,60,
        function() return draft.x end,function(v) draft.x=v; Update() end)
    Slider(page,159,423,124,L("Offset Y","Offset Y"),-60,60,
        function() return draft.y end,function(v) draft.y=v; Update() end)
    Button(page,15,466,91,L("Girar 90°","Rotate 90°"),Change(function()
        draft.rotation=(draft.rotation+90)%360
    end))
    Button(page,108,466,86,L("Centrar","Center"),Change(function() draft.x,draft.y=0,0 end))
    Button(page,196,466,91,L("Deshacer","Revert"),function() Reload(); refresh() end)

    local active = Label(page,311,237,"","GameFontNormal",239)
    local modes = {}
    local function Mode(key,x,y,w,text)
        modes[key] = Button(page,x,y,w,text,Change(function() mode=key end))
    end
    Mode("normal",311,262,116,L("Habitual","Normal"))
    Mode("class",431,262,119,L("Clase","Class"))
    Mode("gold",311,291,78,L("Dorado","Gold"))
    Mode("green",392,291,77,L("Verde","Green"))
    Mode("red",472,291,78,L("Rojo","Red"))
    local pair = Button(page,311,322,239,"",Change(function() double=not double end))
    Label(page,311,356,L("Aplicar guarda el ajuste X/Y de este icono. El color y el doble marcador son de prueba.",
        "Apply saves X/Y for this icon. Colors and double markers are for testing only."),"GameFontHighlightSmall",239)
    local info = Label(page,311,406,"","GameFontHighlightSmall",239)
    local trial = Button(page,311,436,239,"",function()
        if icons.Testing() then icons.Stop() else icons.Try(draft,mode,double) end
        refresh()
    end)
    local apply = Button(page,311,466,239,L("Aplicar icono","Apply icon"),function()
        icons.Stop()
        local db = CharacterMarkerDB
        db.iconOffsets = db.iconOffsets or {}
        db.iconOffsets[draft.id] = {x=draft.x,y=draft.y}
        db.iconStyle={id=draft.id,rotation=draft.rotation,percent=draft.percent}
        ns.Apply("icon")
    end)
    local selected, normal = {.51,.34,.10,1}, {.095,.135,.18,1}
    local function DrawTiles(fav)
        local shown = 0
        for _,icon in ipairs(icons.list) do
            if (not favoritesOnly or fav[icon.id]) and icons.Get(icon.id)==icon then
                shown=shown+1
                local tile=tiles[shown]
                if tile.icon~=icon then
                    tile.icon=icon
                    tile.image:SetSize(icon.id=="original" and 16 or 29,30)
                    icons.Paint(tile,tile.image,icon,0,29,nil,0,1,1,1)
                end
                tile.bgColor=icon.id==draft.id and selected or normal
                tile.bg:SetColorTexture(unpack(tile.bgColor))
                tile.badge:SetShown(fav[icon.id]==true)
                tile:Show()
            end
        end
        for i=shown+1,#tiles do tiles[i]:Hide() end
        empty:SetShown(shown==0)
        count:SetText((favoritesOnly and L("Favoritos","Favorites") or L("Disponibles","Available")).." · "..shown)
        filter:SetText(favoritesOnly and L("Todos","All") or L("Favoritos","Favorites"))
    end
    local lastID, lastFilter, lastFavorite
    local function Draw()
        local fav = CharacterMarkerDB.iconFavorites or {}
        if draft.id~=lastID or favoritesOnly~=lastFilter or fav[draft.id]~=lastFavorite then
            DrawTiles(fav)
            lastID,lastFilter,lastFavorite=draft.id,favoritesOnly,fav[draft.id]
        end
        local icon=icons.Get(draft.id)
        name:SetText(icon.name)
        asset:SetText(icons.Source(icon))
        favorite:SetText(fav[draft.id] and L("Quitar favorito","Unfavorite") or L("Marcar favorito","Favorite"))
        local alerts = ns.range.profile.enabled
        if not alerts and icons.Border(mode) then
            mode = "normal"
            icons.Stop()
        end
        for key,b in pairs(modes) do
            b:SetEnabled(key~=mode and (alerts or not icons.Border(key)))
        end
        pair:SetText(double and L("Probar uno solo","Try single marker") or L("Probar doble","Try double marker"))
        local saved=icons.Style()
        local changed=draft.id~=saved.id or draft.rotation~=saved.rotation or draft.percent~=saved.percent
            or draft.x~=saved.x or draft.y~=saved.y
        apply:SetEnabled(changed or icons.Testing())
        trial:SetEnabled(not InCombatLockdown())
        trial:SetText(icons.Testing() and L("Detener prueba","Stop test") or L("Probar en personaje · 10 s","Try on character · 10 s"))
        info:SetText(InCombatLockdown() and L("Prueba disponible fuera de combate.","Test available out of combat.")
            or L("Guardado · ","Saved · ")..icons.Get(saved.id).name)
        local size=CharacterMarkerDB.size*draft.percent/100
        local scale=ns.DrawPreview(preview,"off",draft,mode,double)
        active:SetText(icon.name.."  ·  "..math.floor(size+.5).." px"..(scale<1 and "  ("..math.floor(scale*100).."%)" or ""))
    end
    return {frame=page, draw=Draw, reload=Reload}
end
