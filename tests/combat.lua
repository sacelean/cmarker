-- PLAYER_REGEN_DISABLED can arrive before InCombatLockdown becomes true.
local L=ns.L
Click(combatBox(L.ENABLE_MARKER))
assert(not m.shown and not next(timers) and not next(watched))
assert(not InCombatLockdown())
emit("PLAYER_REGEN_DISABLED")
assert(m.shown and m:GetAlpha()>0,"combat-only marker missed the first combat event")
assert(timers[.5] and watched[6552])
state("near")
combat=true
Click(L.ENABLE_RANGE)
assert(m.shown and not next(watched))
state("off")
normal()
combat=false
emit("PLAYER_REGEN_ENABLED")
assert(not m.shown and not next(timers))

-- Even without an alert or a target, a trial must give way to the live marker.
target(nil)
Click(L.ICONS)
Click(L.TRIAL)
assert(trialTimer and m:GetAlpha()==0)
emit("PLAYER_REGEN_DISABLED")
assert(not trialTimer and m.shown and m:GetAlpha()==1 and timers[.5])
assert(not pcall(Click,L.TRIAL))
combat=true
Click(L.MARKER)
Click(L.ENABLE_MARKER)
assert(not m.shown and not next(timers))
Click(L.ENABLE_MARKER)
assert(m.shown and timers[.5])
combat=false
emit("PLAYER_REGEN_ENABLED")
assert(not m.shown and not next(timers))

-- First combat after logging in with the option already saved.
local client=newClient("esES",{onlyCombat=true})
assert(not client.CharacterMarkerFrame or not client.CharacterMarkerFrame.shown)
client.emit("PLAYER_REGEN_DISABLED")
local frame=client.CharacterMarkerFrame
assert(frame and frame.shown and frame.x and frame.y and frame.tex.cmIcon)
client.combat=true
client.emit("PLAYER_ENTERING_WORLD")
assert(frame.shown)
client.combat=false
client.emit("PLAYER_REGEN_ENABLED")
assert(not frame.shown and not next(client.timers) and not next(client.watched))
-- Reloading during a fight does not require another combat-start event.
client.combat=true
client.emit("PLAYER_LOGIN")
assert(frame.shown and client.watched[6552])
client.emit("PLAYER_LOGOUT")
assert(not next(client.timers) and not next(client.watched))

-- A priest with caster alerts should start and stop range sampling with the marker.
local priest=newClient("esES")
priest.loadTest("tests/spellbook.lua")
priest.Click(priest.ns.L.MARKER)
priest.Click(priest.combatBox(priest.ns.L.ENABLE_MARKER))
assert(not priest.m.shown and not next(priest.timers))
priest.emit("PLAYER_REGEN_DISABLED")
assert(priest.m.shown and priest.timers[.2])
priest.state("near")
priest.emit("PLAYER_REGEN_ENABLED")
assert(not priest.m.shown and not next(priest.timers) and not next(priest.watched))
priest.emit("PLAYER_LOGOUT")
