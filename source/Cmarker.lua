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
    elseif CharacterMarkerDB.enabled and (not CharacterMarkerDB.onlyCombat or InCombatLockdown()) then
        Enable()
    else
        Disable()
    end
    if ns.SyncOptions then ns.SyncOptions() end
end

local ev = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_LOGOUT",
    "PLAYER_SPECIALIZATION_CHANGED"}) do ev:RegisterEvent(event) end

ev:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGOUT" then icons.Stop(); Disable(); return end
    if event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
        if range.profile then ns.SyncPosition() end
        return
    end
    if event == "PLAYER_SPECIALIZATION_CHANGED" and unit ~= "player" then return end
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_SPECIALIZATION_CHANGED" then
        ns.InitializeSettings()
    end
    if not range.profile then return end
    if (event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED") and not CharacterMarkerDB.onlyCombat then
        ns.SyncOptions()
        return
    end
    ns.Apply()
end)

-- Slash commands
SLASH_CMARKER1 = "/cmarker"
SlashCmdList["CMARKER"] = function(input)
    local msg = (input or ""):match("^%s*(.-)%s*$"):lower()

    if msg == "on" then
        CharacterMarkerDB.enabled = true
        ns.Apply()
        print("|cFF00FFFF[CMarker]|r Enabled")

    elseif msg == "off" then
        CharacterMarkerDB.enabled = false
        ns.Apply()
        print("|cFF00FFFF[CMarker]|r Disabled")

    elseif msg == "combat" then
        CharacterMarkerDB.onlyCombat = not CharacterMarkerDB.onlyCombat
        ns.Apply()
        print("|cFF00FFFF[CMarker]|r Combat only:", CharacterMarkerDB.onlyCombat and "ON" or "OFF")

    elseif msg == "auto" then
        CharacterMarkerDB.autoOffset = not CharacterMarkerDB.autoOffset
        ns.Apply("position")
        print("|cFF00FFFF[CMarker]|r Auto offset:", CharacterMarkerDB.autoOffset and "ON" or "OFF")

    elseif msg:match("^size%s+%d+") then
        local n = tonumber(msg:match("%d+"))
        if n and n >= 10 and n <= 200 then
            CharacterMarkerDB.size = n
            ns.Apply("appearance")
            print("|cFF00FFFF[CMarker]|r Size:", n, "(default: "..ns.DEFAULT_SIZE..")")
        else
            print("|cFF00FFFF[CMarker]|r Size must be between 10 and 200")
        end

    elseif msg:match("^offset%s+") then
        local n = tonumber(msg:match("offset%s+(%-?%d+)"))
        if n then
            CharacterMarkerDB.yOffset = n
            ns.Apply("position")
            if CharacterMarkerDB.autoOffset then
                print("|cFF00FFFF[CMarker]|r Offset delta:", n, "(added on top of auto)")
            else
                print("|cFF00FFFF[CMarker]|r Offset:", n)
            end
        else
            print("|cFF00FFFF[CMarker]|r Usage: /cmarker offset -80")
        end

    elseif msg == "pos" then
        ns.PrintPosition(marker)

    elseif msg == "reset" then
        ns.ResetGeneral()
        range.Reset()
        ns.Apply()
        print("|cFF00FFFF[CMarker]|r Settings reset to defaults")

    else
        print("|cFF00FFFF[CMarker]|r Commands:")
        print("  /cmarker on / off")
        print("  /cmarker combat           (toggle combat only mode)")
        print("  /cmarker auto             (toggle automatic zoom-based offset, on by default)")
        print("  /cmarker size <10-200>    (default: "..ns.DEFAULT_SIZE..")")
        print("  /cmarker offset <number>  (manual offset / delta when auto is on)")
        print("  /cmarker pos              (diagnostics)")
        print("  /cmarker reset")
    end

    local eb = (SELECTED_CHAT_FRAME and SELECTED_CHAT_FRAME.editBox) or ChatFrame1EditBox
    if eb and eb.IsShown and eb:IsShown() then
        eb:ClearFocus(); eb:SetText(""); eb:Hide()
    end
end
