units.boss1,units.boss2="enemy","enemy"
-- Spellbook fixtures use different maxima, a passive and an off-spec spell.
Enum={SpellBookSpellBank={Player=0},SpellBookItemType={Spell=1}}
bookIDs={585,2061,589,1001,1002,1003}
local names={[585]="Castigo",[2061]="Sanación relámpago",[589]="Dolor"}
known[585],known[2061],known[589]=40,40,30
known[1001],known[1002],known[1003]=55,55,25
function C_SpellBook.GetNumSpellBookSkillLines() return 1 end
function C_SpellBook.GetSpellBookSkillLineInfo()
    return {itemIndexOffset=0,numSpellBookItems=#bookIDs}
end
function C_SpellBook.GetSpellBookItemInfo(index,bank)
    local id=bookIDs[index]
    assert(bank==0)
    return {spellID=id,isPassive=id==1001,isOffSpec=id==1002,itemType=1}
end
function C_Spell.GetSpellInfo(id)
    return {name=names[id] or tostring(id),minRange=id==1003 and 10 or 0,maxRange=known[id]}
end
function C_Spell.SpellHasRange() return true end
function C_Spell.IsSpellHelpful(id) return id==2061 end
function C_Spell.IsSpellHarmful(id) return id~=2061 end
probesByUnit={}
function C_Spell.IsSpellInRange(id,u)
    if probesByUnit[u]~=nil then return probesByUnit[u] end
    return spells[id]
end
fresh()
target("enemy")
items.target,spells[585],spells[2061]=true,true,false
CheckPreset("Caster / Healer")
assert(not s.profile.enabled and s.profile.yards==0)
Click("Activar aviso de rango")
Click("Rango")
assert(s.item==8149 and ns.caster.Limit(s.reference)==5)
CheckPreset("Caster / Healer")
assert(s.profile.preset=="caster" and #ns.caster.List("damage")==3 and s.reference.id==585)
