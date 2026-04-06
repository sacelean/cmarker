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
    doubleArrow    = false,
    useCustomColor = false,
    useSecondCustomColor = false,
    size           = 47,
    xOffset        = 0,
    yOffset        = 0,
    mountOffset    = 0,
    customColor    = { r = 1, g = 1, b = 1 },
    secondCustomColor = { r = 1, g = 1, b = 1 },
}

local function EnsureDB()
    CharacterMarkerDB = type(CharacterMarkerDB) == "table" and CharacterMarkerDB or {}
    for k, v in pairs(DEFAULTS) do
        if CharacterMarkerDB[k] == nil then
            if type(v) == "table" then
                local copy = {}
                for ck, cv in pairs(v) do
                    copy[ck] = cv
                end
                CharacterMarkerDB[k] = copy
            else
                CharacterMarkerDB[k] = v
            end
        end
    end
    if type(CharacterMarkerDB.customColor) ~= "table" then
        CharacterMarkerDB.customColor = { r = 1, g = 1, b = 1 }
    end
    if type(CharacterMarkerDB.secondCustomColor) ~= "table" then
        CharacterMarkerDB.secondCustomColor = { r = 1, g = 1, b = 1 }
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

local UpdateColorRows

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

local function callbackDoubleArrow(_, value)
    if _G.CharacterMarkerFrame_RefreshVisuals then
        _G.CharacterMarkerFrame_RefreshVisuals()
    end
    UpdateColorRows()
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
local cmarkerSecondColorToggleInit = nil
local cmarkerSecondSwatchInit = nil
local cmarkerSecondResetInit  = nil
local cmarkerSwatchFrame = nil
local cmarkerResetFrame  = nil
local cmarkerSecondColorToggleFrame = nil
local cmarkerSecondSwatchFrame = nil
local cmarkerSecondResetFrame  = nil
local cmarkerMainSwatchOnClick = nil
local cmarkerSecondSwatchOnClick = nil

local function EnsureSwatchClickProxy(btn, onClick)
    if not btn then return nil end
    if not btn.cmarkerSwatchClickProxy then
        local proxy = CreateFrame("Button", nil, btn)
        proxy:SetSize(14, 14)
        proxy:SetPoint("LEFT", btn, "LEFT", 4, 0)
        proxy:RegisterForClicks("LeftButtonUp")
        proxy:SetFrameLevel((btn:GetFrameLevel() or 1) + 2)
        btn.cmarkerSwatchClickProxy = proxy
    end

    btn.cmarkerSwatchClickProxy:SetScript("OnClick", onClick)
    return btn.cmarkerSwatchClickProxy
end

local function SaveButtonOriginalState(btn)
    if not btn or btn.cmarkerOriginalState then return end

    local points = {}
    for i = 1, btn:GetNumPoints() do
        local point, relativeTo, relativePoint, xOfs, yOfs = btn:GetPoint(i)
        points[#points + 1] = {
            point = point,
            relativeTo = relativeTo,
            relativePoint = relativePoint,
            xOfs = xOfs,
            yOfs = yOfs,
        }
    end

    local left, right, top, bottom = btn:GetHitRectInsets()
    btn.cmarkerOriginalState = {
        width = btn:GetWidth(),
        height = btn:GetHeight(),
        text = btn:GetText(),
        onClick = btn:GetScript("OnClick"),
        points = points,
        hitRectInsets = { left = left, right = right, top = top, bottom = bottom },
    }
end

local function HideButtonVisualRegions(btn, keepRegion)
    if not btn then return end
    if not btn.cmarkerHiddenVisualRegions then
        btn.cmarkerHiddenVisualRegions = {}
    end

    for _, region in next, { btn:GetRegions() } do
        if region ~= keepRegion then
            if not btn.cmarkerHiddenVisualRegions[region] then
                btn.cmarkerHiddenVisualRegions[region] = region:GetAlpha()
            end
            region:SetAlpha(0)
        end
    end
end

local function RestoreButtonVisualRegions(btn)
    if not (btn and btn.cmarkerHiddenVisualRegions) then return end
    for region, alpha in pairs(btn.cmarkerHiddenVisualRegions) do
        if region and region.SetAlpha then
            region:SetAlpha(alpha)
        end
    end
    wipe(btn.cmarkerHiddenVisualRegions)
end

