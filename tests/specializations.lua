-- Each spec starts with its own defaults. Include hybrid classes and all tanks.
Click("Rango")
CMarkerMeleeDB=nil
local classes = {
    DEATHKNIGHT={{},{250,251,252}},
    DEMONHUNTER={{1480},{577,581}},
    DRUID={{102,105},{103,104}},
    EVOKER={{1467,1468,1473},{}},
    HUNTER={{253,254},{255}},
    MAGE={{62,63,64},{}},
    MONK={{270},{268,269}},
    PALADIN={{65},{66,70}},
    PRIEST={{256,257,258},{}},
    ROGUE={{},{259,260,261}},
    SHAMAN={{262,264},{263}},
    WARLOCK={{265,266,267},{}},
    WARRIOR={{},{71,72,73}},
}
local function switch(id)
    spec=id
    emit("PLAYER_SPECIALIZATION_CHANGED","player")
    assert(s.specID==id)
end
local seen,count={},0
for token,groups in pairs(classes) do
    class=token
    for group,ids in ipairs(groups) do
        for _,id in ipairs(ids) do
            assert(not seen[id])
            seen[id],count=true,count+1
            switch(id)
            local p=s.profile
            assert(p.preset==(group==1 and "caster" or "melee"),token.." "..id)
            assert(not p.enabled and p.yards==0 and p.border and not timers[.2])
            assert(p.inRange.g==(group==1 and .46 or 1) and p.outOfRange.g==.15)
        end
    end
end
assert(count==40)
class="SHAMAN"
switch(263)
Click("Activar aviso de rango")
Click("Rango")
CheckPreset("Melee")
Click("Caster / Healer")
assert(s.profile.enabled and s.profile.yards==0 and s.item==8149)
menu["~8 yd"]()
switch(262)
Click("Activar aviso de rango")
Click("Rango")
CheckPreset("Caster / Healer")
assert(s.profile.yards==0)
Click("Proximidad")
assert(s.profile.yards==8)
menu["~15 yd"]()
switch(263)
CheckPreset("Caster / Healer")
assert(s.profile.yards==8 and s.item==33278)
emit("PLAYER_ENTERING_WORLD")
assert(s.profile.yards==8)
Click("Restablecer rango")
CheckPreset("Melee")
switch(262)
Click("Rango")
CheckPreset("Proximidad")
assert(s.profile.yards==15)
Click("Restablecer rango")
CheckPreset("Caster / Healer")
assert(not s.profile.enabled and s.profile.yards==0)
-- Preserve legacy character colors and the alert toggle when seeding a new spec.
CMarkerMeleeDB={enabled=true,inRange={r=.4,g=.2,b=.5}}
class="PRIEST"
switch(256)
assert(s.profile.preset=="caster" and s.profile.enabled and s.profile.inRange.g==.2)
