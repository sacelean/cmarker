fresh()
Click("Activar aviso de rango")
Click("Rango")
Click("Proximidad")
Click("Melee")
-- Gallery preview does not edit the live settings. Include a missing atlas.
combat=false
emit("PLAYER_REGEN_ENABLED")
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
noOutline(m.tex)
items.target=true
target("enemy")
checkOutline(m.tex,.15,1,.25)
assert(m.tex.rim[1].mask.atlas==ns.icons.byID.map.atlas)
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
color(.15,1,.25,m.tex.strokes[1].edge)
target(nil)
noOutline(m.tex)
visibleLines(m.tex,4,false)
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