local function RestoreButtonOriginalState(btn)
    if not (btn and btn.cmarkerOriginalState) then return end

    local state = btn.cmarkerOriginalState
    btn:SetSize(state.width, state.height)
    btn:SetText(state.text or "")
    btn:SetScript("OnClick", state.onClick)
    btn:RegisterForClicks("AnyUp", "AnyDown")

    btn:ClearAllPoints()
    for _, p in ipairs(state.points or {}) do
        btn:SetPoint(p.point, p.relativeTo, p.relativePoint, p.xOfs, p.yOfs)
    end

    local insets = state.hitRectInsets
    if insets then
        btn:SetHitRectInsets(insets.left, insets.right, insets.top, insets.bottom)
    end
end

local function ResetSwatchButtonStyle(btn)
    if not btn then return end

    RestoreButtonVisualRegions(btn)
    RestoreButtonOriginalState(btn)

    if btn.cmarkerColorSwatch then
        btn.cmarkerColorSwatch:Hide()
    end
    if btn.cmarkerSwatchClickProxy then
        btn.cmarkerSwatchClickProxy:Disable()
        btn.cmarkerSwatchClickProxy:Hide()
        btn.cmarkerSwatchClickProxy:SetScript("OnClick", nil)
    end
end

local function IsCmarkerInitializer(initializer)
    return initializer == cmarkerSwatchInit
        or initializer == cmarkerResetInit
        or initializer == cmarkerSecondColorToggleInit
        or initializer == cmarkerSecondSwatchInit
        or initializer == cmarkerSecondResetInit
end

local function IsOwnedRowFrame(frame, expectedInitializer)
    return frame and frame.cmarkerInitializer == expectedInitializer
end

local function ClearRecycledFrameRefs(frame, initializer)
    if cmarkerSwatchFrame == frame and initializer ~= cmarkerSwatchInit then
        cmarkerSwatchFrame = nil
    end
    if cmarkerResetFrame == frame and initializer ~= cmarkerResetInit then
        cmarkerResetFrame = nil
    end
    if cmarkerSecondColorToggleFrame == frame and initializer ~= cmarkerSecondColorToggleInit then
        cmarkerSecondColorToggleFrame = nil
    end
    if cmarkerSecondSwatchFrame == frame and initializer ~= cmarkerSecondSwatchInit then
        cmarkerSecondSwatchFrame = nil
    end
    if cmarkerSecondResetFrame == frame and initializer ~= cmarkerSecondResetInit then
        cmarkerSecondResetFrame = nil
    end
end

local function ResetRowSharedState(row)
    if not row then return end
    row:SetAlpha(1)
    if row.Button then row.Button:Enable() end
    if row.Checkbox then row.Checkbox:Enable() end
end

local function UpdateSwatchColor()
    if not (cmarkerSwatchFrame and cmarkerSwatchFrame.Button) then return end
    EnsureDB()
    local r = CharacterMarkerDB.customColor.r or 1
    local g = CharacterMarkerDB.customColor.g or 1
    local b = CharacterMarkerDB.customColor.b or 1
    local tex = cmarkerSwatchFrame.Button.cmarkerColorSwatch
    if tex then tex:SetVertexColor(r, g, b, 1) end
end

local function UpdateSecondSwatchColor()
    if not (cmarkerSecondSwatchFrame and cmarkerSecondSwatchFrame.Button) then return end
    EnsureDB()
    local r = CharacterMarkerDB.secondCustomColor.r or 1
    local g = CharacterMarkerDB.secondCustomColor.g or 1
    local b = CharacterMarkerDB.secondCustomColor.b or 1
    local tex = cmarkerSecondSwatchFrame.Button.cmarkerColorSwatch
    if tex then tex:SetVertexColor(r, g, b, 1) end
end

local SWATCH_X_OFFSET = -12

local function PositionSwatchButton(row, btn)
    if not (row and row.Text and btn) then return end

    local function ApplyPosition()
        if not (btn:GetParent() and row.Text) then return end
        btn:ClearAllPoints()
        btn:SetPoint("LEFT", row.Text, "RIGHT", SWATCH_X_OFFSET, 0)
    end

    ApplyPosition()
    -- Blizzard can re-anchor these controls during the same frame.
    C_Timer.After(0, ApplyPosition)
end

