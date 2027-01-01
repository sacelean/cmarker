local _, ns = ...
local icons, range = ns.icons, ns.range
local marker

function ns.Redraw()
    if marker and marker:IsShown() then ns.Draw(marker,range.state) end
end

local function SyncRange()
    local before = range.state
    range.Sync()
    -- A state transition already redrew the marker in Publish.
    if before == range.state then ns.Redraw() end
end

local function Enable()
    if not marker then
        marker = ns.CreateMarker(UIParent, "CharacterMarkerFrame")
        CharacterMarkerFrame = marker
        marker:SetFrameStrata("BACKGROUND")
        marker:SetFrameLevel(1)
    end
    marker:Show()
    SyncRange()
    ns.SyncPosition()
end

local function Disable()
    if marker then marker:Hide() end
    range.Sync()
    ns.SyncPosition()
end

-- Cosmetic edits never change range subscriptions or sample a unit.
function ns.Apply(change)
    if change == "position" then
        ns.SyncPosition()
    elseif change == "appearance" or change == "icon" then
        ns.Redraw()
        if change == "icon" then ns.SyncPosition() end
    elseif change == "range" then
        SyncRange()
    elseif CharacterMarkerDB.enabled and (not CharacterMarkerDB.onlyCombat or ns.inCombat) then
        Enable()
    else
        Disable()
    end
    if ns.SyncOptions then ns.SyncOptions() end
end

local ev = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_LOGOUT", "PLAYER_LEAVING_WORLD",
    "PLAYER_SPECIALIZATION_CHANGED"}) do ev:RegisterEvent(event) end

ev:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGOUT" then icons.Stop(); Disable(); return end
    if event == "PLAYER_LEAVING_WORLD" then icons.Stop(); return end
    if event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
        if range.profile then ns.SyncPosition() end
        return
    end
    if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        -- Lockdown can still be false during PLAYER_REGEN_DISABLED.
        ns.inCombat = event == "PLAYER_REGEN_DISABLED"
        if ns.inCombat then icons.Stop() end
        if not range.profile then return end
        if not CharacterMarkerDB.onlyCombat then
            if range.profile.enabled and range.profile.glowOnlyCombat then
                ns.Apply("range")
            else
                ns.SyncOptions()
            end
            return
        end
    elseif event == "PLAYER_SPECIALIZATION_CHANGED" then
        if unit ~= "player" then return end
        ns.InitializeSettings()
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        -- Login and world entry can occur in the middle of a fight.
        ns.inCombat = InCombatLockdown()
        ns.InitializeSettings()
    end
    ns.Apply()
end)

-- Keep command tokens stable for macros in every client language.
local L = ns.L
function ns.Message(label,...)
    print("|cFF00FFFF[CMarker]|r "..label,...)
end

function ns.ToggleText(value)
    return value and L.ENABLED or L.DISABLED
end

SLASH_CMARKER1 = "/cmarker"
SlashCmdList["CMARKER"] = function(input)
    local msg = (input or ""):match("^%s*(.-)%s*$"):lower()

    if msg == "on" or msg == "off" then
        CharacterMarkerDB.enabled = msg == "on"
        ns.Apply()
        ns.Message(ns.ToggleText(CharacterMarkerDB.enabled))

    elseif msg == "combat" then
        CharacterMarkerDB.onlyCombat = not CharacterMarkerDB.onlyCombat
        ns.Apply()
        ns.Message(L.COMBAT_ONLY,ns.ToggleText(CharacterMarkerDB.onlyCombat))

    elseif msg == "auto" then
        CharacterMarkerDB.autoOffset = not CharacterMarkerDB.autoOffset
        ns.Apply("position")
        ns.Message(L.AUTO_OFFSET,ns.ToggleText(CharacterMarkerDB.autoOffset))

    elseif msg:match("^size%s+%d+") then
        local n = tonumber(msg:match("%d+"))
        if n and n >= 10 and n <= 200 then
            CharacterMarkerDB.size = n
            ns.Apply("appearance")
            ns.Message(L.SIZE,n,"("..L.DEFAULT.." "..ns.DEFAULT_SIZE..")")
        else
            ns.Message(L.SIZE_ERROR)
        end

    elseif msg:match("^offset%s+") then
        local n = tonumber(msg:match("offset%s+(%-?%d+)"))
        if n then
            CharacterMarkerDB.yOffset = n
            ns.Apply("position")
            ns.Message(CharacterMarkerDB.autoOffset and L.EXTRA_OFFSET or L.OFFSET,n)
        else
            ns.Message(L.USAGE,"/cmarker offset -80")
        end

    elseif msg == "pos" then
        ns.PrintPosition(marker)

    elseif msg == "reset" then
        ns.ResetGeneral()
        range.Reset()
        ns.Apply()
        ns.Message(L.RESET_DONE)

    else
        ns.Message(L.COMMANDS)
        print("  /cmarker on / off",L.ENABLE_MARKER)
        print("  /cmarker combat",L.COMBAT_ONLY)
        print("  /cmarker auto",L.AUTO_ZOOM)
        print("  /cmarker size <10-200>",L.SIZE,"("..L.DEFAULT.." "..ns.DEFAULT_SIZE..")")
        print("  /cmarker offset <"..L.NUMBER..">",L.OFFSET_HELP)
        print("  /cmarker pos",L.DIAGNOSTICS)
        print("  /cmarker reset",L.RESET_ALL)
    end

    local eb = (SELECTED_CHAT_FRAME and SELECTED_CHAT_FRAME.editBox) or ChatFrame1EditBox
    if eb and eb.IsShown and eb:IsShown() then
        eb:ClearFocus(); eb:SetText(""); eb:Hide()
    end
end
