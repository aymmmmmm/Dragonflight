DFUI:NewDefaults("Gui-superwow", {
    enabled = {true},
})

DFUI:NewDefaults("SuperWoW", {
    enabled = {true},
    autoloot = {false},
    shiftloot = {false},
    clickthrough = {false},
    fov = {1.5},
    resetFov = {false}, -- 仅在玩家主动恢复默认视野后的下一次重载生效
    backgroundsound = {false},
    lootSparkle = {false},
    selectionCircleStyle = {1},
    uncapSounds = {false},
    macroExtend = {true},
    spellLink = {true},
    mouseoverCast = {true},
    guidCombatText = {true},
    enchantLink = {true},
    chatBubbles = {true},
})

-- 两种法术书共用。缺失法术 ID 时插入可读文字，不把链接操作降级为施法。
function DFUI:InsertSpellLink(index, bookType)
    if not IsShiftKeyDown() then return false end
    local macro = MacroFrameText and MacroFrameText:IsVisible()
    local super = SuperMacroFrame and SuperMacroFrame:IsVisible()
    if not super and not macro and (not ChatFrameEditBox or not ChatFrameEditBox:IsVisible()) then return false end
    -- Once a text destination is active a missing index must not fall through
    -- to the original spell button action, even while the book is refreshing.
    if not index or not bookType then
        DEFAULT_CHAT_FRAME:AddMessage("[DFUI] 法术书正在更新，请稍后再试。")
        return true
    end
    local name, rank, id = GetSpellName(index, bookType)
    if not name then
        DEFAULT_CHAT_FRAME:AddMessage("[DFUI] 暂时无法读取法术，请重试。")
        return true
    end
    if super then
        if not SuperMacroFrame_InsertText then
            DEFAULT_CHAT_FRAME:AddMessage("[DFUI] 宏编辑器尚未就绪。")
            return true
        end
        if rank and rank ~= "" then name = name .. "(" .. rank .. ")" end
        if IsControlKeyDown() then name = '"' .. name .. '"'
        elseif not IsAltKeyDown() then name = "\n" .. SLASH_CAST1 .. " " .. name end
        SuperMacroFrame_InsertText(name)
    elseif macro then
        MacroFrameText:Insert(name .. (rank and rank ~= "" and "("..rank..")" or ""))
    elseif SUPERWOW_VERSION and DFUI:GetTempDB("SuperWoW", "spellLink") and tonumber(id) and tonumber(id) > 0 then
        local label = name
        if SpellInfo then
            label = SpellInfo(tonumber(id))
            if not label or label == "" then
                DEFAULT_CHAT_FRAME:AddMessage("[DFUI] 法术链接暂不可用，请重试。")
                return true
            end
        end
        ChatFrameEditBox:Insert("|cffffffff|Henchant:" .. id .. "|h[" .. label .. "]|h|r")
    else
        if SUPERWOW_VERSION and DFUI:GetTempDB("SuperWoW", "spellLink") then
            DEFAULT_CHAT_FRAME:AddMessage("[DFUI] 暂无法读取法术 ID，已插入名称。")
        end
        ChatFrameEditBox:Insert(name)
    end
    return true
end

