local addon, ns = ...
local range, caster = ns.range, ns.caster
local L = ns.L

local states = {
    safe=L.OPTIMAL,
    inRangeOnly=L.UNKNOWN_PROXIMITY,
    near=L.IN_RANGE, far=L.OUT_OF_RANGE,
    noReference=L.NO_REFERENCE,
    invalid=L.INVALID_TARGET, off=L.INACTIVE
}
local units = {target=L.TARGET, focus=L.FOCUS,
    bosses=L.ANY_BOSS}
for i=4,#range.units do units[range.units[i]] = L.BOSS:format(i-3) end
local function Distance(n)
    if n == 0 then return L.AUTO_MELEE end
    return L.DISTANCE:format(n)
end

local function SpellLabel(entry)
    if not entry then return L.NO_SPELL end
    return L.SPELL_RANGE:format(entry.name,entry.min,entry.max)
end

local panel, refresh, reference, status
local function Label(parent, x, y, text, font, width)
    local f = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    f:SetPoint("TOPLEFT", x, -y)
    if width then f:SetWidth(width) end
    f:SetJustifyH("LEFT")
    f:SetText(text)
    return f
end

-- Fit translated captions to the existing panel without changing marker scale.
local function FitText(font, width)
    font:SetTextScale(1)
    local measured = font:GetUnboundedStringWidth()
    if measured > width then font:SetTextScale(width / measured) end
end

local function SetLabel(button, text)
    if button.cmLabel == text then return end
    button.cmLabel = text
    button:SetText(text)
    local font = button:GetFontString()
    if font and text ~= "" then FitText(font, button:GetWidth()-12) end
end

local function Button(parent, x, y, width, title, action)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(width, 24)
    b.SetLabel = SetLabel
    b:SetLabel(title)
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