UpdateColorRows = function()
    EnsureDB()
    local customColorEnabled = CharacterMarkerDB.useCustomColor
    local alpha = customColorEnabled and 1 or 0.35
    if IsOwnedRowFrame(cmarkerSwatchFrame, cmarkerSwatchInit) then
        cmarkerSwatchFrame:SetAlpha(alpha)
        if cmarkerSwatchFrame.Button then
            if customColorEnabled then
                cmarkerSwatchFrame.Button:Enable()
                if cmarkerSwatchFrame.Button.cmarkerSwatchClickProxy then
                    cmarkerSwatchFrame.Button.cmarkerSwatchClickProxy:Enable()
                end
            else
                cmarkerSwatchFrame.Button:Disable()
                if cmarkerSwatchFrame.Button.cmarkerSwatchClickProxy then
                    cmarkerSwatchFrame.Button.cmarkerSwatchClickProxy:Disable()
                end
            end
        end
    end
    if IsOwnedRowFrame(cmarkerResetFrame, cmarkerResetInit) then
        cmarkerResetFrame:SetAlpha(alpha)
        if cmarkerResetFrame.Button then
            if customColorEnabled then
                cmarkerResetFrame.Button:Enable()
            else
                cmarkerResetFrame.Button:Disable()
            end
        end
    end

    local secondRowsEnabled = CharacterMarkerDB.doubleArrow and CharacterMarkerDB.useSecondCustomColor
    local secondAlpha = secondRowsEnabled and 1 or 0.35

    if IsOwnedRowFrame(cmarkerSecondColorToggleFrame, cmarkerSecondColorToggleInit) then
        local toggleEnabled = CharacterMarkerDB.doubleArrow
        cmarkerSecondColorToggleFrame:SetAlpha(toggleEnabled and 1 or 0.35)
        if cmarkerSecondColorToggleFrame.Checkbox then
            if toggleEnabled then
                cmarkerSecondColorToggleFrame.Checkbox:Enable()
            else
                cmarkerSecondColorToggleFrame.Checkbox:Disable()
            end
        end
    end

    if IsOwnedRowFrame(cmarkerSecondSwatchFrame, cmarkerSecondSwatchInit) then
        cmarkerSecondSwatchFrame:SetAlpha(secondAlpha)
        if cmarkerSecondSwatchFrame.Button then
            if secondRowsEnabled then
                cmarkerSecondSwatchFrame.Button:Enable()
                if cmarkerSecondSwatchFrame.Button.cmarkerSwatchClickProxy then
                    cmarkerSecondSwatchFrame.Button.cmarkerSwatchClickProxy:Enable()
                end
            else
                cmarkerSecondSwatchFrame.Button:Disable()
                if cmarkerSecondSwatchFrame.Button.cmarkerSwatchClickProxy then
                    cmarkerSecondSwatchFrame.Button.cmarkerSwatchClickProxy:Disable()
                end
            end
        end
    end
    if IsOwnedRowFrame(cmarkerSecondResetFrame, cmarkerSecondResetInit) then
        cmarkerSecondResetFrame:SetAlpha(secondAlpha)
        if cmarkerSecondResetFrame.Button then
            if secondRowsEnabled then cmarkerSecondResetFrame.Button:Enable() else cmarkerSecondResetFrame.Button:Disable() end
        end
    end
end

