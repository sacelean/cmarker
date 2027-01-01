-- Exercise the visible controls, including transitions that close the Range tab.
local function control(name)
    local found
    for _,w in ipairs(widgets) do
        if w.title==name or (w.Text and w.Text.title==name) then
            assert(not found,"duplicate control "..name)
            found=w
        end
    end
    assert(found,name)
    return found
end
local alert="Activar aviso de rango"
local marker=control("Activar marcador")
local toggle=control(alert)
local tab=control("Rango")
local simulation=control("Sin referencia")
assert(marker.parent==toggle.parent and visible(toggle))
assert(toggle.checked and marker.checked and tab.enabled)
color(.2,.9,.3,preview.tex)
Click("Fuera")
color(1,.1,.1,preview.tex)
Click(alert)
assert(not tab.enabled and not visible(simulation) and not toggle.checked)
assert(m.shown and marker.checked and not next(watched) and not timers[.2])
normal()
color(.1,.2,.3,preview.tex)
color(.1,.2,.3,preview.tex2)
noOutline(preview.tex)
noOutline(preview.tex2)
Click("Iconos")
for _,name in ipairs({"Dorado","Verde","Rojo"}) do assert(not control(name).enabled) end
noOutline(preview.tex)
Click("Marcador")
Click(alert)
assert(tab.enabled and visible(simulation) and watched[6552])
color(.2,.9,.3,preview.tex)
Click("Rango")
Click("Solo borde")
Click("Marcador")
Click(alert)
noOutline(preview.tex)
noOutline(preview.tex2)
assert(s.profile.border)
Click(alert)
checkOutline(preview.tex,.2,.9,.3)
checkOutline(preview.tex2,.2,.9,.3)
Click("Rango")
Click("Restablecer rango")
assert(visible(toggle) and not toggle.checked and not tab.enabled)
noOutline(preview.tex)
-- A disabled spec must stop an active colored trial and clear its preview.
Click(alert)
Click("Iconos")
Click("Verde")
Click("Probar en personaje · 10 s")
assert(trialTimer)
CMarkerMeleeDB.enabled=nil
spec=72
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(not tab.enabled and not trialTimer and not control("Verde").enabled)
noOutline(preview.tex)
Click("Marcador")
assert(not toggle.checked and marker.checked)
spec=71
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(toggle.checked and tab.enabled)
Click("Rango")
spec=72
emit("PLAYER_SPECIALIZATION_CHANGED","player")
assert(visible(toggle) and not toggle.checked and not tab.enabled)
noOutline(preview.tex)
