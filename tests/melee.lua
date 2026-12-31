-- Lua 5.1, from the checkout root: lua tests/melee.lua
local frames, widgets, timers, menu, panel = {}, {}, {}, {}, nil
local function noop() end
local function emit(event,...)
    for _,f in ipairs(frames) do
        if f.events[event] then f.OnEvent(f,event,...) end
    end
end
function wipe(t) for k in pairs(t) do t[k]=nil end end
local methods = {}
for _,k in ipairs({"SetFrameStrata","SetFrameLevel","EnableMouse","SetAllPoints","SetAtlas",
    "SetDesaturated","SetRotation","ClearAllPoints","SetWidth","SetAlpha","SetColorTexture",
    "SetScale","SetValueStep","SetObeyStepOnDrag","SetJustifyH","SetScrollMode"}) do methods[k]=noop end
function methods:GetFrameLevel() return 2 end
function methods:SetUnit(unit) self.unit=unit end
function methods:SetPortraitZoom(n) self.zoom=n end
function methods:SetFacing(angle) self.facing=angle end
function methods:SetAlpha(v) self.alpha=v end
function methods:GetAlpha() return self.alpha or 1 end
function methods:SetRotation(v) self.angle=v end
function methods:SetTexture(v) self.path=v; self.atlas=nil end
function methods:SetAtlas(v) self.atlas=v; self.path=nil end
function methods:SetTexCoord(...) self.coords={...} end
function methods:GetAtlas() return self.atlas end
function methods:GetTexture() return self.path end
function methods:GetRotation() return self.angle end
function methods:CreateMaskTexture() return CreateFrame("MaskTexture",nil,self) end
function methods:AddMaskTexture(mask)
    assert(mask.kind=="MaskTexture" and self.parent==mask.parent and not self.mask)
    self.mask=mask
end
function methods:SetColorTexture(r,g,b,a)
    self.solid=true
    self.rgb={r,g,b}
    self.opacity=a
end
function methods:RegisterEvent(e) self.events[e]=true end
methods.RegisterUnitEvent = methods.RegisterEvent
function methods:UnregisterEvent(e) self.events[e]=nil end
function methods:UnregisterAllEvents() wipe(self.events) end
function methods:SetScript(k,fn) self[k]=fn end
function methods:Show() self.shown=true; if self.OnShow then self:OnShow() end end
function methods:Hide() self.shown=false end
function methods:SetShown(v) self.shown=v end
function methods:IsShown() return self.shown end
methods.IsVisible = methods.IsShown
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:GetSize() return self.w or 566,self.h or 506 end
function methods:SetPoint(point,a,b,x,y)
    if type(a)=="number" then self.x=a; self.y=-b else self.x=x;self.y=y end
end
function methods:GetPoint() return "CENTER",UIParent,"CENTER",self.x,self.y end
function methods:SetVertexColor(r,g,b) self.rgb={r,g,b} end
function methods:SetEnabled(v) self.enabled=v end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetText(v) self.title=v end
function methods:SetValue(v) self.value=v; if self.OnValueChanged then self:OnValueChanged(v) end end
function methods:SetMinMaxValues(a,b) self.min,self.max=a,b end
function methods:SetupMenu(fn) self.populate=fn end
function methods:GenerateMenu() self.populate(self,self) end
function methods:CreateRadio(text,selected,select,v)
    menu[text]=function() select(v); assert(selected(v)) end
