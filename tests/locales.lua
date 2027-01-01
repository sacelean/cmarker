-- Check raw translations so the English fallback cannot hide missing strings.
local locales={"enUS","enGB","esES","esMX","deDE","frFR","itIT","ptBR","ruRU","koKR","zhCN","zhTW"}
local english=newClient("enUS").ns.L
local function formats(text)
    local result=""
    for spec in text:gmatch("%%[sd]") do result=result..spec end
    return result
end

local used,notes={},{}
for line in io.lines("source/Cmarker.toc") do
    local language=line:match("^## Notes%-(%a+): %S")
    if language then notes[language]=true end
    if line:match("%.lua$") and line~="Locales.lua" then
        for source in io.lines("source/"..line) do
            for key in source:gmatch("%f[%w]L%.([A-Z_]+)") do
                assert(english[key],line.." unknown key "..key)
                used[key]=true
            end
        end
    end
end
local count=0
for key in pairs(english) do
    assert(used[key],"unused key "..key)
    count=count+1
end
for _,locale in ipairs(locales) do
    local client=newClient(locale)
    local L=client.ns.L
    assert(locale=="enUS" or locale=="enGB" or notes[locale],locale.." missing addon notes")
    for key,base in pairs(english) do
        local text=rawget(L,key)
        assert(type(text)=="string" and text:match("%S"),locale.." missing "..key)
        assert(formats(text)==formats(base),locale.." wrong format "..key)
        if locale=="esMX" then assert(text==ns.L[key],key) end
        if locale=="enGB" then assert(text==base,key) end
    end
    for key in pairs(L) do assert(english[key],locale.." extra "..key) end
    local markerBox=client.combatBox(L.ENABLE_MARKER)
    local glowBox=client.combatBox(L.ENABLE_RANGE)
    assert(markerBox.x==glowBox.x and markerBox.y<glowBox.y,locale)
    local account,perSpec
    for _,font in ipairs(client.frames) do
        if font.title==L.MARKER_SCOPE then account=font end
        if font.title==L.RANGE_SCOPE then perSpec=font end
    end
    assert(account and perSpec and account.parent==perSpec.parent,locale)
    local scope=account.parent
    assert(client.visible(scope) and scope.y+scope.h<=506 and account.y<perSpec.y,locale)
    local liveY=scope.y
    client.Click(L.ENABLE_RANGE)
    assert(client.visible(scope) and scope.y<liveY and not glowBox.enabled,locale)
    client.Click(L.ENABLE_RANGE)
    assert(scope.y==liveY and glowBox.enabled,locale)
    client.loadTest("tests/spellbook.lua")
    assert(not client.visible(scope),locale)
    client.Click(L.MARKER)
    client.Click(glowBox)
    local paused
    for _,font in ipairs(client.frames) do
        if font.title==L.GLOW_PAUSED and client.visible(font) then paused=font end
    end
    assert(paused and client.visible(scope) and paused.y+14<=scope.y,locale)
    client.Click(glowBox)
    client.Click(L.RANGE)
    assert(client.menu[L.BOSS:format(1)] and client.menu[L.AUTO_DISTANCE])
    assert(client.menu[L.SPELL_RANGE:format("Dolor",0,30)])
    client.Click(L.GOOD)
    client.checkOutline(client.preview.tex,.15,1,.25)
    client.Click(L.NO_REFERENCE)
    client.noOutline(client.preview.tex)
    client.Click(L.ICONS)
    assert(#client.ns.icons.list==18)
    for i,icon in ipairs(client.ns.icons.list) do
        assert(icon.id==ns.icons.list[i].id and icon.name:match("%S"),icon.id)
    end
    client.tiles().orbit:OnClick()
    client.Click(L.FAVORITE)
    client.Click(L.APPLY)
    assert(client.CharacterMarkerDB.iconStyle.id=="orbit")
    assert(client.CharacterMarkerDB.iconFavorites.orbit)
    local log={}
    client.print=function(first,...) log[first]=true end
    for _,command in ipairs({"","pos","off","on","combat","auto","size 80","size 500","offset -12","offset x","reset"}) do
        client.SlashCmdList.CMARKER(command)
    end
    for _,label in ipairs({L.COMMANDS,L.TOTAL_OFFSET,L.SIZE_ERROR,L.USAGE,L.RESET_DONE}) do
        assert(log["|cFF00FFFF[CMarker]|r "..label],locale.." missing "..label)
    end
    client.emit("PLAYER_LOGOUT")
    assert(not next(client.timers) and not next(client.watched))
end
local unknown=newClient("unknown").ns.L
for key,text in pairs(english) do assert(unknown[key]==text) end
local partial=newClient("deDE").ns.L
partial.MARKER=nil
assert(partial.MARKER==english.MARKER)
print(("Verified %d strings across %d client locales"):format(count,#locales))
