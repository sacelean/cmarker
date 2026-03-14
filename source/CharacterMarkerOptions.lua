-- CharPosition Options Panel
-- Uses the modern Blizzard Settings API (WoW 10.0+)

local myname, ns = ...
local myfullname = C_AddOns.GetAddOnMetadata(myname, "Title")

-- ============================================================================
-- Defaults
-- ============================================================================
local DEFAULTS = {
    enabled        = true,
    onlyCombat     = false,
    autoOffset     = true,
    useCustomColor = false,
    size           = 47,
    xOffset        = 0,
    yOffset        = 0,
    mountOffset    = 0,
    customColor    = { r = 1, g = 1, b = 1 },
}

local function EnsureDB()
    CharacterMarkerDB = type(CharacterMarkerDB) == "table" and CharacterMarkerDB or {}
    for k, v in pairs(DEFAULTS) do
        if CharacterMarkerDB[k] == nil then
            CharacterMarkerDB[k] = v
        end
    end
    if type(CharacterMarkerDB.customColor) ~= "table" then
        CharacterMarkerDB.customColor = { r = 1, g = 1, b = 1 }
    end
end

-- ============================================================================
-- Callbacks
-- ============================================================================
local function refreshPosition()
    if _G.CharacterMarkerFrame_RepositionMarker then
        _G.CharacterMarkerFrame_RepositionMarker()
    end
end

local function callbackEnabled(_, value)
    if value then
        if CharacterMarkerDB.onlyCombat and not InCombatLockdown() then return end
        if _G.CharacterMarkerFrame_Enable then _G.CharacterMarkerFrame_Enable() end
    else
        if _G.CharacterMarkerFrame_Disable then _G.CharacterMarkerFrame_Disable() end
    end
end

local function callbackCombatOnly(_, value)
    if value and not InCombatLockdown() then
        if _G.CharacterMarkerFrame_Disable then _G.CharacterMarkerFrame_Disable() end
    elseif not value and CharacterMarkerDB.enabled then
        if _G.CharacterMarkerFrame_Enable then _G.CharacterMarkerFrame_Enable() end
    end
end

local function callbackAutoOffset(_, value)
    if value then
        CharacterMarkerDB.yOffset = 0
        if _G.CharacterMarkerFrame_StartZoomTicker then _G.CharacterMarkerFrame_StartZoomTicker() end
    else
        if _G.CharacterMarkerFrame_StopZoomTicker then _G.CharacterMarkerFrame_StopZoomTicker() end
    end
    refreshPosition()
end

local function callbackSize(_, value)
    if _G.CharacterMarkerFrame_ResizeMarker then
        _G.CharacterMarkerFrame_ResizeMarker()
    end
end

-- ============================================================================
-- Color helpers
-- ============================================================================
local function GetClassColor()
    local _, classToken = UnitClass("player")
    if classToken then
        local src = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classToken])
                 or (RAID_CLASS_COLORS   and RAID_CLASS_COLORS[classToken])
        if src then return src.r, src.g, src.b end
    end
    return 1, 1, 1
end

-- Module-level refs — set each time the rows are rendered by the hook
local cmarkerSwatchInit = nil
local cmarkerResetInit  = nil
local cmarkerSwatchFrame = nil
local cmarkerResetFrame  = nil

local function UpdateSwatchColor()
    if not (cmarkerSwatchFrame and cmarkerSwatchFrame.Button) then return end
    EnsureDB()
    local r = CharacterMarkerDB.customColor.r or 1
    local g = CharacterMarkerDB.customColor.g or 1
    local b = CharacterMarkerDB.customColor.b or 1
    local tex = cmarkerSwatchFrame.Button:GetNormalTexture()
    if tex then tex:SetVertexColor(r, g, b, 1) end
end

local function UpdateColorRows()
    EnsureDB()
    local enabled = CharacterMarkerDB.useCustomColor
    local alpha = enabled and 1 or 0.35
    if cmarkerSwatchFrame then
        cmarkerSwatchFrame:SetAlpha(alpha)
        if cmarkerSwatchFrame.Button then
            if enabled then cmarkerSwatchFrame.Button:Enable() else cmarkerSwatchFrame.Button:Disable() end
        end
    end
    if cmarkerResetFrame then
        cmarkerResetFrame:SetAlpha(alpha)
        if cmarkerResetFrame.Button then
            if enabled then cmarkerResetFrame.Button:Enable() else cmarkerResetFrame.Button:Disable() end
        end
    end