DFUI:NewMod("Gui-superwow", 3, function()
    local Base = DFUI.gui.Base
    local panel = Base.scrollChildren[6]
    local index,options,ordered=DFUI.gui.Settings,{},{}
    local function option(key,group,title,desc)
        local r=index:Add("SuperWoW",key,6,group,title,desc)
        table.insert(ordered,r)
        return r
    end
    options.autoloot=option("autoloot","拾取设置","自动拾取（SuperWoW）","")
    options.shiftloot=option("shiftloot","拾取设置","按住 Shift 时手动拾取","按住 Shift 手动拾取，松开时自动拾取。优先于「界面 → 拾取与投骰」中的自动拾取设置。")
    options.clickthrough=option("clickthrough","拾取设置","点击穿透尸体","点击重叠的尸体时，可拾取下方尸体上的物品。")
    options.lootSparkle=option("lootSparkle","拾取设置","战利品闪光效果","")
    options.fov=option("fov","视觉设置","视野范围（需重载）","调整游戏画面的可见范围。")
    options.selectionCircleStyle=option("selectionCircleStyle","视觉设置","选择光圈样式","")
    options.backgroundsound=option("backgroundsound","声音设置","背景声音","游戏在后台运行时继续播放声音。")
    options.uncapSounds=option("uncapSounds","声音设置","增加声音通道数","开启时设为 64 个通道，关闭时恢复开启前记录的通道数。")
    local enhFeatures = {
        {key = "castTracking", label = "施法追踪", desc = "按施法者追踪施法和引导进度，重载界面后生效。"},
        {key = "macroExtend",    label = "扩展宏上限至 511 字符",       desc = "将宏编辑框的字符上限从 255 提高至 511。"},
        {key = "spellLink",      label = "按住 Shift 点击法术插入链接",   desc = "打开聊天输入框后，在法术书中按住 Shift 点击法术。无法获取法术编号时插入名称。"},
        {key = "mouseoverCast",  label = "鼠标指向目标",        desc = "鼠标悬停在单位框架上时，宏可使用 mouseover 指向该单位。"},
        {key = "guidCombatText", label = "战斗文字显示角色名",        desc = "将战斗文字中的角色编号替换为按职业着色的角色名。"},
        {key = "enchantLink",    label = "转换附魔链接",     desc = "将法术链接转换为附魔链接，以正确显示附魔信息。"},
        {key = "chatBubbles",    label = "增强聊天气泡",        desc = "聊天气泡显示密语、小队、团队和战场消息"},
    }
    for _,item in ipairs(enhFeatures) do
        option(item.key,"增强功能",item.label,item.desc)
    end
    local SS = DFUI.tools.ScaledSize

    local Setup = {
        init = false,
        lootFrame = nil,
        controls = {},

        -- original function refs for hooks
        origSetItemRef = nil,
        origSpellButton_OnClick = nil,
        origUnitFrame_OnEnter = nil,
        origUnitFrame_OnLeave = nil,
        origCombatText_AddMessage = nil,
    }

    --=================
    -- SUPERWOW FUNCTIONS
    --=================

    function Setup:ApplyAutoloot()
        if self.lootFrame then self.lootFrame:SetScript("OnUpdate", nil) end
        if not SUPERWOW_VERSION or type(SetAutoloot) ~= "function" then return end
        local last
        local function update()
            if not SUPERWOW_VERSION or type(SetAutoloot) ~= "function" then return end
            local value = DFUI:ShouldAutoLoot(true) and 1 or 0
            if value ~= last then SetAutoloot(value) last = value end
        end
        update()
        self.lootFrame = self.lootFrame or CreateFrame("Frame")
        self.lootFrame:SetScript("OnUpdate", DFUI:GetTempDB("SuperWoW", "shiftloot") and update or nil)
    end

    function Setup:ApplyClickthrough()
        if not SUPERWOW_VERSION or type(Clickthrough)~="function" then return end
        local val = DFUI:GetTempDB("SuperWoW", "clickthrough")
        Clickthrough(val and 1 or 0)
    end

    function Setup:ApplyFov()
        if not SUPERWOW_VERSION then return end
        local val = DFUI:GetTempDB("SuperWoW", "fov")
        SetCVar("FoV", val or 1.5)
        self.fovApplied = val ~= DFUI.defaults.SuperWoW.fov[1]
    end

    function Setup:ApplyBackgroundSound()
        if not SUPERWOW_VERSION then return end
        local val = DFUI:GetTempDB("SuperWoW", "backgroundsound")
        SetCVar("BackgroundSound", val and "1" or "0")
    end

    function Setup:ApplyLootSparkle()
        if not SUPERWOW_VERSION then return end
        local val = DFUI:GetTempDB("SuperWoW", "lootSparkle")
        SetCVar("LootSparkle", val and "1" or "0")
    end

    function Setup:ApplySelectionCircle()
        if not SUPERWOW_VERSION then return end
        local val = DFUI:GetTempDB("SuperWoW", "selectionCircleStyle")
        SetCVar("SelectionCircleStyle", tostring(val or 1))
    end

    local channels = {"SoundSoftwareChannels", "SoundMaxHardwareChannels"}
    local function readChannel(key)
        if not GetCVar then return end
        local ok, value = pcall(GetCVar, key)
        if ok and tonumber(value) then return tostring(value) end
    end

    function Setup:ApplyUncapSounds()
        if not SUPERWOW_VERSION then return end
        local saved = DFUI_DB_SETUP.superwowChannels
        if DFUI:GetTempDB("SuperWoW", "uncapSounds") then
            -- 登录或重载时不能用已经放大的通道数覆盖原值。
            if type(saved) ~= "table" then
                saved = {}
                DFUI_DB_SETUP.superwowChannels = saved
            end
            for _,key in ipairs(channels) do
                local value = readChannel(key)
                if value and tonumber(value) ~= 64 then saved[key] = value end
            end
            SetCVar("UncapSounds", "1")
            for _,key in ipairs(channels) do SetCVar(key, "64") end
        else
            SetCVar("UncapSounds", "0")
            if type(saved) == "table" then
                for _,key in ipairs(channels) do
                    if tonumber(saved[key]) and tonumber(readChannel(key) or "") == 64 then
                        SetCVar(key, saved[key])
                    end
                end
            end
            DFUI_DB_SETUP.superwowChannels = nil
        end
    end

    -- 旧档案也会补齐所有默认值。只有非默认项代表已有配置。
    local clientOptions = {
        autoloot=Setup.ApplyAutoloot, shiftloot=Setup.ApplyAutoloot,
        clickthrough=Setup.ApplyClickthrough, fov=Setup.ApplyFov,
        backgroundsound=Setup.ApplyBackgroundSound, lootSparkle=Setup.ApplyLootSparkle,
        selectionCircleStyle=Setup.ApplySelectionCircle, uncapSounds=Setup.ApplyUncapSounds,
    }
    function Setup:ApplySetting(key)
        if key == "fov" then
            DFUI:SetTempDBNoCallback("SuperWoW", "resetFov",
                self.fovApplied == true and DFUI:GetTempDB("SuperWoW", key) == DFUI.defaults.SuperWoW.fov[1])
            return
        end
        local apply = clientOptions[key]
        if apply and SUPERWOW_VERSION then apply(self) end
    end
    function Setup:ApplySavedSettings()
        local applied = {}
        for key,apply in pairs(clientOptions) do
            local value = DFUI:GetTempDB("SuperWoW", key)
            local reset = key == "fov" and DFUI:GetTempDB("SuperWoW", "resetFov")
            if value ~= nil and (reset or value ~= DFUI.defaults.SuperWoW[key][1]) and not applied[apply] then
                apply(self)
                if reset then DFUI:SetTempDBNoCallback("SuperWoW", "resetFov", false) end
                applied[apply] = true
            end
        end
    end

    function Setup:ApplyMacroExtend()
        if not SUPERWOW_VERSION then return end
        if DFUI:GetTempDB("SuperWoW", "macroExtend") then
            if MacroFrame_LoadUI then MacroFrame_LoadUI() end
            if MacroFrameText then
                MacroFrameText:SetMaxLetters(511)
            end
            _G.MACROFRAME_CHAR_LIMIT = "已使用 %d/511 个字符"
        end
    end

    function Setup:ApplyChatBubbles()
        if not SUPERWOW_VERSION then return end
        if DFUI:GetTempDB("SuperWoW", "chatBubbles") then
            _G.OPTION_TOOLTIP_PARTY_CHAT_BUBBLES = "显示密语、小队、团队和战场聊天文本在角色头顶的气泡中。"
            _G.PARTY_CHAT_BUBBLES_TEXT = "显示密语和团队聊天气泡"
        end
    end

    function Setup:InstallHooks()
        if not SUPERWOW_VERSION then return end

        self:ApplyMacroExtend()
        self:ApplyChatBubbles()

        -- Hook SetItemRef: convert spell: to enchant: (checks enchantLink setting)
        if not self.origSetItemRef and SetItemRef then
            self.origSetItemRef = SetItemRef
            _G.SetItemRef = function(link, text, button)
                if type(link) == "string" and DFUI:GetTempDB("SuperWoW", "enchantLink") then
                    link = string.gsub(link, "^spell:", "enchant:")
                end
                return Setup.origSetItemRef(link, text, button)
            end
        end

        -- Hook SpellButton_OnClick: shift-click spell link in chat (checks spellLink setting)
        if not self.origSpellButton_OnClick and SpellButton_OnClick then
            self.origSpellButton_OnClick = SpellButton_OnClick
            _G.SpellButton_OnClick = function(drag)
                -- Preserve the native SuperMacro handler, including its checked state.
                if not drag and IsShiftKeyDown() and this
                    and not (SuperMacroFrame and SuperMacroFrame:IsVisible()) then
                    local bookId = SpellBook_GetSpellID and SpellBook_GetSpellID(this:GetID())
                    if DFUI:InsertSpellLink(bookId, SpellBookFrame and SpellBookFrame.bookType) then return end
                end
                return Setup.origSpellButton_OnClick(drag)
            end
        end

        -- Hook UnitFrame_OnEnter/OnLeave: mouseover casting (checks mouseoverCast setting)
        if not self.origUnitFrame_OnEnter and UnitFrame_OnEnter then
            self.origUnitFrame_OnEnter = UnitFrame_OnEnter
            _G.UnitFrame_OnEnter = function()
                Setup.origUnitFrame_OnEnter()
                if SetMouseoverUnit and this and this.unit and DFUI:GetTempDB("SuperWoW", "mouseoverCast") then
                    Setup.mouseoverActive = true
                    SetMouseoverUnit(this.unit)
                end
            end
        end

        if not self.origUnitFrame_OnLeave and UnitFrame_OnLeave then
            self.origUnitFrame_OnLeave = UnitFrame_OnLeave
            _G.UnitFrame_OnLeave = function()
                Setup.origUnitFrame_OnLeave()
                if Setup.mouseoverActive and SetMouseoverUnit then
                    Setup.mouseoverActive = false
                    SetMouseoverUnit()
                end
            end
        end

        -- Hook CombatText_AddMessage: GUID -> name conversion (checks guidCombatText setting)
        if not self.origCombatText_AddMessage and CombatText_AddMessage then
            self.origCombatText_AddMessage = CombatText_AddMessage
            _G.CombatText_AddMessage = function(message, scrollFunction, r, g, b, displayType, isStaggered)
                if type(message) == "string" and DFUI:GetTempDB("SuperWoW", "guidCombatText") then
                    local newMessage = string.gsub(message, "(%s%[)(0x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x)(%])", function(bracket1, hex, bracket2)
                        if UnitIsUnit(hex, "player") or not UnitName(hex) then return bracket1..hex..bracket2
                        else
                            local _, class = UnitClass(hex)
                            if not class then return " [" .. UnitName(hex) .. "]" end
                            local c = RAID_CLASS_COLORS[class]
                            if not c then return " [" .. UnitName(hex) .. "]" end
                            local color = string.format("ff%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
                            return " [|c" .. color .. UnitName(hex) .. "|r]"
                        end
                    end)
                    return Setup.origCombatText_AddMessage(newMessage, scrollFunction, r, g, b, displayType, isStaggered)
                else
                    return Setup.origCombatText_AddMessage(message, scrollFunction, r, g, b, displayType, isStaggered)
                end
            end
        end
    end

    --=================
    -- GUI HELPERS
    --=================

    local PANEL_WIDTH = 680
    local PANEL_INSET = 15
    local ITEM_HEIGHT = 34
    local DESC_COLOR = DFUI.Typography.hint
    local GOLD_COLOR = {1, 0.82, 0}

    local CreateCategoryPanel = DFUI.gui.SettingsSkin.Group

    -- Create a checkbox row inside a category panel, returns checkbox and inner yOffset consumed
    local function AddCheckboxRow(catPanel, innerY, key, label, desc, onClick)
        local cb = T.CreateIndiCheckbox(catPanel,nil,options[key] and options[key].title or label)
        cb:SetPoint("TOPLEFT", catPanel, "TOPLEFT", PANEL_INSET, -innerY)
        cb:SetChecked(DFUI:GetTempDB("SuperWoW", key))

        if onClick then
            cb:SetScript("OnClick", onClick)
        else
            local k = key
            cb:SetScript("OnClick", function()
                local checked = this:GetChecked() and true or false
                DFUI.gui.Settings:Write("SuperWoW", k, checked)
            end)
        end

        index:Bind("SuperWoW",key,cb,catPanel.settingsTop+innerY)
        return cb,index:CheckLayout(index.entries["SuperWoW."..key],PANEL_WIDTH)
    end

    -- Create a slider row inside a category panel, returns slider and inner yOffset consumed
    local function AddSliderRow(catPanel, innerY, key, label, desc, minVal, maxVal, step, fmt, onChanged)
        -- label space above slider
        local labelGap = math.max(18,SS(12)+3)
        local slider = DFUI.tools.CreateIndiSlider(catPanel, nil, label, minVal, maxVal, step)
        slider:SetPoint("TOPLEFT", catPanel, "TOPLEFT", PANEL_INSET, -(innerY + labelGap))
        slider:SetValue(DFUI:GetTempDB("SuperWoW", key) or minVal)
        slider.updateValueText()

        if onChanged then
            slider:SetScript("OnValueChanged", onChanged)
        end

        local consumed = labelGap + 28
        local r=index.entries["SuperWoW."..key]
        if r.status then
            r.caption=T.CreateFont(catPanel,12,r.status,GOLD_COLOR,"LEFT")
            r.caption:SetPoint("LEFT",slider.label,"RIGHT",10,0)
        end
        local hover=CreateFrame("Frame",nil,catPanel)
        hover:SetAllPoints(slider.label)
        hover:EnableMouse(true)
        index:BindSettingTip(hover,r)
        index:Bind("SuperWoW",key,slider,catPanel.settingsTop+innerY)
        return slider, consumed
    end

    --=================
    -- BUILD PANEL
    --=================

    local circleDescFont
    local circleStyles = {
        [1] = "默认不完整圆",
        [2] = "完整圆形",
        [3] = "带箭头圆形",
        [4] = "经典朝向圆形",
    }

    -- 控件同步只更新显示，打开页面、取消确认都不应写客户端设置。
    function Setup:SyncSetting(key,w,v)
        if not SUPERWOW_VERSION then return end
        if w then
            self.syncing=true
            if key=="fov" or key=="selectionCircleStyle" then
                w:SetValue(v)
                w.valueText:SetText(key=="fov" and string.format("%.2f",v) or tostring(v))
                if key=="selectionCircleStyle" then circleDescFont:SetText(circleStyles[v] or "") end
            else w:SetChecked(v) end
            self.syncing=nil
        end
    end

    local function build()
        if Setup.init then return true end
        local yPos = 10
        local hasSuperWoW = SUPERWOW_VERSION
        -- 首次进入时扩展可能还没就绪。复用状态行，保留后续构建机会。
        if Setup.warning and not hasSuperWoW then return end
        local statusFont = Setup.status or DFUI.tools.CreateFont(panel, 13, "", DESC_COLOR, "CENTER")
        statusFont:SetPoint("TOP", panel, "TOP", 0, -yPos)
        if hasSuperWoW then
            statusFont:SetText("SuperWoW v" .. tostring(SUPERWOW_VERSION) .. " 已检测到 · 默认项登录时沿用客户端设置")
            statusFont:SetTextColor(0.4, 1, 0.4)
        else
            statusFont:SetText("未检测到 SuperWoW — 请在登录器中开启增强模式")
            statusFont:SetTextColor(1, 0.4, 0.4)
        end
        yPos = yPos + 22

        if not Setup.status then T.GradientLine(panel, "TOP", -yPos, 1, 500) end
        Setup.status=statusFont
        yPos = yPos + 18

        if not hasSuperWoW then
            local warnFont = DFUI.tools.CreateFontWarner(panel, 18, "所有功能不可用", {1, 0.5, 0.5}, true)
            Setup.warning=warnFont
            warnFont:SetPoint("TOP", panel, "TOP", 0, -yPos - 40)
            panel:SetHeight(yPos + 96)
            return
        end

        if Setup.warning then Setup.warning:Hide() end

        -- Reload button (top)
        local reloadBtn = DFUI.tools.CreateButton(panel, "重载界面", 160, 28, false, GOLD_COLOR)
        reloadBtn:SetPoint("TOP", panel, "TOP", 0, -yPos)
        reloadBtn:SetScript("OnClick", function() ReloadUI() end)
        yPos = yPos + 42

        T.GradientLine(panel, "TOP", -yPos, 1, 500)
        yPos = yPos + 8

        --=============================
        -- Category 1: 拾取设置
        --=============================
        local sepY=math.max(36,SS(T.CATEGORY_FONT_SIZE)+16)
        local headerHeight = sepY + 6
        local function groupHeader(parent, name, desc)
            parent.settingsTop=yPos
            local title = T.CreateGroupTitle(parent, name, PANEL_INSET)
            parent.groupHelp=index:GroupHelp(parent,title,name,desc)
            DFUI.gui.SettingsSkin.Divider(parent,15,sepY)
            return title
        end

        -- Pre-declare for mutual exclusion
        local cbAutoloot, cbShiftloot
        local consumed

        -- Calculate panel height: header + 4 items
        -- autoloot(28) + shiftloot(28+14) + clickthrough(28+14) + sparkle(28) + padding
        local cat1Height = headerHeight + 28 + 42 + 42 + 28 + 15

        local cat1Panel = CreateCategoryPanel(panel, PANEL_WIDTH, cat1Height)
        cat1Panel:SetPoint("TOP", panel, "TOP", 0, -yPos)

        -- Category header
        groupHeader(cat1Panel, "拾取设置", "自动拾取、穿透尸体、闪光效果")

        local iy = headerHeight

        -- Autoloot
        cbAutoloot = DFUI.tools.CreateIndiCheckbox(cat1Panel, nil, options.autoloot.title)
        index:Bind("SuperWoW","autoloot",cbAutoloot,yPos+iy)
        cbAutoloot:SetPoint("TOPLEFT", cat1Panel, "TOPLEFT", PANEL_INSET, -iy)
        cbAutoloot:SetChecked(DFUI:GetTempDB("SuperWoW", "autoloot"))
        iy = iy + ITEM_HEIGHT

        -- Shift loot
        cbShiftloot, consumed = AddCheckboxRow(cat1Panel, iy, "shiftloot", options.shiftloot.title, options.shiftloot.note)
        iy = iy + consumed

        -- Mutual exclusion scripts
        local function chooseLoot(key,other,box,otherBox)
            local checked=box:GetChecked() and true or false
            local work=Base.workspace
            local function apply()
                if checked then
                    index:Write("SuperWoW",other,false)
                    otherBox:SetChecked(false)
                end
                index:Write("SuperWoW",key,checked)
            end
            if work and work:GuardChoice("SuperWoW",key,checked,apply) then return end
            apply()
        end
        cbAutoloot:SetScript("OnClick",function() chooseLoot("autoloot","shiftloot",cbAutoloot,cbShiftloot) end)
        cbShiftloot:SetScript("OnClick",function() chooseLoot("shiftloot","autoloot",cbShiftloot,cbAutoloot) end)

        -- Clickthrough
        local cbClick
        cbClick, consumed = AddCheckboxRow(cat1Panel, iy, "clickthrough", options.clickthrough.title, options.clickthrough.note, function()
            local checked = this:GetChecked() and true or false
            DFUI.gui.Settings:Write("SuperWoW", "clickthrough", checked)
        end)
        iy = iy + consumed

        -- Loot Sparkle
        local cbSparkle
        cbSparkle, consumed = AddCheckboxRow(cat1Panel, iy, "lootSparkle", options.lootSparkle.title, options.lootSparkle.note, function()
            local checked = this:GetChecked() and true or false
            DFUI.gui.Settings:Write("SuperWoW", "lootSparkle", checked)
        end)

        cat1Height=iy+consumed+15
        cat1Panel:SetHeight(cat1Height)
        yPos = yPos + cat1Height + 12

        --=============================
        -- Category 2: 视觉设置
        --=============================
        -- FoV slider(15+28+16) + Circle slider(15+28+16) + header + padding
        local cat2Height = headerHeight + (15 + 28 + 16) + (15 + 28 + 16) + 15

        local cat2Panel = CreateCategoryPanel(panel, PANEL_WIDTH, cat2Height)
        cat2Panel:SetPoint("TOP", panel, "TOP", 0, -yPos)

        groupHeader(cat2Panel, "视觉设置", "视野范围、选择光圈样式")

        iy = headerHeight

        -- FoV slider
        local sliderFov
        sliderFov, consumed = AddSliderRow(cat2Panel, iy, "fov", options.fov.title, options.fov.note, 0.1, 3.14, 0.05, "%.2f")
        sliderFov:SetScript("OnValueChanged", function()
            if Setup.syncing then return end
            local newValue = this:GetValue()
            local rounded = math.floor(newValue * 100 + 0.5) / 100
            sliderFov.valueText:SetText(string.format("%.2f", rounded))
            DFUI.gui.Settings:Write("SuperWoW", "fov", rounded)
        end)
        iy = iy + consumed

        -- Selection circle slider
        local sliderCircle
        sliderCircle, consumed = AddSliderRow(cat2Panel, iy, "selectionCircleStyle", options.selectionCircleStyle.title, options.selectionCircleStyle.note, 1, 4, 1, "%d")

        -- Replace the desc with a dynamic style name
        circleDescFont = DFUI.tools.CreateFont(cat2Panel, DFUI.Typography.secondary, circleStyles[DFUI:GetTempDB("SuperWoW", "selectionCircleStyle") or 1] or "", DESC_COLOR, "LEFT")
        circleDescFont:SetPoint("TOPLEFT", cat2Panel, "TOPLEFT", PANEL_INSET, -(iy + consumed))

        sliderCircle:SetScript("OnValueChanged", function()
            if Setup.syncing then return end
            local newValue = this:GetValue()
            local rounded = math.floor(newValue + 0.5)
            sliderCircle.valueText:SetText(string.format("%d", rounded))
            DFUI.gui.Settings:Write("SuperWoW", "selectionCircleStyle", rounded)
            if circleDescFont then
                circleDescFont:SetText(circleStyles[rounded] or "")
            end
        end)

        cat2Height=iy+consumed+math.max(16,SS(11)+2)+15
        cat2Panel:SetHeight(cat2Height)
        yPos = yPos + cat2Height + 12

        --=============================
        -- Category 3: 声音设置
        --=============================
        local cat3Height = headerHeight + 42 + 42 + 10

        local cat3Panel = CreateCategoryPanel(panel, PANEL_WIDTH, cat3Height)
        cat3Panel:SetPoint("TOP", panel, "TOP", 0, -yPos)

        groupHeader(cat3Panel, "声音设置", "背景声音、声音通道限制")

        iy = headerHeight

        -- Background sound
        local cbBgSound
        cbBgSound, consumed = AddCheckboxRow(cat3Panel, iy, "backgroundsound", options.backgroundsound.title, options.backgroundsound.note, function()
            local checked = this:GetChecked() and true or false
            DFUI.gui.Settings:Write("SuperWoW", "backgroundsound", checked)
        end)
        iy = iy + consumed

        -- Uncapped sounds
        local cbUncap
        cbUncap, consumed = AddCheckboxRow(cat3Panel, iy, "uncapSounds", options.uncapSounds.title, options.uncapSounds.note, function()
            local checked = this:GetChecked() and true or false
            DFUI.gui.Settings:Write("SuperWoW", "uncapSounds", checked)
        end)

        cat3Height=iy+consumed+10
        cat3Panel:SetHeight(cat3Height)
        yPos = yPos + cat3Height + 12

        --=============================
        -- Category 4: 增强功能
        --=============================


        local enhCount = table.getn(enhFeatures)
        -- Each feature: checkbox(28) + desc(14) = 42, header, note(22), padding
        local cat4Height = headerHeight + enhCount * 42 + 22 + 10

        local cat4Panel = CreateCategoryPanel(panel, PANEL_WIDTH, cat4Height)
        cat4Panel:SetPoint("TOP", panel, "TOP", 0, -yPos)

        local cat4Title = groupHeader(cat4Panel, "增强功能", "宏、法术链接、鼠标指向目标等客户端增强")
        local cat4Count = cat4Panel:CreateFontString(nil, "OVERLAY")
        cat4Count:SetFont(DFUI.tools.GUIFont(), SS(11), "OUTLINE")
        DFUI.tools.TrackFont(cat4Count)
        cat4Count:SetPoint("LEFT", cat4Panel.groupHelp, "RIGHT", 8, 0)
        cat4Count:SetText("(" .. enhCount .. ")")
        cat4Count:SetTextColor(DESC_COLOR[1], DESC_COLOR[2], DESC_COLOR[3])

        iy = headerHeight
        for _, feat in ipairs(enhFeatures) do
            local cb
            cb, consumed = AddCheckboxRow(cat4Panel, iy, feat.key, feat.label, feat.desc)
            iy = iy + consumed
        end

        cat4Height=iy+10
        cat4Panel:SetHeight(cat4Height)
        yPos = yPos + cat4Height + 12
        panel:SetHeight(yPos + 12)
        -- These custom cards retain their status and reload controls above the list.
        for _,card in ipairs({cat1Panel,cat2Panel,cat3Panel,cat4Panel}) do
            local rows={}
            for _,r in ipairs(ordered) do
                if r.widget:GetParent()==card then table.insert(rows,r) end
            end
            if rows[1] then index:AddTopicCard(6,card,rows[1].group,rows,card.settingsTop,12) end
        end
        Setup.init=true
        return true
    end

    function Setup:BuildPanel()
        index:EnsureSettingsTab(6)
    end

    --=================
    -- INIT
    --=================

    local f = CreateFrame("Frame")
    f:RegisterEvent("VARIABLES_LOADED")
    f:SetScript("OnEvent", function()
        -- small delay to ensure SUPERWOW_VERSION is set
        local waitFrame = CreateFrame("Frame")
        waitFrame.elapsed = 0
        waitFrame:SetScript("OnUpdate", function()
            this.elapsed = this.elapsed + arg1
            if this.elapsed > 0.5 then
                this:SetScript("OnUpdate", nil)

                -- Apply settings if SuperWoW is present
                if SUPERWOW_VERSION then
                    Setup:ApplySavedSettings()
                    Setup:InstallHooks()
                    -- 只有提前访问过未就绪页面时才需要刷新该页。
                    if Setup.warning and Base.selectedTab==6 then
                        if Base.workspace then
                            Base.workspace:Refresh()
                        else
                            index:ShowTopics(6)
                            index:RefreshConflicts(6)
                            Base.scrollFrame:UpdateScrollChildRect()
                            Base:SyncScrollRange(0)
                        end
                    end
                end

                if index.panel and index.panel:IsShown() then index:Refresh(true) end
                -- Restore tab navigation when SuperWoW becomes available.
                if DFUI.gui.Base and DFUI.gui.Base.tabButtons and DFUI.gui.Base.tabButtons[6] then
                    local tab = DFUI.gui.Base.tabButtons[6]
                    if SUPERWOW_VERSION then
                        tab:Enable()
                        tab:GetFontString():SetTextColor(1, .82, 0, 1)
                        tab:SetScript("OnClick", function()
                            DFUI.gui.Base:SelectTab(6)
                        end)
                        tab:SetScript("OnEnter", function()
                            index:TabHint(6,tab)
                            if 6 ~= DFUI.gui.Base.selectedTab then
                                tab.highlight:Show()
                            end
                        end)
                        tab:SetScript("OnLeave", function()
                            if GameTooltip:IsOwned(tab) then GameTooltip:Hide() end
                            if 6 ~= DFUI.gui.Base.selectedTab then
                                tab.highlight:Hide()
                            end
                        end)
                    end
                end
            end
        end)
    end)

    DFUI.gui.SuperWoW = Setup
    index:DeferPanel(6,ordered,build)
end)