local function SetStatusLine(font, text)
    if font:GetText() == text then return end
    font:SetText(text)
    FitText(font,239)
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
        elseif range.item and p.yards == 0 then method = L.ESTIMATED_MELEE end
    end
    local description = states[state]
    if p.preset=="caster" and state=="near" then description=L.TOO_CLOSE end
    if state == "off" and CharacterMarkerDB.enabled and not ns.inCombat then
        if CharacterMarkerDB.onlyCombat then description = L.HIDDEN
        elseif p.glowOnlyCombat then description = L.GLOW_PAUSED end
    end
    SetStatusLine(reference,units[p.unit].."  ·  "..method)
    SetStatusLine(status,description)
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

    local function Check(parent, x, y, key, text, allowed, getSettings, labelWidth)
        local change = getSettings and "range" or changes[key]
        getSettings = getSettings or function() return DB(parent) end
        local box = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
        box:SetSize(25,25)
        box:SetPoint("TOPLEFT",x,-y)
        local label = box.Text or box:CreateFontString(nil,"ARTWORK","GameFontNormal")
        label:ClearAllPoints()
        label:SetPoint("LEFT",box,"RIGHT",3,0)
        label:SetText(text)
        FitText(label,labelWidth or (239-x-28))
        box:SetScript("OnClick",Action(function() getSettings()[key] = box:GetChecked() == true end,change))
        Bind(function()
            box:SetChecked(getSettings()[key])
            local on = not allowed or allowed()
            box:SetEnabled(on)
            label:SetAlpha(on and 1 or .4)
        end,parent)
    end

    local function Slider(parent, x, y, width, title, low, high, get, set, allowed)
        local label = Label(parent,x,y,title,"GameFontHighlightSmall")
        FitText(label,width-34)
        local slider = CreateFrame("Slider",nil,parent,"UISliderTemplateWithLabels")
        slider:SetPoint("TOPLEFT",x,-y-16)
        slider:SetSize(width,16)
        slider:SetMinMaxValues(low,high)
        slider:SetValueStep(1)
        slider:SetObeyStepOnDrag(true)
        slider.Low:SetText("")
        slider.High:SetText("")
        slider.Text:SetText("")
        -- A fresh slider may report the saved value (usually zero) before its
        -- thumb is positioned. Force one real change before binding the setter.
        local initial = get()
        if slider:GetValue() == initial then
            slider:SetValue(initial == low and high or low)
        end
        slider:SetValue(initial)
        slider:SetScript("OnValueChanged",function(_,v)
            if syncing then return end
            v = math.floor(v+.5)
            if v ~= get() then set(v) end
        end)
        local enabled
        local function syncSlider()
            local v = get()
            local on = not allowed or allowed()
            if slider:GetValue() ~= v then slider:SetValue(v) end
            if enabled ~= on then
                enabled = on
                slider:SetEnabled(on)
                -- Keep the saved width visible when Full arrow disables editing.
                local thumb = slider:GetThumbTexture()
                if thumb then
                    thumb:Show()
                    thumb:SetAlpha(on and 1 or .4)
                end
            end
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
            titleLabel:SetText(range.profile.preset=="caster" and L.CLOSE or title)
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
                    label=L.AUTO_DISTANCE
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
                gallery = ns.BuildGallery(root,preview,Label,Button,Slider,refresh)
            else
                gallery.reload()
            end
        end
        refresh()
    end
    local tab1 = Button(root,14,42,96,L.MARKER,function() OpenTab("marker") end)
    local tab2 = Button(root,113,42,84,L.RANGE,function() OpenTab("range") end)
    local tab3 = Button(root,200,42,87,L.ICONS,function() OpenTab("icons") end)
    local function RangeSettings() return range.profile end
    local function CombatRow(y, title, key, getSettings)
        Check(general,14,y,"enabled",title,nil,getSettings,123)
        Check(general,169,y,key,L.COMBAT_ROW,function()
            local settings = getSettings and getSettings() or CharacterMarkerDB
            return settings.enabled
        end,getSettings,91)
    end
    CombatRow(72,L.ENABLE_MARKER,"onlyCombat")
    CombatRow(99,L.ENABLE_RANGE,"glowOnlyCombat",RangeSettings)
    Check(general,14,136,"autoOffset",L.AUTO_ZOOM)
    Value(general,18,176,122,"size",L.SIZE,10,200)
    Value(general,162,176,122,"mountOffset",L.MOUNT_Y,-200,200)
    Value(general,18,226,122,"xOffset",L.HORIZONTAL,-200,200)
    Value(general,162,226,122,"yOffset",L.VERTICAL,-200,200)
    Button(general,15,279,272,L.RESET_POSITION,Action(function()
        local db = CharacterMarkerDB
        db.xOffset,db.yOffset,db.mountOffset = 0,0,0
    end,"position"))
    Check(general,14,313,"useCustomColor",L.CUSTOM_COLOR)
    Swatch(general,241,313,"customColor","useCustomColor")
    Button(general,15,341,272,L.CLASS_COLOR,Action(function()
        CharacterMarkerDB.useCustomColor = false
    end))
    Check(general,14,371,"doubleArrow",L.DOUBLE_ARROW)
    local function Double() return CharacterMarkerDB.doubleArrow end
    Check(general,14,398,"useSecondCustomColor",L.SECOND_COLOR,Double)
    Swatch(general,241,398,"secondCustomColor","useSecondCustomColor",Double)
    local resetSecond = Button(general,15,426,272,L.MATCH_COLOR,Action(function()
        local c = CharacterMarkerDB.customColor
        CharacterMarkerDB.secondCustomColor = {r=c.r,g=c.g,b=c.b}
        CharacterMarkerDB.useSecondCustomColor = false
    end))
    Bind(function() resetSecond:SetEnabled(Double()) end)
    Button(general,15,464,272,L.RESET_MARKER,Action(ns.ResetGeneral,"visibility"))

    local spec = Label(alerts,16,79,"","GameFontNormal",270)
    Label(alerts,16,105,L.RANGE_HELP,"GameFontHighlightSmall",270)
    local function PresetButton(key,x,width,title)
        local button=Button(alerts,x,155,width,title,Action(function() range.Preset(key) end,"range"))
        -- Use the same selected state as the outline and full-marker buttons.
        Bind(function() button:SetEnabled(range.profile.preset~=key) end)
    end
    PresetButton("caster",15,116,L.CASTER)
    PresetButton("proximity",132,83,L.PROXIMITY)
    PresetButton("melee",216,71,L.MELEE)
    Menu(188,L.REFERENCE,"unit",range.units,function(v) return units[v] end)
    Menu(219,L.THRESHOLD,"yards",range.distances,Distance)
    local border = Button(alerts,15,254,134,L.BORDER,Action(function() range.profile.border=true end))
    local full = Button(alerts,152,254,135,L.FULL,Action(function() range.profile.border=false end))
    Value(alerts,18,287,266,"width",L.WIDTH,1,5,function() return range.profile.border end)
    local function ColorRow(y, title, key, base)
        local text=Label(alerts,16,y+6,title)
        if key=="inRange" then Bind(function()
            text:SetText(range.profile.preset=="caster" and L.CLOSE or title)
        end) end
        Swatch(alerts,105,y,key,nil,function() return not range.profile[base] end)
        Check(alerts,155,y,base,L.NORMAL)
    end
    ColorRow(330,L.INSIDE,"inRange","baseIn")
    ColorRow(360,L.OUTSIDE,"outOfRange","baseOut")
    Button(alerts,15,392,272,L.SWAP,Action(range.Swap))
    local hint=Label(alerts,16,424,"","GameFontHighlightSmall",270)
    Bind(function()
        if range.profile.preset=="caster" then
            local limit=caster.Limit(caster.Get("damage"))
            hint:SetText(L.CASTER_HELP:format(limit))
        else
            hint:SetText(L.RANGE_HINT)
        end
    end,alerts)
    Button(alerts,15,464,272,L.RESET_RANGE,Action(range.Reset,"range"))

    -- Independent simulation. It never writes to the live range state.
    FitText(Label(root,311,15,L.PREVIEW,"GameFontNormalLarge"),124)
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
        toggle:SetLabel(preview.playerVisible and L.ICON_ONLY or L.CHARACTER)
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
    local near=Button(controls,311,260,77,L.INSIDE,Test("near"))
    local safe=Button(controls,390,260,81,L.GOOD,Test("safe"))
    Button(controls,473,260,77,L.FAR,Test("far"))
    Button(controls,311,288,239,states.noReference,Test("noReference"))
    syncDistance = Slider(controls,315,323,231,L.SIMULATION,0,100,
        function() return distance end,function(v) distance=v; sim="distance"; drawSimulation() end)
    local help=Label(controls,311,365,L.SIM_HELP,"GameFontHighlightSmall",239)
    local live=Label(controls,311,411,L.LIVE,"GameFontNormal")
    local selectors=CreateFrame("Frame",nil,controls)
    selectors:SetAllPoints(controls)
    local function SpellMenu(kind,title,y)
        FitText(Label(selectors,311,y+6,title,"GameFontHighlightSmall"),55)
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
            rootMenu:CreateRadio(L.AUTO.." · "..SpellLabel(caster.Auto(kind)),Selected,Select,0)
            for _,entry in ipairs(caster.List(kind)) do
                rootMenu:CreateRadio(SpellLabel(entry),Selected,Select,entry.id)
            end
            local id=range.profile[kind]
            if id and not caster.Get(kind) then
                rootMenu:CreateRadio(L.UNAVAILABLE,Selected,Select,id)
            end
        end)
        BindMenu(menu,selectors,kind,true)
    end
    SpellMenu("damage",L.ENEMY,363)
    SpellMenu("healing",L.ALLY,393)
    Bind(function()
        local enabled=range.profile.preset=="caster"
        help:SetShown(not enabled)
        live:SetShown(not enabled)
        near:SetLabel(enabled and L.CLOSE or L.INSIDE)
        safe:SetEnabled(enabled)
    end)
    reference = Label(controls,311,430,"","GameFontHighlightSmall")
    status = Label(controls,311,445,"","GameFontNormalSmall")

    -- Scope remains useful when the simulation and live status are hidden.
    local scope = CreateFrame("Frame",nil,general)
    scope:SetSize(239,30)
    FitText(Label(scope,0,0,L.MARKER_SCOPE,"GameFontHighlightSmall"),239)
    FitText(Label(scope,0,15,L.RANGE_SCOPE,"GameFontHighlightSmall"),239)
    local scopeY
    Bind(function()
        local y = range.profile.enabled and 466 or 268
        if scopeY == y then return end
        scopeY = y
        scope:ClearAllPoints()
        scope:SetPoint("TOPLEFT",311,-y)
    end,general)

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
        local label=p.preset=="caster" and state=="near" and L.TOO_CLOSE or states[state]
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
        spec:SetText(L.SPECIALIZATION.." · "..(range.specName or L.NO_SPEC))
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
