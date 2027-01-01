local addon, ns = ...
local range, caster = ns.range, ns.caster
local spanish = GetLocale() == "esES" or GetLocale() == "esMX"
local function L(es, en) return spanish and es or en end

local states = {
    safe=L("Distancia óptima","Optimal distance"),
    inRangeOnly=L("En alcance · cercanía desconocida","In range · proximity unknown"),
    near=L("Dentro de rango","In range"), far=L("Fuera de rango","Out of range"),
    noReference=L("Sin referencia","No reference"),
    invalid=L("Objetivo no válido","Invalid target"), off=L("Aviso inactivo","Alert inactive")
}
local units = {target=L("Objetivo actual","Current target"), focus=L("Foco","Focus"),
    bosses=L("Cualquier jefe","Any boss")}
for i=4,#range.units do units[range.units[i]] = L("Jefe ","Boss ")..(i-3) end
local function Distance(n)
    if n == 0 then return L("Melee automático","Automatic melee") end
    return "~"..n.." yd"
end

local function SpellLabel(entry)
    if not entry then return L("Sin habilidad","No spell") end
    return entry.name.." ("..entry.min.."–"..entry.max.." yd)"
end

local panel, refresh, status
local function Label(parent, x, y, text, font, width)
    local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    f:SetPoint("TOPLEFT", x, -y)
    if width then f:SetWidth(width) end
    f:SetJustifyH("LEFT")
    f:SetText(text)
    return f
end

local function Button(parent, x, y, width, title, action)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(width, 24)
    b:SetText(title)
    b:SetScript("OnClick", action)
    return b
end

local function Picker(db, key, enableKey)
    if not ColorPickerFrame and UIParentLoadAddOn then
        UIParentLoadAddOn("Blizzard_ColorPicker")
    end
    if not ColorPickerFrame then return end
    local previous, enabled = db[key], enableKey and db[enableKey]
    local function Set(color, on)
        db[key] = color
        if enableKey then db[enableKey] = on end
        ns.Apply("appearance")
    end
    ColorPickerFrame:SetupColorPickerAndShow({
        r=previous.r, g=previous.g, b=previous.b, hasOpacity=false,
        swatchFunc=function()
            local r,g,b = ColorPickerFrame:GetColorRGB()
            Set({r=r,g=g,b=b},true)
        end,
        cancelFunc=function() Set(previous,enabled) end,
    })
end

function ns.UpdateStatus()
    if not status or not panel:IsVisible() or not range.profile.enabled then return end
    local p, state = range.profile, range.state
    local method = Distance(p.yards)
    if p.preset=="caster" then
        local ref=range.reference
        if state=="off" then ref=caster.Get("damage") end
        method=SpellLabel(ref)
    elseif state ~= "off" then
        if range.spell then method = C_Spell.GetSpellName(range.spell) or method
        elseif range.item and p.yards == 0 then method = L("Melee estimado","Estimated melee") end
    end
    local description = states[state]
    if p.preset=="caster" and state=="near" then description=L("Demasiado cerca","Too close") end
    if state == "off" and p.enabled and CharacterMarkerDB.enabled
        and CharacterMarkerDB.onlyCombat and not InCombatLockdown() then
        description = L("Marcador oculto fuera de combate","Marker hidden outside combat")
    end
    status:SetText(units[p.unit].."  ·  "..method.."\n"..description)
end

