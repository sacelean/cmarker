-- Lua 5.1. Run all suites or one by name, e.g. lua tests/melee.lua position.
local suites = {"range","combat","glow","sliders","toggle","specializations","settings","gallery","position","caster","performance","locales"}
local function newClient(locale,settings)
    local env=setmetatable({clientLocale=locale,loginSettings=settings}, {__index=_G})
    env._G=env
    function env.loadTest(path,...)
        local chunk=assert(loadfile(path))
        return setfenv(chunk,env)(...)
    end
    env.loadTest("tests/wow.lua")
    return env
end

local ran = false
for _,name in ipairs(suites) do
    if not arg[1] or arg[1]==name then
        local env=newClient()
        env.newClient=newClient
        env.loadTest("tests/"..name..".lua")
        env.emit("PLAYER_LOGOUT")
        assert(not next(env.timers) and not next(env.watched) and not env.trialTimer)
        print("PASS "..name)
        ran=true
    end
end
assert(ran,"Unknown suite")
