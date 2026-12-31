local _,ns = ...
local caster = {revision=0}
ns.caster = caster

-- Prefer ordinary targeted spells over utility spells with exceptional ranges.
-- Distances come from the current spellbook, never from this priority list.
local damage = {
    DEATHKNIGHT={47541,49576}, DEMONHUNTER={185123,183752},
    DRUID={5176,8921}, EVOKER={361469,362969}, HUNTER={19434,185358,75},
    MAGE={133,116,30451,44425}, MONK={117952}, PALADIN={20473,20271},
    PRIEST={585,589,8092}, ROGUE={185565,185763}, SHAMAN={188196,188389,8042},
    WARLOCK={686,29722,172}, WARRIOR={57755,355},
}
local healing = {
    DRUID={8936,774}, EVOKER={361469,364343}, MONK={116670},
    PALADIN={19750,20473,85673}, PRIEST={2061,17,2060}, SHAMAN={8004,77472,188070},
}
local lists = {damage={},healing={}}
local indexed = {damage={},healing={}}
local auto = {}
local function Add(kind,id,info)
    if indexed[kind][id] then return end
    local entry = {id=id, name=info.name, min=info.minRange or 0, max=info.maxRange}
    indexed[kind][id]=entry
    table.insert(lists[kind],entry)
end

function caster.Scan()
    caster.revision = caster.revision + 1
    for key,list in pairs(lists) do wipe(list); wipe(indexed[key]); auto[key]=nil end
    local book = C_SpellBook
    if not book.GetNumSpellBookSkillLines then return end
    local bank = Enum.SpellBookSpellBank.Player
    for i=1,book.GetNumSpellBookSkillLines() do
        local tab = book.GetSpellBookSkillLineInfo(i)
        if tab and not tab.isGuild then
            for j=tab.itemIndexOffset+1,tab.itemIndexOffset+tab.numSpellBookItems do
                local slot = book.GetSpellBookItemInfo(j,bank)
                if slot and not slot.isOffSpec and slot.itemType==Enum.SpellBookItemType.Spell then
                    local id = slot.spellID or slot.actionID
                    local info = id and C_Spell.GetSpellInfo(id)
                    if info and info.name and (info.maxRange or 0)>5 and C_Spell.SpellHasRange(id)
                        and not slot.isPassive then
                        if C_Spell.IsSpellHarmful(id) then Add("damage",id,info) end
                        if C_Spell.IsSpellHelpful(id) then Add("healing",id,info) end
                    end
                end
            end
        end
    end
    local _,class = UnitClass("player")
    for kind,list in pairs(lists) do
        table.sort(list,function(a,b) return a.name<b.name end)
        local priorities = kind=="damage" and damage or healing
        for _,id in ipairs(priorities[class] or {}) do
            if indexed[kind][id] then auto[kind]=indexed[kind][id]; break end
        end
        -- A new spec may not have any of the preferred spells yet.
        if not auto[kind] and kind=="damage" then
            for _,entry in ipairs(list) do
                if entry.min==0 and entry.max<=60 and (not auto[kind] or entry.max>auto[kind].max) then
                    auto[kind]=entry
                end
            end
        end
    end
end

function caster.Auto(kind) return auto[kind] end
function caster.List(kind) return lists[kind] end
function caster.Get(kind)
    local id = ns.melee.profile[kind]
    if id then return indexed[kind][id] end
    return auto[kind]
end

function caster.Limit(entry)
    local yards=ns.melee.profile.yards
    local warning = yards==0 and 5 or yards
    if entry then
        -- Keep a comfortable zone and round a true spell minimum up to a usable probe.
        if warning>=entry.max then warning=5 end
        for _,value in ipairs(ns.melee.distances) do
            if value>=warning and value>=entry.min and value<entry.max then return value end
        end
    end
    return warning
end

function caster.Test(entry,unit)
    if not entry then return nil end
    local ok,v=pcall(C_Spell.IsSpellInRange,entry.id,unit)
    if not ok or (issecretvalue and issecretvalue(v)) then return nil end
    if v==true or v==1 then return true end
    if v==false or v==0 then return false end
end
