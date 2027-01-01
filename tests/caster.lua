loadTest("tests/spellbook.lua")
state("near")
checkOutline(m.tex,1,.46,.04)
items.target=false
timers[.2]()
state("safe")
checkOutline(m.tex,.15,1,.25)
Click("Óptima")
checkOutline(preview.tex,.15,1,.25)
Click("Flecha completa")
color(.15,1,.25)
color(.15,1,.25,preview.tex)
noOutline(m.tex)
noOutline(preview.tex)
target(nil)
state("noReference")
color(1,1,1)
Click("Sin referencia")
color(1,1,1,preview.tex)
target("enemy")
Click("Solo borde")
checkOutline(m.tex,.15,1,.25)
noOutline(preview.tex)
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
noOutline(m.tex)
target("ally")
state("far")
assert(s.reference.id==2061)
spells[2061]=true
timers[.2]()
state("safe")
checkOutline(m.tex,.15,1,.25)
items.target,spells[589]=false,false
target("enemy")
menu["Dolor (0–30 yd)"]()
state("far")
assert(s.reference.id==589)
for _,w in ipairs(widgets) do
    if w.kind=="Slider" and w.max==100 then
        w:SetValue(5); checkOutline(preview.tex,1,.46,.04)
        w:SetValue(6); checkOutline(preview.tex,.15,1,.25)
        w:SetValue(30); checkOutline(preview.tex,.15,1,.25)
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
checkOutline(m.tex,.15,1,.25)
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
noOutline(m.tex)
assert(not timers[.2])
spec=256
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(s.profile.preset=="caster" and s.profile.yards==0)
CheckPreset("Caster / Healer")
spec=257
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(s.profile.preset=="caster" and s.profile.yards==15)
CheckPreset("Caster / Healer")
-- Upgrading old profiles must label them without changing distance or colors.
local profile=s.profile
local colorBefore=profile.inRange
profile.preset,profile.caster=nil,true
emit("PLAYER_LOGIN")
CheckPreset("Caster / Healer")
assert(profile.caster==nil and profile.inRange==colorBefore and profile.yards==15)
spec=256
local legacy=CMarkerMeleeDB.specs[spec]
legacy.preset,legacy.yards=nil,20
local savedColor=legacy.outOfRange
emit("PLAYER_SPECIALIZATION_CHANGED","player")
CheckPreset("Proximidad")
assert(legacy.outOfRange==savedColor and legacy.yards==20 and not legacy.enabled)
Click("Activar aviso de rango")
Click("Rango")
Click("Restablecer rango")
CheckPreset("Caster / Healer")
-- Discipline priest, current training dummy, automatic melee and full marker.
assert(not combat and s.profile.combatOnly==nil)
Click("Activar aviso de rango")
Click("Rango")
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
Click("Marcador")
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
Click("Rango")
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
