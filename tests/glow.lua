local L=ns.L
local markerBox,glowBox=combatBox(L.ENABLE_MARKER),combatBox(L.ENABLE_RANGE)
assert(markerBox.x==glowBox.x and markerBox.y<glowBox.y)
assert(not markerBox.checked and not glowBox.checked and glowBox.enabled)
assert(m.shown and watched[6552])
color(.2,.9,.3)

-- Disabled marker controls retain their own selection without changing the glow.
Click(markerBox)
Click(L.ENABLE_MARKER)
assert(markerBox.checked and not markerBox.enabled and glowBox.enabled)
Click(L.ENABLE_MARKER)
assert(markerBox.enabled and markerBox.checked and not m.shown)
Click(markerBox)
assert(m.shown and watched[6552])

-- Only the glow is combat-only. Keep the marker and the simulator available.
Click(glowBox)
assert(glowBox.checked and not markerBox.checked and s.profile.enabled)
state("off")
assert(m.shown and timers[.5] and not timers[.2] and not next(watched))
normal()
color(.1,.2,.3,m.tex2)
color(.2,.9,.3,preview.tex)
local paused=false
for _,f in ipairs(frames) do
    if f.title and f.title:find(L.GLOW_PAUSED,1,true) then paused=true end
end
assert(paused)
local before=calls
target(nil)
target("enemy")
emit("SPELL_RANGE_CHECK_UPDATE",6552,false,true)
assert(calls==before)
spells[6552]=false
emit("PLAYER_REGEN_DISABLED")
assert(m.shown and watched[6552])
state("far")
color(1,.1,.1)
emit("PLAYER_REGEN_ENABLED")
normal()
assert(m.shown and not next(watched))
emit("PLAYER_REGEN_DISABLED")
color(1,.1,.1)
combat=true
Click(markerBox)
assert(markerBox.checked and glowBox.checked and m.shown)
combat=false
emit("PLAYER_REGEN_ENABLED")
assert(not m.shown and not next(timers) and not next(watched))
emit("PLAYER_REGEN_DISABLED")
assert(m.shown and watched[6552])
emit("PLAYER_REGEN_ENABLED")
Click(markerBox)
assert(m.shown and glowBox.checked)
normal()
Click(L.ENABLE_RANGE)
assert(not glowBox.enabled and glowBox.checked)
emit("PLAYER_REGEN_DISABLED")
assert(m.shown and not next(watched))
emit("PLAYER_REGEN_ENABLED")
Click(L.ENABLE_RANGE)
assert(glowBox.enabled and glowBox.checked and not next(watched))
emit("PLAYER_LOGIN")
assert(glowBox.checked and not next(watched))
spec=72
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(not glowBox.checked and watched[6552])
spec=71
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(glowBox.checked and not next(watched))
Click(glowBox)
assert(watched[6552])
color(1,.1,.1)

-- Caster outlines use a ticker, which must also be stopped between pulls.
loadTest("tests/spellbook.lua")
Click(L.MARKER)
Click(glowBox)
assert(m.shown and not timers[.2])
noOutline(m.tex)
emit("PLAYER_REGEN_DISABLED")
assert(timers[.2])
checkOutline(m.tex,1,.46,.04)
items.target=false
timers[.2]()
checkOutline(m.tex,.15,1,.25)
emit("PLAYER_REGEN_ENABLED")
assert(m.shown and not timers[.2])
noOutline(m.tex)
Click(L.RANGE)
Click(L.RESET_RANGE)
assert(not glowBox.checked and not glowBox.enabled)
