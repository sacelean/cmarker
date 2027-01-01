local _, ns = ...
local caster = ns.caster
local range = {}
ns.range = range
ns.DEFAULT_SIZE = 47
local colors = {
    gold={r=1,g=.8,b=0}, green={r=.15,g=1,b=.25},
    red={r=1,g=.15,b=.15}, orange={r=1,g=.46,b=.04},
}
ns.colors = colors

local function RGB(c, fallback)
    if type(c)~="table" or type(c.r)~="number" or type(c.g)~="number" or type(c.b)~="number" then
        c = fallback
    end
    return {r=c.r,g=c.g,b=c.b}
end

local generalDefaults = {
    size=ns.DEFAULT_SIZE, xOffset=0, yOffset=0, mountOffset=0,
    enabled=true, onlyCombat=false, autoOffset=true, doubleArrow=false,
    useCustomColor=false, useSecondCustomColor=false,
}

local function InitializeDB()
    if type(CharacterMarkerDB) ~= "table" then CharacterMarkerDB = {} end
    local db = CharacterMarkerDB
    ns.icons.Migrate(db)
    for key,value in pairs(generalDefaults) do
        if db[key] == nil then db[key] = value end
    end
    db.customColor = db.customColor or {r=1,g=1,b=1}
    db.secondCustomColor = db.secondCustomColor or {r=1,g=1,b=1}
end

function ns.ResetGeneral()
    local favorites = CharacterMarkerDB.iconFavorites
    wipe(CharacterMarkerDB)
    CharacterMarkerDB.iconFavorites = favorites
    InitializeDB()
end

-- Healers and ranged damage dealers. Keep tanks, melee and unknown specs
-- on melee. Only seed a profile when it is created or explicitly reset.
local casterSpecs = {
    [62]=true, [63]=true, [64]=true,       -- Mage
    [65]=true,                             -- Holy Paladin
    [102]=true, [105]=true,                -- Balance, Restoration
    [253]=true, [254]=true,                -- Beast Mastery, Marksmanship
    [256]=true, [257]=true, [258]=true,    -- Priest
    [262]=true, [264]=true,                -- Elemental, Restoration
    [265]=true, [266]=true, [267]=true,    -- Warlock
    [270]=true,                            -- Mistweaver
    [1467]=true, [1468]=true, [1473]=true, -- Evoker
    [1480]=true,                           -- Devourer
}

-- Zero uses the existing automatic check for the selected mode.
local presets = {
    caster    = {yards=0, inside=colors.orange, outside=colors.red},
    melee     = {yards=0, inside=colors.green,  outside=colors.red},
    proximity = {yards=8, inside=colors.red,    outside=colors.green},
}

local function NewProfile(old)
    old = old or {}
    local preset = casterSpecs[range.specID] and "caster" or "melee"
    local defaults = presets[preset]
    return {
        enabled = old.enabled == true, preset = preset, glowOnlyCombat = false,
        unit = "target", yards = defaults.yards, border = old.enabled == nil, width = 3,
        inRange = RGB(old.inRange, defaults.inside),
        outOfRange = RGB(old.outOfRange, defaults.outside),
        baseIn = false, baseOut = false,
    }
end

function ns.InitializeSettings()
    InitializeDB()
    if type(CMarkerMeleeDB) ~= "table" then CMarkerMeleeDB = {} end
    local db = CMarkerMeleeDB
    if type(db.specs) ~= "table" then db.specs = {} end
    local index = C_SpecializationInfo.GetSpecialization()
    local id, name
    if index and index > 0 then id, name = C_SpecializationInfo.GetSpecializationInfo(index) end
    if range.specID ~= (id or 0) then caster.Invalidate() end
    range.specID, range.specName = id or 0, name
    -- Keep 1.7 values untouched as the seed for every previously unseen spec.
    local profile = db.specs[range.specID]
    if not profile then
        profile = NewProfile(db)
        db.specs[range.specID] = profile
    end
    -- Older profiles only recorded caster mode and the range threshold.
    -- Infer the label once without applying a preset over customized settings.
    if not profile.preset then
        profile.preset = profile.caster and "caster" or ((profile.yards or 0)>0 and "proximity" or "melee")
    end
    -- Do not reactivate the obsolete combatOnly preference from 1.8.
    if profile.glowOnlyCombat == nil then profile.glowOnlyCombat = false end
    profile.caster = nil
    range.profile = profile
end

function range.Reset()
    range.profile = NewProfile()
    CMarkerMeleeDB.specs[range.specID] = range.profile
end

function range.Preset(preset)
    local p = range.profile
    local defaults = presets[preset]
    if p.preset == preset then return end
    p.palettes = p.palettes or {}
    p.palettes[p.preset] = {inRange=p.inRange, outOfRange=p.outOfRange,
        baseIn=p.baseIn, baseOut=p.baseOut}
    p.preset = preset
    p.enabled, p.yards, p.border = true, defaults.yards, preset ~= "melee"
    local saved = p.palettes[preset]
    if saved then
        p.inRange, p.outOfRange = saved.inRange, saved.outOfRange
        p.baseIn, p.baseOut = saved.baseIn, saved.baseOut
        p.palettes[preset] = nil
        return
    end
    p.baseIn, p.baseOut = false, false
    p.inRange = RGB(defaults.inside)
    p.outOfRange = RGB(defaults.outside)
end

function range.Swap()
    local p = range.profile
    p.inRange, p.outOfRange = p.outOfRange, p.inRange
    p.baseIn, p.baseOut = p.baseOut, p.baseIn
end
