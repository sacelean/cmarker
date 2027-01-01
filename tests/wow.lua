frames, widgets, timers, menu, panel = {}, {}, {}, {}, nil
function noop() end
function emit(event,...)
    for _,f in ipairs(frames) do
        if f.events[event] then f.OnEvent(f,event,...) end
    end
end
function wipe(t) for k in pairs(t) do t[k]=nil end end
methods = {}
for _,k in ipairs({"SetFrameStrata","SetFrameLevel","EnableMouse","SetAllPoints","SetAtlas",
    "SetDesaturated","SetRotation","ClearAllPoints","SetWidth","SetAlpha","SetColorTexture",
    "SetScale","SetValueStep","SetObeyStepOnDrag","SetJustifyH","SetScrollMode"}) do methods[k]=noop end
function methods:GetFrameLevel() return 2 end
function methods:SetUnit(unit) self.unit=unit end
function methods:SetPortraitZoom(n) self.zoom=n end
function methods:SetFacing(angle) self.facing=angle end
function methods:SetAlpha(v) self.alpha=v end
function methods:GetAlpha() return self.alpha or 1 end
function methods:SetRotation(v) self.angle=v end
function methods:SetTexture(v) self.path=v; self.atlas=nil end
function methods:SetAtlas(v) self.atlas=v; self.path=nil end
function methods:SetTexCoord(...) self.coords={...} end
function methods:GetAtlas() return self.atlas end
function methods:GetTexture() return self.path end
function methods:GetRotation() return self.angle end
function methods:CreateMaskTexture() return CreateFrame("MaskTexture",nil,self) end
function methods:AddMaskTexture(mask)
    assert(mask.kind=="MaskTexture" and self.parent==mask.parent and not self.mask)
    self.mask=mask
end
function methods:SetColorTexture(r,g,b,a)
    self.solid=true
    self.rgb={r,g,b}
    self.opacity=a
end
function methods:RegisterEvent(e) self.events[e]=true end
methods.RegisterUnitEvent = methods.RegisterEvent
function methods:UnregisterEvent(e) self.events[e]=nil end
function methods:UnregisterAllEvents() wipe(self.events) end
function methods:SetScript(k,fn) self[k]=fn end
function methods:Show() self.shown=true; if self.OnShow then self:OnShow() end end
function methods:Hide() self.shown=false end
function methods:SetShown(v) self.shown=v end
function methods:IsShown() return self.shown end
methods.IsVisible = methods.IsShown
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:GetWidth() return self.w end
function methods:GetFontString() return self end
function methods:SetTextScale(scale) assert(scale>0 and scale<=1); self.textScale=scale end
function methods:GetUnboundedStringWidth() return #(self.title or "")*6 end
function methods:GetSize() return self.w or 566,self.h or 506 end
function methods:SetPoint(point,a,b,x,y)
    if type(a)=="number" then self.x=a; self.y=-b else self.x=x;self.y=y end
end
function methods:GetPoint() return "CENTER",UIParent,"CENTER",self.x,self.y end
function methods:SetVertexColor(r,g,b) self.rgb={r,g,b} end
function methods:SetEnabled(v) self.enabled=v end
function methods:SetChecked(v) self.checked=v end
function methods:GetChecked() return self.checked end
function methods:SetText(v) self.title=v end
function methods:GetText() return self.title end
function methods:GetThumbTexture() return self.Thumb end
function methods:GetValue() return self.value end
function methods:SetValue(v)
    if self.value==v then return end
    self.value=v
    self.Thumb.position=(v-self.min)/(self.max-self.min)
    self.Thumb:Show()
    if self.OnValueChanged then self:OnValueChanged(v) end
end
function methods:SetMinMaxValues(a,b)
    self.min,self.max=a,b
    -- A native slider can report zero before its thumb has been positioned.
    self.value=math.max(a,math.min(0,b))
