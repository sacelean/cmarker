Click("Rango")
Click("Solo borde")
local rim=m.tex.rim[1]
-- Fresh installation with a caster and independent encounter references.
CMarkerMeleeDB=nil
class,spec="PRIEST",257
emit("PLAYER_LOGIN")
state("off")
assert(s.profile.border and not s.profile.enabled)
Click("Activar aviso de rango")
Click("Rango")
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
    if w.kind=="Button" and w.settingKey=="inRange" then w:OnClick() end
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
    noOutline(m.tex)
    normal()
    assert(timers[.2])
end
-- Losing the target stops the timer even when the displayed state is unchanged.
target(nil)
state("noReference")
assert(not timers[.2])
noOutline(m.tex)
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
Click("Dentro")
local testRim=preview.tex.rim[1]
for _,w in ipairs(widgets) do
    if w.kind=="Slider" and w.max==5 then
        for width=1,5 do
            w:SetValue(width)
            Click("Dentro")
            assert(preview.tex.rim[1]==testRim)
            -- The double arrow is scaled to stay inside the preview after lowering it.
            local scale=preview.h/CharacterMarkerDB.size
            assert(math.abs(scale-17/(.375*CharacterMarkerDB.size))<.001)
            assert(math.abs(testRim.x-width*scale/math.sqrt(2)) < .001)
            checkOutline(preview.tex,1,.15,.15)
        end
    end
end
Click("Dentro")
checkOutline(preview.tex,1,.15,.15)
Click("Fuera")
checkOutline(preview.tex,.15,1,.25)
Click("Sin referencia")
noOutline(preview.tex)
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
Click(combatBox(ns.L.ENABLE_MARKER))
state("off")
assert(not m.shown and not next(timers) and not next(watched))
local hidden=false
for _,f in ipairs(frames) do
    if f.title and f.title:find("Marcador oculto fuera de combate",1,true) then hidden=true end
end
assert(hidden)
Click(combatBox(ns.L.ENABLE_MARKER))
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
assert(output["|cFF00FFFF[CMarker]|r "..ns.L.TOTAL_OFFSET]==m.y and m.y==-55)
Click("Marcador")
Click("Restablecer marcador")
assert(s.profile.unit=="focus" and s.profile.enabled)
slash("reset")
assert(not s.profile.enabled and m.h==47 and not timers[.2])
Click("Activar aviso de rango")
Click("Rango")
CheckPreset("Caster / Healer")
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
