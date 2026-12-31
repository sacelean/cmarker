-- Only subscribe to range changes while the visible marker uses melee colors.
local _, ns = ...
local melee = {}
ns.melee = melee

-- Prefer short-range attacks or interrupts. Auto Attack is not a range probe.
local abilities = {
    DEATHKNIGHT = { 49998, 49020, 206930 },     -- Death Strike, Obliterate, Heart Strike
    DEMONHUNTER = { 162794, 203782, 263642 },   -- Chaos Strike, Shear, Fracture
    DRUID       = { 5221, 33917, 22568 },       -- Shred, Mangle, Ferocious Bite
    HUNTER      = { 187707, 186270, 259387 },   -- Muzzle, Raptor Strike, Mongoose Bite
    MONK        = { 100780, 100784, 116705 },   -- Tiger Palm, Blackout Kick, Spear Hand Strike
    PALADIN     = { 96231, 35395, 85256 },      -- Rebuke, Crusader Strike, Templar's Verdict
    ROGUE       = { 1766, 1752, 1329, 53 },     -- Kick, Sinister Strike, Mutilate, Backstab
    SHAMAN      = { 17364, 60103, 73899 },      -- Stormstrike, Lava Lash, Primal Strike
    WARRIOR     = { 6552, 1464, 23922 },        -- Pummel, Slam, Shield Slam
}

-- Nominal hostile item ranges (yd, as in LibRangeCheck-3.0). The game
-- accounts for combat reach. These are thresholds, not center distances.
local probes = {
    [5]=8149, [8]=33278, [10]=17626, [15]=30651, [20]=17757,
    [25]=13289, [30]=17202, [40]=33581,
}
melee.distances = {0, 5, 8, 10, 15, 20, 25, 30, 40}
melee.units = {"target", "focus", "bosses"}
local bosses = {}
for i=1, (MAX_BOSS_FRAMES or 5) do
    bosses[i] = "boss"..i
    table.insert(melee.units, bosses[i])
end

local function RGB(c, r, g, b)
    if type(c) == "table" and type(c.r)=="number" and type(c.g)=="number" and type(c.b)=="number" then
        r, g, b = c.r, c.g, c.b
    end
    return {r=r, g=g, b=b}
end

local function NewProfile(old)
    old = old or {}
    return {
        enabled = old.enabled == true, combatOnly = false,
        unit = "target", yards = 0, border = old.enabled == nil, width = 3,
        inRange = RGB(old.inRange, .15, 1, .25),
        outOfRange = RGB(old.outOfRange, 1, .15, .15),
        baseIn = false, baseOut = false,
    }
end

function melee.Initialize()
    if type(CMarkerMeleeDB) ~= "table" then CMarkerMeleeDB = {} end
    local db = CMarkerMeleeDB
    if type(db.specs) ~= "table" then db.specs = {} end
    local index = C_SpecializationInfo.GetSpecialization()
    local id, name
    if index and index > 0 then id, name = C_SpecializationInfo.GetSpecializationInfo(index) end
    melee.specID, melee.specName = id or 0, name
    -- Keep 1.7 values untouched as the seed for every previously unseen spec.
    local profile = db.specs[melee.specID]
    if not profile then
        profile = NewProfile(db)
        db.specs[melee.specID] = profile
    end
    melee.profile = profile
end

function melee.Reset()
    melee.profile = NewProfile()
    CMarkerMeleeDB.specs[melee.specID] = melee.profile
end

function melee.Preset(caster)
    local p = melee.profile
    p.enabled, p.yards, p.border = true, caster and 8 or 0, caster
    p.baseIn, p.baseOut = false, false
    local red, green = RGB(nil,1,.15,.15), RGB(nil,.15,1,.25)
    p.inRange, p.outOfRange = caster and red or green, caster and green or red
end

function melee.Swap()
    local p = melee.profile
    p.inRange, p.outOfRange = p.outOfRange, p.inRange
    p.baseIn, p.baseOut = p.baseOut, p.baseIn
end

local gold = { r=1, g=.8, b=0 }
function melee.Tint(state)
    local p = melee.profile
    if state == "none" and p.border then return gold end
    if state == "near" and not p.baseIn then return p.inRange end
    if state == "far" and not p.baseOut then return p.outOfRange end
end

local frame = CreateFrame("Frame")
local active, watched, timer, spell, item
local candidates = {}
local requested = {}
melee.state = "off"

local function Publish(state)
    if melee.state == state then return end
    melee.state = state
    ns.Redraw()
    if ns.UpdateStatus then ns.UpdateStatus() end
end