end
function CreateFrame(kind,name,parent)
    local f=setmetatable({kind=kind,parent=parent,events={},enabled=true},{__index=methods})
    frames[#frames+1]=f
    if kind=="Slider" then f.Low,f.High,f.Text=CreateFrame(),CreateFrame(),CreateFrame() end
    if kind=="CheckButton" then f.Text=CreateFrame() end
    if kind=="Button" or kind=="CheckButton" or kind=="Slider" then widgets[#widgets+1]=f end
    return f
end
function methods:CreateLine(_,layer)
    local line=CreateFrame("Line",nil,self)
    line.layer=layer
    return line
end
function methods:SetThickness(n) assert(n>0); self.thickness=n end
function methods:SetStartPoint(anchor,tex,x,y)
    assert(anchor=="CENTER" and tex.parent==self.parent)
    self.anchor,self.x1,self.y1=tex,x,y
end
function methods:SetEndPoint(anchor,tex,x,y)
    assert(anchor=="CENTER" and tex==self.anchor)
    self.x2,self.y2=x,y
end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:CreateFontString() return CreateFrame("Font",nil,self) end
local function Click(name)
    for _,w in ipairs(widgets) do
        if w.title==name or (w.Text and w.Text.title==name) then
            assert(w.enabled,name)
            if w.kind=="CheckButton" then w.checked=not w.checked end
            w:OnClick()
            return
        end
    end
    error(name)
end
-- A selected preset uses the same native disabled look as the outline selector.
local function CheckPreset(title)
    local count,selected=0,0
    for _,button in ipairs(widgets) do
        if button.kind=="Button" and button.y==155 and
            (button.title=="Caster / Healer" or button.title=="Proximidad" or button.title=="Melee") then
            assert(button.enabled==(button.title~=title))
            if not button.enabled then selected=selected+1 end
            for _,f in ipairs(frames) do
                assert(f.parent~=button or f.kind~="Texture","unexpected custom preset overlay")
            end
            count=count+1
        end
    end
    assert(count==3 and selected==1)
end
local class, spec, combat = "WARRIOR",71,false
local units={target="enemy"}
local items, watched, known, spells = {},{},{[6552]=0},{[6552]=true}
local calls, secret=0,{}
function issecretvalue(v) return v==secret end
function UnitClass() return "",class end
function UnitExists(u) return units[u]~=nil end
function UnitCanAttack(_,u) return units[u]~="ally" end
function UnitCanAssist(_,u) return units[u]=="ally" end
function UnitIsDeadOrGhost(u) return units[u]=="dead" end
local mounted,zoom = false,20
function IsMounted() return mounted end
function GetCameraZoom() return zoom end
function InCombatLockdown() return combat end
function GetLocale() return "esES" end
C_SpecializationInfo = {GetSpecialization=function() return 1 end,
    GetSpecializationInfo=function() return spec,tostring(spec) end}
C_SpellBook={IsSpellKnown=function(id) return known[id]~=nil end}
C_Spell={
    GetSpellInfo=function(id) return {maxRange=known[id]} end,
    GetSpellName=tostring,
    IsSpellInRange=function(id,u) calls=calls+1; return spells[id] end,
    EnableSpellRangeCheck=function(id,on)
        assert((not watched[id])==on)
        watched[id]=on or nil
    end,
}
C_Item={RequestLoadItemDataByID=noop,IsItemInRange=function(id,u)
    calls=calls+1
    assert(units[u]=="enemy")
    if items[u]=="blocked" then error("restricted") end
    return items[u]
end}
C_Timer={NewTicker=function(period,fn)
    assert(not timers[period],"duplicate timer")
    timers[period]=fn
    return {Cancel=function() timers[period]=nil end}
end}
local version
for line in io.lines("source/Cmarker.toc") do version=version or line:match("^## Version: (.+)") end
C_AddOns={GetAddOnMetadata=function() return version end}
C_Texture={GetAtlasInfo=function(name)
    if name=="CovenantSanctum-Renown-DoubleArrow" then return nil end
    return {width=32,height=32}
end}
local trialTimer
function C_Timer.NewTimer(duration,fn)
    assert(duration==10 and not trialTimer)
    trialTimer=fn
    return {Cancel=function() trialTimer=nil end}
end
SlashCmdList={}
Settings={RegisterCanvasLayoutCategory=function(p) panel=p end,RegisterAddOnCategory=noop}
ColorPickerFrame={SetupColorPickerAndShow=function(self,info) self.info=info end,
    GetColorRGB=function() return .6,.5,.8 end}
local ns={}
for line in io.lines("source/Cmarker.toc") do
    if line:match("%.lua$") then assert(loadfile("source/"..line))("Cmarker",ns) end
end
CharacterMarkerDB={useCustomColor=true,customColor={r=.1,g=.2,b=.3},doubleArrow=true,
    xOffset=7,yOffset=-3,mountOffset=15,size=51}
CMarkerMeleeDB={enabled=true,inRange={r=.2,g=.9,b=.3},outOfRange={r=1,g=.1,b=.1}}
emit("ADDON_LOADED","Cmarker")
emit("PLAYER_LOGIN")
local m,s=CharacterMarkerFrame,ns.melee
local function color(r,g,b,t)
    local v=(t or m.tex).rgb
    assert(v[1]==r and v[2]==g and v[3]==b,table.concat(v,","))
end
local function normal() color(.1,.2,.3) end
local function state(v) assert(s.state==v,s.state.." ~= "..v) end
local function target(v) units.target=v;emit("PLAYER_TARGET_CHANGED") end
assert(watched[6552] and not timers[.2])
state("near")
color(.2,.9,.3)
assert(m.x==7 and CharacterMarkerDB.mountOffset==15 and m.h==51)
panel:Show()
Click("Rango")
CheckPreset("Melee")
emit("SPELL_RANGE_CHECK_UPDATE",12,false,true)
state("near")
emit("SPELL_RANGE_CHECK_UPDATE",6552,false,true)
color(1,.1,.1)
emit("SPELL_RANGE_CHECK_UPDATE",6552,true,false)
normal()
emit("SPELL_RANGE_CHECK_UPDATE",6552,secret,true)
state("noReference")
normal()
-- An unchecked event must allow a different known attack to answer.
known[1464],spells[1464]=5,false
emit("SPELLS_CHANGED")
emit("SPELL_RANGE_CHECK_UPDATE",6552,secret,true)
state("noReference")
assert(watched[6552])
spells[6552]=nil
emit("SPELL_RANGE_CHECK_UPDATE",6552,false,false)
state("far")
assert(watched[1464] and not watched[6552])
emit("SPELLS_CHANGED")
assert(watched[1464] and not watched[6552])
state("far")
known[1464]=30
emit("SPELLS_CHANGED")
state("noReference")
spells[6552]=true
target("ally")
state("invalid")
target("dead")
normal()
target(nil)
state("noReference")
normal()
Click("Solo borde")
local rim=m.tex.rim[1]
color(1,.8,0,rim)
assert(rim.shown and m.tex2.rim[1].shown)
local function checkOutline(tex,r,g,b)
    assert(#tex.rim==8)
    for _,edge in ipairs(tex.rim) do
        assert(edge.shown and edge.solid and edge.opacity==1)
        assert(not edge.atlas and not edge.path, "artwork must never darken the solid outline")
        assert(edge.mask and edge.mask.atlas==tex.atlas and edge.mask.path==tex.path)
        assert(edge.mask.angle==tex.angle and edge.angle==tex.angle)
        color(r,g,b,edge)
    end
end
checkOutline(m.tex,1,.8,0)
checkOutline(m.tex2,1,.8,0)
local preview
for _,f in ipairs(frames) do
    if f.tex and f~=m then preview=f end
end
assert(preview)
Click("Dentro")
checkOutline(preview.tex,.2,.9,.3)
checkOutline(preview.tex2,.2,.9,.3)
Click("Fuera")
checkOutline(preview.tex,1,.1,.1)
local neutralButtons=0
for _,w in ipairs(widgets) do
    assert(w.title~="Sin datos" and w.title~="Sin objetivo")
    if w.title=="Sin referencia" then
        neutralButtons=neutralButtons+1
        assert(w.w==239)
    end
end
assert(neutralButtons==1)
Click("Sin referencia")
checkOutline(preview.tex,1,.8,0)
for _,w in ipairs(widgets) do
    if w.kind=="Slider" and w.max==100 then
        w:SetValue(1)
        color(.2,.9,.3,preview.tex.rim[1])
        w:SetValue(45)
        color(1,.1,.1,preview.tex.rim[1])
    end
end
state("noReference")
color(1,.8,0,rim)
target("enemy")
state("near")
normal()
color(.2,.9,.3,rim)
emit("SPELL_RANGE_CHECK_UPDATE",6552,secret,true)
state("noReference")
checkOutline(m.tex,1,.8,0)
checkOutline(m.tex2,1,.8,0)
emit("SPELL_RANGE_CHECK_UPDATE",6552,true,true)
state("near")
Click("Habitual")
assert(not rim.shown)
Click("Habitual")
Click("Intercambiar colores")
color(1,.1,.1,rim)
Click("Marcador")
Click("Segundo color independiente")
Click("Rango")
Click("Flecha completa")
color(1,.1,.1)
color(1,1,1,m.tex2)
assert(not rim.shown)
local old=s.profile
spec=72
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(old~=s.profile and old.inRange~=s.profile.inRange)
color(.2,.9,.3)
Click("Restablecer rango")
state("off")
assert(not next(watched))
assert(CharacterMarkerDB.size==51 and not s.profile.enabled)
local before=calls
target("enemy")
assert(calls==before)
spec=71
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(s.profile==old)
color(1,.1,.1)

-- Fresh installation with a caster and independent encounter references.
CMarkerMeleeDB=nil
class,spec="PRIEST",257
emit("PLAYER_LOGIN")
state("off")
assert(s.profile.border and not s.profile.enabled)
Click("Proximidad")
CheckPreset("Proximidad")
state("noReference")
assert(timers[.2] and s.item==33278)
items.target=true
timers[.2]()
state("near")
normal()
color(1,.15,.15,rim)
for _,w in ipairs(widgets) do
    if w.kind=="Slider" and w.max==5 then w:SetValue(5) end
    if w.kind=="Button" and w.x==105 and w.y==330 then w:OnClick() end
end
assert(s.profile.width==5 and math.abs(rim.x-5/math.sqrt(2)) < .001)
ColorPickerFrame.info.swatchFunc()
color(.6,.5,.8,rim)
ColorPickerFrame.info.cancelFunc()
color(1,.15,.15,rim)
items.target=false
timers[.2]()
state("far")
for _,bad in ipairs({"blocked",secret}) do
    items.target=bad
    timers[.2]()
    state("noReference")
    checkOutline(m.tex,1,.8,0)
    normal()
    assert(timers[.2])
end
-- Losing the target stops the timer even when the displayed state is unchanged.
target(nil)
state("noReference")
assert(not timers[.2])
checkOutline(m.tex,1,.8,0)
target("enemy")
assert(timers[.2])
items.target=true
timers[.2]()
state("near")
target("ally")
assert(not timers[.2])
menu["Cualquier jefe"]()
state("noReference")
units.boss1,units.boss2="enemy","enemy"
items.boss1,items.boss2=false,true
emit("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
state("near")
items.boss2=nil
timers[.2]()
state("noReference")
items.boss2=false
timers[.2]()
state("far")
menu["Jefe 1"]()
items.boss1=true
timers[.2]()
state("near")
menu["Foco"]()
state("noReference")
units.focus,items.focus="enemy",false
emit("PLAYER_FOCUS_CHANGED")
state("far")
for _,n in ipairs({5,8,10,15,20,25,30,40}) do
    menu["~"..n.." yd"]()
    assert(s.item and s.profile.yards==n)
end
menu["Melee automático"]()
assert(s.item==168948)
CheckPreset("Proximidad")
emit("PLAYER_LOGIN")
CheckPreset("Proximidad")
assert(s.profile.yards==0 and s.profile.width==5)
-- A legacy combat-only range preference cannot suppress a visible marker.
s.profile.combatOnly=true
local savedIn,savedOut=s.profile.inRange,s.profile.outOfRange
emit("PLAYER_LOGIN")
assert(not combat and m.shown and timers[.2])
state("far")
assert(s.profile.inRange==savedIn and s.profile.outOfRange==savedOut)
for _,w in ipairs(widgets) do
    assert(not w.Text or w.Text.title~="Avisar solo en combate")
end
local testRim=preview.tex.rim[1]
for _,w in ipairs(widgets) do
    if w.kind=="Slider" and w.max==5 then
        for width=1,5 do
            w:SetValue(width)
            Click("Sin referencia")
            assert(preview.tex.rim[1]==testRim)
            -- The double arrow is scaled to stay inside the preview after lowering it.
            local scale=preview.h/CharacterMarkerDB.size
            assert(math.abs(scale-17/(.375*CharacterMarkerDB.size))<.001)
            assert(math.abs(testRim.x-width*scale/math.sqrt(2)) < .001)
            checkOutline(preview.tex,1,.8,0)
        end
    end
end
Click("Dentro")
checkOutline(preview.tex,1,.15,.15)
Click("Fuera")
checkOutline(preview.tex,.15,1,.25)
Click("Sin referencia")
checkOutline(preview.tex,1,.8,0)
checkOutline(m.tex,.15,1,.25)
assert(timers[.2] and m.shown)
combat=true
emit("PLAYER_REGEN_DISABLED")
state("far")
combat=false
emit("PLAYER_REGEN_ENABLED")
state("far")
assert(timers[.2] and m.shown)
Click("Marcador")
Click("Mostrar solo en combate")
state("off")
assert(not m.shown and not next(timers) and not next(watched))
local hidden=false
for _,f in ipairs(frames) do
    if f.title and f.title:find("Marcador oculto fuera de combate",1,true) then hidden=true end
end
assert(hidden)
Click("Mostrar solo en combate")
state("far")
assert(m.shown and timers[.2])
Click("Rango")
local slash=SlashCmdList.CMARKER
slash("combat")
assert(not m.shown and not next(timers))
combat=true
emit("PLAYER_REGEN_DISABLED")
assert(m.shown and timers[.2])
slash("off")
assert(not next(timers))
slash("on")
assert(timers[.2])
slash("size 60")
assert(m.h==60)
slash("offset -55")
assert(CharacterMarkerDB.yOffset==-55)
slash("auto")
assert(not timers[.5])
local output,previousPrint={},print
print=function(k,v) output[k]=v end
slash("pos")
print=previousPrint
assert(output["|cFF00FFFF[CMarker]|r total offset:"]==m.y and m.y==-55)
Click("Marcador")
Click("Restablecer marcador")
assert(s.profile.unit=="focus" and s.profile.enabled)
slash("reset")
assert(not s.profile.enabled and m.h==47 and not timers[.2])
Click("Rango")
CheckPreset("Melee")
Click("Proximidad")
CheckPreset("Proximidad")
Click("Melee")
CheckPreset("Melee")
local saved=CMarkerMeleeDB
local general=CharacterMarkerDB
CMarkerMeleeDB=nil
CharacterMarkerDB=nil
emit("PLAYER_LOGIN")
assert(not s.profile.enabled and CharacterMarkerDB.enabled and CharacterMarkerDB.size==47)
assert(not timers[.2] and not next(watched))
CMarkerMeleeDB=saved
CharacterMarkerDB=general
emit("PLAYER_LOGIN")
assert(s.profile.enabled and not s.profile.border)
-- Upgrading a retired selection keeps geometry, other favorites and range profiles.
general.iconStyle={id="skull",rotation=83,percent=118}
general.iconFavorites={star=true,skull=true,pin=true}
emit("PLAYER_LOGIN")
assert(general.iconStyle.id=="original" and general.iconStyle.rotation==83 and general.iconStyle.percent==118)
assert(not general.iconFavorites.star and not general.iconFavorites.skull and general.iconFavorites.pin)
assert(m.tex.cmIcon.id=="original" and s.profile.enabled and not s.profile.border)
general.iconStyle,general.iconFavorites=nil,nil
emit("PLAYER_LOGIN")
-- Gallery preview does not edit the live settings. Include a missing atlas.
combat=false
emit("PLAYER_REGEN_ENABLED")
local function tiles()
    local t={}
    for _,w in ipairs(widgets) do
        if w.icon and w.shown then t[w.icon.id]=w end
    end
    return t
end
assert(not next(tiles()))
Click("Iconos")
local candidates=tiles()
local n=0
for id,tile in pairs(candidates) do
    n=n+1
    tile:OnClick()
    assert(preview.tex.cmIcon.id==id and m.tex.cmIcon.id=="original")
end
assert(n==17 and not candidates.double)
for _,id in ipairs({"star","circle","diamond","triangle","moon","square","cross","skull"}) do
    assert(not candidates[id] and not ns.icons.byID[id])
end
assert(ns.icons.Get("removed").id=="original")
assert(ns.icons.Get("double").id=="original")
local db=CharacterMarkerDB
local oldSize, oldPair, oldBorder = db.size, db.doubleArrow, s.profile.border
candidates.map:OnClick()
Click("Marcar favorito")
Click("Favoritos")
assert(tiles().map and not tiles().original)
Click("Todos")
Click("Girar 90°")
assert(math.abs(preview.tex.angle - math.pi/2)<.00001)
for _,w in ipairs(widgets) do
    if w.max==150 then w:SetValue(125) end
end
Click("Clase")
color(1,1,1,preview.tex)
Click("Dorado")
color(1,.8,0,preview.tex.rim[1])
Click("Verde")
color(.15,1,.25,preview.tex.rim[1])
Click("Rojo")
color(1,.15,.15,preview.tex.rim[1])
Click("Probar doble")
assert(preview.tex2.shown and preview.tex2.cmIcon.id=="map")
checkOutline(preview.tex2,1,.15,.15)
assert(preview.tex2.rim[1].mask.atlas==ns.icons.byID.map.atlas)
Click("Probar en personaje · 10 s")
assert(trialTimer and m.alpha==0 and not db.iconStyle)
trialTimer()
assert(not trialTimer and m.alpha==1)
m:SetAlpha(.7)
Click("Probar en personaje · 10 s")
Click("Detener prueba")
assert(not trialTimer and m.alpha==.7)
m:SetAlpha(1)
Click("Probar en personaje · 10 s")
combat=true
emit("PLAYER_REGEN_DISABLED")
assert(not trialTimer and m.alpha==1)
combat=false
emit("PLAYER_REGEN_ENABLED")
Click("Aplicar icono")
assert(db.iconStyle.id=="map" and db.iconStyle.percent==125 and db.iconStyle.rotation==90)
assert(m.tex.atlas==ns.icons.byID.map.atlas)
assert(db.size==oldSize and db.doubleArrow==oldPair and s.profile.border==oldBorder)
Click("Original")
assert(m.tex.cmIcon.id=="map" and preview.tex.cmIcon.id=="original")
Click("Deshacer")
assert(preview.tex.cmIcon.id=="map")
Click("Rango")
Click("Solo borde")
target(nil)
checkOutline(m.tex,1,.8,0)
assert(m.tex.rim[1].mask.atlas==ns.icons.byID.map.atlas)
color(1,.8,0,m.tex.rim[1])
Click("Iconos")
candidates.ring:OnClick()
Click("Aplicar icono")
assert(m.tex.atlas=="Artifacts-PerkRing-Final" and m.tex.rim[1].mask.atlas==m.tex.atlas)
-- Reuse lines and hide stale layers when switching shapes, filtering or reverting.
local function visibleLines(tex, count, border, scale)
    assert(tex.strokes and #tex.strokes>=count)
    for i,line in ipairs(tex.strokes) do
        assert(line.shown==(i<=count))
        if line.shown then
            assert(line.layer=="ARTWORK" and line.anchor==tex and line.opacity==1)
            assert(line.x1~=line.x2 or line.y1~=line.y2)
        end
        if border and line.shown then
            assert(line.edge.layer=="BORDER" and line.edge.shown)
            assert(math.abs(line.edge.thickness-line.thickness-2*s.profile.width*(scale or 1))<.00001)
        else
            assert(not line.edge or not line.edge.shown)
        end
    end
end
Click("Dorado")
for id,count in pairs({openSight=4,pincers=4,corners=8,tip=3,base=4,orbit=16}) do
    local tile=candidates[id]
    assert(tile.icon.strokes and ns.icons.Source(tile.icon):find("CharPosition"))
    visibleLines(tile.image,count,false)
    tile:OnClick()
    local scale=preview.h/(db.size*.82*db.iconStyle.percent/100)
    visibleLines(preview.tex,count,true,scale)
    assert(not preview.tex.rim[1].shown)
end
candidates.openSight:OnClick()
Click("Marcar favorito")
Click("Favoritos")
local compact=tiles().openSight
assert(compact.badge.shown)
visibleLines(compact.image,4,false)
Click("Todos")
visibleLines(compact.image,0,false)
Click("Probar en personaje · 10 s")
assert(trialTimer and m.alpha==0 and db.iconStyle.id=="ring")
trialTimer()
Click("Aplicar icono")
visibleLines(m.tex,4,true)
color(1,.8,0,m.tex.strokes[1].edge)
assert(math.abs(m.tex.strokes[1].x1)<.00001)
assert(m.tex.strokes[1].y1<m.tex.strokes[1].y2 and m.tex.strokes[1].y2<0)
assert(not m.tex.rim[1].shown)
local line=m.tex.strokes[1]
ns.Draw(m,"off",1,db.iconStyle,"green",true)
visibleLines(m.tex2,4,true)
color(.15,1,.25,m.tex2.strokes[1].edge)
ns.Draw(m,"off",1,db.iconStyle,"normal",false)
visibleLines(m.tex,4,false)
visibleLines(m.tex2,0,false)
assert(m.tex.strokes[1]==line)
Click("Original")
Click("Aplicar icono")
visibleLines(m.tex,0,false)
assert(m.tex.cmIcon.id=="original" and m.h==oldSize and m.w==oldSize/2)
assert(math.abs(m.tex.angle-math.rad(270)) < .00001 and db.iconFavorites.map)
Click("Marcador")
Click("Restablecer marcador")
assert(not db.iconStyle and db.iconFavorites.map)
-- Player preview and per-icon deltas are independent of the global camera offset.
local playerModel
for _,f in ipairs(frames) do if f.kind=="PlayerModel" then playerModel=f end end
assert(playerModel.shown and playerModel.unit=="player" and playerModel.zoom==0)
local oldLiveY=-1989.9531/zoom-13.3723
assert(m.y==oldLiveY and preview.y==-69 and not db.iconOffsets)
-- Keep the default arrow at 100% and leave a gap between the boots and tip.
assert(preview.h==47 and preview.y+5 < -59)
local top,bottom,halfWidth=ns.ArrowPreviewBounds(47,0,false)
assert(math.abs(top-11.75)<.001 and math.abs(bottom-top)<.001 and math.abs(halfWidth-23.5)<.001)
for _,angle in ipairs({0,45,90,135,180,270,359}) do
    for _,pair in ipairs({false,true}) do
        local style={id="original",rotation=angle,percent=150,x=0,y=0}
        local scale=ns.DrawPreview(preview,"off",style,"gold",pair)
        local _,extent=ns.ArrowPreviewBounds(47*1.5,angle,pair)
        assert(preview.y==-69 and preview.y-extent*scale>=-86.001)
    end
end
Click("Solo icono")
assert(not playerModel.shown and preview.y==0 and m.y==oldLiveY)
Click("Personaje")
assert(playerModel.shown and preview.y==-69 and m.y==oldLiveY)
Click("Rango")
assert(preview.y==-69 and m.y==oldLiveY)
Click("Iconos")
assert(preview.y==-69 and m.y==oldLiveY)
-- All gallery choices share the live marker's origin, including the chevron.
for id,tile in pairs(candidates) do
    tile:OnClick()
    assert(preview.x==0 and preview.y==-69 and m.y==oldLiveY,id)
    if id=="chevron" then assert(math.abs(preview.h-47*.82)<.001) end
end
-- Exercise the full catalog, including the atlas omitted by the gallery mock.
local doubleIcon=ns.icons.byID.double
doubleIcon.available=true
assert(#ns.icons.list==18)
for _,icon in ipairs(ns.icons.list) do
    for _,pair in ipairs({false,true}) do
        for _,angle in ipairs({0,45,90,180,270}) do
            local style={id=icon.id,rotation=angle,percent=150,x=0,y=0}
            local scale=ns.DrawPreview(preview,"off",style,"gold",pair)
            assert(preview.y==-69 and preview.x==0 and scale>0 and scale<=1,icon.id)
            assert(preview.tex.cmIcon==icon and m.y==oldLiveY)
            if icon.id~="original" then
                local _,depth=ns.IconPreviewBounds(icon,47*1.5,angle,pair)
                local margin=s.profile.width*(icon.strokes and math.sqrt(2) or 1)
                assert(preview.y-depth*scale-margin>=-92.5,icon.id)
            end
        end
    end
end
doubleIcon.available=nil
candidates.chevron:OnClick()
Click("Solo icono")
assert(preview.y==0 and m.y==oldLiveY)
Click("Personaje")
assert(preview.y==-69 and m.y==oldLiveY)
Click("Original")
assert(preview.y==-69 and m.y==oldLiveY and not db.iconOffsets)
local delta={}
for _,w in ipairs(widgets) do
    if w.kind=="Slider" and w.max==60 then delta[#delta+1]=w end
end
assert(#delta==2)
-- The temporary marker must land at the same spot as the applied one,
-- including when zoom or mount status changes during the trial.
local function activeTrial()
    for _,f in ipairs(frames) do
        if f.tex and f~=preview and f~=m and f.shown then return f end
    end
    error("no visible trial")
end
-- A preview owns zoom tracking even with a hidden live marker.
db.onlyCombat=true
ns.Apply()
assert(not m.shown and not timers[.5])
Click("Probar en personaje · 10 s")
assert(timers[.5] and not timers[.2])
zoom=6.5
timers[.5]()
assert(activeTrial().y==-1989.9531/zoom-13.3723)
mounted,db.mountOffset=true,10
emit("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(activeTrial().y==-1989.9531/zoom-13.3723+10)
trialTimer()
assert(not timers[.5])
zoom,mounted,db.mountOffset,db.onlyCombat=20,false,0,false
ns.Apply()
local liveY,previewY = m.y,preview.y
local initialY=delta[2].value
assert(initialY==0)
Click("Probar en personaje · 10 s")
assert(activeTrial().y==oldLiveY and preview.y==-69)
Click("Detener prueba")
delta[2]:SetValue(initialY+4)
assert(m.y==liveY and preview.y==previewY+4)
Click("Probar en personaje · 10 s")
assert(activeTrial().y==liveY+4)
db.mountOffset=12
for _,z in ipairs({6.5,12.5,21.5,27.5}) do
    zoom=z
    timers[.5]()
    assert(math.abs(activeTrial().y-m.y-4)<.00001)
    local withoutMount=activeTrial().y
    mounted=true
    emit("PLAYER_MOUNT_DISPLAY_CHANGED")
    assert(math.abs(activeTrial().y-withoutMount-12)<.00001)
    mounted=false
    emit("PLAYER_MOUNT_DISPLAY_CHANGED")
end
zoom,db.mountOffset=20,0
timers[.5]()
local testedY=activeTrial().y
Click("Aplicar icono")
assert(m.y==testedY and preview.y==previewY+4)
delta[2]:SetValue(initialY)
Click("Aplicar icono")
assert(m.y==liveY and preview.y==previewY)
local mx,my=m.x,m.y
candidates.pincers:OnClick()
delta[1]:SetValue(13)
delta[2]:SetValue(-6)
assert(m.x==mx and m.y==my and preview.x==13 and preview.y==-75)
Click("Probar en personaje · 10 s")
for _,f in ipairs(frames) do
    if f.tex and f~=preview and f~=m and f.shown then
        assert(f.x==mx+13 and f.y==my-6)
    end
end
Click("Aplicar icono")
assert(m.x==mx+13 and m.y==my-6 and db.xOffset==0 and db.yOffset==0)
candidates.map:OnClick()
Click("Aplicar icono")
assert(m.x==mx and m.y==my)
candidates.pincers:OnClick()
assert(preview.x==13)
Click("Centrar")
assert(preview.x==0)
Click("Deshacer")
assert(preview.tex.cmIcon.id=="map" and db.iconOffsets.pincers.x==13)

-- Spellbook fixtures use different maxima, a passive and an off-spec spell.
Enum={SpellBookSpellBank={Player=0},SpellBookItemType={Spell=1}}
local bookIDs={585,2061,589,1001,1002,1003}
local names={[585]="Castigo",[2061]="Sanación relámpago",[589]="Dolor"}
known[585],known[2061],known[589]=40,40,30
known[1001],known[1002],known[1003]=55,55,25
function C_SpellBook.GetNumSpellBookSkillLines() return 1 end
function C_SpellBook.GetSpellBookSkillLineInfo()
    return {itemIndexOffset=0,numSpellBookItems=#bookIDs}
end
function C_SpellBook.GetSpellBookItemInfo(index,bank)
    local id=bookIDs[index]
    assert(bank==0)
    return {spellID=id,isPassive=id==1001,isOffSpec=id==1002,itemType=1}
end
function C_Spell.GetSpellInfo(id)
    return {name=names[id] or tostring(id),minRange=id==1003 and 10 or 0,maxRange=known[id]}
end
function C_Spell.SpellHasRange() return true end
function C_Spell.IsSpellHelpful(id) return id==2061 end
function C_Spell.IsSpellHarmful(id) return id~=2061 end
local probesByUnit={}
function C_Spell.IsSpellInRange(id,u)
    if probesByUnit[u]~=nil then return probesByUnit[u] end
    return spells[id]
end
Click("Rango")
target("enemy")
items.target,spells[585],spells[2061]=true,true,false
Click("Caster / Healer")
CheckPreset("Caster / Healer")
assert(s.profile.caster and #ns.caster.List("damage")==3 and s.reference.id==585)
do
    local menus,queries,positions,lines,scans=0,0,0,0,0
    local generate,place,start=methods.GenerateMenu,methods.SetPoint,methods.SetStartPoint
    local item,spell,book=C_Item.IsItemInRange,C_Spell.IsSpellInRange,C_SpellBook.GetNumSpellBookSkillLines
    function methods:GenerateMenu() menus=menus+1; return generate(self) end
    function methods:SetPoint(...)
        if self==m then positions=positions+1 end
        return place(self,...)
    end
    function methods:SetStartPoint(...) lines=lines+1; return start(self,...) end
    function C_Item.IsItemInRange(...) queries=queries+1; return item(...) end
    function C_Spell.IsSpellInRange(...) queries=queries+1; return spell(...) end
    function C_SpellBook.GetNumSpellBookSkillLines() scans=scans+1; return book() end
    for _=1,120 do timers[.5]() end
    assert(positions==0, "stationary camera reanchored the marker")
    local function drag(low,high,first)
        for _,w in ipairs(widgets) do
            if w.kind=="Slider" and w.min==low and w.max==high then
                local saved=w.value
                for i=0,99 do w:SetValue(first+i) end
                w:SetValue(saved)
                return
            end
        end
        error("missing slider")
    end
    items.target=false
    timers[.2]()
    Click("Marcador")
    menus,queries=0,0
    drag(10,200,51)
    drag(0,100,1)
    Click("Iconos")
    drag(50,150,51)
    local visualQueries = queries
    assert(queries==0 and menus==0 and positions==0, "visual edits triggered unrelated work")
    local style={id="orbit",percent=100,rotation=35,x=0,y=0}
    ns.DrawPreview(preview,"off",style,"green",true)
    lines=0
    ns.DrawPreview(preview,"off",style,"red",true)
    assert(lines==0, "recolored strokes changed geometry")
    color(1,.15,.15,preview.tex.strokes[1].edge)
    style.rotation=90
    ns.DrawPreview(preview,"off",style,"red",true)
    assert(lines>0, "geometry cache ignored rotation")
    Click("Rango")
    items.target=true
    timers[.2]()
    assert(menus==0 and scans==0, "returning to range rebuilt unchanged menus")
    menu["Cualquier jefe"]()
    menu["Objetivo actual"]()
    assert(scans==0, "reference change scanned the book")
    print("Stationary reanchors, cosmetic range calls, redundant spellbook scans",positions,visualQueries,scans)
    emit("UPDATE_SHAPESHIFT_FORM")
    assert(scans==1)
    panel:Hide()
    SlashCmdList.CMARKER("off")
    emit("SPELLS_CHANGED")
    assert(scans==1 and not next(timers))
    SlashCmdList.CMARKER("on")
    panel:Show()
    assert(scans==2, "stale or duplicate book scan on reactivation")
    methods.GenerateMenu,methods.SetPoint,methods.SetStartPoint=generate,place,start
    C_Item.IsItemInRange,C_Spell.IsSpellInRange,C_SpellBook.GetNumSpellBookSkillLines=item,spell,book
end
state("near")
checkOutline(m.tex,1,.46,.04)
items.target=false
timers[.2]()
state("safe")
assert(not m.tex.rim[1].shown)
spells[585]=false
timers[.2]()
state("far")
checkOutline(m.tex,1,.15,.15)
items.target="blocked"
timers[.2]()
state("far")
spells[585]=true
timers[.2]()
state("inRangeOnly")
assert(not m.tex.rim[1].shown)
spells[585]=secret
timers[.2]()
state("noReference")
checkOutline(m.tex,1,.8,0)
target("ally")
state("far")
assert(s.reference.id==2061)
spells[2061]=true
timers[.2]()
state("safe")
items.target,spells[589]=false,false
target("enemy")
menu["Dolor (0–30 yd)"]()
state("far")
assert(s.reference.id==589)
for _,w in ipairs(widgets) do
    if w.kind=="Slider" and w.max==100 then
        w:SetValue(6); checkOutline(preview.tex,1,.46,.04)
        w:SetValue(30); assert(not preview.tex.rim[1].shown)
        w:SetValue(31); checkOutline(preview.tex,1,.15,.15)
    end
end
menu["1003 (10–25 yd)"]()
spells[1003]=false
assert(s.item==17626 and ns.caster.Limit(s.reference)==10)
timers[.2]()
state("far")
items.target="blocked"
timers[.2]()
state("noReference")
items.target=false
menu["~15 yd"]()
state("far")
menu["Auto · Castigo (0–40 yd)"]()
spells[585]=true
emit("SPELLS_CHANGED")
state("safe")
menu["Cualquier jefe"]()
items.boss1,items.boss2=false,false
probesByUnit.boss1,probesByUnit.boss2=true,false
timers[.2]()
state("safe")
items.boss2=true
timers[.2]()
state("near")
items.boss2=false
probesByUnit.boss1,probesByUnit.boss2=false,false
timers[.2]()
state("far")
target(nil)
menu["Objetivo actual"]()
state("noReference")
checkOutline(m.tex,1,.8,0)
assert(not timers[.2])
spec=256
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(not s.profile.caster)
CheckPreset("Melee")
spec=257
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(s.profile.caster and s.profile.yards==15)
CheckPreset("Caster / Healer")
-- Upgrading old profiles must label them without changing distance or colors.
local profile=s.profile
local colorBefore=profile.inRange
profile.preset=nil
emit("PLAYER_LOGIN")
CheckPreset("Caster / Healer")
assert(profile.inRange==colorBefore and profile.yards==15)
spec=256
local legacy=CMarkerMeleeDB.specs[spec]
legacy.preset,legacy.yards=nil,20
local savedColor=legacy.outOfRange
emit("PLAYER_SPECIALIZATION_CHANGED","player")
CheckPreset("Proximidad")
assert(legacy.outOfRange==savedColor and legacy.yards==20 and not legacy.enabled)
Click("Restablecer rango")
CheckPreset("Melee")
-- Discipline priest, current training dummy, automatic melee and full marker.
assert(not combat and s.profile.combatOnly==nil)
Click("Proximidad")
Click("Melee")
s.profile.combatOnly=true
-- At the edge of melee the 5-yard item can still pass. The two shorter
-- probes have independent results, including missing and restricted checks.
local previousItemCheck=C_Item.IsItemInRange
local checks={[8149]=true,[168948]=false,[194718]=true}
local sampled={}
function C_Item.IsItemInRange(id,u)
    assert(u=="target" and units[u]=="enemy")
    sampled[id]=(sampled[id] or 0)+1
    if checks[id]=="blocked" then error("restricted") end
    return checks[id]
end
target("enemy")
emit("PLAYER_LOGIN")
assert(s.specID==256 and m.shown and timers[.2])
state("far")
color(1,.15,.15)
assert(s.item==168948 and not sampled[8149] and not sampled[194718])
checks[168948]=true
timers[.2]()
state("near")
color(.15,1,.25)
checks[168948]=nil
timers[.2]()
assert(sampled[194718])
state("near")
checks[194718]=false
timers[.2]()
state("far")
checks[194718]=nil
timers[.2]()
state("noReference")
for _,bad in ipairs({"blocked",secret}) do
    checks[194718]=bad
    timers[.2]()
    state("noReference")
end
checks[194718]=true
for _,bad in ipairs({"blocked",secret}) do
    checks[168948]=bad
    timers[.2]()
    state("noReference")
end
assert(not sampled[8149])
checks[168948]=false
menu["~5 yd"]()
assert(s.item==8149 and sampled[8149])
state("near")
menu["Melee automático"]()
state("far")
combat=true
emit("PLAYER_REGEN_DISABLED")
state("far")
checks[168948]=true
timers[.2]()
state("near")
combat=false
emit("PLAYER_REGEN_ENABLED")
state("near")
C_Item.IsItemInRange=previousItemCheck
Click("Activar aviso de rango")
state("off")
assert(m.shown and not timers[.2])
target(nil)
spec=257
emit("PLAYER_SPECIALIZATION_CHANGED","player")
CheckPreset("Caster / Healer")
-- Each class takes its range from the learned spell, including changes after talents.
for token,id in pairs({DEATHKNIGHT=47541,DEMONHUNTER=185123,DRUID=5176,EVOKER=361469,
    HUNTER=19434,MAGE=133,MONK=117952,PALADIN=20271,PRIEST=585,ROGUE=185565,
    SHAMAN=188196,WARLOCK=686,WARRIOR=57755}) do
    class,bookIDs,known[id]=token,{id,1001,1002},25
    emit("SPELLS_CHANGED")
    assert(s.reference.id==id and s.reference.max==25)
    known[id]=38
    emit("SPELLS_CHANGED")
    assert(s.reference.max==38)
end
-- Per-specialization palettes survive a round trip and a reload.
s.profile.inRange={r=.13,g=.51,b=.92}
s.profile.baseOut=true
Click("Proximidad")
s.profile.outOfRange={r=.33,g=.44,b=.55}
Click("Melee")
emit("PLAYER_LOGIN")
Click("Caster / Healer")
assert(s.profile.inRange.r==.13 and s.profile.baseOut)
Click("Proximidad")
assert(s.profile.outOfRange.b==.55 and not s.profile.baseOut)
emit("PLAYER_LOGOUT")
assert(not next(timers) and not next(watched))
print("CharPosition "..version.." range and gallery tests passed")