end
function methods:SetupMenu(fn) self.populate=fn end
function methods:GenerateMenu() self.populate(self,self) end
function methods:CreateRadio(text,selected,select,v)
    menu[text]=function() select(v); assert(selected(v)) end
end
function CreateFrame(kind,name,parent)
    local f=setmetatable({kind=kind,parent=parent,events={},enabled=true},{__index=methods})
    frames[#frames+1]=f
    if kind=="Slider" then
        f.Low,f.High,f.Text=CreateFrame(),CreateFrame(),CreateFrame()
        f.Thumb=f:CreateTexture()
        f.Thumb:Hide()
    end
    if kind=="CheckButton" then f.Text=CreateFrame() end
    if kind=="Button" or kind=="CheckButton" or kind=="Slider" then widgets[#widgets+1]=f end
    return f
end
function methods:CreateLine(_,layer)
    local line=CreateFrame("Line",nil,self)
    line.layer=layer
    return line
end
function methods:SetThickness(n) assert(n>0); self.thickness=n end
function methods:SetStartPoint(anchor,tex,x,y)
    assert(anchor=="CENTER" and tex.parent==self.parent)
    self.anchor,self.x1,self.y1=tex,x,y
end
function methods:SetEndPoint(anchor,tex,x,y)
    assert(anchor=="CENTER" and tex==self.anchor)
    self.x2,self.y2=x,y
end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:CreateFontString() return CreateFrame("Font",nil,self) end
function visible(w)
    while w do
        if w.shown==false then return false end
        w=w.parent
    end
    return true
end
function Click(name)
    for _,w in ipairs(widgets) do
        if visible(w) and (w==name or w.title==name or (w.Text and w.Text.title==name)) then
            assert(w.enabled,tostring(name))
            if w.kind=="CheckButton" then w.checked=not w.checked end
            w:OnClick()
            return
        end
    end
    error(tostring(name))
end

-- Identify the two identical combat captions by their associated enable switches.
function combatBox(row)
    local toggle,box
    for _,w in ipairs(widgets) do
        if w.kind=="CheckButton" and w.Text.title==row then toggle=w end
    end
    assert(toggle and visible(toggle),row)
    for _,w in ipairs(widgets) do
        if w.kind=="CheckButton" and w.parent==toggle.parent and w.y==toggle.y
            and w.Text.title==ns.L.COMBAT_ROW then
            assert(not box and w.x>toggle.x+toggle.w,row)
            box=w
        end
    end
    return assert(box,row)
end
-- A selected preset uses the same native disabled look as the outline selector.
function CheckPreset(title)
    local count,selected=0,0
    for _,button in ipairs(widgets) do
        if button.kind=="Button" and
            (button.title==ns.L.CASTER or button.title==ns.L.PROXIMITY or button.title==ns.L.MELEE) then
            assert(button.enabled==(button.title~=title))
            if not button.enabled then selected=selected+1 end
            for _,f in ipairs(frames) do
                assert(f.parent~=button or f.kind~="Texture","unexpected custom preset overlay")
            end
            count=count+1
        end
    end
    assert(count==3 and selected==1,GetLocale().." invalid preset labels")
end
class, spec, combat = "WARRIOR",71,false
units={target="enemy"}
items, watched, known, spells = {},{},{[6552]=0},{[6552]=true}
calls, secret=0,{}
function issecretvalue(v) return v==secret end
function UnitClass() return "",class end
function UnitExists(u) return units[u]~=nil end
function UnitCanAttack(_,u) return units[u]~="ally" end
function UnitCanAssist(_,u) return units[u]=="ally" end
function UnitIsDeadOrGhost(u) return units[u]=="dead" end
mounted,zoom = false,20
function IsMounted() return mounted end
function GetCameraZoom() return zoom end
function InCombatLockdown() return combat end
function GetLocale() return clientLocale or "esES" end
C_SpecializationInfo = {GetSpecialization=function() return 1 end,
    GetSpecializationInfo=function() return spec,tostring(spec) end}
C_SpellBook={IsSpellKnown=function(id) return known[id]~=nil end}
C_Spell={
    GetSpellInfo=function(id) return {maxRange=known[id]} end,
    GetSpellName=tostring,
    IsSpellInRange=function(id,u) calls=calls+1; return spells[id] end,
    EnableSpellRangeCheck=function(id,on)
        assert((not watched[id])==on)
        watched[id]=on or nil
    end,
}
C_Item={RequestLoadItemDataByID=noop,IsItemInRange=function(id,u)
    calls=calls+1
    assert(units[u]=="enemy")
    if items[u]=="blocked" then error("restricted") end
    return items[u]
end}
C_Timer={NewTicker=function(period,fn)
    assert(not timers[period],"duplicate timer")
    timers[period]=fn
    return {Cancel=function() timers[period]=nil end}
end}
local version
for line in io.lines("source/Cmarker.toc") do version=version or line:match("^## Version: (.+)") end
C_AddOns={GetAddOnMetadata=function() return version end}
C_Texture={GetAtlasInfo=function(name)
    if name=="CovenantSanctum-Renown-DoubleArrow" then return nil end
    return {width=32,height=32}
end}
trialTimer=nil
function C_Timer.NewTimer(duration,fn)
    assert(duration==10 and not trialTimer)
    trialTimer=fn
    return {Cancel=function() trialTimer=nil end}
end
SlashCmdList={}
Settings={RegisterCanvasLayoutCategory=function(p) panel=p end,RegisterAddOnCategory=noop}
ColorPickerFrame={SetupColorPickerAndShow=function(self,info) self.info=info end,
    GetColorRGB=function() return .6,.5,.8 end}
ns={}
for line in io.lines("source/Cmarker.toc") do
    if line:match("%.lua$") then loadTest("source/"..line,"Cmarker",ns) end
end
CharacterMarkerDB=loginSettings or {useCustomColor=true,customColor={r=.1,g=.2,b=.3},doubleArrow=true,
    xOffset=7,yOffset=-3,mountOffset=15,size=51}
CMarkerMeleeDB={enabled=true,inRange={r=.2,g=.9,b=.3},outOfRange={r=1,g=.1,b=.1}}
emit("ADDON_LOADED","Cmarker")
emit("PLAYER_LOGIN")
m,s=CharacterMarkerFrame,ns.range
function color(r,g,b,t)
    local v=(t or m.tex).rgb
    assert(v[1]==r and v[2]==g and v[3]==b,table.concat(v,","))
end
function normal() color(.1,.2,.3) end
function state(v) assert(s.state==v,s.state.." ~= "..v) end
function target(v) units.target=v;emit("PLAYER_TARGET_CHANGED") end
function noOutline(tex)
    for _,edge in ipairs(tex.rim or {}) do assert(not edge.shown, "unexpected outline") end
    for _,line in ipairs(tex.strokes or {}) do assert(not line.edge or not line.edge.shown) end
end
function checkOutline(tex,r,g,b)
    assert(#tex.rim==8)
    for _,edge in ipairs(tex.rim) do
        assert(edge.shown and edge.solid and edge.opacity==1)
        assert(not edge.atlas and not edge.path, "artwork must never darken the solid outline")
        assert(edge.mask and edge.mask.atlas==tex.atlas and edge.mask.path==tex.path)
        assert(edge.mask.angle==tex.angle and edge.angle==tex.angle)
        color(r,g,b,edge)
    end
end
function tiles()
    local t={}
    for _,w in ipairs(widgets) do
        if w.icon and w.shown then t[w.icon.id]=w end
    end
    return t
end
panel:Show()
preview=nil
for _,f in ipairs(frames) do
    if f.tex and f~=m then preview=f end
end
assert(preview)

-- Start from a clean account and specialization independent of other suites.
function fresh()
    CharacterMarkerDB,CMarkerMeleeDB=nil,nil
    class,spec="PRIEST",257
    emit("PLAYER_LOGIN")
end
