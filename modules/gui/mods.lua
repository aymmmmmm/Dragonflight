DFUI:NewDefaults("Gui-mods", {
    enabled = {true},

})

DFUI:NewMod("Gui-mods", 3, function()
    --=================
    -- SETUP
    --=================
    local Base = DFUI.gui.Base
    local panel = Base.scrollChildren[4]
    local SS = DFUI.tools.ScaledSize
    local columns = SS(12) >= 16 and 4 or 5

    local Setup = {
        TEXT_SIZE = 14,
        PANEL_WIDTH = 680,
        PANEL_INSET = 60,
        CHECKBOX_H_SPACING = math.floor(650 / columns),
        CHECKBOX_V_SPACING = 28,
        CHECKBOXES_PER_ROW = columns,
        CHECKBOX_LEFT_PAD = 15,
        CAT_GAP = 12,
        init = false
    }

    local labels = {
        Player="玩家框架", Target="目标框架", Mini="迷你框架", Auras="光环", PVPIcon="PvP 图标",
        HealPredict="治疗预读", Shield="护盾吸收", Raid="团队框架", TargetCast="目标施法",
        Nameplates="姓名板", Focus="焦点框架", Bars="动作条", Orbs="血球与蓝球", RangeIndicator="距离指示",
        ComboPoints="连击点", Cooldowns="冷却数字", Map="小地图", Cast="施法条", Xprep="经验与声望",
        Micro="微型菜单", Chat="聊天", Tooltip="提示框", Bags="背包", Loot="拾取", Items="物品增强",
        WorldMap="世界地图", MacroTools="宏增强", Collector="按钮收纳", Bank="银行", Character="角色",
        Talents="天赋", Merchant="商人", Mail="邮箱", OpenMail="阅读邮件", Trade="交易",
        TradeSkill="专业技能", Trainer="训练师", QuestLog="任务日志", QuestDialog="任务对话",
        Gossip="对话选项", Social="社交", DressUp="试衣间", Help="帮助", Inspect="观察",
        Macros="宏面板", SpellBook="法术书", KeyBinding="按键绑定", ItemText="物品文本",
        GuildRegistrar="公会注册员", Petition="签名登记", Tabard="公会战袍", Taxi="飞行路线",
        QuestLogXP="任务经验", Scrollbar="滚动条", Colors="配色设置", Ui="界面",
        Frames="框体布局", ItemCompare="装备对比", Errors="错误提示", Menu="游戏菜单",
        Addons="插件管理", UpdateNotifier="更新提醒", Assist="辅助功能", Meter="战斗统计",
    }

    DFUI.gui.moduleLabels = labels

    -- 搜索结果只说明当前模块，避免分类介绍把同组开关全部带入结果。
    local descriptions = {
        Player="显示你的头像、生命条和资源条。", Target="显示当前目标的头像和状态。",
        Mini="显示小队、宠物和目标的目标框架。", Focus="显示焦点的状态与减益效果。",
        Auras="显示单位的增益、减益和剩余时间。", PVPIcon="调整玩家对战标记的外观。",
        HealPredict="在生命条上预估即将收到的治疗量。", Shield="在生命条上显示剩余护盾吸收量。",
        Raid="显示团队成员的生命值、状态和指示器。",
        Cast="显示自己的施法和引导进度。", TargetCast="显示目标的施法和引导进度。",
        Nameplates="显示单位头顶的姓名和生命条，可选择基础或完整模式。",
        Bars="调整主动作条、附加动作条、姿态条和宠物动作条的布局。",
        Orbs="以球体显示当前生命值与资源值。", RangeIndicator="标记超出施法距离的技能。",
        ComboPoints="显示当前目标上的连击点。", Cooldowns="在图标上显示剩余冷却时间。",
        MacroTools="支持装备和使用物品等宏命令。", Meter="记录伤害、治疗和承伤，支持查看技能明细。",
        Bags="管理随身物品、背包布局和银行物品。", Loot="调整拾取窗口和组队投骰界面。",
        Tooltip="在鼠标提示中显示单位信息。", ItemCompare="查看物品时对比已装备的同部位物品。",
        Items="提供物品搜索、品质边框和商人收购价等功能。",
        Map="调整小地图、区域名称和时间的显示。", WorldMap="显示地图坐标、未探索区域和队友位置。",
        Collector="集中收纳小地图周围的插件按钮。", Chat="调整聊天窗口、时间戳和输入方式。",
        Xprep="显示经验条和当前追踪的声望。", Micro="调整微型菜单的图标、间距和性能信息。",
        Colors="设置职业、资源和状态文字的颜色。", Ui="调整窗口外观、镜头距离和屏幕提示。",
        Frames="移动界面框架并保存位置。", Errors="记录 Lua 错误并控制通知方式。",
        Menu="调整游戏菜单的外观和入口。", Addons="在游戏中查看和管理插件。",
        UpdateNotifier="提示可用的插件更新。", Assist="管理任务、拾取、战斗提醒和公会播报等辅助功能。",
        Character="查看角色属性、称号和装备套装。", SpellBook="按名称和说明查找技能，查看学习条件和快捷键。",
        TradeSkill="查找配方、核对材料并制作物品。", Talents="查看已学天赋并规划天赋方案。",
        Mail="查看收件箱和发送邮件，支持批量寄送。", QuestLogXP="在任务日志中显示任务经验奖励。",
        Scrollbar="调整原生窗口滚动条的外观。",
    }

    -- Keep old category names searchable after moving their switches.
    local former={}
    for _,id in ipairs({"Map","Cast","Xprep","Micro","Chat","Tooltip","Bags","Loot","Items","WorldMap","MacroTools","Collector","Meter"}) do
        former[id]="常驻UI"
    end
    former.TargetCast,former.Nameplates,former.ItemCompare="单位框架","单位框架","全局设置"

    -- 分类定义
    local categories = {
        {name = "头像与团队", desc = "玩家、目标、宠物、队伍和团队的血条与光环", modules = {"Player", "Target", "Mini", "Focus", "Raid", "Auras", "PVPIcon", "HealPredict", "Shield"}},
        {name = "施法与姓名板", desc = "玩家读条、目标读条和头顶血条", modules = {"Cast", "TargetCast", "Nameplates"}},
        {name = "动作条与战斗", desc = "技能栏、冷却、连击点、宏和战斗统计", modules = {"Bars", "Orbs", "RangeIndicator", "ComboPoints", "Cooldowns", "MacroTools", "Meter"}},
        {name = "背包与拾取", desc = "背包、拾取、物品提示与装备对比", modules = {"Bags", "Loot", "Items", "Tooltip", "ItemCompare"}},
        {name = "地图与聊天", desc = "地图、按钮收纳、聊天、经验条和微型菜单", modules = {"Map", "WorldMap", "Collector", "Chat", "Xprep", "Micro"}},
        {name = "面板皮肤", desc = "为暴雪原版窗口添加巨龙时代风格外观", modules = {"Bank", "Character", "Talents", "Merchant", "Mail", "OpenMail", "Trade", "TradeSkill", "Trainer", "QuestLog", "QuestDialog", "Gossip", "Social", "DressUp", "Help", "Inspect", "Macros", "SpellBook", "KeyBinding", "ItemText", "GuildRegistrar", "Petition", "Tabard", "Taxi", "QuestLogXP", "Scrollbar"}, hasSelectAll = true},
        {name = "全局设置", desc = "配色、界面行为、框体位置和错误提示", modules = {"Colors", "Ui", "Frames", "Errors"}},
        {name = "系统", desc = "菜单、插件管理、版本更新", modules = {"Menu", "Addons", "UpdateNotifier"}},
        {name = "辅助功能", desc = "轻量辅助合集（自动化/安全/界面）", modules = {"Assist"}},
    }

    -- 创建分类背景面板
    local function CreateCategoryPanel(parent, width, height)
        local bg = CreateFrame("Frame", nil, parent)
        bg:SetWidth(width)
        bg:SetHeight(height)
        bg:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16,
            insets = { left = 4, right = 4, top = 4, bottom = 4 }
        })
        bg:SetBackdropColor(0.10, 0.07, 0.03, 0.4)
        bg:SetBackdropBorderColor(0.48, 0.33, 0.09, 0.3)
        return bg
    end

    function Setup:Modules()
        if self.init then return end
        self.init = true

        local yPos = 10

        -- 描述
        local descFont = DFUI.tools.CreateFont(panel, 13, "模块开关在重载界面后生效", {1, 0.82, 0}, "CENTER")
        descFont:SetPoint("TOP", panel, "TOP", 0, -yPos)
        yPos = yPos + SS(13) + 9

        -- 装饰线
        T.GradientLine(panel, "TOP", -yPos, 1, 500)
        yPos = yPos + 18

        -- 重载按钮
        local reloadBtn = DFUI.tools.CreateButton(panel, "重载界面", 160, 28, false, {1, 0.82, 0})
        reloadBtn:SetPoint("TOP", panel, "TOP", 0, -yPos)
        reloadBtn:SetScript("OnClick", function()
            ReloadUI()
        end)
        yPos = yPos + 42

        -- 装饰线
        T.GradientLine(panel, "TOP", -yPos, 1, 500)
        yPos = yPos + 8

        -- 兜底：未归类模块
        local categorized = {}
        for _, cat in ipairs(categories) do
            for _, modName in ipairs(cat.modules) do
                categorized[modName] = true
            end
        end
        local uncategorized = {}
        for modName, _ in pairs(DFUI.modules) do
            if not categorized[modName] and not string.find(string.upper(modName), "^GUI%-") then
                table.insert(uncategorized, modName)
            end
        end
        if table.getn(uncategorized) > 0 then
            table.sort(uncategorized)
            table.insert(categories, {name = "其他", desc = "未分类的模块", modules = uncategorized})
        end

        -- 渲染各分类
        for catIdx, cat in ipairs(categories) do
            yPos = yPos + self.CAT_GAP

            -- 计算该分类有多少个有效模块
            local validModules = {}
            for mi = 1, table.getn(cat.modules) do
                if DFUI.modules[cat.modules[mi]] then
                    table.insert(validModules, cat.modules[mi])
                end
            end
            local modCount = table.getn(validModules)
            if modCount == 0 then
                -- 跳过空分类
            else
                local totalRows = math.ceil(modCount / self.CHECKBOXES_PER_ROW)

                local descY = 12 + SS(T.CATEGORY_FONT_SIZE)
                local sepY = descY + SS(11) + 5
                local cbStartY = sepY + 8
                local panelHeight = cbStartY + totalRows * self.CHECKBOX_V_SPACING + 12
                local catPanel = CreateCategoryPanel(panel, self.PANEL_WIDTH, panelHeight)
                catPanel:SetPoint("TOP", panel, "TOP", 0, -yPos)

                -- 分类标题（面板内左上）
                local headerFont = T.CreateGroupTitle(catPanel, cat.name, 15)

                -- 模块数量标签
                local countFont = T.CreateFont(catPanel, 11, "(" .. modCount .. ")", {1, 0.82, 0})
                countFont:SetPoint("LEFT", headerFont, "RIGHT", 8, 0)

                -- 全选/全不选按钮
                local catCheckboxes = {}
                local catModuleNames = {}

                if cat.hasSelectAll then
                    local toggleBtn = DFUI.tools.CreateButton(catPanel, "全选/全不选", 132, 24, false, {0.91, 0.84, 0.64})
                    toggleBtn:SetPoint("TOPRIGHT", catPanel, "TOPRIGHT", -12, -9)
                    toggleBtn:SetScript("OnClick", function()
                        local allChecked = true
                        for ci = 1, table.getn(catCheckboxes) do
                            if not catCheckboxes[ci]:GetChecked() then
                                allChecked = false
                                break
                            end
                        end
                        local newState = not allChecked
                        local function apply()
                            for ci = 1, table.getn(catModuleNames) do
                                DFUI.gui.Settings:Write(catModuleNames[ci],"enabled",newState,true)
                                catCheckboxes[ci]:SetChecked(newState)
                            end
                        end
                        if Base.workspace then
                            Base.workspace:Ask(nil,(newState and "启用" or "停用").."全部 "..table.getn(catModuleNames).." 个面板皮肤，重载后生效。",apply)
                        else apply() end
                    end)
                end

                -- 分类描述（标题下方）
                local catDesc = T.CreateFont(catPanel, 11, cat.desc, {1, 0.82, 0})
                catDesc:SetPoint("TOPLEFT", catPanel, "TOPLEFT", 16, -descY)

                -- 分隔线（标题+描述 与 checkbox 之间）
                local sepLine = catPanel:CreateTexture(nil, "ARTWORK")
                sepLine:SetTexture("Interface\\Buttons\\WHITE8X8")
                sepLine:SetHeight(1)
                sepLine:SetWidth(self.PANEL_WIDTH - 30)
                sepLine:SetPoint("TOPLEFT", catPanel, "TOPLEFT", 15, -sepY)
                sepLine:SetVertexColor(0.48, 0.33, 0.09, 0.25)

                -- 渲染 checkbox（在面板内部定位）
                local rows={}
                for ci = 1, modCount do
                    local modName = validModules[ci]
                    local col = math.mod(ci - 1, self.CHECKBOXES_PER_ROW)
                    local row = math.floor((ci - 1) / self.CHECKBOXES_PER_ROW)

                    local checkbox = DFUI.tools.CreateCheckbox(catPanel, nil, modName, "enabled", true)
                    checkbox.label:SetText(labels[modName] or modName)
                    checkbox.label:SetTextColor(.9,.9,.9)
                    checkbox.labelLimit=self.CHECKBOX_H_SPACING-26

                    local xPos = self.CHECKBOX_LEFT_PAD + col * self.CHECKBOX_H_SPACING
                    local yOffset = cbStartY + row * self.CHECKBOX_V_SPACING
                    checkbox:SetPoint("TOPLEFT", catPanel, "TOPLEFT", xPos, -yOffset)
                    local r=DFUI.gui.Settings:Add(modName,"enabled",4,cat.name,labels[modName] or modName,
                        descriptions[modName] or ("为「"..(labels[modName] or modName).."」窗口应用巨龙时代外观。"))
                    r.oldGroup=former[modName] or (cat.name=="头像与团队" and "单位框架" or nil)
                    table.insert(rows,r)
                    DFUI.gui.Settings:Bind(modName,"enabled",checkbox,yPos+yOffset)

                    if cat.hasSelectAll then
                        table.insert(catCheckboxes, checkbox)
                        table.insert(catModuleNames, modName)
                    end
                end

                DFUI.gui.Settings:AddTopicCard(4,catPanel,cat.name,rows,yPos,self.CAT_GAP)
                yPos = yPos + panelHeight
            end
        end
        panel:SetHeight(yPos + 24)
    end

    --=================
    -- INIT
    --=================
    function Setup:Run()
        Setup:Modules()
    end

    Setup:Run()
end)
