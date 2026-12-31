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

local defaults = {
    size=ns.DEFAULT_SIZE, xOffset=0, yOffset=0, mountOffset=0,
    enabled=true, onlyCombat=false, autoOffset=true, doubleArrow=false,
    useCustomColor=false, useSecondCustomColor=false,
}

local function InitializeDB()
    if type(CharacterMarkerDB) ~= "table" then CharacterMarkerDB = {} end
    local db = CharacterMarkerDB
    ns.icons.Migrate(db)
    for key,value in pairs(defaults) do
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

local function NewProfile(old)
    old = old or {}
    return {
        enabled = old.enabled == true, preset = "melee",
        unit = "target", yards = 0, border = old.enabled == nil, width = 3,
        inRange = RGB(old.inRange, colors.green),
        outOfRange = RGB(old.outOfRange, colors.red),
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
    profile.caster = nil
    range.profile = profile
end

function range.Reset()
    range.profile = NewProfile()
    CMarkerMeleeDB.specs[range.specID] = range.profile
end

function range.Preset(preset)
    local p = range.profile
    local ranged = preset ~= "melee"
    if p.preset == preset then return end
    p.palettes = p.palettes or {}
    p.palettes[p.preset] = {inRange=p.inRange, outOfRange=p.outOfRange,
        baseIn=p.baseIn, baseOut=p.baseOut}
    p.preset = preset
    p.enabled, p.yards, p.border = true, ranged and 8 or 0, ranged
    local saved = p.palettes[preset]
    if saved then
        p.inRange, p.outOfRange = saved.inRange, saved.outOfRange
        p.baseIn, p.baseOut = saved.baseIn, saved.baseOut
        p.palettes[preset] = nil
        return
    end
    p.baseIn, p.baseOut = false, false
    local inside = preset=="caster" and colors.orange or ranged and colors.red or colors.green
    p.inRange = RGB(inside)
    p.outOfRange = RGB(preset=="proximity" and colors.green or colors.red)
end

function range.Swap()
    local p = range.profile
    p.inRange, p.outOfRange = p.outOfRange, p.inRange
    p.baseIn, p.baseOut = p.baseOut, p.baseIn
end
