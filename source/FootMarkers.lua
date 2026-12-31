local _,ns = ...
local icons = ns.icons

-- Endpoints in fractions of the marker side. The foot anchor is always (0,0).
icons.AddShape("openSight","Mira abierta","Open reticle",{
    {-.45,0,-.20,0}, {.20,0,.45,0}, {0,.45,0,.20}, {0,-.20,0,-.45},
})
icons.AddShape("pincers","Pinza lateral","Side pointers",{
    {-.42,.23,-.19,0}, {-.19,0,-.42,-.23},
    {.42,.23,.19,0}, {.19,0,.42,-.23},
})
icons.AddShape("corners","Cuatro esquinas","Four corners",{
    {-.35,.14,-.35,.35}, {-.35,.35,-.14,.35},
    {.35,.14,.35,.35}, {.35,.35,.14,.35},
    {-.35,-.14,-.35,-.35}, {-.35,-.35,-.14,-.35},
    {.35,-.14,.35,-.35}, {.35,-.35,.14,-.35},
})
icons.AddShape("tip","Punta invertida","Downward tip",{
    {-.32,.38,0,0}, {0,0,.32,.38}, {-.32,.38,.32,.38},
})
icons.AddShape("base","Base de apoyo","Footing",{
    {-.42,0,-.27,-.18}, {-.27,-.18,.27,-.18}, {.27,-.18,.42,0},
    {0,-.18,0,-.06},
})

-- Two elliptical arcs leave the sides open and suggest perspective on the floor.
local arcs = {}
for _,sign in ipairs({1,-1}) do
    for i=1,8 do
        local a,b = i*math.pi/10, (i+1)*math.pi/10
        arcs[#arcs+1] = {.46*math.cos(a), sign*.25*math.sin(a),
                         .46*math.cos(b), sign*.25*math.sin(b)}
    end
end
icons.AddShape("orbit","Órbita","Orbit",arcs)

function icons.HideStrokes(tex, first)
    if not tex.strokes then return end
    for i=first or 1,#tex.strokes do
        local line = tex.strokes[i]
        line:Hide()
        if line.edge then line.edge:Hide() end
    end
end

local function Place(line, tex, x1,y1,x2,y2, thickness)
    -- Extend the ends for square caps, so adjacent strokes meet after rotation.
    local dx,dy = x2-x1,y2-y1
    local cap = thickness*.5 / math.sqrt(dx*dx+dy*dy)
    line:SetStartPoint("CENTER",tex,x1-dx*cap,y1-dy*cap)
    line:SetEndPoint("CENTER",tex,x2+dx*cap,y2+dy*cap)
    line:SetThickness(thickness)
end

-- Cache line coordinates separately from fill, outline color and visibility.
function icons.DrawStrokes(parent,tex,strokes,rotation,size,rim,width,r,g,b)
    local lines = tex.strokes or {}
    tex.strokes = lines
    local changed = tex.shape ~= strokes or tex.shapeAngle ~= rotation or tex.shapeSize ~= size
    if changed or (rim and tex.edgeWidth ~= width) then
        local angle = math.rad(rotation)
        local c,s = size*math.cos(angle),size*math.sin(angle)
        local thickness = math.max(1,size*.08)
        for i,p in ipairs(strokes) do
            local line = lines[i] or parent:CreateLine(nil,"ARTWORK")
            lines[i] = line
            local x1,y1 = p[1]*c-p[2]*s,p[1]*s+p[2]*c
            local x2,y2 = p[3]*c-p[4]*s,p[3]*s+p[4]*c
            if changed then Place(line,tex,x1,y1,x2,y2,thickness) end
            if rim then
                line.edge = line.edge or parent:CreateLine(nil,"BORDER")
                Place(line.edge,tex,x1,y1,x2,y2,thickness+2*width)
            end
        end
        tex.shape,tex.shapeAngle,tex.shapeSize = strokes,rotation,size
        tex.edgeWidth = rim and width or nil
        icons.HideStrokes(tex,#strokes+1)
    end
    for i=1,#strokes do
        local line = lines[i]
        line:SetColorTexture(r,g,b,1)
        line:Show()
        if rim then
            line.edge:SetColorTexture(rim.r,rim.g,rim.b,1)
            line.edge:Show()
        elseif line.edge then
            line.edge:Hide()
        end
    end
end
