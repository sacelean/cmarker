-- CharPosition Options Panel
-- Settings panel accessible via Interface > AddOns > CharPosition

local myname, ns = ...
local myfullname = C_AddOns.GetAddOnMetadata(myname, "Title")

-- ============================================================================
-- Font Strings Helper
-- ============================================================================
local function makeFontString(frame, label, indented)
    local text = frame:CreateFontString(nil, "OVERLAY", indented and "GameFontNormalSmall" or "GameFontNormal")
    text:SetJustifyH("LEFT")
    text:SetText(label)
    if indented then
        text:SetPoint("LEFT", frame, 52, 0)
    else
        text:SetPoint("LEFT", frame, 17, 0)
    end
    text:SetPoint("RIGHT", frame, "CENTER", -85, 0)
    return text
end

local function makeHeader(parent, text)
    local header = CreateFrame("Frame", nil, parent)
    header:SetSize(400, 32)
    local title = header:CreateFontString("$parentTitle", "OVERLAY", "GameFontHighlightLarge")
    title:SetJustifyH("LEFT")
    title:SetTextColor(1, 1, 1)
    title:SetText(text)
    title:SetPoint("LEFT", header, 17, 0)

    local line = header:CreateTexture("$parentDivider", "ARTWORK")
    line:SetColorTexture(1, 1, 1, 0.5) -- White with 50% transparency
    line:SetSize(600, 1) -- Set width and height
    line:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -20)
    return header
end

local function makeTitle(parent, text)
    local title = CreateFrame("Frame", nil, parent)
    title.Text = makeFontString(title, text)
    title:SetSize(280, 26)
    title:SetPoint("RIGHT", parent)
    return title
end