local function Build()
    local root = CreateFrame("Frame", nil, panel)
    root:SetSize(566, 506)
    root:SetPoint("TOPLEFT", 0, 0)
    local function Fit()
        local w,h = panel:GetSize()
        if w > 0 and h > 0 then root:SetScale(math.min(1, w/566, h/506)) end
    end
    panel:SetScript("OnSizeChanged", Fit)
    Fit()
    local general = CreateFrame("Frame", nil, root)
    local alerts = CreateFrame("Frame", nil, root)
    general:SetAllPoints(root)
    alerts:SetAllPoints(root)
    local sync, syncing, rangeTab = {}, false, false
    local gallery, iconTab, preview
    local function Bind(fn,owner)
        sync[#sync+1] = function()
            if not owner or owner:IsShown() then fn() end
        end
    end
    local function BindMenu(menu,owner,key,spell)
        local lastValue,lastMode,lastRevision
        Bind(function()
            local p=range.profile
            if spell and p.preset~="caster" then return end
            local revision = spell and caster.revision or 0
            if lastMode~=p.preset or lastValue~=p[key] or lastRevision~=revision then
                menu:GenerateMenu()
                lastMode,lastValue,lastRevision=p.preset,p[key],revision
            end
        end,owner)
    end
    local function DB(parent) return parent == alerts and range.profile or CharacterMarkerDB end
    local changes = {
        xOffset="position", yOffset="position", mountOffset="position", autoOffset="position",
        enabled="visibility", onlyCombat="visibility",
    }
    local function Action(fn, change)
        return function() fn(); ns.Apply(change or "appearance") end
    end

    local function Check(parent, x, y, key, text, allowed, getSettings)
        local change = getSettings and "range" or changes[key]
        getSettings = getSettings or function() return DB(parent) end
        local box = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
        box:SetSize(25,25)
        box:SetPoint("TOPLEFT",x,-y)
        local label = box.Text or box:CreateFontString(nil,"ARTWORK","GameFontNormal")
        label:ClearAllPoints()
        label:SetPoint("LEFT",box,"RIGHT",3,0)
        label:SetText(text)
        box:SetScript("OnClick",Action(function() getSettings()[key] = box:GetChecked() == true end,change))
        Bind(function()
            box:SetChecked(getSettings()[key])
            local on = not allowed or allowed()
            box:SetEnabled(on)
            label:SetAlpha(on and 1 or .4)
        end,parent)
    end

    local function Slider(parent, x, y, width, title, low, high, get, set, allowed)
        local label = Label(parent,x,y,"","GameFontHighlightSmall")
        local slider = CreateFrame("Slider",nil,parent,"UISliderTemplateWithLabels")
        slider:SetPoint("TOPLEFT",x,-y-16)
        slider:SetSize(width,16)
        slider:SetMinMaxValues(low,high)
        slider:SetValueStep(1)
        slider:SetObeyStepOnDrag(true)
        slider.Low:SetText("")
        slider.High:SetText("")
        slider.Text:SetText("")
        slider:SetScript("OnValueChanged",function(_,v)
            if syncing then return end
            v = math.floor(v+.5)
            if v ~= get() then set(v) end
        end)
        local function syncSlider()
            local v = get()
            local on = not allowed or allowed()
            if slider:GetValue() ~= v then slider:SetValue(v) end
            slider:SetEnabled(on)
            label:SetText(title.."   |cffffd100"..v.."|r")
            label:SetAlpha(on and 1 or .4)
        end
        Bind(syncSlider,parent)
        return syncSlider
    end

    local drawSimulation
    local function Value(parent, x, y, width, key, title, low, high, allowed)
        local syncValue
        syncValue = Slider(parent,x,y,width,title,low,high,function() return DB(parent)[key] end,
            function(v)
                DB(parent)[key] = v
                syncValue()
                if changes[key]=="position" then
                    ns.SyncPosition()
                else
                    ns.Redraw()
                    drawSimulation()
                end
            end,allowed)
    end

    local function Swatch(parent,x,y,key,enableKey,allowed)
        local b = Button(parent,x,y,45,"",function() Picker(DB(parent),key,enableKey) end)
        b.settingKey=key
        local chip = b:CreateTexture(nil,"OVERLAY")
        chip:SetPoint("CENTER")
        chip:SetSize(29,12)
        Bind(function()
            local clr = DB(parent)[key]
            chip:SetColorTexture(clr.r,clr.g,clr.b,1)
            local on = not allowed or allowed()
            b:SetEnabled(on)
            b:SetAlpha(on and 1 or .4)
        end,parent)
    end

    local function Menu(y, title, key, values, format)
        local titleLabel=Label(alerts,16,y+7,title)
        if key=="yards" then Bind(function()
            titleLabel:SetText(range.profile.preset=="caster" and L("Cerca","Close") or title)
        end) end
        local menu = CreateFrame("DropdownButton",nil,alerts,"WowStyle1DropdownTemplate")
        menu:SetPoint("TOPLEFT",111,-y)
        menu:SetWidth(177)
        menu:SetupMenu(function(_,rootMenu)
            rootMenu:SetScrollMode(260)
            local function Selected(value) return range.profile[key] == value end
            local function Select(value)
                range.profile[key] = value
                ns.Apply("range")
            end
            for _,value in ipairs(values) do
                local label=format(value)
                if key=="yards" and range.profile.preset=="caster" and value==0 then
                    label=L("Auto · ~5 yd","Auto · ~5 yd")
                end
                rootMenu:CreateRadio(label,Selected,Select,value)
            end
        end)
        BindMenu(menu,alerts,key)
    end

    Label(root,15,12,"CharPosition  |cffaaaaaa"..C_AddOns.GetAddOnMetadata(addon,"Version").."|r","GameFontNormalLarge")
    local function OpenTab(tab)
        ns.icons.Stop()
        rangeTab,iconTab = tab=="range",tab=="icons"
        if iconTab then
            if not gallery then
                gallery = ns.BuildGallery(root,preview,Label,Button,Slider,L,refresh)
            else
                gallery.reload()
            end
        end
        refresh()
    end
    local tab1 = Button(root,14,42,96,L("Marcador","Marker"),function() OpenTab("marker") end)
    local tab2 = Button(root,113,42,84,L("Rango","Range"),function() OpenTab("range") end)
    local tab3 = Button(root,200,42,87,L("Iconos","Icons"),function() OpenTab("icons") end)
    Check(general,14,72,"enabled",L("Activar marcador","Enable marker"))
    Label(general,178,79,L("Toda la cuenta","Account-wide"),"GameFontNormalSmall")
    Check(general,14,99,"enabled",L("Activar aviso de rango","Enable range alert"),nil,
        function() return range.profile end)
    Label(general,178,106,L("Por especialización","Per specialization"),"GameFontNormalSmall")
    Check(general,14,126,"onlyCombat",L("Mostrar solo en combate","Show only in combat"))
    Check(general,14,153,"autoOffset",L("Ajustar altura según el zoom","Adjust height to zoom"))
    Value(general,18,190,122,"size",L("Tamaño","Size"),10,200)
    Value(general,162,190,122,"mountOffset",L("Montura Y","Mount Y"),-200,200)
    Value(general,18,235,122,"xOffset",L("Horizontal","Horizontal"),-200,200)
    Value(general,162,235,122,"yOffset",L("Vertical","Vertical"),-200,200)
    Button(general,15,279,272,L("Restablecer posición","Reset position"),Action(function()
        local db = CharacterMarkerDB
        db.xOffset,db.yOffset,db.mountOffset = 0,0,0
    end,"position"))
    Check(general,14,313,"useCustomColor",L("Color personalizado","Custom color"))
    Swatch(general,241,313,"customColor","useCustomColor")
    Button(general,15,341,272,L("Usar color de clase","Use class color"),Action(function()
        CharacterMarkerDB.useCustomColor = false
    end))
    Check(general,14,371,"doubleArrow",L("Doble flecha","Double arrow"))
    local function Double() return CharacterMarkerDB.doubleArrow end
    Check(general,14,398,"useSecondCustomColor",L("Segundo color independiente","Independent second color"),Double)
    Swatch(general,241,398,"secondCustomColor","useSecondCustomColor",Double)
    local resetSecond = Button(general,15,426,272,L("Igualar al color principal","Match main color"),Action(function()
        local c = CharacterMarkerDB.customColor
        CharacterMarkerDB.secondCustomColor = {r=c.r,g=c.g,b=c.b}
        CharacterMarkerDB.useSecondCustomColor = false
    end))
    Bind(function() resetSecond:SetEnabled(Double()) end)
    Button(general,15,464,272,L("Restablecer marcador","Reset marker"),Action(ns.ResetGeneral,"visibility"))

    local spec = Label(alerts,16,79,"","GameFontNormal",270)
    Label(alerts,16,105,L("El aviso funciona mientras se vea el marcador. Puedes desactivarlo en Marcador.",
        "Alerts work while the marker is visible. Turn them off in Marker."),"GameFontHighlightSmall",270)
    local function PresetButton(key,x,width,title)
        local button=Button(alerts,x,155,width,title,Action(function() range.Preset(key) end,"range"))
        -- Use the same selected state as the outline and full-marker buttons.
        Bind(function() button:SetEnabled(range.profile.preset~=key) end)
    end
    PresetButton("caster",15,116,"Caster / Healer")
    PresetButton("proximity",132,83,L("Proximidad","Proximity"))
    PresetButton("melee",216,71,"Melee")
    Menu(188,L("Referencia","Reference"),"unit",range.units,function(v) return units[v] end)
    Menu(219,L("Alcance","Range"),"yards",range.distances,Distance)
    local border = Button(alerts,15,254,134,L("Solo borde","Outline"),Action(function() range.profile.border=true end))
    local full = Button(alerts,152,254,135,L("Flecha completa","Full arrow"),Action(function() range.profile.border=false end))
    Value(alerts,18,287,266,"width",L("Grosor del borde (px)","Outline width (px)"),1,5,function() return range.profile.border end)
    local function ColorRow(y, title, key, base)
        local text=Label(alerts,16,y+6,title)
        if key=="inRange" then Bind(function()
            text:SetText(range.profile.preset=="caster" and L("Cerca","Close") or title)
        end) end
        Swatch(alerts,105,y,key,nil,function() return not range.profile[base] end)
        Check(alerts,155,y,base,L("Habitual","Normal"))
    end
    ColorRow(330,L("Dentro","In range"),"inRange","baseIn")
    ColorRow(360,L("Fuera","Out of range"),"outOfRange","baseOut")
    Button(alerts,15,392,272,L("Intercambiar colores","Swap colors"),Action(range.Swap))
    local hint=Label(alerts,16,424,"","GameFontHighlightSmall",270)
    Bind(function()
        if range.profile.preset=="caster" then
            local limit=caster.Limit(caster.Get("damage"))
            hint:SetText(L("Enemigos cerca · ~","Enemies close · ~")..limit..
                L(" yd. Verde a distancia óptima y con aliados en alcance.",
                  " yd. Green at optimal range and for allies in range."))
        else
            hint:SetText(L("Las yardas son aproximadas. Sin referencia, se mantiene el color habitual sin borde.",
                "Yards are approximate. With no reference, the marker keeps its normal color without an outline."))
        end
    end,alerts)
    Button(alerts,15,464,272,L("Restablecer rango","Reset range"),Action(range.Reset,"range"))

    -- Independent simulation. It never writes to the live range state.
    Label(root,311,15,L("Vista previa","Preview"),"GameFontNormalLarge")
    local sample = CreateFrame("Frame",nil,root)
    sample:SetPoint("TOPLEFT",311,-43)
    sample:SetSize(239,185)
    local bg = sample:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(sample)
    bg:SetColorTexture(.08,.105,.15,1)
    local model = CreateFrame("PlayerModel",nil,sample)
    model:SetPoint("TOPLEFT",0,0)
    model:SetSize(239,155)
    model:EnableMouse(false)
    preview = ns.CreateMarker(sample)
    preview.sample = sample
    preview:SetFrameLevel(model:GetFrameLevel()+1)
    local toggle = Button(root,439,8,111,"",function()
        CharacterMarkerDB.hidePreviewPlayer = not CharacterMarkerDB.hidePreviewPlayer
        refresh()
    end)
    local function LoadPlayer()
        if CharacterMarkerDB.hidePreviewPlayer then return end
        model:SetUnit("player")
        model:SetPortraitZoom(0)
        model:SetFacing(math.pi)
    end
    model:SetScript("OnShow",LoadPlayer)
    LoadPlayer()
    Bind(function()
        preview.playerVisible = not CharacterMarkerDB.hidePreviewPlayer
        model:SetShown(preview.playerVisible)
        toggle:SetText(preview.playerVisible and L("Solo icono","Icon only") or L("Personaje","Character"))
    end)
    local controls = CreateFrame("Frame",nil,root)
    controls:SetAllPoints(root)
    local caption = Label(root,311,237,"","GameFontNormal",239)
    local sim, distance = "distance", 4
    local syncDistance
    local function Limits()
        local p=range.profile
        local entry=p.preset=="caster" and caster.Get("damage")
        local close=p.yards==0 and 5 or p.yards
        if p.preset=="caster" then close=caster.Limit(entry) end
        return close,entry and entry.max or close
    end
    local function Test(state)
        return function()
            sim = state
            local limit,maximum = Limits()
            if state == "near" then distance = limit - 1 end
            if state=="safe" then distance=math.floor((limit+maximum)/2) end
            if state=="far" then distance=math.min(100,maximum+3) end
            drawSimulation()
        end
    end
    local near=Button(controls,311,260,77,L("Dentro","In range"),Test("near"))
    local safe=Button(controls,390,260,81,L("Óptima","Good"),Test("safe"))
    Button(controls,473,260,77,L("Fuera","Far"),Test("far"))
    Button(controls,311,288,239,states.noReference,Test("noReference"))
    syncDistance = Slider(controls,315,323,231,L("Simular distancia (yd)","Simulate distance (yd)"),0,100,
        function() return distance end,function(v) distance=v; sim="distance"; drawSimulation() end)
    local help=Label(controls,311,365,L("La simulación usa 5 yd para melee. En el juego se usa una habilidad cuerpo a cuerpo o, si no la hay, una estimación.",
        "The preview simulates melee at 5 yd. In game, a melee ability is used when available. Otherwise, range is estimated."),"GameFontHighlightSmall",239)
    local live=Label(controls,311,411,L("Estado en el juego","Live status"),"GameFontNormal")
    local selectors=CreateFrame("Frame",nil,controls)
    selectors:SetAllPoints(controls)
    local function SpellMenu(kind,title,y)
        Label(selectors,311,y+6,title,"GameFontHighlightSmall")
        local menu=CreateFrame("DropdownButton",nil,selectors,"WowStyle1DropdownTemplate")
        menu:SetPoint("TOPLEFT",369,-y)
        menu:SetWidth(181)
        menu:SetupMenu(function(_,rootMenu)
            rootMenu:SetScrollMode(260)
            local function Selected(id) return (range.profile[kind] or 0)==id end
            local function Select(id)
                range.profile[kind]=id~=0 and id or nil
                ns.Apply("range")
            end
            rootMenu:CreateRadio("Auto · "..SpellLabel(caster.Auto(kind)),Selected,Select,0)
            for _,entry in ipairs(caster.List(kind)) do
                rootMenu:CreateRadio(SpellLabel(entry),Selected,Select,entry.id)
            end
            local id=range.profile[kind]
            if id and not caster.Get(kind) then
                rootMenu:CreateRadio(L("No disponible","Unavailable"),Selected,Select,id)
            end
        end)
        BindMenu(menu,selectors,kind,true)
    end
    SpellMenu("damage",L("Enemigo","Enemy"),363)
    SpellMenu("healing",L("Aliado","Ally"),393)
    Bind(function()
        local enabled=range.profile.preset=="caster"
        help:SetShown(not enabled)
        live:SetShown(not enabled)
        near:SetText(enabled and L("Cerca","Close") or L("Dentro","In range"))
        safe:SetEnabled(enabled)
    end)
    status = Label(controls,311,435,"","GameFontHighlightSmall",239)
    drawSimulation = function()
        local p = range.profile
        if p.enabled and not syncing then syncDistance() end
        local state = p.enabled and sim or "off"
        if state == "distance" then
            local close,maximum=Limits()
            if distance<=close then state="near"
            elseif p.preset=="caster" and not caster.Get("damage") then state="noReference"
            elseif distance<=maximum then state="safe"
            else state="far" end
        elseif state=="safe" and p.preset~="caster" then state="near" end
        local scale = ns.DrawPreview(preview,state,ns.icons.Style(),nil,CharacterMarkerDB.doubleArrow)
        local label=p.preset=="caster" and state=="near" and L("Demasiado cerca","Too close") or states[state]
        caption:SetText(label..(scale<1 and "  ·  "..math.floor(scale*100).."%" or ""))
    end

    refresh = function()
        if syncing or not range.profile then return end
        syncing = true
        local p = range.profile
        -- Reset or a spec change can disable alerts while Range is open.
        if not p.enabled then
            rangeTab = false
            sim, distance = "distance", 4
        end
        local showRange = p.enabled and not iconTab
        general:SetShown(not rangeTab and not iconTab)
        caption:SetShown(not iconTab)
        controls:SetShown(showRange)
        selectors:SetShown(showRange and p.preset=="caster")
        if gallery then gallery.frame:SetShown(iconTab) end
        alerts:SetShown(rangeTab)
        tab1:SetEnabled(rangeTab or iconTab)
        tab3:SetEnabled(not iconTab)
        tab2:SetEnabled(p.enabled and not rangeTab)
        border:SetEnabled(not p.border)
        full:SetEnabled(p.border)
        spec:SetText(L("Especialización · ","Specialization · ")..(range.specName or L("Sin especialización","None")))
        for _, fn in ipairs(sync) do fn() end
        if iconTab then
            gallery.draw()
            syncing=false
            return
        end
        drawSimulation()
        ns.UpdateStatus()
        syncing = false
    end
end

function ns.SyncOptions()
    if refresh and panel:IsVisible() then refresh() end
end

local init = CreateFrame("Frame")
init:RegisterEvent("ADDON_LOADED")
init:SetScript("OnEvent",function(self,_,name)
    if name ~= addon then return end
    self:UnregisterEvent("ADDON_LOADED")
    panel = CreateFrame("Frame")
    panel:Hide()
    panel:SetScript("OnShow",function()
        if not refresh then Build() end
        refresh()
    end)
    local category = Settings.RegisterCanvasLayoutCategory(panel,"CharPosition")
    Settings.RegisterAddOnCategory(category)
end)