-- Hook SettingsListElementMixin.Init: base mixin called for ALL list rows.
-- We identify our rows by initializer identity and cache the frame refs.
hooksecurefunc(SettingsListElementMixin, "Init", function(self, initializer)
    local wasOwned = IsCmarkerInitializer(self.cmarkerInitializer)
    local isOwned = IsCmarkerInitializer(initializer)

    self.cmarkerInitializer = initializer
    ClearRecycledFrameRefs(self, initializer)

    if not isOwned then
        if self.Button then
            ResetSwatchButtonStyle(self.Button)
        end
        if wasOwned then
            ResetRowSharedState(self)
        end
    end

    if initializer == cmarkerSwatchInit then
        cmarkerSwatchFrame = self
        local btn = self.Button
        if btn then
            SaveButtonOriginalState(btn)
            btn:SetText("")
            btn:SetSize(22, 20)
            btn:RegisterForClicks("LeftButtonUp")
            btn:SetHitRectInsets(0, 0, 0, 0)
            PositionSwatchButton(self, btn)
            if cmarkerMainSwatchOnClick then
                btn:SetScript("OnClick", cmarkerMainSwatchOnClick)
            end

            if not btn.cmarkerColorSwatch then
                btn.cmarkerColorSwatch = btn:CreateTexture(nil, "OVERLAY")
                btn.cmarkerColorSwatch:SetTexture("Interface/BUTTONS/WHITE8X8")
                btn.cmarkerColorSwatch:SetSize(14, 14)
                btn.cmarkerColorSwatch:SetPoint("LEFT", btn, "LEFT", 4, 0)
            end
            btn.cmarkerColorSwatch:Show()
            HideButtonVisualRegions(btn, btn.cmarkerColorSwatch)
            local proxy = EnsureSwatchClickProxy(btn, cmarkerMainSwatchOnClick)
            if proxy then
                proxy:Show()
                proxy:Enable()
            end
            UpdateSwatchColor()
        end
        UpdateColorRows()
    elseif initializer == cmarkerResetInit then
        cmarkerResetFrame = self
        UpdateColorRows()
    elseif initializer == cmarkerSecondColorToggleInit then
        cmarkerSecondColorToggleFrame = self
        UpdateColorRows()
    elseif initializer == cmarkerSecondSwatchInit then
        cmarkerSecondSwatchFrame = self
        local btn = self.Button
        if btn then
            SaveButtonOriginalState(btn)
            btn:SetText("")
            btn:SetSize(22, 20)
            btn:RegisterForClicks("LeftButtonUp")
            btn:SetHitRectInsets(0, 0, 0, 0)
            PositionSwatchButton(self, btn)
            if cmarkerSecondSwatchOnClick then
                btn:SetScript("OnClick", cmarkerSecondSwatchOnClick)
            end

            if not btn.cmarkerColorSwatch then
                btn.cmarkerColorSwatch = btn:CreateTexture(nil, "OVERLAY")
                btn.cmarkerColorSwatch:SetTexture("Interface/BUTTONS/WHITE8X8")
                btn.cmarkerColorSwatch:SetSize(14, 14)
                btn.cmarkerColorSwatch:SetPoint("LEFT", btn, "LEFT", 4, 0)
            end
            btn.cmarkerColorSwatch:Show()
            HideButtonVisualRegions(btn, btn.cmarkerColorSwatch)
            local proxy = EnsureSwatchClickProxy(btn, cmarkerSecondSwatchOnClick)
            if proxy then
                proxy:Show()
                proxy:Enable()
            end
            UpdateSecondSwatchColor()
        end
        UpdateColorRows()
    elseif initializer == cmarkerSecondResetInit then
        cmarkerSecondResetFrame = self
        UpdateColorRows()
    end
end)

local function callbackCustomColor(_, value)
    if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
    UpdateColorRows()
end

local function callbackSecondCustomColor(_, value)
    if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
    UpdateColorRows()
end