-- ============================================================================
-- Checkbox Helper
-- ============================================================================
local makeCheckbox
do
    local function checkboxGetValue(self)
        return CharacterMarkerDB[self.key]
    end
    
    local function checkboxSetChecked(self)
        self:SetChecked(self:GetValue())
    end
    
    local function checkboxSetValue(self, checked)
        CharacterMarkerDB[self.key] = checked
        if self.callback then
            self.callback(self.key, checked)
        end
    end
    
    local function checkboxOnClick(self)
        local checked = self:GetChecked()
        PlaySound(checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
        self:SetValue(checked)
    end
    
    local function checkboxOnEnter(self)
        if self.tooltipText then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(self.tooltipText, nil, nil, nil, nil, true)
        end
        if self.tooltipRequirement then
            GameTooltip:AddLine(self.tooltipRequirement, 1.0, 1.0, 1.0, true)
            GameTooltip:Show()
        end
    end
    
    function makeCheckbox(parent, key, label, description, callback)
        local frame = CreateFrame("Frame", nil, parent)
        local check = CreateFrame("CheckButton", nil, frame, "InterfaceOptionsCheckButtonTemplate")
        
        check.key = key
        check.callback = callback
        check.GetValue = checkboxGetValue
        check.SetValue = checkboxSetValue
        
        check:SetScript("OnShow", checkboxSetChecked)
        check:SetScript("OnClick", checkboxOnClick)
        check:SetScript("OnEnter", checkboxOnEnter)
        check:SetScript("OnLeave", GameTooltip_Hide)
        
        check.tooltipText = label
        check.tooltipRequirement = description
        check:SetPoint("LEFT", frame, "CENTER", -90, 0)
        frame.Check = check
        
        frame.Text = makeFontString(frame, label, indented)
        frame:SetPoint("RIGHT", parent)
        frame:SetSize(280, 26)
        
        return frame
    end
end

-- ============================================================================
-- Slider Helper
-- ============================================================================
local function makeSlider(parent, key, label, minValue, maxValue, step, formatter, callback, indented)
    local frame = CreateFrame("Frame", nil, parent)
    
    frame.Slider = CreateFrame("Slider", nil, frame)
    frame.Slider:SetObeyStepOnDrag(true)
    frame.Slider:SetOrientation("HORIZONTAL")
    
    frame.Slider.Left = frame.Slider:CreateTexture()
    frame.Slider.Left:SetPoint("LEFT")
    
    frame.Slider.Right = frame.Slider:CreateTexture()
    frame.Slider.Right:SetPoint("RIGHT")
    
    frame.Slider.Middle = frame.Slider:CreateTexture()
    frame.Slider.Middle:SetPoint("TOPLEFT", frame.Slider.Left, "TOPRIGHT")
    frame.Slider.Middle:SetPoint("TOPRIGHT", frame.Slider.Right, "TOPLEFT")
    
    frame.Slider.Thumb = frame.Slider:CreateTexture()
    frame.Slider:SetThumbTexture(frame.Slider.Thumb)
    frame.Slider:SetSize(200, 19)
    
    frame.Slider.Left:SetAtlas("Minimal_SliderBar_Left", true)
    frame.Slider.Right:SetAtlas("Minimal_SliderBar_Right", true)
    frame.Slider.Middle:SetAtlas("_Minimal_SliderBar_Middle", true)
    frame.Slider.Thumb:SetAtlas("Minimal_SliderBar_Button", true)
    
    formatter = formatter or function(value)
        return string.format("%.0f", value)
    end
    
    frame.FormatValue = function(self, value)
        frame.RightText:SetText(formatter(value))
        frame.RightText:Show()
    end
    
    frame.Slider:SetScript("OnValueChanged", function(slider, value)
        frame:FormatValue(value)
        CharacterMarkerDB[key] = value
        if callback then
            callback(key, value)
        end
    end)
    
    frame.Slider:SetScript("OnMouseDown", function(slider)
        if slider:IsEnabled() then
            PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        end
    end)
    
    frame.OnStepperClicked = function(self, forward)
        local value = self.Slider:GetValue()
        if forward then
            self.Slider:SetValue(value + self.Slider:GetValueStep())
        else
            self.Slider:SetValue(value - self.Slider:GetValueStep())
        end
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end
    
    frame.Back = CreateFrame("Button", nil, frame)
    frame.Back:SetSize(11, 19)
    frame.Back:SetPoint("RIGHT", frame.Slider, "LEFT", -4, 0)
    frame.Back.Background = frame.Back:CreateTexture(nil, "BACKGROUND")
    frame.Back.Background:SetPoint("CENTER")
    frame.Back:SetScript("OnClick", function()
        frame:OnStepperClicked(false)
    end)
    
    frame.Forward = CreateFrame("Button", nil, frame)
    frame.Forward:SetSize(11, 19)
    frame.Forward:SetPoint("LEFT", frame.Slider, "RIGHT", 4, 0)
    frame.Forward.Background = frame.Forward:CreateTexture(nil, "BACKGROUND")
    frame.Forward.Background:SetPoint("CENTER")
    frame.Forward:SetScript("OnClick", function()
        frame:OnStepperClicked(true)
    end)
    
    frame.Back.Background:SetAtlas("Minimal_SliderBar_Button_Left", true)
    frame.Forward.Background:SetAtlas("Minimal_SliderBar_Button_Right", true)
    
    frame.RightText = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.RightText:SetPoint("LEFT", frame.Slider, "RIGHT", 25, 0)
    
    frame.Slider:SetWidth(250)
    frame.Slider:SetPoint("LEFT", frame, "CENTER", -80, 3)
    
    frame.Text = makeFontString(frame, label, indented)
    frame:SetSize(280, 26)
    
    frame:SetScript("OnShow", function(self)
        if self.initialized then
            return
        end
        
        -- Ensure value exists in DB with default value
        local value = CharacterMarkerDB[key]
        if value == nil then
            -- Set default value if not present
            if key == "size" then
                value = 47
            elseif key == "xOffset" or key == "yOffset" then
                value = 0
            else
                value = minValue
            end
            CharacterMarkerDB[key] = value
        end
        
        local steps = (step and (maxValue - minValue) / step) or 100
        
        self.Slider:SetMinMaxValues(minValue, maxValue)
        self.Slider:SetValueStep((maxValue - minValue) / steps)
        self.Slider:SetValue(value)
        self:FormatValue(value)
        
        self.initialized = true
    end)
    
    frame:SetPoint("RIGHT", parent)
    
    return frame
end

-- ============================================================================
-- Checkbox List Helper
-- ============================================================================
local function makeCheckboxList(parent, checkboxes, previous, callback)
    for _, data in ipairs(checkboxes) do
        if data then
            local control
            if data[1] then
                control = makeCheckbox(parent, data[1], data[2], data[3], callback)
            else
                control = makeTitle(parent, data[2])
            end
            control:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -4)
            previous = control
        end
    end
    return previous
