-- Only subscribe to range changes while the marker is visible and range alerts are enabled.
local _, ns = ...
local caster = ns.caster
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
-- LibRangeCheck-3.0 groups melee with the nominal 2-yard checks.
-- Keep it separate from the longer, manually selected 5-yard check.
local MELEE_ITEM, SECOND_MELEE_ITEM = 168948, 194718
local probes = {
    [0]=MELEE_ITEM, [5]=8149, [8]=33278, [10]=17626, [15]=30651, [20]=17757,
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
        enabled = old.enabled == true, preset = "melee",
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
    if melee.specID ~= (id or 0) then caster.Invalidate() end
    melee.specID, melee.specName = id or 0, name
    -- Keep 1.7 values untouched as the seed for every previously unseen spec.
    local profile = db.specs[melee.specID]
    if not profile then
        profile = NewProfile(db)
        db.specs[melee.specID] = profile
    end
    -- Older profiles only recorded caster mode and the range threshold.
    -- Infer the label once without applying a preset over customized settings.
    if not profile.preset then
        profile.preset = profile.caster and "caster" or ((profile.yards or 0)>0 and "proximity" or "melee")
    end
    melee.profile = profile
end

function melee.Reset()
    melee.profile = NewProfile()
    CMarkerMeleeDB.specs[melee.specID] = melee.profile
end

function melee.Preset(preset)
    local p = melee.profile
    local ranged = preset ~= "melee"
    if p.preset == preset then return end
    p.palettes = p.palettes or {}
    p.palettes[p.preset] = {inRange=p.inRange, outOfRange=p.outOfRange,
        baseIn=p.baseIn, baseOut=p.baseOut}
    p.preset = preset
    p.caster = preset == "caster"
    p.enabled, p.yards, p.border = true, ranged and 8 or 0, ranged
    local saved = p.palettes[preset]
    if saved then
        p.inRange, p.outOfRange = saved.inRange, saved.outOfRange
        p.baseIn, p.baseOut = saved.baseIn, saved.baseOut
        p.palettes[preset] = nil
        return
    end
    p.baseIn, p.baseOut = false, false
    local red, green = RGB(nil,1,.15,.15), RGB(nil,.15,1,.25)
    p.inRange, p.outOfRange = ranged and red or green, ranged and green or red
    if p.caster then
        p.inRange, p.outOfRange = RGB(nil,1,.46,.04), red
    end
end

function melee.Swap()
    local p = melee.profile
    p.inRange, p.outOfRange = p.outOfRange, p.inRange
    p.baseIn, p.baseOut = p.baseOut, p.baseIn
end

local gold = { r=1, g=.8, b=0 }
function melee.Tint(state)
    local p = melee.profile
    if state == "noReference" and p.border then return gold end
    if state == "near" and not p.baseIn then return p.inRange end
    if state == "far" and not p.baseOut then return p.outOfRange end
end

local frame = CreateFrame("Frame")
local active, watched, timer, spell, item
local candidates = {}
local requested = {}
melee.state = "off"

local function Publish(state)
    -- Only the sampler needs to distinguish an empty unit from a failed check.
    -- Keep retrying unavailable checks, but present a single neutral state.
    if state=="none" or state=="unknown" then state="noReference" end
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

-- Only an ordinary missing result permits trying a second probe.
local function Probe(fn,id,unit)
    local ok,value = pcall(fn,id,unit)
    if not ok or (issecretvalue and issecretvalue(value)) then return nil,false end
    return Read(value),value==nil
end

local function RequestItem(id)
    if id and C_Item.RequestLoadItemDataByID and not requested[id] then
        C_Item.RequestLoadItemDataByID(id)
        requested[id] = true
    end
end

local function SelectProbe()
    local yards = melee.profile.yards
    spell, item = nil, nil
    wipe(candidates)
    if melee.profile.caster then
        yards = caster.Limit(caster.Get("damage"))
    end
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
        item = probes[yards]
        RequestItem(item)
        if item==MELEE_ITEM then RequestItem(SECOND_MELEE_ITEM) end
    end
    melee.spell, melee.item = spell, item
end

-- Hostile safety distance is independent of the spell's actual cast range.
-- Allies only use the friendly spell, so standing near the healer is safe.
local function CheckCaster(unit,enemy)
    local entry = caster.Get(enemy and "damage" or "healing")
    if melee.profile.unit~="bosses" then melee.reference=entry end
    if not enemy then
        if Read(UnitCanAssist("player",unit))~=true then return "invalid" end
        if not entry then return "unknown" end
    end
    local close
    if enemy and item and C_Item.IsItemInRange then
        close=Probe(C_Item.IsItemInRange,item,unit)
        if close then return "near" end
    end
    if not entry then return "unknown" end
    local inside=Probe(C_Spell.IsSpellInRange,entry.id,unit)
    if inside==nil then return "unknown" end
    if inside then
        if enemy and close==nil then return "inRangeOnly" end
        return "safe"
    end
    -- A false check on a spell with a minimum does not tell us which end failed.
    if entry.min>0 and (not enemy or close==nil or caster.Limit(entry)<entry.min) then
        return "unknown"
    end
    return "far"
end

local function Check(unit, unavailable)
    local exists = UnitExists(unit)
    if issecretvalue and issecretvalue(exists) then return "unknown" end
    if not exists then return "none" end
    local enemy, dead = Read(UnitCanAttack("player",unit)), Read(UnitIsDeadOrGhost(unit))
    if enemy == nil or dead == nil then return "unknown" end
    if dead then return "invalid" end
    if melee.profile.caster then return CheckCaster(unit,enemy) end
    if not enemy then return "invalid" end
    local value, missing
    if spell then
        -- A learned spell may be unavailable in the current form.
        for _,id in ipairs(candidates) do
            if id ~= unavailable then
                value, missing = Probe(C_Spell.IsSpellInRange, id, unit)
                if not missing then
                    if value == nil then return "unknown" end
                    if melee.profile.unit ~= "bosses" then spell, melee.spell = id, id end
                    break
                end
            end
        end
    elseif item and C_Item.IsItemInRange then
        value, missing = Probe(C_Item.IsItemInRange, item, unit)
        -- Try the other melee item only if the first is unavailable.
        -- Never override a valid out-of-range result or a restricted check.
        if item==MELEE_ITEM and missing then
            value = Probe(C_Item.IsItemInRange, SECOND_MELEE_ITEM, unit)
        end
    end
    if value == nil then return "unknown" end
    return value and "near" or "far"
end

-- A nearer result wins. A failed check rules out claiming every boss is far.
local priority = {none=0,invalid=1,far=2,unknown=3,inRangeOnly=4,safe=5,near=6}
local function Sample(unavailable)
    local unit = melee.profile.unit
    melee.reference = melee.profile.caster and caster.Get("damage") or nil
    if unit ~= "bosses" then return Check(unit, unavailable) end
    -- If any boss is near, the nearest is near. Never claim all are far
    -- while a live boss has an unavailable range check.
    local state = "none"
    for _, token in ipairs(bosses) do
        local result = Check(token)
        if result == "near" then return result end
        if priority[result] > priority[state] then state=result end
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

local function Refresh(unavailable)
    local lastSpell, lastRef = melee.spell, melee.reference
    local result = active and Sample(unavailable) or "off"
    local valid = result ~= "off" and result ~= "none" and result ~= "invalid"
    local eventDriven = valid and spell and melee.profile.unit == "target" and C_Spell.EnableSpellRangeCheck
    Watch(eventDriven and spell or nil)
    -- Only current-target spells emit native range events.
    if valid and not eventDriven then
        if not timer then timer = C_Timer.NewTicker(.2, function() Refresh() end) end
    elseif timer then
        timer:Cancel()
        timer = nil
    end
    local oldState = melee.state
    Publish(result)
    if oldState==melee.state and (lastSpell~=melee.spell or lastRef~=melee.reference) then
        ns.UpdateStatus()
    end
end

frame:SetScript("OnEvent", function(_, event, id, result, checked)
    if event == "SPELL_RANGE_CHECK_UPDATE" then
        if not watched or (issecretvalue and issecretvalue(id)) or id ~= watched then return end
        if issecretvalue and (issecretvalue(checked) or issecretvalue(result)) then
            Publish("unknown")
        elseif Read(checked) ~= true or Read(result) == nil then
            -- Do not immediately reuse the spell the event just invalidated.
            Refresh(id)
        elseif Read(UnitExists("target")) == true and Read(UnitCanAttack("player","target")) == true
            and Read(UnitIsDeadOrGhost("target")) == false then
            Publish(Read(result) and "near" or "far")
        else
            Refresh()
        end
        return
    end
    Refresh()
end)

-- Keep the cache valid even if the player changes talents with alerts hidden.
-- In that case no range API or book scan runs until the data is requested.
local bookEvents = CreateFrame("Frame")
bookEvents:RegisterEvent("SPELLS_CHANGED")
bookEvents:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
bookEvents:SetScript("OnEvent", function()
    caster.Invalidate()
    if not melee.profile then return end
    if active and (melee.profile.caster or melee.profile.yards==0) then
        SelectProbe()
        Refresh()
    end
    if melee.profile.caster then ns.SyncOptions()
    elseif active and ns.UpdateStatus then ns.UpdateStatus() end
end)

function melee.Sync()
    local p = melee.profile
    if not p then return end
    -- Marker visibility already accounts for the general combat-only option.
    local enabled = p.enabled and CharacterMarkerFrame and CharacterMarkerFrame:IsShown()
    if active ~= enabled or melee.unit ~= p.unit then
        frame:UnregisterAllEvents()
        active, melee.unit = enabled, p.unit
        if active then
            if p.unit == "target" then frame:RegisterEvent("SPELL_RANGE_CHECK_UPDATE") end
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
