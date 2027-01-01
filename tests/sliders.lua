-- Default offsets are all zero when settings open for the first time.
local client=newClient("esES",{})
local L,db=client.ns.L,client.CharacterMarkerDB
local function sliders(maximum,count)
    local list={}
    for _,w in ipairs(client.widgets) do
        if w.kind=="Slider" and w.max==maximum and client.visible(w) then
            list[#list+1]=w
        end
    end
    assert(#list==count,"wrong number of visible sliders for maximum "..maximum)
    return unpack(list)
end

local function check(slider,value)
    assert(slider:GetValue()==value)
    assert(client.visible(slider.Thumb),"missing thumb at "..value.." on "..slider.min.." to "..slider.max)
    assert(slider.Thumb.position==(value-slider.min)/(slider.max-slider.min))
end

local size,mount,x,y=sliders(200,4)
check(size,47)
for _,offset in ipairs({mount,x,y}) do check(offset,0) end
mount:SetValue(-200)
x:SetValue(200)
y:SetValue(-15)
assert(db.mountOffset==-200 and db.xOffset==200 and db.yOffset==-15)
client.Click(L.RESET_POSITION)
for _,offset in ipairs({mount,x,y}) do check(offset,0) end

-- The simulation is shared by Marker and Range. The width is read-only in full mode.
client.Click(L.RANGE)
local distance=sliders(100,1)
local width=sliders(5,1)
check(distance,4)
check(width,3)
assert(not width.enabled and width.Thumb:GetAlpha()==.4)
client.Click(L.BORDER)
assert(width.enabled and width.Thumb:GetAlpha()==1)
for v=1,5 do width:SetValue(v); check(width,v) end
distance:SetValue(100)
check(distance,100)
distance:SetValue(0)
check(distance,0)
client.Click(L.FULL)
assert(not width.enabled and width.Thumb:GetAlpha()==.4)
check(width,5)
client.Click(L.MARKER)
client.Click(L.ENABLE_RANGE)
assert(not client.visible(distance))
client.Click(L.ENABLE_RANGE)
check(distance,4)

-- Gallery sliders are created lazily. Rotation starts at its lower limit.
client.Click(L.ICONS)
local scale=sliders(150,1)
local rotation=sliders(359,1)
local dx,dy=sliders(60,2)
check(scale,100)
check(rotation,0)
check(dx,0)
check(dy,0)
dx:SetValue(-60)
dy:SetValue(60)
client.Click(L.CENTER)
check(dx,0)
check(dy,0)
client.Click(L.ROTATE)
check(rotation,90)
client.Click(L.ORIGINAL)
check(rotation,0)
client.Click(L.MARKER)
client.panel:Hide()
client.panel:Show()
for _,offset in ipairs({mount,x,y}) do check(offset,0) end
assert(not db.iconStyle and db.size==47 and client.s.profile.width==5)
client.emit("PLAYER_LOGOUT")