end

-- ============================================================================
-- Config Panel Helper
-- ============================================================================
local function makeConfigPanel(name, parent)
    local frame = CreateFrame("Frame")
    
    -- Guardar un snapshot de los valores actuales para cancelar si es necesario
    local savedValues = {
        enabled = CharacterMarkerDB.enabled,
        size = CharacterMarkerDB.size,
        xOffset = CharacterMarkerDB.xOffset,
        yOffset = CharacterMarkerDB.yOffset,
        onlyCombat = CharacterMarkerDB.onlyCombat,
        autoOffset = CharacterMarkerDB.autoOffset,
        useCustomColor = CharacterMarkerDB.useCustomColor,
        customColor = CharacterMarkerDB.customColor and { r=CharacterMarkerDB.customColor.r, g=CharacterMarkerDB.customColor.g, b=CharacterMarkerDB.customColor.b },
    }
    
    frame.OnCommit = function(self)
        -- Los cambios ya se guardan automáticamente en CharacterMarkerDB
        -- Este callback confirma los cambios
    end
    
    frame.OnDefault = function(self)
        -- Resetear a valores por defecto
        CharacterMarkerDB.enabled = true
        CharacterMarkerDB.size = 47
        CharacterMarkerDB.xOffset = 0
        CharacterMarkerDB.yOffset = 0
        CharacterMarkerDB.onlyCombat = false
        CharacterMarkerDB.autoOffset = true
        CharacterMarkerDB.useCustomColor = false
        CharacterMarkerDB.customColor = { r=1, g=1, b=1 }
        -- Refrescar las controles
        if frame.OnRefresh then
            frame:OnRefresh()
        end
        -- Actualizar el color picker cuando se resetea
        UpdateColorButton()
    end
    
    frame.OnRefresh = function(self)
        -- Refrescar todos los controles con los valores actuales
        -- (Los controles se actualizarán automáticamente)
    end
    
    local category, layout
    if parent then
        local parentcategory = Settings.GetCategory(parent)
        category, layout = Settings.RegisterCanvasLayoutSubcategory(parentcategory, frame, name)
    else
        category, layout = Settings.RegisterCanvasLayoutCategory(frame, name)
        Settings.RegisterAddOnCategory(category)
    end
    
    layout:AddAnchorPoint("TOPLEFT", 10, -10)
    layout:AddAnchorPoint("BOTTOMRIGHT", -10, 10)
    
    frame:Hide()
    
    return frame, category
end

-- ============================================================================
-- Setup Config
-- ============================================================================
local categoryID