local function Read(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if value == true or value == 1 then return true end
    if value == false or value == 0 then return false end
    return nil
end

local function SelectProbe()
    local yards = melee.profile.yards
    spell, item = nil, nil
    wipe(candidates)
    if yards == 0 then
        local _, class = UnitClass("player")
        if abilities[class] then
            for _, id in ipairs(abilities[class]) do
                if C_SpellBook.IsSpellKnown(id) then
                    local info = C_Spell.GetSpellInfo(id)
                    if info and info.maxRange and info.maxRange <= 5 then
                        candidates[#candidates+1] = id
                        spell = spell or id
                    end
                end
            end
        end
    end
    if not spell then
        item = probes[yards == 0 and 5 or yards]
        if item and C_Item.RequestLoadItemDataByID and not requested[item] then
            C_Item.RequestLoadItemDataByID(item)
            requested[item] = true
        end
    end
    melee.spell, melee.item = spell, item
end

local function Check(unit)
    local exists = UnitExists(unit)
    if issecretvalue and issecretvalue(exists) then return "unknown" end
    if not exists then return "none" end
    local enemy, dead = Read(UnitCanAttack("player",unit)), Read(UnitIsDeadOrGhost(unit))
    if enemy == nil or dead == nil then return "unknown" end
    if not enemy or dead then return "invalid" end
    local ok, value
    if spell then
        -- A learned spell may be unavailable in the current form.
        for _,id in ipairs(candidates) do
            ok, value = pcall(C_Spell.IsSpellInRange, id, unit)
            if ok and Read(value) ~= nil then
                if melee.profile.unit ~= "bosses" then spell, melee.spell = id, id end
                break
            end
        end
    elseif item and C_Item.IsItemInRange then
        ok, value = pcall(C_Item.IsItemInRange, item, unit)
    end
    if not ok then return "unknown" end
    value = Read(value)
    if value == nil then return "unknown" end
    return value and "near" or "far"
end

local function Sample()
    local unit = melee.profile.unit
    if unit ~= "bosses" then return Check(unit) end
    -- If any boss is near, the nearest is near. Never claim all are far
    -- while a live boss has an unavailable range check.
    local state = "none"
    for _, token in ipairs(bosses) do
        local result = Check(token)
        if result == "near" then return result end
        if result == "unknown" then state = result end
        if result == "far" and state ~= "unknown" then state = result end
        if result == "invalid" and state == "none" then state = result end
    end
    return state
end

local function Watch(id)
    if watched == id then return end
    local previous = watched
    watched = id
    if previous then C_Spell.EnableSpellRangeCheck(previous, false) end
    if id then C_Spell.EnableSpellRangeCheck(id, true) end
end

local function Refresh()
    local lastSpell = melee.spell
    local result = active and Sample() or "off"
    if lastSpell ~= melee.spell and ns.UpdateStatus then ns.UpdateStatus() end
    local valid = result == "near" or result == "far" or result == "unknown"
    local eventDriven = valid and spell and melee.profile.unit == "target" and C_Spell.EnableSpellRangeCheck
    Watch(eventDriven and spell or nil)
    -- Only current-target spells emit native range events.
    if valid and not eventDriven then
        if not timer then timer = C_Timer.NewTicker(.2, Refresh) end
    elseif timer then
        timer:Cancel()
        timer = nil
    end
    Publish(result)
end

frame:SetScript("OnEvent", function(_, event, id, result, checked)
    if event == "SPELL_RANGE_CHECK_UPDATE" then
        if not watched or (issecretvalue and issecretvalue(id)) or id ~= watched then return end
        if Read(checked) ~= true or Read(result) == nil then
            Publish("unknown")
        elseif Read(UnitExists("target")) == true and Read(UnitCanAttack("player","target")) == true
            and Read(UnitIsDeadOrGhost("target")) == false then
            Publish(Read(result) and "near" or "far")
        else
            Refresh()
        end
        return
    end
    if event == "SPELLS_CHANGED" or event == "UPDATE_SHAPESHIFT_FORM" then
        SelectProbe()
        if ns.UpdateStatus then ns.UpdateStatus() end
    end
    Refresh()
end)

function melee.Sync()
    local p = melee.profile
    if not p then return end
    local enabled = p.enabled and CharacterMarkerFrame and CharacterMarkerFrame:IsShown()
        and (not p.combatOnly or InCombatLockdown())
    if active ~= enabled or melee.unit ~= p.unit then
        frame:UnregisterAllEvents()
        active, melee.unit = enabled, p.unit
        if active then
            frame:RegisterEvent("SPELLS_CHANGED")
            frame:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
            frame:RegisterEvent("SPELL_RANGE_CHECK_UPDATE")
            if p.unit == "target" or p.unit == "focus" then
                frame:RegisterEvent(p.unit == "target" and "PLAYER_TARGET_CHANGED" or "PLAYER_FOCUS_CHANGED")
                frame:RegisterUnitEvent("UNIT_FLAGS", p.unit)
                frame:RegisterUnitEvent("UNIT_FACTION", p.unit)
            else
                frame:RegisterEvent("INSTANCE_ENCOUNTER_ENGAGE_UNIT")
                frame:RegisterEvent("ENCOUNTER_END")
                frame:RegisterUnitEvent("UNIT_FLAGS", unpack(bosses))
                frame:RegisterUnitEvent("UNIT_FACTION", unpack(bosses))
            end
        end
    end
    if active then SelectProbe() end
    Refresh()
end
