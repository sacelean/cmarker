local L=ns.L
local markerBox,glowBox
for _,w in ipairs(widgets) do
    if w.kind=="CheckButton" then
        if w.Text.title==L.MARKER then markerBox=w end
        if w.Text.title==L.GLOW then glowBox=w end
    end
end
assert(markerBox and glowBox and markerBox.y==glowBox.y and markerBox.x<glowBox.x)
assert(not markerBox.checked and not glowBox.checked and glowBox.enabled)
assert(m.shown and watched[6552])
color(.2,.9,.3)

-- Only the glow is combat-only. Keep the marker and the simulator available.
Click(L.GLOW)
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
Click(L.MARKER,"CheckButton")
assert(markerBox.checked and glowBox.checked and m.shown)
combat=false
emit("PLAYER_REGEN_ENABLED")
assert(not m.shown and not next(timers) and not next(watched))
emit("PLAYER_REGEN_DISABLED")
assert(m.shown and watched[6552])
emit("PLAYER_REGEN_ENABLED")
Click(L.MARKER,"CheckButton")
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
Click(L.GLOW)
assert(watched[6552])
color(1,.1,.1)

-- Caster outlines use a ticker, which must also be stopped between pulls.
loadTest("tests/spellbook.lua")
Click(L.MARKER)
Click(L.GLOW)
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