local CreateOptionsPanel
function CreateOptionsPanel()
    local function refreshPosition(_, value)
        if _G.CharacterMarkerFrame_RepositionMarker then
            _G.CharacterMarkerFrame_RepositionMarker()
        end
    end
    
    local function callbackEnabled(key, value)
        if value then
            if CharacterMarkerDB.onlyCombat and not InCombatLockdown() then return end
            if _G.CharacterMarkerFrame_Enable then
                _G.CharacterMarkerFrame_Enable()
            end
        else
            if _G.CharacterMarkerFrame_Disable then
                _G.CharacterMarkerFrame_Disable()
            end
        end
    end
    
    local function callbackCombatOnly(key, value)
        if value and not InCombatLockdown() then
            if _G.CharacterMarkerFrame_Disable then
                _G.CharacterMarkerFrame_Disable()
            end
        elseif not value and CharacterMarkerDB.enabled then
            if _G.CharacterMarkerFrame_Enable then
                _G.CharacterMarkerFrame_Enable()
            end
        end
    end
    
    local function callbackAutoOffset(key, value)
        if value then
            -- Cuando se activa auto offset, resetear el offset manual a 0
            CharacterMarkerDB.yOffset = 0
            if _G.CharacterMarkerFrame_StartZoomTicker then
                _G.CharacterMarkerFrame_StartZoomTicker()
            end
        else
            if _G.CharacterMarkerFrame_StopZoomTicker then
                _G.CharacterMarkerFrame_StopZoomTicker()
            end
        end
        refreshPosition()
    end
    
    local function callbackCustomColor(key, value)
        if _G.CharacterMarkerFrame_UpdateColor then
            _G.CharacterMarkerFrame_UpdateColor()
        end
    end
    
    -- Main panel
    local frame, category = makeConfigPanel(myfullname)
    categoryID = category:GetID()
    
    local title = makeHeader(frame, "CharPosition - Arrow Marker Controller - Cmarker")
    title:SetPoint("TOPLEFT", frame)
    
    -- Subtitle/version info
    local subtitle = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    subtitle:SetJustifyH("LEFT")
    subtitle:SetText("v1.3.0 • Keep track of your position with style")
    subtitle:SetTextColor(0.7, 0.7, 0.7)
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 20, -2)
    
    -- Crear checkboxes manualmente con callbacks específicos
    local enabledCheckbox = makeCheckbox(frame, "enabled", "Enable CharacterMarker", "Toggle the arrow marker on/off", callbackEnabled)
    enabledCheckbox:SetPoint("TOPLEFT", subtitle, "BOTTOMLEFT", -20, -20)
    
    local combatCheckbox = makeCheckbox(frame, "onlyCombat", "Combat only", "Only show marker while in combat", callbackCombatOnly)
    combatCheckbox:SetPoint("TOPLEFT", enabledCheckbox, "BOTTOMLEFT", 0, -4)
    
    local autoCheckbox = makeCheckbox(frame, "autoOffset", "Auto offset (zoom-based)", "Adjust position based on camera zoom", callbackAutoOffset)
    autoCheckbox:SetPoint("TOPLEFT", combatCheckbox, "BOTTOMLEFT", 0, -4)
    
    local useCustomColorCheckbox  -- Será definido después de UpdateColorButton
    
    -- Placeholder for color picker frame - will be positioned after useCustomColorCheckbox is created
    local colorPickerFrame
    local colorPickerBtn
    local colorPickerLabel
    local resetColorBtn  -- Placeholder para el botón reset
    
    -- Actualizar el botón de color
    local function UpdateColorButton()
        if not CharacterMarkerDB.customColor then
            CharacterMarkerDB.customColor = { r = 1, g = 1, b = 1 }
        end
        
        local r = CharacterMarkerDB.customColor.r or 1
        local g = CharacterMarkerDB.customColor.g or 1
        local b = CharacterMarkerDB.customColor.b or 1
        
        -- Actualizar la apariencia del label, botón y botón reset
        if colorPickerLabel then
            -- Si useCustomColor está desactivado, mostrar gris/desactivado
            if not CharacterMarkerDB.useCustomColor then
                colorPickerLabel:SetTextColor(0.5, 0.5, 0.5)
            else
                -- Si está activado, mostrar en blanco
                colorPickerLabel:SetTextColor(1, 1, 1)
            end
        end
        
        if colorPickerBtn and colorPickerBtn.tex then
            -- Si useCustomColor está desactivado, mostrar gris/desactivado
            if not CharacterMarkerDB.useCustomColor then
                colorPickerBtn.tex:SetVertexColor(0.5, 0.5, 0.5, 1)
                colorPickerBtn:Disable()
            else
                -- Si está activado, mostrar el color actual
                colorPickerBtn.tex:SetVertexColor(r, g, b, 1)
                colorPickerBtn:Enable()
            end
        end
        
        if resetColorBtn then
            -- También deshabilitar el botón reset
            if not CharacterMarkerDB.useCustomColor then
                resetColorBtn:Disable()
            else
                resetColorBtn:Enable()
            end
        end
    end
    -- UpdateColorButton will be called at the end after all elements are created
    
    -- Now create the useCustomColor checkbox with its callback that uses UpdateColorButton
    local function callbackUseCustomColor(key, value)
        -- Update color when toggling custom color option
        if _G.CharacterMarkerFrame_UpdateColor then
            _G.CharacterMarkerFrame_UpdateColor()
        end
        -- Update color picker button appearance
        UpdateColorButton()
    end
    
    useCustomColorCheckbox = makeCheckbox(frame, "useCustomColor", "Use Custom Color", "Enable custom color instead of class color", callbackUseCustomColor)
    useCustomColorCheckbox:SetPoint("TOPLEFT", autoCheckbox, "BOTTOMLEFT", 0, -4)
    local last = useCustomColorCheckbox
    
    -- Now create the color picker frame
    colorPickerFrame = CreateFrame("Frame", nil, frame)
    colorPickerFrame:SetSize(280, 26)
    colorPickerFrame:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -4)
    
    colorPickerLabel = colorPickerFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    colorPickerLabel:SetJustifyH("LEFT")
    colorPickerLabel:SetText("Marker Color")
    colorPickerLabel:SetPoint("LEFT", colorPickerFrame, 20, 0)
    
    colorPickerBtn = CreateFrame("Button", nil, colorPickerFrame)
    colorPickerBtn:SetSize(40, 20)
    colorPickerBtn:SetPoint("LEFT", colorPickerLabel, "RIGHT", 10, 0)
    colorPickerBtn.tex = colorPickerBtn:CreateTexture(nil, "BACKGROUND")
    colorPickerBtn.tex:SetAllPoints(colorPickerBtn)
    colorPickerBtn.tex:SetTexture("Interface/BUTTONS/WHITE8X8")
    
    colorPickerBtn:SetScript("OnClick", function(self)
        -- Ensure customColor exists
        if not CharacterMarkerDB.customColor then
            CharacterMarkerDB.customColor = { r = 1, g = 1, b = 1 }
        end
        
        local r = CharacterMarkerDB.customColor.r or 1
        local g = CharacterMarkerDB.customColor.g or 1
        local b = CharacterMarkerDB.customColor.b or 1
        
        -- Callback when color is changed
        local function OnColorChanged()
            local r2, g2, b2 = ColorPickerFrame:GetColorRGB()
            if r2 and g2 and b2 then
                CharacterMarkerDB.customColor = { r = r2, g = g2, b = b2 }
                UpdateColorButton()
                callbackCustomColor()
            end
        end
        
        -- Callback when color picker is cancelled
        local function OnCancel()
            -- Restore by re-updating button from DB
            UpdateColorButton()
        end
        
        -- Show the color picker with correct parameters
        ColorPickerFrame:SetupColorPickerAndShow({
            swatchFunc = OnColorChanged,
            opacityFunc = nil,
            cancelFunc = OnCancel,
            hasOpacity = false,
            opacity = 1,
            r = r,
            g = g,
            b = b,
        })
    end)
    
    last = colorPickerFrame
    
    
    -- Reset to class color button
    resetColorBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    resetColorBtn:SetSize(140, 22)
    resetColorBtn:SetPoint("LEFT", colorPickerFrame, "RIGHT", 20, 0)
    resetColorBtn:SetText("Reset to Class Color")
    resetColorBtn:SetScript("OnClick", function(self)
        -- Get class color
        local classR, classG, classB
        local _, classToken = UnitClass("player")
        if classToken then
            local src = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classToken])
                     or (RAID_CLASS_COLORS   and RAID_CLASS_COLORS[classToken])
            if src then
                classR, classG, classB = src.r, src.g, src.b
            end
        end
        
        -- Fallback to white if can't get class color
        classR = classR or 1
        classG = classG or 1
        classB = classB or 1
        
        -- Set the color
        CharacterMarkerDB.customColor = { r = classR, g = classG, b = classB }
        UpdateColorButton()
        callbackCustomColor()
    end)
    
    last = resetColorBtn
    
    -- Size slider
    local sizeSlider = makeSlider(
        frame, "size", "Size",
        10, 200, 1,
        function(value)
            return string.format("%.0f", value)
        end,
        function(key, value)
            if _G.CharacterMarkerFrame_ResizeMarker then
                _G.CharacterMarkerFrame_ResizeMarker()
            end
        end,
        false
    )
    sizeSlider:SetPoint("TOPLEFT", colorPickerFrame, "BOTTOMLEFT", 0, -20)
    
    -- Horizontal offset slider
    local horizontalSlider = makeSlider(
        frame, "xOffset", "Horizontal Offset",
        -200, 200, 1,
        function(value)
            return string.format("%.0f", value)
        end,
        refreshPosition,
        false
    )
    horizontalSlider:SetPoint("TOPLEFT", sizeSlider, "BOTTOMLEFT", 0, -4)
    
    -- Position offset slider
    local offsetSlider = makeSlider(
        frame, "yOffset", "Vertical Offset",
        -200, 200, 1,
        function(value)
            return string.format("%.0f", value)
        end,
        refreshPosition,
        false
    )
    offsetSlider:SetPoint("TOPLEFT", horizontalSlider, "BOTTOMLEFT", 0, -4)
    
    -- Reset button
    local resetBtn = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    resetBtn:SetSize(160, 22)
    resetBtn:SetPoint("TOPLEFT", offsetSlider, "BOTTOMLEFT", 30, -16)
    resetBtn:SetText("Reset to Defaults")
    resetBtn:SetScript("OnClick", function(self)
        -- Resetear todos los valores en la base de datos
        CharacterMarkerDB.enabled = true
        CharacterMarkerDB.size = 47
        CharacterMarkerDB.xOffset = 0
        CharacterMarkerDB.yOffset = 0
        CharacterMarkerDB.onlyCombat = false
        CharacterMarkerDB.autoOffset = true
        CharacterMarkerDB.useCustomColor = false
        
        -- Reset color to class color (white as fallback)
        local classR, classG, classB = 1, 1, 1
        local _, classToken = UnitClass("player")
        if classToken then
            local src = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[classToken])
                     or (RAID_CLASS_COLORS   and RAID_CLASS_COLORS[classToken])
            if src then
                classR, classG, classB = src.r, src.g, src.b
            end
        end
        CharacterMarkerDB.customColor = { r=classR, g=classG, b=classB }
        
        -- Actualizar los checkboxes (acceder al CheckButton interno)
        enabledCheckbox.Check:SetChecked(true)
        combatCheckbox.Check:SetChecked(false)
        autoCheckbox.Check:SetChecked(true)
        useCustomColorCheckbox.Check:SetChecked(false)
        
        -- Actualizar los sliders
        sizeSlider.Slider:SetValue(47)
        horizontalSlider.Slider:SetValue(0)
        offsetSlider.Slider:SetValue(0)
        
        -- Actualizar el color picker
        UpdateColorButton()
        
        -- Ejecutar los callbacks para aplicar los cambios
        callbackEnabled("enabled", true)
        callbackCombatOnly("onlyCombat", false)
        callbackAutoOffset("autoOffset", true)
        callbackCustomColor()

    end)
    
    -- Info note
    local note = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    note:SetPoint("BOTTOMLEFT", frame, 10, 10)
    note:SetTextColor(0.6, 0.8, 1)
    note:SetText("Changes are applied immediately. Use the reset button to restore defaults.")
    
    -- Call UpdateColorButton after all UI elements are created
    UpdateColorButton()
end

-- ============================================================================
-- Initialization
-- ============================================================================
local optFrame = CreateFrame("Frame")
optFrame:RegisterEvent("PLAYER_LOGIN")
optFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        C_Timer.After(0.5, function()
            if Settings and Settings.RegisterCanvasLayoutCategory then
                CreateOptionsPanel()
            end
        end)
        self:UnregisterEvent("PLAYER_LOGIN")
    end
end)

-- EOF
