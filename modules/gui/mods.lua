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

    local Setup = {
        PANEL_WIDTH = 625,
        CHECKBOX_LEFT_PAD = 15,
        CAT_GAP = 12,
        init = false
    }

    local labels = {
        Player="玩家框体", Target="目标框体", Mini="小型框体", Auras="光环", PVPIcon="PvP 图标",
        HealPredict="治疗预读", Shield="护盾吸收", Raid="团队框体", TargetCast="目标施法",
        Nameplates="姓名板", Focus="焦点框体", Bars="动作条", RangeIndicator="距离指示",
        Dispel="驱散助手", PersonalResource="个人战斗资源条",
        ComboPoints="连击点", Cooldowns="冷却数字", Map="小地图", Cast="施法条", Xprep="经验与声望",
        Micro="微型菜单", Chat="聊天", Tooltip="提示框", Bags="背包", Loot="拾取", Items="物品增强",
        WorldMap="世界地图", MacroTools="宏增强", Collector="按钮收纳", Bank="银行", Character="角色",
        Talents="天赋", Merchant="商人", Mail="邮箱", OpenMail="阅读邮件", Trade="交易",
        TradeSkill="专业技能", Trainer="训练师", QuestLog="任务日志", QuestDialog="任务对话",
        Gossip="对话选项", Social="社交", DressUp="试衣间", Help="帮助", Inspect="观察",
        Macros="宏面板", SpellBook="法术书", KeyBinding="按键设置界面外观", ItemText="物品文本",
        GuildRegistrar="公会注册员", Petition="签名登记", Tabard="公会战袍", Taxi="飞行路线", Battlegrounds="战场排队与计分板",
        QuestLogXP="任务经验", Scrollbar="滚动条", Colors="配色设置", Ui="界面",
        Frames="框体布局", ItemCompare="装备对比", Errors="错误提示", Menu="游戏菜单",
        Addons="插件管理", UpdateNotifier="更新提醒", Assist="辅助功能", Meter="战斗统计",
    }

    DFUI.gui.moduleLabels = labels

    -- 搜索结果只说明当前模块，避免分类介绍把同组开关全部带入结果。
    local descriptions = {
        Player="显示你的头像、生命条和资源条。", Target="显示当前目标的头像和状态。",
        Mini="显示小队、宠物和目标的目标框体。", Focus="显示焦点的状态与减益效果。",
        Auras="显示单位的增益、减益和剩余时间。", PVPIcon="调整玩家对战标记的外观。",
        HealPredict="在生命条上预估即将收到的治疗量。", Shield="在生命条上显示剩余护盾吸收量。",
        Raid="显示团队成员的生命值、状态和指示器。",
        Cast="显示自己的施法和引导进度。", TargetCast="显示目标的施法和引导进度。",
        Nameplates="显示单位头顶的姓名和生命条，可选择基础或完整模式。",
        Bars="调整主动作条、附加动作条、姿态条和宠物动作条的布局。",
        RangeIndicator="目标可以攻击时，标记超出施法距离的技能。",
        Dispel="显示头像驱散按钮和团队驱散条。",
        PersonalResource="在角色下方显示生命和当前资源。",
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
        UpdateNotifier="每隔 7、14 或 30 天提醒你自行检查更新，不判断是否有新版本。", Assist="管理任务、拾取、战斗提醒和公会播报等辅助功能。",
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
        {name = "头像与团队", desc = "玩家、目标、宠物、队伍和团队的血条与光环", modules = {"Player", "Target", "Mini", "Focus", "Raid", "Dispel", "Auras", "PVPIcon", "HealPredict", "Shield"}},
        {name = "施法与姓名板", desc = "玩家读条、目标读条和头顶血条", modules = {"Cast", "TargetCast", "Nameplates"}},
        {name = "动作条与战斗", desc = "技能栏、冷却、连击点、宏和战斗统计", modules = {"Bars", "RangeIndicator", "ComboPoints", "PersonalResource", "Cooldowns", "MacroTools", "Meter"}},
        {name = "背包与拾取", desc = "背包、拾取、物品提示与装备对比", modules = {"Bags", "Loot", "Items", "Tooltip", "ItemCompare"}},
        {name = "地图与聊天", desc = "地图、按钮收纳、聊天、经验条和微型菜单", modules = {"Map", "WorldMap", "Collector", "Chat", "Xprep", "Micro"}},
        {topic="面板皮肤", name="角色与技能", desc="角色、天赋、技能和按键窗口。右侧按钮可切换全部面板皮肤。", modules={"Character","Inspect","DressUp","Talents","SpellBook","Macros","KeyBinding"},hasSelectAll=true},
        {topic="面板皮肤", name="物品与交易", desc="存取物品、买卖、交易和邮件窗口", modules={"Bank","Merchant","Trade","Mail","OpenMail","ItemText"}},
        {topic="面板皮肤", name="任务与专业", desc="任务、对话、飞行路线和专业学习窗口", modules={"QuestLog","QuestLogXP","QuestDialog","Gossip","Taxi","TradeSkill","Trainer"}},
        {topic="面板皮肤", name="社交与通用窗口", desc="社交、公会、战场、帮助和通用滚动条", modules={"Social","GuildRegistrar","Petition","Tabard","Battlegrounds","Help","Scrollbar"}},
        {name = "全局设置", desc = "配色、界面行为、框体位置和错误提示", modules = {"Colors", "Ui", "Frames", "Errors"}},
        {name = "系统", desc = "菜单、插件管理、版本更新", modules = {"Menu", "Addons", "UpdateNotifier"}},
        {name = "辅助功能", desc = "自动接交任务、商人服务、拾取和战斗提示", modules = {"Assist"}},
    }

    -- 创建分类背景面板
    local CreateCategoryPanel = DFUI.gui.SettingsSkin.Group

    local index=DFUI.gui.Settings
    local function moduleIndex()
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

        local ordered={}
        for _,cat in ipairs(categories) do
            cat.rows={}
            for _,id in ipairs(cat.modules) do
                if DFUI.modules[id] then
                    local r=index:Add(id,"enabled",4,cat.name,labels[id] or id,
                        descriptions[id] or ("为「"..(labels[id] or id).."」窗口应用巨龙时代外观。"))
                    r.panelTopic=cat.topic
                    r.oldGroup=former[id] or (cat.name=="头像与团队" and "单位框架" or nil)
                    table.insert(cat.rows,r)
                    table.insert(ordered,r)
                end
            end
        end
        return ordered
    end

    function Setup:Modules()
        if self.init then return end
        self.init = true

        local work = DFUI.gui.Workspace
        local skin = DFUI.gui.SettingsSkin
        local note = work:PageText(panel,"模块开关在重载界面后生效",12,18,12,450,DFUI.Typography.hint)
        -- 工作区底栏已有重载操作，独立页才需要页内按钮。
        local reloadBtn = work:PageButton(panel,"重载界面",480,9,140,function() ReloadUI() end)

        -- One batch action still covers all four skin sections.
        local catCheckboxes,catModuleNames={},{}
        local groups = {}
        -- 渲染各分类
        for _, cat in ipairs(categories) do
            local rows=cat.rows
            local modCount=table.getn(rows)
            if modCount>0 then
                local catPanel = CreateCategoryPanel(panel, self.PANEL_WIDTH, 44)
                local group = {panel=catPanel, buttons={}, rows=rows, category=cat.topic or cat.name}
                table.insert(groups,group)
                -- 分类标题（面板内左上）
                local headerFont = T.CreateGroupTitle(catPanel, cat.name, 7)
                headerFont:SetTextColor(unpack(DFUI.Typography.white))
                group.header=headerFont
                skin.Divider(catPanel, 6, 0)

                -- 模块数量标签
                local countFont = T.CreateText(catPanel, "note", "(" .. modCount .. ")")
                local help=DFUI.gui.Settings:GroupHelp(catPanel,headerFont,cat.name,cat.desc)
                countFont:SetPoint("LEFT", help, "RIGHT", 8, 0)

                -- 全选/全不选按钮

                if cat.hasSelectAll then
                    local toggleBtn = T.CreateButton(catPanel, "全选/取消全部面板皮肤", 240, 32, true)
                    group.toggle=toggleBtn
                    work:Skin(toggleBtn)
                    toggleBtn:SetPoint("TOPRIGHT", catPanel, "TOPRIGHT", -6, -4)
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
                            Base.workspace:Ask(nil,string.format(DFUI.L(newState and "启用全部 %d 个面板皮肤，重载后生效。" or "停用全部 %d 个面板皮肤，重载后生效。"),table.getn(catModuleNames)),apply)
                        else apply() end
                    end)
                end

                for ci = 1, modCount do
                    local modName = rows[ci].m
                    local checkbox = T.CreateCheckbox(catPanel, nil, modName, "enabled", true)
                    checkbox.label:SetText(DFUI.L(labels[modName] or modName))
                    group.buttons[ci]=checkbox
                    if cat.topic=="面板皮肤" then
                        table.insert(catCheckboxes, checkbox)
                        table.insert(catModuleNames, modName)
                    end
                end

            end
        end

        local function layout(width, workspace)
            local inset = self.CHECKBOX_LEFT_PAD
            local available = width-20-2*inset
            local step = math.max(32,SS(13)+12)
            panel:SetWidth(width)
            if workspace then reloadBtn:Hide() else reloadBtn:Show() end
            work:Font(note,12,width-(workspace and 28 or 195))
            local yPos=50
            for _,group in ipairs(groups) do
                local f=group.panel
                if workspace then f:Show() end
                f:SetWidth(width-20)
                f:ClearAllPoints()
                f:SetPoint("TOPLEFT",panel,"TOPLEFT",10,-yPos)
                work:Font(group.header,14,width-(group.toggle and 360 or 116))
                local cell=1
                for _,cb in ipairs(group.buttons) do
                    work:Font(cb.label,13,available-33)
                    cell=math.max(cell,math.ceil(DFUI.MeasureWidth(cb.label:GetText(),cb.label))+33)
                end
                local columns=math.max(1,math.min(4,math.floor(available/cell)))
                local stride=math.floor(available/columns)
                for i,cb in ipairs(group.buttons) do
                    local y=44+math.floor((i-1)/columns)*step
                    local r=group.rows[i]
                    cb.labelLimit=stride-26
                    cb:ClearAllPoints()
                    skin.AnchorControl(cb,f,"TOPLEFT",inset+math.mod(i-1,columns)*stride,-y)
                    if not group.card then index:Bind(r.m,"enabled",cb,yPos+y)
                    else r.top,r.cardOffset=yPos+y,y end
                    skin.FitCheckArea(cb,cb.labelLimit,1)
                end
                f:SetHeight(44+math.ceil(table.getn(group.buttons)/columns)*step)
                if not group.card then
                    group.card=index:AddTopicCard(4,f,group.category,group.rows,yPos,self.CAT_GAP)
                end
                yPos=yPos+f:GetHeight()+self.CAT_GAP
            end
            panel:SetHeight(yPos+12)
        end
        panel.layoutSettings=layout
        layout(Base.workspace and Base.workspace.listWidth or 800, Base.workspace)
    end

    -- Search and dependencies need the full index before any controls exist.
    local ordered=moduleIndex()
    index:DeferPanel(4,ordered,function()
        Setup:Modules()
        return true
    end)
end)