local function ShowColorPicker(initialR, initialG, initialB, onChanged, onCancelled)
    if not ColorPickerFrame and UIParentLoadAddOn then
        pcall(UIParentLoadAddOn, "Blizzard_ColorPicker")
    end
    if not ColorPickerFrame then
        return
    end

    local info = {
        hasOpacity = false,
        opacity = 1,
        r = initialR,
        g = initialG,
        b = initialB,
        swatchFunc = function()
            local r, g, b = ColorPickerFrame:GetColorRGB()
            onChanged(r, g, b)
        end,
        cancelFunc = function()
            onCancelled(initialR, initialG, initialB)
        end,
    }

    if ColorPickerFrame.SetupColorPickerAndShow then
        local ok = pcall(function()
            ColorPickerFrame:SetupColorPickerAndShow(info)
        end)
        if ok then
            return
        end
    end

    ColorPickerFrame:Hide()

    ColorPickerFrame.func = function()
        local r, g, b = ColorPickerFrame:GetColorRGB()
        onChanged(r, g, b)
    end
    ColorPickerFrame.cancelFunc = function(prev)
        if type(prev) == "table" then
            onCancelled(prev.r or initialR, prev.g or initialG, prev.b or initialB)
        else
            onCancelled(initialR, initialG, initialB)
        end
    end
    ColorPickerFrame.opacityFunc = nil
    ColorPickerFrame.hasOpacity = false
    ColorPickerFrame:SetColorRGB(initialR, initialG, initialB)
    ColorPickerFrame.previousValues = { r = initialR, g = initialG, b = initialB }
    ColorPickerFrame:Show()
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

    local resetPositionInit = CreateSettingsButtonInitializer(
        "", "Reset position to defaults",
        function()
            xOffsetSetting:SetValue(DEFAULTS.xOffset)
            yOffsetSetting:SetValue(DEFAULTS.yOffset)
            mountOffsetSetting:SetValue(DEFAULTS.mountOffset)
            refreshPosition()
        end,
        "Reset horizontal, vertical and mount offsets to their default values.",
        false
    )
    Settings.RegisterInitializer(category, resetPositionInit)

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
        ShowColorPicker(
            prevR,
            prevG,
            prevB,
            function(r, g, b)
                CharacterMarkerDB.customColor = { r = r, g = g, b = b }
                if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
                UpdateSwatchColor()
            end,
            function(r, g, b)
                CharacterMarkerDB.customColor = { r = r, g = g, b = b }
                if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
                UpdateSwatchColor()
            end
        )
    end
    cmarkerMainSwatchOnClick = OpenColorPicker

    -- Row: "Select color:  [■]"
    local swatchInit = CreateSettingsButtonInitializer(
        "    Select color:", "  ",
        function() OpenColorPicker() end,
        "Click the color square to pick a custom marker color.",
        false
    )
    cmarkerSwatchInit = swatchInit
    Settings.RegisterInitializer(category, swatchInit)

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
    cmarkerResetInit = resetInit
    Settings.RegisterInitializer(category, resetInit)

    local doubleArrowSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_DoubleArrow", "doubleArrow",
        CharacterMarkerDB, Settings.VarType.Boolean,
        "Double arrow", DEFAULTS.doubleArrow
    )
    doubleArrowSetting:SetValueChangedCallback(callbackDoubleArrow)
    Settings.CreateCheckbox(category, doubleArrowSetting,
        "Show a second arrow below the main arrow. Size and position are shared.")

    local secondColorSetting = Settings.RegisterAddOnSetting(
        category, "CMarker_UseSecondCustomColor", "useSecondCustomColor",
        CharacterMarkerDB, Settings.VarType.Boolean,
        "Use independent color for second arrow", DEFAULTS.useSecondCustomColor
    )
    secondColorSetting:SetValueChangedCallback(callbackSecondCustomColor)
    local secondColorToggleInit = Settings.CreateCheckbox(category, secondColorSetting,
        "Enable a separate color for the second arrow.")
    cmarkerSecondColorToggleInit = secondColorToggleInit

    local function OpenSecondColorPicker()
        EnsureDB()
        local prevR = CharacterMarkerDB.secondCustomColor.r
        local prevG = CharacterMarkerDB.secondCustomColor.g
        local prevB = CharacterMarkerDB.secondCustomColor.b
        ShowColorPicker(
            prevR,
            prevG,
            prevB,
            function(r, g, b)
                CharacterMarkerDB.secondCustomColor = { r = r, g = g, b = b }
                if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
                UpdateSecondSwatchColor()
            end,
            function(r, g, b)
                CharacterMarkerDB.secondCustomColor = { r = r, g = g, b = b }
                if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
                UpdateSecondSwatchColor()
            end
        )
    end
    cmarkerSecondSwatchOnClick = OpenSecondColorPicker

    local secondSwatchInit = CreateSettingsButtonInitializer(
        "    Second arrow color:", "  ",
        function() OpenSecondColorPicker() end,
        "Click the color square to pick a custom color for the second arrow.",
        false
    )
    cmarkerSecondSwatchInit = secondSwatchInit
    Settings.RegisterInitializer(category, secondSwatchInit)

    local secondResetInit = CreateSettingsButtonInitializer(
        "", "Reset second arrow color",
        function()
            local r, g, b = CharacterMarkerDB.customColor.r, CharacterMarkerDB.customColor.g, CharacterMarkerDB.customColor.b
            CharacterMarkerDB.secondCustomColor = { r = r, g = g, b = b }
            if _G.CharacterMarkerFrame_UpdateColor then _G.CharacterMarkerFrame_UpdateColor() end
            UpdateSecondSwatchColor()
        end,
        "Reset the second arrow custom color to match the main custom color.",
        false
    )
    cmarkerSecondResetInit = secondResetInit
    Settings.RegisterInitializer(category, secondResetInit)

    UpdateSwatchColor()
    UpdateSecondSwatchColor()
    UpdateColorRows()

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