end

-- Hook SettingsListElementMixin.Init: base mixin called for ALL list rows.
-- We identify our rows by initializer identity and cache the frame refs.
hooksecurefunc(SettingsListElementMixin, "Init", function(self, initializer)
    if initializer == cmarkerSwatchInit then
        cmarkerSwatchFrame = self
        local btn = self.Button
        if btn then
            btn:SetText("")
            btn:SetSize(16, 16)
            btn:SetNormalTexture("Interface/BUTTONS/WHITE8X8")
            -- Defer repositioning so it runs after Blizzard's layout pass
            C_Timer.After(0, function()
                if btn:GetParent() then
                    btn:ClearAllPoints()
                    btn:SetPoint("LEFT", self.Text, "RIGHT", -90, 0)
                end
            end)
            -- Hide all button regions except our colored square
            local normalTex = btn:GetNormalTexture()
            for _, region in next, { btn:GetRegions() } do
                if region ~= normalTex then
                    region:SetAlpha(0)
                end
            end
            -- Place the square right after the label text

            UpdateSwatchColor()
        end
        UpdateColorRows()
    elseif initializer == cmarkerResetInit then
        cmarkerResetFrame = self
        UpdateColorRows()
    end
end)

local function callbackCustomColor(_, value)
    if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
    UpdateColorRows()
end

-- ============================================================================
-- Settings registration
-- ============================================================================
local settingsInitialized = false

