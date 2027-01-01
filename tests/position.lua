fresh()
local db=CharacterMarkerDB
Click("Iconos")
local candidates=tiles()
Click("Marcador")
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
Click("Activar aviso de rango")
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
