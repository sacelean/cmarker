loadTest("tests/spellbook.lua")
local menus,queries,positions,lines,scans=0,0,0,0,0
local generate,place,start=methods.GenerateMenu,methods.SetPoint,methods.SetStartPoint
local item,spell,book=C_Item.IsItemInRange,C_Spell.IsSpellInRange,C_SpellBook.GetNumSpellBookSkillLines
function methods:GenerateMenu() menus=menus+1; return generate(self) end
function methods:SetPoint(...)
    if self==m then positions=positions+1 end
    return place(self,...)
end
function methods:SetStartPoint(...) lines=lines+1; return start(self,...) end
function C_Item.IsItemInRange(...) queries=queries+1; return item(...) end
function C_Spell.IsSpellInRange(...) queries=queries+1; return spell(...) end
function C_SpellBook.GetNumSpellBookSkillLines() scans=scans+1; return book() end
for _=1,120 do timers[.5]() end
assert(positions==0, "stationary camera reanchored the marker")
local function drag(low,high,first)
    for _,w in ipairs(widgets) do
        if w.kind=="Slider" and w.min==low and w.max==high then
            local saved=w.value
            for i=0,99 do w:SetValue(first+i) end
            w:SetValue(saved)
            return
        end
    end
    error("missing slider")
end
items.target=false
timers[.2]()
Click("Marcador")
menus,queries=0,0
drag(10,200,51)
drag(0,100,1)
Click("Iconos")
drag(50,150,51)
local visualQueries = queries
assert(queries==0 and menus==0 and positions==0, "visual edits triggered unrelated work")
local style={id="orbit",percent=100,rotation=35,x=0,y=0}
ns.DrawPreview(preview,"off",style,"green",true)
lines=0
ns.DrawPreview(preview,"off",style,"red",true)
assert(lines==0, "recolored strokes changed geometry")
color(1,.15,.15,preview.tex.strokes[1].edge)
style.rotation=90
ns.DrawPreview(preview,"off",style,"red",true)
assert(lines>0, "geometry cache ignored rotation")
Click("Rango")
items.target=true
timers[.2]()
assert(menus==0 and scans==0, "returning to range rebuilt unchanged menus")
menu["Cualquier jefe"]()
menu["Objetivo actual"]()
assert(scans==0, "reference change scanned the book")
print("Stationary reanchors, cosmetic range calls, redundant spellbook scans",positions,visualQueries,scans)
emit("UPDATE_SHAPESHIFT_FORM")
assert(scans==1)
panel:Hide()
SlashCmdList.CMARKER("off")
emit("SPELLS_CHANGED")
assert(scans==1 and not next(timers))
SlashCmdList.CMARKER("on")
panel:Show()
assert(scans==2, "stale or duplicate book scan on reactivation")
