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

local function Stroke(line, tex, x1,y1,x2,y2, thickness, r,g,b)
    -- Extend the ends for square caps, so adjacent strokes meet after rotation.
    local dx,dy = x2-x1,y2-y1
    local cap = thickness*.5 / math.sqrt(dx*dx+dy*dy)
    line:SetStartPoint("CENTER",tex,x1-dx*cap,y1-dy*cap)
    line:SetEndPoint("CENTER",tex,x2+dx*cap,y2+dy*cap)
    line:SetThickness(thickness)
    line:SetColorTexture(r,g,b,1)
    line:Show()
end

function icons.DrawStrokes(parent,tex,strokes,rotation,size,rim,width,r,g,b)
    tex.strokes = tex.strokes or {}
    local angle = math.rad(rotation)
    local c,s = size*math.cos(angle),size*math.sin(angle)
    local thickness = math.max(1,size*.08)
    for i,p in ipairs(strokes) do
        local line = tex.strokes[i] or parent:CreateLine(nil,"ARTWORK")
        tex.strokes[i] = line
        local x1,y1 = p[1]*c-p[2]*s,p[1]*s+p[2]*c
        local x2,y2 = p[3]*c-p[4]*s,p[3]*s+p[4]*c
        Stroke(line,tex,x1,y1,x2,y2,thickness,r,g,b)
        if rim then
            line.edge = line.edge or parent:CreateLine(nil,"BORDER")
            Stroke(line.edge,tex,x1,y1,x2,y2,thickness+2*width,rim.r,rim.g,rim.b)
        elseif line.edge then
            line.edge:Hide()
        end
    end
    icons.HideStrokes(tex,#strokes+1)
end