local function RegisterSettings()
    if settingsInitialized then return end
    EnsureDB()

    local category = Settings.RegisterVerticalLayoutCategory(myfullname)

    -- ── Behavior ─────────────────────────────────────────────────────────────
    local behaviorHeader = Settings.CreateElementInitializer(
        "SettingsListSectionHeaderTemplate", { name = "Behavior" })
    Settings.RegisterInitializer(category, behaviorHeader)

    local enabledSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_Enabled", "enabled",
        CharacterMarkerDB, Settings.VarType.Boolean,
        "Enable CharacterMarker", DEFAULTS.enabled
    )
    enabledSetting:SetValueChangedCallback(callbackEnabled)
    Settings.CreateCheckbox(category, enabledSetting, "Toggle the arrow marker on/off.")

    local combatSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_OnlyCombat", "onlyCombat",
        CharacterMarkerDB, Settings.VarType.Boolean,
        "Combat only", DEFAULTS.onlyCombat
    )
    combatSetting:SetValueChangedCallback(callbackCombatOnly)
    Settings.CreateCheckbox(category, combatSetting, "Only show marker while in combat.")

    local autoOffsetSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_AutoOffset", "autoOffset",
        CharacterMarkerDB, Settings.VarType.Boolean,
        "Auto offset (zoom-based)", DEFAULTS.autoOffset
    )
    autoOffsetSetting:SetValueChangedCallback(callbackAutoOffset)
    Settings.CreateCheckbox(category, autoOffsetSetting, "Adjust vertical position based on camera zoom level.")

    -- ── Position ──────────────────────────────────────────────────────────────
    local positionHeader = Settings.CreateElementInitializer(
        "SettingsListSectionHeaderTemplate", { name = "Position" })
    Settings.RegisterInitializer(category, positionHeader)

    local sizeSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_Size", "size",
        CharacterMarkerDB, Settings.VarType.Number,
        "Marker size", DEFAULTS.size
    )
    sizeSetting:SetValueChangedCallback(callbackSize)
    local sizeOptions = Settings.CreateSliderOptions(10, 200, 1)
    sizeOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%.0f", value)
    end)
    Settings.CreateSlider(category, sizeSetting, sizeOptions, "Size of the arrow marker in pixels.")

    local xOffsetSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_XOffset", "xOffset",
        CharacterMarkerDB, Settings.VarType.Number,
        "Horizontal offset", DEFAULTS.xOffset
    )
    xOffsetSetting:SetValueChangedCallback(refreshPosition)
    local xOptions = Settings.CreateSliderOptions(-200, 200, 1)
    xOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%.0f", value)
    end)
    Settings.CreateSlider(category, xOffsetSetting, xOptions, "Horizontal position offset of the marker.")

    local yOffsetSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_YOffset", "yOffset",
        CharacterMarkerDB, Settings.VarType.Number,
        "Vertical offset", DEFAULTS.yOffset
    )
    yOffsetSetting:SetValueChangedCallback(refreshPosition)
    local yOptions = Settings.CreateSliderOptions(-200, 200, 1)
    yOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%.0f", value)
    end)
    Settings.CreateSlider(category, yOffsetSetting, yOptions, "Vertical position offset of the marker.")

    local mountOffsetSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_MountOffset", "mountOffset",
        CharacterMarkerDB, Settings.VarType.Number,
        "Mount Y offset", DEFAULTS.mountOffset
    )
    mountOffsetSetting:SetValueChangedCallback(refreshPosition)
    local mountOptions = Settings.CreateSliderOptions(-200, 200, 1)
    mountOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return string.format("%.0f", value)
    end)
    Settings.CreateSlider(category, mountOffsetSetting, mountOptions,
        "Extra vertical offset applied automatically when you are mounted.")

    -- ── Marker Color ──────────────────────────────────────────────────────────
    local colorHeader = Settings.CreateElementInitializer(
        "SettingsListSectionHeaderTemplate", { name = "Marker Color" })
    Settings.RegisterInitializer(category, colorHeader)

    local colorSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_UseCustomColor", "useCustomColor",
        CharacterMarkerDB, Settings.VarType.Boolean,
        "Use custom color", DEFAULTS.useCustomColor
    )
    colorSetting:SetValueChangedCallback(callbackCustomColor)
    Settings.CreateCheckbox(category, colorSetting,
        "Apply a custom tint to the arrow marker instead of your class color.")

    local function OpenColorPicker()
        EnsureDB()
        local prevR = CharacterMarkerDB.customColor.r
        local prevG = CharacterMarkerDB.customColor.g
        local prevB = CharacterMarkerDB.customColor.b
        ColorPickerFrame:SetupColorPickerAndShow({
            swatchFunc = function()
                local r, g, b = ColorPickerFrame:GetColorRGB()
                CharacterMarkerDB.customColor = { r = r, g = g, b = b }
                if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
                UpdateSwatchColor()
            end,
            cancelFunc = function()
                CharacterMarkerDB.customColor = { r = prevR, g = prevG, b = prevB }
                if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
                UpdateSwatchColor()
            end,
            hasOpacity = false, opacity = 1,
            r = prevR,
            g = prevG,
            b = prevB,
        })
    end

    -- Row: "Select color:  [■]"
    local swatchInit = CreateSettingsButtonInitializer(
        "    Select color:", "  ",
        function() OpenColorPicker() end,
        "Click the color square to pick a custom marker color.",
        false
    )
    Settings.RegisterInitializer(category, swatchInit)
    cmarkerSwatchInit = swatchInit

    -- Row: "Reset to class color"
    local resetInit = CreateSettingsButtonInitializer(
        "", "Reset to class color",
        function()
            local r, g, b = GetClassColor()
            CharacterMarkerDB.customColor = { r = r, g = g, b = b }
            if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
            UpdateSwatchColor()
        end,
        "Reset the marker color back to your class color.",
        false
    )
    Settings.RegisterInitializer(category, resetInit)
    cmarkerResetInit = resetInit

    Settings.RegisterAddOnCategory(category)
    settingsInitialized = true
end

-- ============================================================================
-- Initialization
-- ============================================================================
local optFrame = CreateFrame("Frame")
optFrame:RegisterEvent("ADDON_LOADED")
optFrame:SetScript("OnEvent", function(self, event, loadedAddonName)
    if event ~= "ADDON_LOADED" or loadedAddonName ~= myname then return end
    EnsureDB()
    if Settings and Settings.RegisterVerticalLayoutCategory then
        RegisterSettings()
    end
    self:UnregisterEvent("ADDON_LOADED")
end)

-- EOF
