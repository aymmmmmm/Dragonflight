-- One record per persistent key. Locations are attached separately as panels load.
local S = { entries={}, rows={}, offset=0, pageSize=8 }
local firstTitle={}
S.homeTitles={
    ["GUI-Dragonflight.guiFontScale"]="设置字号",["Player.classColor"]="生命条按职业着色",
    ["Chat.chatTimestamps"]="显示聊天时间戳",["Raid.dispel"]="团队框体驱散提示",
}
local L=DFUI.L
-- r.title, r.note and group paths are also Chinese aliases, migration keys
-- and reload guards. Resolve the caption only at the UI boundary.
function S:Title(r)
    if r.commandTitle then return DFUI.Presets.L(r.commandTitle) end
    if r.field and r.m=="full" then
        return DFUI.PlateSettings:Label(DFUI.PlateSettings:SceneLanguage(),r.field.def)
    end
    return L(r.title)
end
function S:Detail(r)
    if r.field and r.m=="full" then
        return DFUI.Lang(r.note,DFUI.PlateSettings:SceneLanguage())
    end
    local w=DFUI.gui.Workspace
    if r.m=="Tooltip" and w and w.hudTargets and w.hudTargets["Tooltip.toolTipX"]=="DFUITooltipAnchor" then
        if r.k=="toolTipMouse" then
            return L(r.note).."\n"..DFUI.gui.EditPanelText("关闭跟随鼠标后使用固定位置")
        elseif r.k=="toolTipX" or r.k=="toolTipY" then
            if DFUI:GetTempDB("Tooltip","toolTipMouse") then return DFUI.gui.EditPanelText("光标偏移") end
            return L("拖动调整位置，滚轮缩放")
        end
    end
    if r.m=="Raid" and self:PartyLayout(r.k)~=nil then
        return L("小队使用编辑模式中的单独布局，此项只影响团队。")..(r.note~="" and "\n"..L(r.note) or "")
    end
    return L(r.note)
end
-- 编辑模式为小队单独保存的布局值。没有单独保存时返回 nil，小队沿用团队设置。
function S:PartyLayout(k)
    if not DFUI:GetTempDB("Raid","partyMode") then return end
    local editor=DFUI.Interaction and DFUI.Interaction.editor
    local own=editor and editor.PartyOptions and editor:PartyOptions()
    if own then return own[k] end
end
DFUI.gui.Settings = S
local T = DFUI.tools
local skin = DFUI.gui.SettingsSkin
local aliases = {
    Meter="伤害统计 DPS HPS 仇恨 治疗 承伤 打断 驱散 damage threat /dfmeter",
    Auras="光环 buff debuff 增益 减益", Cast="玩家 读条 施法条 引导",
    TargetCast="目标 读条 施法条 引导", Raid="团框 团队框体 团队框架",
    Player="玩家头像", Target="目标头像", Mini="队伍 宠物 头像", Focus="焦点头像",
    Nameplates="姓名板 血条", Loot="拾取 投骰 roll", Errors="诊断 报错 lua 错误",
    Collector="小地图 按钮收纳", Map="小地图",
}
local tags = {
    ["Errors.bugOnlyDFUI"]="只看 DFUI",
    ["Chat.outline"]="聊天文字描边 字体描边",
    ["Map.mapColor"]="小地图颜色",
    ["Map.trackCycle"]="追踪技能 采集追踪 采矿 采药",
    ["Chat.history"]="聊天记录 聊天历史",
    ["Chat.rememberChannel"]="记住频道 密语 私聊 公会 工会 小队 团队 世界频道",
    ["WorldMap.reveal"]="地图全开 地图迷雾 地图探索",
    ["Ui.controlWarn"]="失控 控制 恐惧 蓝边",
    ["Bags.poisonClick"]="盗贼 毒药 上毒 主手 副手",
    ["Raid.ownHots"]="持续治疗 HOT 回春 愈合 恢复 倒计时",
    ["Raid.ownShield"]="盾 护盾 牧师 真言术 shield",
    ["Cast.showPushback"]="受击 延迟 退条 pushback",
    ["Auras.watchBars"]="重要增益 追踪 计时 /dfbuff",
    ["TradeSkill.shareMaterials"]="配方 分享 材料 代工",
    ["TradeSkill.craftProgress"]="专业 制造 制作进度",
    ["Merchant.bulkBuy"]="商人 批量购买 整组",
    ["Map.showWear"]="装备 耐久 修理 durability",
    ["WorldMap.zoneLevels"]="地图 练级 区域等级 zone level",
    ["full.dfui.controlMarker"]="控制 变羊 恐惧 眩晕 受控 CC",
    ["Ui.lowHpWarn"]="残血 低血量 红屏 屏幕发红",
    ["Ui.hideErrorMessage"]="屏幕红字 错误红字",
    ["Mini.totFrameScale"]="目标的目标头像 tot",
    ["Tooltip.toolTipMouse"]="鼠标跟随 跟随鼠标 提示框位置",
    ["Tooltip.toolTipX"]="鼠标指向 提示框大小 提示框缩放 鼠标提示缩放 鼠标提示位置 tooltip scale",
    ["Bars.hotkeyShow"]="快捷键显示 按键文字",
    ["Micro.smallFPS"]="精简帧率和延迟显示",
    ["Bars.mainBarGrid"]="技能栏布局 动作条行数 按钮排列",
    ["Bags.markNew"]="新物品提示 新物品高亮",
    ["Bags.rememberStock"]="小号库存 其他角色库存",
    ["Items.stockDetails"]="小号库存 其他角色库存",
    ["Assist.autoRelease"]="自动释放灵魂（回尸）",
    ["Assist.autoStance"]="自动切换姿态",
    ["Assist.masterOn"]="辅助总开关（启用已勾选的功能）",
    ["Assist.targetArrowStyle"]="样式",
    ["Errors.bugAutoToast"]="新错误屏幕弹通知",
    ["Loot.autoloot"]="自动拾取 自动摸尸 Shiftloot shift手动拾取 SuperWoW 自动捡取",
    ["SuperWoW.enchantLink"]="Enchant链接转换",
    ["SuperWoW.fov"]="视野范围 (需重载)",
    ["SuperWoW.macroExtend"]="宏框架511字符",
    ["SuperWoW.spellLink"]="Shift点击法术链接 Shift 点击发送法术链接",
    ["SuperWoW.mouseoverCast"]="鼠标悬停施法",
    ["SuperWoW.guidCombatText"]="GUID战斗文本",
    ["SuperWoW.uncapSounds"]="无限制声音",
    ["Bars.shapeshiftScale"]="变形条缩放",
    ["Bars.shapeshiftAlpha"]="变形条不透明度",
    ["Bars.shapeshiftSpacing"]="变形按钮间距",
    ["Player.eliteBorder"]="框架材质",
    ["Player.textShow"]="显示生命值和法力值",
    ["Nameplates.renderMode"]="渲染模式",
    ["Assist.safeHealth"]="血量报警",
    ["Mini.enableCutout"]="切割动画", ["Mini.cutoutColor"]="切割动画颜色",
    ["Assist.uiCombatAlert"]="进战 脱战 横幅",
    ["Assist.autoLearnReplace"]="动作条自动升级",
    ["Assist.autoDismount"]="解形态",
    ["Items.bagRightClick"]="右键交易 拍卖搜索 上架 Shift 放行",
    ["Player.enableCutout"]="切割动画", ["Target.enableCutout"]="切割动画",
    ["Player.cutoutColor"]="伤害切割效果颜色", ["Target.cutoutColor"]="伤害切割效果颜色",
    ["full.nameplates.showcastbar"]="姓名板施法条",
    ["Loot.autopickup_bop"]="拾取绑定 自动确认绑定拾取 单人 组队 Assist.autoBoP",
    ["Assist.autoRoll"]="自动投骰 自动 Roll 拾取 手动投骰 不自动",
    ["TradeSkill.enabled"]="制造 制造面板 配方 熔炉",
    ["Tooltip.enabled"]="鼠标提示 鼠标悬停",
    ["Items.bagSearch"]="背包搜索 搜索背包",
    ["Assist.autoSell"]="自动出售 自动卖灰 商人 灰色物品 自动卖垃圾",
    ["Assist.autoQuestAccept"]="自动接任务 自动接取任务",
    ["Assist.autoQuestTurnin"]="自动交任务 自动完成任务",
    ["Ui.cameraDistanceFactor"]="镜头拉远 拉远镜头 视距",
    ["Target.frameScale"]="目标头像大小",
    ["Mini.partyFrameScale"]="队伍头像大小 小队头像大小",
    ["Mini.petFrameScale"]="宠物头像大小",
    ["Auras.targetDebuffs"]="目标debuff",
    ["Shield.shieldTint"]="护盾颜色", ["Shield.shieldTalentFix"]="天赋 护盾数值",
    ["Cast.barWidth"]="读条长度 施法条长度",
    ["Bags.inventoryScale"]="背包大小 放大背包",
    ["Items.itemDetails"]="物品等级 物品ID",
    ["Items.sellJunkButton"]="手动卖灰 手动出售 商人 灰色物品 卖垃圾",
    ["Mini.enabled"]="小型框架",
    ["Assist.rollGray"]="自动投骰 / 灰白 自动 Roll",
    ["Assist.rollGreen"]="自动投骰 / 绿 自动 Roll",
    ["Assist.rollBlue"]="自动投骰 / 蓝 自动 Roll",
    ["Assist.rollEpic"]="自动投骰 / 紫橙 自动 Roll",
    ["Ui.showPlates"]="姓名板 战斗 仅在战斗中显示姓名板 敌对姓名板",
    ["Errors.hideErrors"]="隐藏所有Lua错误",
    ["Chat.timestampFormat"]="时间格式", ["Chat.timestampBrackets"]="时间括号",
}
-- Home links only locate a setting. They never enable a module or change a value.
local shortcuts={
    {"头像大小","Player.frameScale","自己头像 人物头像"},
    {"目标增益与减益","Auras.targetBuffs","目标buff"},
    {"团队框体大小","Raid.width","团框大小 团队血条 团队框架大小"},
    {"姓名板模式","Nameplates.renderMode","头顶血条 敌人血条 姓名版"},
    {"动作条大小","Bars.mainBarScale","技能栏大小 技能条大小"},
    {"背包布局","Bags.inventoryMode","整合背包 合并背包 大背包"},
    {"地图坐标","WorldMap.coordinates","显示坐标"},
    {"设置字体大小","GUI-Dragonflight.guiFontScale","放大设置 菜单字号"},
}
for _,link in ipairs(shortcuts) do
    tags[link[2]]=link[1].." "..link[3].." "..(tags[link[2]] or "")
end

local interactions={
    {id="open.editor",action="editor",title="进入编辑模式",path="界面 · 移动框体、吸附对齐、微调或还原位置",
        keywords=" hud编辑 编辑模式 编辑布局 布局模式 拖拽 拖动 移动框体 框体移动 调整位置 重置位置 还原位置 微调 吸附 对齐 网格 移动头像 移动动作条 "},
    {id="open.binding",action="binding",title="快捷绑定",commandTitle="动作条快捷绑定",path="动作条、背包、微型菜单和翻页按钮",
        keywords=" 快捷绑定 快速绑定 快捷键 绑定快捷键 快捷键绑定 改键 悬停绑定 设置快捷键 按键绑定 快捷键设置 背包快捷键 微型菜单快捷键 翻页快捷键 "},
    {id="open.native",action="native",title="打开按键设置",commandTitle="系统按键设置",path="系统 · 查看全部按键和角色专用设置",
        keywords=" 系统按键 按键设置 按键绑定 改键 快捷键设置 "},
    {id="open.book",action="book",title="打开法术书",path="法术书 · 在窗口下方锁定或解锁动作条",
        keywords=" 法术书 锁定动作条 动作条锁定 解锁动作条 锁定技能栏 技能拖放 "},
}
function S:HomeLinks(parent)
    for i,r in ipairs(interactions) do
        local item=r
        local b=T.CreateButton(parent,r.title,176,31)
        b:SetPoint("TOPLEFT",parent,"TOPLEFT",35+(i-1)*185,-127)
        b:SetScript("OnClick",function() S:Jump(item) end)
        b:SetScript("OnEnter",function() S:SettingTip(this,item,true) end)
        b:SetScript("OnLeave",T.LeavePanelTip)
    end
    self.homeLinks={}
    T.CreateGroupTitle(parent,"常用设置",35)
    for i,link in ipairs(shortcuts) do
        local id=link[2]
        local button=T.CreateButton(parent,link[1],176,34)
        button:SetPoint("TOPLEFT",parent,"TOPLEFT",35+math.mod(i-1,4)*185,-44-math.floor((i-1)/4)*42)
        button:SetScript("OnEnter",function()
            local r=S.entries[id]
            if r then S:Describe(r) S:SettingTip(this,r,true) end
        end)
        button:SetScript("OnLeave",T.LeavePanelTip)
        button:SetScript("OnClick",function() S:Jump(S.entries[id]) end)
        self.homeLinks[id]=button
    end
end

-- Only translate presentation. Widget selection, callbacks and profiles keep their original values.
local timerColors={Gold="金色",["White + Red"]="白色与红色"}
local choices={
    healDisplay={["条和数字"]="治疗条和数字",["仅条"]="仅显示治疗条",["仅数字"]="仅显示数字"},
    trackCycle={["仅采集"]="仅限采集与专业",["仅职业"]="仅限职业追踪"},
    renderMode={basic="基础",full="完整"},
    setFillDirection={left="从左向右",right="从右向左",center="从中间向两侧"},
    textAlign={LEFT="左对齐",RIGHT="右对齐",CENTER="居中"},
    textFormat={percent="百分比",current="当前值",["current/max"]="当前值 / 最大值"},
    eliteBorder={standard="标准",rare="稀有",elite="精英",["rare-elite"]="稀有精英",boss="首领"},
    buffBarMode={Default="默认",["Buff Bar"]="独立增益栏",Disabled="禁用"},
    buffBarSortOrder={Default="默认",["Duration ascending"]="剩余时间从短到长",["Duration descending"]="剩余时间从长到短"},
    playerTimerStyle=timerColors,targetTimerStyle=timerColors,partyTimerStyle=timerColors,
    petTimerStyle=timerColors,buffBarTimerStyle=timerColors,
}
local quality={[0]="粗糙","普通","优秀","精良","史诗","传说"}
function S:DisplayValue(m,k,v)
    if (m=="UnitXP" or m=="Nampower") and DFUI.gui.Extensions then return DFUI.gui.Extensions:Format(k,v) end
    if m=="full" and type(v)=="string" then
        local r=self.entries["full."..k]
        if r and r.kind=="dropdown" then
            local D=DFUI.PlateSettings
            if v=="dragonflight" then return D:SceneText("layoutOnly") end
            return D:Text(D:SceneLanguage(),v)
        end
    elseif m~="full" and v=="FRIZQT__.TTF" then return L("游戏默认字体")
    elseif m=="Bars" and string.find(k,"Grid$") then
        local grid=DFUI.BarLayouts[v]
        if grid then return grid.rows.."×"..grid.cols end
    elseif m=="Raid" and k=="rangeAlpha" then
        return tostring(v).."%"
    elseif type(v)=="number" and m~="full" and (k=="scale" or string.find(k,"Scale$") or string.find(k,"Alpha$")
        or (m=="Map" and (k=="scaleZoom" or k=="alphaZoom" or k=="alphaShadow"))
        or (m=="GUI-Dragonflight" and k=="sideView")
        or string.find(k,"DarkMode$")) then
        return string.format("%.0f%%",v*100)
    elseif m=="Loot" and (k=="hold_time" or k=="fade_time") and type(v)=="number" then
        return string.format("%.1f %s",v,L("秒"))
    elseif m=="Loot" and k=="glow_threshold" then return L(quality[v])
    elseif m=="Assist" and k=="targetArrowStyle" then
        return DFUI.Assist.GetTargetArrowStyleLabel(v)
    elseif m~="full" and choices[k] and choices[k][v] then return L(choices[k][v]) end
    if m~="full" and type(v)=="string" and L(v)~=v then return L(v) end
end

-- Keep the full titles and older search terms even where the page already
-- identifies the unit or action bar.
for _,unit in ipairs({"Player","Target"}) do
    tags[unit..".textColoringHealth"]="按生命值比例调整文字颜色"
    tags[unit..".textColoringResource"]="按资源比例调整文字颜色"
end
local unitLabels={
    eliteBorder="头像边框样式", frameScale="框架大小", classPortrait="默认使用职业图标头像",
    frameHide="非战斗时满血隐藏玩家框体（宠物框体一起隐藏）", textShow="显示生命值和资源值", textMaxShow="显示最大值",
    textColoringHealth="按生命值比例为文字着色", textColoringResource="按资源比例为文字着色",
    frameFont="字体", healthSize="生命值字号", manaSize="资源值字号",
}
local barLabels={
    mainBarBG="显示长条底板",mainBarScale="缩放",mainBarSpacing="按钮间距",
    mainBarAlpha="不透明度",mainBarGrid="按钮布局",
    gryphoonScale="装饰缩放",gryphoonAlpha="装饰不透明度",gryphoonX="水平偏移",gryphoonY="垂直偏移",
    pagingShow="显示翻页按钮",pagingScale="按钮缩放",pagingX="水平偏移",
}
for _,bar in ipairs({"multiBarOne","multiBarTwo","multiBarThree","multiBarFour","petbar","shapeshift"}) do
    barLabels[bar.."Scale"]="缩放"
    barLabels[bar.."Spacing"]="按钮间距"
    barLabels[bar.."Alpha"]="不透明度"
    barLabels[bar.."Grid"]="按钮布局"
end
-- Keep the complete note and legacy wording in the search index.
local zh=GetLocale()~="enUS"
local helpRules={
    ["SuperWoW.fov"]={status="需重载", title="视野范围"},
    ["SuperWoW.uncapSounds"]={status="关闭时恢复原通道数"},
    ["SuperWoW.castTracking"]={status="需重载"},
    ["SuperWoW.macroExtend"]={status="需重载"},
    ["SuperWoW.spellLink"]={status="Shift ＋ 左键", title="插入法术链接"},
    ["SuperWoW.mouseoverCast"]={icon="info"},
    ["SuperWoW.chatBubbles"]={status="需重载"},
    ["HealPredict.showTarget"]={icon="info"},
    ["HealPredict.predictOverheal"]={status="0 表示不超出生命上限"},
    ["Shield.shieldGlow"]={title="护盾溢出时显示光柱"},
    ["Shield.shieldShowText"]={title="生命值后显示护盾总量"},
    ["Shield.shieldTrackWards"]={icon="info", title="追踪单属性防护结界"},
    ["Shield.shieldUncertainMark"]={icon="info", title="扣减量不确定时在数字前显示 ~"},
    ["Shield.shieldSuppressCutout"]={icon="warning", status="也会关闭平滑动画"},
    ["Map.trackCycle"]={icon="info"},
    ["Map.trackWaypoint"]={status="Alt ＋ 左键标点"},
    ["WorldMap.windowed"]={status="需重载", title="世界地图窗口模式", detail="拖动标题移动地图，按住 Shift 滚轮调透明度。切换后需重载。"},
    ["Nameplates.renderMode"]={status="切换需重载 · 完整模式按角色保存"},
    ["Errors.hideErrors"]={status="诊断仍会记录"},
    ["Ui.turtleAdjustments"]={status="需重载", title="乌龟服适配", detail="自动检测客户端，重载后生效。"},
    ["ItemCompare.enableItemCompare"]={status="按住 Shift 查看"},
    ["ItemCompare.showDelta"]={icon="info", detail="绿色表示增加，红色表示减少。只计固定属性，不含天赋、触发效果和套装联动。"},
    ["Loot.extend_quality"]={icon="info", detail="仅自动拾取时生效，按最高品质加时一次。绿色加 0.3 秒，蓝色及以上加 1 秒。"},
    ["Loot.no_animation"]={status="仍保留停留时间"},
    ["Items.bagRightClick"]={status="Shift 保留原操作"},
    ["Assist.autoQuestTurnin"]={status=zh and "多项奖励由你选择" or "Choose rewards yourself"},
    ["Assist.autoBag"]={icon="info"},
    ["Assist.autoSell"]={icon="warning", status=zh and "打开商人窗口即出售" or "Sells on vendor open", detail=zh and "跳过受保护的物品和包位。只想手动出售，可在「背包 → 交易与商人」开启出售按钮。" or nil},
    ["Assist.autoRepair"]={icon="warning", status=zh and "会花钱修理全部装备" or "Pays for all repairs"},
    ["Assist.autoRoll"]={icon="warning", status=zh and "选「放弃」会自动放弃物品" or "Pass gives up the item", detail=zh and "按品质分别选择。选「手动」时保留投骰窗口，选「放弃」会自动放弃该物品。" or nil},
    ["Assist.autoRelease"]={icon="warning", status=zh and "硬核角色请勿开启" or "Unsafe for Hardcore", title=zh and "死亡 2 秒后自动释放灵魂" or nil, detail=zh and "硬核角色请勿开启。等待期间收到复活请求，会取消本次自动释放。" or nil},
    ["Assist.autoLearnReplace"]={status=zh and "只替换原最高等级" or "Replaces previous highest rank"},
    ["Assist.uiMarkKnown"]={icon="info"},
    ["Assist.safeHealth"]={status=zh and "40% 警告，25% 闪红" or "40% warning · 25% flash"},
    ["Assist.safeBreath"]={status=zh and "低于 1/2 警告，低于 1/3 闪红" or "1/2 warning · 1/3 flash"},
    ["Assist.uiAttackBar"]={icon="info"},
    ["Assist.uiQuickMark"]={status=zh and "双击目标框" or "Double-click target"},
    ["Assist.uiMobInfo"]={status=zh and "需服务器支持" or "Server support required"},
    ["Assist.linkItemEnUS"]={status=zh and "Alt ＋ 左键 · 需 !Libs" or "Alt + click · !Libs"},
    ["Assist.linkPfQuest"]={status=zh and "Ctrl ＋ 左键 · 需 pfQuest" or "Ctrl + click · pfQuest"},
    ["Assist.guildCombatAlert"]={icon="warning", status=zh and "发送到公会频道" or "Posts in guild chat"},
    ["Assist.guildSimMode"]={status=zh and "/dfgb 始终仅本地预览" or "/dfgb always previews locally", title=zh and "模拟模式" or nil, detail=zh and "开启后，实际战斗播报也仅自己可见。" or nil},
    ["Chat.history"]={title="保存聊天记录",status="关闭即清除",detail="每个角色的每个聊天窗口保存最近 30 条消息。关闭时清除记录。"},
    ["Raid.height"]={title="成员高度"},
    ["Raid.rows"]={title="每行或每列人数"},
}

function S:Add(m,k,tab,group,title,note,dependency)
    local id=m.."."..k
    local r=self.entries[id] or {id=id,m=m,k=k}
    self.entries[id]=r
    r.tab,r.group,r.title,r.note,r.dep=tab,group or "",title or k,note or "",dependency
    if m=="Player" or m=="Target" then r.short=unitLabels[k]
    elseif m=="Bars" then r.short=barLabels[k] end
    local display=DFUI.gui.SettingTitles and DFUI.gui.SettingTitles[id]
    if display then r.legacy=r.title r.title=display end
    local rule=helpRules[id]
    if rule then
        r.icon,r.status=rule.icon,rule.status
        if rule.title then r.oldTitle,r.title=r.title,rule.title end
        if rule.detail then r.oldNote,r.note=r.note,rule.detail end
    end
    local first=firstTitle[r.title]
    if first and first~=r then first.repeated,r.repeated=true,true else firstTitle[r.title]=r end
    r.search=nil
    if self.base and self.base.workspace then self.base.workspace:Registered(r) end
    return r
end

-- Follow the runtime guards. Ownership may change after the settings index is built.
local sourceIds={["Assist.autoStand"]=23,["WorldMap.markers"]=45}
for id,src in ipairs(DFUI.Tweaks.sources) do
    if not src[5] then sourceIds[src[3].."."..src[4]]=id end
end
local bagKeys={
    ["Bags.inventoryMode"]=true,["Bags.inventoryScale"]=true,["Bags.mergeBank"]=true,
    ["Bags.markNew"]=true,["Bags.poisonClick"]=true,["Items.bagSearch"]=true,["Items.bagRightClick"]=true,["Assist.autoBag"]=true,
}
local tipKeys={itemDetails=true,stockDetails=true,professionDetails=true}
local warning=DFUI.Typography.orange
-- A loaded addon can suppress DFUI without actually providing the same feature.
local function conflictWith(addon,detail)
    return string.format(L("%s 接管 · DFUI 暂停"),addon),L(detail),addon
end
function S:Conflict(r)
    if bagKeys[r.id] and DFUI.Inventory:External() then
        return conflictWith("Bagshui",string.format(L("设置仍会保存。停用 %s 并重载后生效。"),"Bagshui"))
    end
    if r.m=="Items" and tipKeys[r.k] and DFUI.ItemInfo.externalTips then
        return conflictWith("S_ItemTip",string.format(L("设置仍会保存。停用 %s 并重载后生效。"),"S_ItemTip"))
    end
    -- The arrow supports pfUI even while the DFUI plate renderer is inactive.
    if ShaguPlates and (r.id=="Assist.uiTargetArrow" or r.id=="Assist.targetArrowStyle") then
        return conflictWith("ShaguPlates","DFUI 目标箭头暂停显示，设置仍会保存。停用 ShaguPlates 并重载后生效。")
    end
    if r.m=="Nameplates" or r.id=="Ui.showPlates" or r.m=="full" then
        local plates=DFUI_Libs.libnameplate
        if plates:Mode()=="external" then
            local name=ShaguPlates and "ShaguPlates" or plates:External() and "pfUI" or "ShaguTweaks"
            return conflictWith(name,"DFUI 姓名板已暂停。关闭外部姓名板功能后重载界面。")
        end
    end
    local n=DFUI.Tweaks
    local id=sourceIds[r.id]
    if r.m=="TargetCast" and not n:Own(16) then id=16 end
    if r.m=="Raid" then
        local owner,both=n:RaidOwner()
        if both then
            return conflictWith(owner,"两套外部团队框体同时启用，DFUI 已暂停。请只保留一套并重载。")
        elseif owner then
            return conflictWith(owner,L("DFUI 团队框体已暂停，设置仍会保存。").."\n"..L("如需使用 DFUI，请关闭外部团队框体并重载。"))
        end
        return
    end
    if id and not n:Own(id) then
        return conflictWith(id<=35 and "ShaguTweaks" or "ShaguTweaks-extras",
            L("DFUI 已暂停此功能，设置仍会保存。").."\n"..L("如需使用 DFUI，请关闭重复功能并重载。"))
    end
    if r.id=="Chat.showLevels" and Prat then
        return conflictWith("Prat","DFUI 不在聊天中显示玩家等级，设置仍会保存。停用 Prat 并重载后生效。")
    end
    if r.id=="Chat.playerColors" and Prat then
        return conflictWith("Prat","DFUI 暂停聊天着色，社交面板着色仍可用。请在 Prat 调整聊天颜色。")
    end
end

-- Textures leave the original click, wheel and focus areas intact.
function S:MarkConflict(r)
    local w=r.widget
    -- The raid page has one owner warning above the entire section.
    if r.raidPage and not self.base.workspace then return end
    local reason,_,owner=self:Conflict(r)
    if r.tab==17 and w.label and not self.base.workspace and owner~=r.ownerLabel then
        r.ownerLabel=owner
        self:CheckLayout(r,w:GetParent():GetWidth())
    end
    if not reason then
        if r.band then r.band:Hide() r.stripe:Hide() end
        return
    end
    if not r.band then
        local panel=w:GetParent()
        local band=panel:CreateTexture(nil,"ARTWORK")
        band:SetTexture("Interface\\Buttons\\WHITE8X8")
        band:SetVertexColor(1,.43,.06,.14)
        if r.desc then
            band:SetPoint("TOPLEFT",r.desc,"TOPLEFT",-7,3)
            band:SetWidth(panel:GetWidth()-16-(r.labelIndent or 0))
            band:SetHeight(r.rowHeight-5)
        elseif w.label then
            band:SetPoint("LEFT",w,"LEFT",-4,0)
            band:SetWidth(24+math.min(w.labelLimit or 385,math.ceil(w.label:GetStringWidth() or 0)+10))
            band:SetHeight(22)
        else
            band:SetPoint("LEFT",w,"LEFT",-5,0)
            band:SetWidth(w:GetWidth()+10)
            band:SetHeight(w:GetHeight()+2)
        end
        local stripe=panel:CreateTexture(nil,"ARTWORK")
        stripe:SetTexture("Interface\\Buttons\\WHITE8X8")
        stripe:SetVertexColor(unpack(warning))
        stripe:SetPoint("TOPLEFT",band,"TOPLEFT",0,0)
        stripe:SetWidth(3) stripe:SetHeight(band:GetHeight())
        r.band,r.stripe=band,stripe
        DFUI.env.HookScript(w,"OnEnter",function()
            if not band:IsShown() or S.base.workspace then return end
            local why,_,detail=S:Reason(r)
            if not detail then return end
            GameTooltip:SetOwner(w,"ANCHOR_RIGHT")
            GameTooltip:SetText(L(why),unpack(warning))
            GameTooltip:AddLine(detail,1,1,1,1)
            if r.note and r.note~="" then GameTooltip:AddLine(S:Detail(r),1,1,1,1) end
            GameTooltip:AddLine(L("当前值").."  "..S:ValueText(r).."    "..L("默认值").."  "..S:DefaultText(r),.78,.74,.65,1)
            GameTooltip:Show()
        end)
        DFUI.env.HookScript(w,"OnLeave",function()
            if band:IsShown() and not S.base.workspace and GameTooltip:IsOwned(w) then GameTooltip:Hide() end
        end)
    end
    r.band:Show() r.stripe:Show()
end

function S:RefreshConflicts(tab)
    if self.elements and not self.base.workspace then self.elements:RefreshHelpLabels(tab) end
    if tab==5 and self.raidCard then self.raidCard:Refresh() end
    for _,r in pairs(self.entries) do
        if r.tab==tab and r.widget then self:MarkConflict(r) end
    end
end

function S:Bind(m,k,widget,top,desc,height)
    local r=self.entries[m.."."..k]
    if r then
        r.widget,r.top,r.desc,r.rowHeight=widget,top,desc,height
        if r.pendingKind=="custom" then r.pendingKind=nil end
        if r.tab==4 or r.tab==6 or r.tab==17 then self:BindSettingTip(widget,r) end
        -- Do not let an expanded hit area reach the next column or an inline selector.
        if widget.label and widget.SetChecked and (r.tab==4 or r.tab==6 or r.tab==16 or r.tab==17) then
            if r.oldTitle then widget.label:SetText(S:Title(r)) end
            local limit=r.tab==4 and widget.labelLimit or (r.tab==16 and (k=="bugOnlyDFUI" and 170 or 280) or 385)
            local width=math.min(limit or 175,math.ceil(widget.label:GetStringWidth() or 0)+(r.icon and 5 or 8))
            T.CheckboxArea(widget,0,width,1)
        end
        if self.base and self.base.workspace then self.base.workspace:Registered(r)
        elseif self.base and self.base.selectedTab==r.tab then self:MarkConflict(r) end
    end
end

-- Classify existing cards, keeping shared switches and their dependent rows together.
-- Use the source module even when categoryOverride places a card under another frame.
local topics={
    [6]={["拾取设置"]="拾取与尸体",["视觉设置"]="视野与光圈",["声音设置"]="声音",["增强功能"]="施法与聊天"},
    [7]={Bars="主动作条",["主动作条装饰"]="装饰与翻页",["主动作条翻页"]="装饰与翻页",
        ["多功能条 1"]="下方动作条",["多功能条 2"]="下方动作条",
        ["多功能条 3"]="侧边动作条",["多功能条 4"]="侧边动作条",
        ["动作信息"]="快捷键与宏",["宏文字"]="快捷键与宏",["文字设置"]="快捷键与宏",["宠物条"]="宠物与姿态",["变形条"]="宠物与姿态",
        Cooldowns="冷却数字",RangeIndicator="距离提示",ComboPoints="连击点",PersonalResource="个人战斗资源条"},
    [8]={Bags="背包按钮",["物品窗口"]="背包与银行",["背包与银行"]="背包与银行",["物品提示"]="物品提示",Items="交易与商人",Merchant="交易与商人",TradeSkill="交易与商人"},
    [9]={Cast="施法条",TargetCast="施法条",Nameplates="姓名板",Ui="姓名板"},
    [10]={Chat="聊天窗口",["时间戳"]="时间戳",["聊天交互"]="输入与交互",["网址与链接"]="网址与链接"},
    [11]={["GUI-Dragonflight"]="设置窗口",Ui="镜头与外观",Social="镜头与外观",Errors="错误与警报",["错误与警报"]="错误与警报",MacroTools="宏命令",
        Tooltip="鼠标提示",ItemCompare="装备与对比",Character="装备与对比",Loot="拾取与投骰"},
    [12]={Micro="按钮与间距",["外观"]="颜色与图标",["功能调整"]="帧率与延迟"},
    [13]={Map="小地图",Collector="缩放与按钮",WorldMap="世界地图",["地图缩放"]="缩放与按钮",
        ["信息栏"]="地区与时间",["小地图文字设置"]="地区与时间",["信息栏区域"]="地区与时间",["信息栏时间"]="地区与时间"},
    [14]={Player="玩家框体",Target="目标框体",Mini="小队、宠物与目标的目标",Focus="焦点框体",
        ["战斗效果"]="战斗与休息",["休息效果"]="战斗与休息",PVPIcon="战斗与休息",
        ["玩家"]="玩家光环",["目标"]="目标光环",["队伍"]="队伍光环",["宠物"]="宠物光环",
        Auras="独立增益栏",Colors="职业与资源颜色",HealPredict="治疗预读",Shield="护盾吸收",Dispel="驱散助手"},
    [15]={Xprep="外观与字体",["经验条"]="经验条",["声望条"]="声望条"},
}
-- Keep related objects together even when some modules have no controls.
local topicOrder={
    [7]={"主动作条","下方动作条","侧边动作条","宠物与姿态","快捷键与宏","冷却数字","距离提示","连击点","个人战斗资源条","装饰与翻页"},
    [8]={"背包与银行","背包按钮","物品提示","交易与商人"},
    [10]={"聊天窗口","时间戳","输入与交互","网址与链接"},
    [11]={"设置窗口","镜头与外观","错误与警报","鼠标提示","装备与对比","拾取与投骰","宏命令"},
    [12]={"按钮与间距","颜色与图标","帧率与延迟"},
    [13]={"小地图","世界地图","地区与时间","缩放与按钮"},
    [14]={"玩家框体","目标框体","焦点框体","小队、宠物与目标的目标","玩家光环","目标光环","队伍光环","宠物光环","独立增益栏","战斗与休息","职业与资源颜色","治疗预读","护盾吸收","驱散助手"},
    [15]={"经验条","声望条","外观与字体"},
}
local formerTopics={
    ["冷却数字"]="冷却与战斗提示",["距离提示"]="冷却与战斗提示",["连击点"]="冷却与战斗提示",
    ["时间戳"]="时间显示",["小队、宠物与目标的目标"]="队伍与宠物",
    ["鼠标提示"]="提示与装备",["装备与对比"]="提示与装备",
    ["镜头与外观"]="界面与提醒",["错误与警报"]="界面与提醒",["宏命令"]="界面与提醒",
    ["接受与交还任务"]="接交任务",["危险警报"]="安全模块",
}
local pages,customPanels={},{}
local function topicFor(tab,category,module)
    local names=topics[tab]
    return names and (names[category] or names[module] or "其他") or category
end

-- 自定义页保留自己的控件、确认流程和布局。搜索只需标题、顺序和依赖，
-- 不把自定义复选框当作普通的可直接切换项。
function S:DeferPanel(tab,rows,build)
    local pending={names={},build=build}
    customPanels[tab]=pending
    local last
    for i,r in ipairs(rows) do
        r.pendingKind="custom"
        if r.id~="Assist.masterOn" then
            r.topic=topicFor(tab,r.panelTopic or r.group,r.m)
            r.listOrder=r.listOrder or i
            if r.topic~=last then table.insert(pending.names,r.topic) last=r.topic end
        end
    end
    if self.panel and self.panel:IsShown() then self:Refresh(true) end
end

function S:TabHint(tab,button)
    local page=pages[tab] or customPanels[tab]
    local names=page and page.names
    if tab==5 then names={"小队与宠物","团队布局","治疗与状态","光环追踪","点击施法","框架管理"}
    elseif tab==16 then names={"错误记录","错误通知"} end
    if not names or table.getn(names)<2 then return end
    GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
    GameTooltip:SetText(L(self.base.tabs[tab]))
    for i=1,table.getn(names),3 do
        GameTooltip:AddLine(table.concat(names,"  ·  ",i,math.min(i+2,table.getn(names))),1,1,1)
    end
    GameTooltip:Show()
end

function S:AddTopicCard(tab,panel,category,rows,top,gap)
    local names=topics[tab]
    if not names and tab~=4 and tab~=17 then return end
    local topic=topicFor(tab,category,rows[1].m)
    local page=pages[tab] or {cards={},names={},counts={},first={},total=0,gap=gap,top=top}
    if panel then page.bottom=top+panel:GetHeight()+gap end
    pages[tab]=page
    if not panel then page.pending=true end
    local card={panel=panel,topic=topic,rows=rows}
    table.insert(page.cards,card)
    if not page.counts[topic] then
        local at=table.getn(page.names)+1
        if topicOrder[tab] then
            at=1
            for _,name in ipairs(topicOrder[tab]) do
                if name==topic then break end
                if page.counts[name] then at=at+1 end
            end
        end
        table.insert(page.names,at,topic)
        page.counts[topic]=0
    end
    for _,r in ipairs(rows) do
        r.topic,r.search=topic,nil
        if panel then
            r.cardOffset,r.section,r.listOrder=r.top-top,panel.shortTitle,r.top
        else
            -- Search needs the original row order before pixel offsets exist.
            r.listOrder=page.total+1
            r.pendingCard=card
        end
        page.first[topic]=page.first[topic] or r
        page.counts[topic]=page.counts[topic]+1
        page.total=page.total+1
    end
    return card
end

local function buildCard(card,y,added)
    card.panel=card.build(y)
    card.build=nil
    for _,r in ipairs(card.rows) do
        r.pendingKind,r.pendingCard=nil,nil
        r.cardOffset=r.top-y
        added[r.id]=S.elements.controls[r.id]
    end
end

-- The workspace has its own scroll child. Build only its backing controls
-- and their dependency owners. The native page positions them on first use.
function S:EnsureSettingsRow(r)
    if not r.pendingKind then return end
    if not r.pendingCard then return self:EnsureSettingsTab(r.tab) end
    local added={}
    local function ensure(card)
        buildCard(card,0,added)
        for _,row in ipairs(card.rows) do
            local meta=S.elements.metadata[row.id]
            local owner=meta and meta.dependency and S.entries[row.m.."."..meta.dependency]
            if owner and owner.pendingCard then ensure(owner.pendingCard) end
        end
    end
    ensure(r.pendingCard)
    self.elements:DependencyHandler(added,r.tab)
end

-- Full native tab. Preserve original order even after partial construction.
function S:EnsureSettingsTab(tab)
    local pending=customPanels[tab]
    if pending then
        if pending.build() then customPanels[tab]=nil end
        return
    end
    local page=pages[tab]
    if not page or not page.pending then return end
    local y,added=page.top,{}
    for _,card in ipairs(page.cards) do
        if card.build then
            buildCard(card,y,added)
        else
            card.panel:ClearAllPoints()
            card.panel:SetPoint("TOPLEFT",self.base.scrollChildren[tab],"TOPLEFT",skin.cardInset,-y)
        end
        for _,r in ipairs(card.rows) do r.top,r.listOrder=y+r.cardOffset,y+r.cardOffset end
        y=y+card.panel:GetHeight()+page.gap
    end
    page.bottom=y
    local child=self.base.scrollChildren[tab]
    -- The full editor launcher is a footer, outside the topic cards.
    if tab==9 and self.plateButton then
        local button=self.plateButton
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT",child,"TOPLEFT",skin.cardInset,-y)
        y=y+button:GetHeight()+page.gap
        self:RefreshPlateButton()
    end
    child:SetHeight(y+50)
    self.elements.tabPositions[tab]=-y
    page.pending=nil
    self.elements:DependencyHandler(added,tab)
end

function S:EnsureUnitSettings()
    self:EnsureSettingsTab(14)
end

local function updateHeader(page,topic)
    if page.buttons then
        for name,b in pairs(page.buttons) do
            DFUI.gui.SettingsSkin.Tab(b,name==topic)
        end
    else
        page.picker.selectedValue=topic
        DFUI.gui.SettingsSkin.ChoiceLabel(page.picker,L(topic))
    end
    page.toggle.text:SetText(topic=="全部" and L("返回分类") or L("全部").." "..page.total)
end

-- Cross-page links use the same guarded navigation as search. Keep one widget per key.
local related={
    [8]={{"自动出售灰色物品","Assist.autoSell"},{"自动修理","Assist.autoRepair"},{"装备对比","ItemCompare.enableItemCompare"}},
    ["背包与商人"]={{"手动出售灰色物品","Items.sellJunkButton"},{"背包布局","Bags.inventoryMode"},{"已学配方","Assist.uiMarkKnown"}},
    ["交易与商人"]={{"自动出售灰色物品","Assist.autoSell"},{"自动修理","Assist.autoRepair"},{"已学配方","Assist.uiMarkKnown"}},
    ["主动作条"]={{"自动更新技能等级","Assist.autoLearnReplace"},{"快捷键文字","Bars.hotkeyShow"},{"冷却数字","Cooldowns.showText"}},
    ["技能与配方"]={{"主动作条","Bars.mainBarScale"},{"材料用途","Items.professionDetails"}},
    ["装备与对比"]={{"物品提示","Items.itemDetails"},{"品质边框","Items.qualityBorders"}},
    ["鼠标提示"]={{"物品提示","Items.itemDetails"},{"装备对比","ItemCompare.enableItemCompare"}},
    ["拾取与投骰"]={{"自动拾取","Loot.autoloot"},{"自动投骰","Assist.autoRoll"},{"拾取绑定","Loot.autopickup_bop"}},
    ["拾取与尸体"]={{"拾取窗口","Loot.scale"},{"自动投骰","Assist.autoRoll"}},
    ["玩家框体"]={{"玩家光环","Auras.playerBuffs"},{"治疗预读","HealPredict.predictOverheal"},{"护盾吸收","Shield.shieldShowBar"}},
    ["目标框体"]={{"目标光环","Auras.targetBuffs"},{"目标施法条","TargetCast.showBar"},{"姓名板","Nameplates.renderMode"}},
    ["目标光环"]={{"目标框体","Target.frameScale"},{"独立增益栏","Auras.buffBarMode"}},
    ["玩家光环"]={{"玩家框体","Player.frameScale"},{"独立增益栏","Auras.buffBarMode"}},
    ["小队、宠物与目标的目标"]={{"小队光环","Auras.partyBuffs"},{"宠物光环","Auras.petBuffs"},{"团队布局","Raid.width"}},
    ["治疗预读"]={{"团队治疗预读","Raid.prediction"},{"护盾吸收","Shield.shieldShowBar"}},
    ["宏命令"]={{"宏名称","Bars.macroShow"},{"宏字符上限","SuperWoW.macroExtend"}},
    ["网址与链接"]={{"法术链接","SuperWoW.spellLink"},{"英文物品链接","Assist.linkItemEnUS"}},
    ["快捷键与宏"]={{"宏命令","MacroTools.commands"},{"宏字符上限","SuperWoW.macroExtend"}},
    ["施法条"]={{"姓名板施法条","Nameplates.castbar"},{"快捷键","Bars.hotkeyShow"}},
    ["错误与警报"]={{"错误通知","Errors.bugAutoToast"},{"危险警报","Assist.safeHealth"}},
    ["危险警报"]={{"低生命值警报","Ui.lowHpWarn"}},
    ["聊天窗口"]={{"聊天气泡","SuperWoW.chatBubbles"},{"英文链接","Assist.linkItemEnUS"}},
    ["小地图"]={{"世界地图坐标","WorldMap.coordinates"},{"小地图时钟","Map.mapTime"}},
}
local function showRelated(page,topic,y)
    local links=related[topic] or related[page.tab]
    if page.links then page.links:Hide() end
    if not links or page.tab==4 then return y end
    if not page.links then
        local f=CreateFrame("Frame",nil,page.child)
        page.links=f
        f:SetWidth(454)
        f:SetHeight(36)
        local text=T.CreateFont(f,12,"相关设置",DFUI.Typography.hint)
        text:SetPoint("LEFT",f,"LEFT",0,0)
        f.buttons={}
        for i=1,3 do
            local b=T.CreateButton(f,"",96,28,true,DFUI.Typography.gold)
            skin.ListEntry(b)
            b:SetScript("OnClick",function() S:Jump(this.entry) end)
            b:SetScript("OnEnter",function() S:Describe(this.entry) S:SettingTip(this,this.entry,true) end)
            b:SetScript("OnLeave",T.LeavePanelTip)
            b:SetScript("OnHide",T.LeavePanelTip)
            f.buttons[i]=b
        end
    end
    local f,x=page.links,82
    for i,b in ipairs(f.buttons) do
        local link=links[i]
        local r=link and S.entries[link[2]]
        b.entry=r
        if r and (r.tab~=page.tab or r.topic~=topic) and (r.tab~=6 or SUPERWOW_VERSION) then
            b.text:SetFont(T.GUIFont(),math.min(16,T.ScaledSize(12)),"")
            local width=math.ceil(DFUI.MeasureWidth(link[1],b.text))+20
            b:ClearAllPoints()
            b:SetPoint("LEFT",f,"LEFT",x,0)
            b:SetWidth(width)
            b.text:SetText(L(link[1]))
            b:Show()
            x=x+width+4
        else b:Hide() end
    end
    if x==82 then return y end
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",page.child,"TOPLEFT",skin.cardInset+10,-y)
    f:Show()
    return y+f:GetHeight()
end

-- Keep fixed controls (reload, master switch) above the first card in both views.
local function layout(page,topic)
    local child=page.child
    local y=page.top
    for _,card in ipairs(page.cards) do
        local panel=card.panel
        if topic=="全部" or topic==card.topic then
            if panel.shortTitle then panel.heading:SetText(L(topic=="全部" and panel.fullTitle or panel.shortTitle)) end
            panel:ClearAllPoints()
            if page.tab==4 or page.tab==6 or page.tab==17 then panel:SetPoint("TOP",child,"TOP",0,-y)
            else panel:SetPoint("TOPLEFT",child,"TOPLEFT",skin.cardInset,-y) end
            panel:Show()
            for _,r in ipairs(card.rows) do r.top=y+r.cardOffset end
            y=y+panel:GetHeight()+page.gap
        else panel:Hide() end
    end
    if page.tab==9 and S.plateButton then
        local button=S.plateButton
        if topic~="姓名板" and topic~="全部" then button:Hide()
        else
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT",child,"TOPLEFT",skin.cardInset,-y)
            button:Show()
            y=y+button:GetHeight()+page.gap
        end
    end
    y=showRelated(page,topic,y)
    child:SetHeight(y+page.tail)
    page.current=topic
    if topic~="全部" then page.last=topic end
    updateHeader(page,topic)
end

-- Resize the existing widgets in place. Keep the first visible row anchored
-- when a wrapped description changes height, including in the full list.
function S:PreviewColumns(narrow,scroll,folded)
    local page=self.topicPage
    if not page or page.tab==4 or page.tab==6 then return scroll end
    local width=narrow and (page.tab==17 and 470 or 500) or folded and 633 or 800
    if page.width==width then return scroll end
    local anchor,delta
    for _,card in ipairs(page.cards) do
        if card.panel:IsShown() then
            for _,r in ipairs(card.rows) do
                if r.top<=scroll then anchor,delta=r,scroll-r.top end
            end
        end
    end
    page.child:SetWidth(width)
    for _,card in ipairs(page.cards) do
        if page.tab==17 then
            if card.panel.resizeAssist then card.panel.resizeAssist(card,narrow) end
        else
            self.elements:ResizeCard(card,narrow,folded)
        end
    end
    layout(page,page.current)
    page.narrow,page.width=narrow,width
    return anchor and anchor.top+delta or scroll
end

local function selectTopic(page,topic)
    T.CloseHelp()
    T.CloseDropDown()
    S:Dismiss()
    if topic~=page.current then
        local base=S.base
        -- While expanding to the full list, keep the card being edited in view.
        local anchor,offset
        if topic=="全部" or page.current=="全部" then
            local scroll=base.scrollFrame:GetVerticalScroll()
            local target=topic=="全部" and page.current or topic
            for _,card in ipairs(page.cards) do
                if card.topic==target then
                    local r=card.rows[1]
                    local top=r.top-r.cardOffset
                    -- The first card can start below the viewport edge in either view.
                    -- Include its original inset when mapping the scroll position back.
                    if scroll>=top-page.top and scroll<top+card.panel:GetHeight()+page.gap then
                        anchor,offset=r,scroll-r.top
                        break
                    end
                end
            end
        end
        layout(page,topic)
        base.scrollFrame:UpdateScrollChildRect()
        base:SyncScrollRange(anchor and anchor.top+offset or 0)
        DFUI.gui.Samples:Tab(page.tab)
    else
        updateHeader(page,topic)
    end
end

function S:ShowTopics(tab)
    self:EnsureSettingsTab(tab)
    if self.topicPage and self.topicPage.tab~=tab and self.topicPage.narrow then self:PreviewColumns(false,0) end
    if self.topicPage then self.topicPage.header:Hide() end
    self.topicPage=nil
    local page=pages[tab]
    if not page or table.getn(page.names)<2 then return end
    if not page.header then
        local base=self.base
        page.tab,page.child=tab,base.scrollChildren[tab]
        -- Preserve each tab's own footer and padding when all panels are visible.
        page.tail=page.child:GetHeight()-page.bottom
        if tab==9 and self.plateButton then page.tail=page.tail-self.plateButton:GetHeight()-page.gap end
        if tab==17 then page.total=page.total+1 end -- fixed master switch
        local header=CreateFrame("Frame",nil,base.tabFrame)
        page.header=header
        header:SetPoint("TOPRIGHT",base.mainFrame,"TOPRIGHT",-148,-18)
        -- Leave room for the page title and preview toggle at the folded width.
        local count=table.getn(page.names)
        local direct=count<=4 and (tab==6 or tab==8 or tab==9 or tab==10 or tab==12 or tab==13 or tab==15)
        local stride=count==4 and 82 or 100
        local menuWidth=tab==14 and 252 or 168
        header:SetWidth(direct and (count*stride+94) or menuWidth+4)
        header:SetHeight(30)
        local toggle
        if direct then
            page.buttons={}
            for i,name in ipairs(page.names) do
                local topic=name
                local button=T.CreateButton(header,topic,stride-2,30,true)
                button:SetPoint("TOPLEFT",header,"TOPLEFT",(i-1)*stride,0)
                button:SetScript("OnClick",function() selectTopic(page,topic) end)
                page.buttons[topic]=button
            end
            toggle=T.CreateButton(header,"",94,30)
            toggle:SetPoint("TOPLEFT",header,"TOPLEFT",count*stride,0)
        else
            local picker=T.CreateIndiDropDown(header,nil,page.names,menuWidth,35,function(value) selectTopic(page,value) end)
            page.picker=picker
            skin.MenuArrow(picker)
            picker:SetPoint("TOPLEFT",header,"TOPLEFT",0,2)
            picker.choiceLabel=function(name) return L(name).."  ("..page.counts[name]..")" end
            toggle=T.CreateButton(picker.popup,"",menuWidth-6,28,true,DFUI.Typography.gold)
            skin.ListEntry(toggle)
            toggle:SetPoint("TOP",picker.popup,"TOP",0,-4)
            picker.popup.topicToggle=toggle
        end
        page.toggle=toggle
        toggle:SetScript("OnClick",function() selectTopic(page,page.current=="全部" and page.last or "全部") end)
        layout(page,page.names[1])
    end
    self.topicPage=page
    page.header:Show()
end

function S:RevealTopic(r,fromPreview,fromSearch)
    local page=self.topicPage
    if page and r.topic and page.tab==r.tab and (fromSearch or page.current~="全部") and r.topic~=page.current then
        layout(page,r.topic)
        self.base.scrollFrame:UpdateScrollChildRect()
        if not fromPreview then DFUI.gui.Samples:Tab(r.tab) end
    end
end

-- A player can type an object and its label together, e.g. 目标生命值字号.
-- Restrict combinations to the control's own object, not the whole page.
local subjects={
    Player="玩家 自己 头像 玩家头像", Target="目标 目标头像", Raid="团框 团队框架",
    Cooldowns="冷却 技能冷却", Cast="读条 施法条", Chat="聊天", Map="小地图",
    Tooltip="鼠标提示 提示框", ItemCompare="装备 装备对比", Bags="背包", Loot="拾取",
    ["GUI-Dragonflight"]="设置 配置窗口",
}
local function spoken(text)
    text=string.gsub(text,"的","")
    text=string.gsub(text,"不透明度","透明度")
    text=string.gsub(text,"缩放","大小")
    text=string.gsub(text,"血量","生命值")
    return text
end
local function joinedLabels(r)
    local title=spoken(r.lower)
    if r.tab==4 then return title end
    local field=spoken(r.short or r.title)
    field=string.gsub(field,"^显示","")
    local labels={title,field}
    if r.topic then table.insert(labels,r.topic..field) end
    for subject in string.gfind(subjects[r.m] or "","%S+") do
        table.insert(labels,subject..field)
    end
    return string.lower(table.concat(labels," "))
end

-- The common view captions belong to the original controls. Keep shared
-- titles searchable on every object without adding synthetic setting IDs.
local comboMembers
local function compactLabel(s)
    return (string.gsub(string.lower(s),"%s+",""))
end
local function indexCombo(r,workspace)
    local gui=DFUI.gui
    if not (workspace and workspace.v2 and gui.SettingCombos and gui.ComboLabel) then return end
    if not comboMembers then
        comboMembers={}
        for _,spec in pairs(gui.SettingCombos) do
            for i,id in ipairs(spec.ids) do comboMembers[id]={spec=spec,index=i} end
        end
    end
    local member=comboMembers[r.id]
    if not member then return end
    local spec=member.spec
    local label=spec.labels and spec.labels[r.id] or ""
    local title=gui.ComboLabel(spec.title)
    local object=r.object or ""
    local tab=workspace:TabLabel(object)
    r.visibleSearch=r.visibleSearch.." "..string.lower(table.concat({spec.title,title,label,gui.ComboLabel(label),object,tab}," "))
    r.comboOrder={}
    for _,name in ipairs({compactLabel(spec.title),compactLabel(title)}) do
        for _,unit in ipairs({object,L(object),tab}) do
            local key=compactLabel(unit)
            r.comboOrder[key..name]=member.index
            r.comboOrder[name..key]=member.index
        end
        r.comboOrder[name]=member.index
    end
end

function S:Describe(r)
    if r.search then return end
    local name=(DFUI.gui.moduleLabels or {})[r.m] or ""
    local page=self.base.tabs[r.tab] or "完整姓名板"
    local group=r.group
    if r.tab~=4 and name~="" and name~=page and not string.find(group,name,1,true) then
        group=name.." / "..group
    end
    r.path=page.." / "..group
    local workspace=self.base.workspace
    local route=workspace and workspace.routes[r.id]
    local original=r.path
    if r.topic and not route then
        r.path=page.." / "..r.topic
        local section=r.section or r.group
        local prefix=r.topic.." - "
        if string.find(section,prefix,1,true)==1 then section=string.sub(section,string.len(prefix)+1) end
        if section~=r.topic and section~=page then r.path=r.path.." / "..section end
    end
    -- Dedicated tools keep their own navigation; use their actual tab labels.
    if r.tab==16 then r.path=page.." / "..r.group end
    if r.raidPage and self.raidCard and self.raidCard.tabs[r.raidPage] then
        local label=self.raidCard.tabs[r.raidPage].routeLabel or r.raidPage
        r.path=page..(label=="常用" and " / " or " / 更多设置 / ")..label
    end
    if route then
        r.path=(route.object.breadcrumb or route.object.section.." / "..route.object.name).." / "..route.name
        r.object=route.object.name
    end
    if r.m=="full" and not route then r.path=self.base.tabs[9].." / 姓名板 / "..r.path end
    r.lower=string.lower(r.title)
    r.joined=joinedLabels(r)
    r.localized=self:Title(r)
    r.visibleSearch=string.lower(table.concat({r.title,r.path,r.short or "",r.localized,DFUI.LPath(r.path),L(r.short) or ""}," "))
    local short=workspace and workspace.v2 and self.homeTitles[r.id]
    if short then r.visibleSearch=r.visibleSearch.." "..short.." "..string.lower(DFUI.Presets.L(short)) end
    indexCombo(r,workspace)
    r.search=r.visibleSearch.." "..string.lower(table.concat({original,r.id,r.note,self:Detail(r),r.oldNote or "",r.oldTitle or "",r.status or "",r.legacy or "",r.oldGroup or "",formerTopics[r.topic] or "",aliases[r.m] or "",tags[r.id] or ""}," "))
end

-- Common player tasks can span several tabs. Only promote exact phrases,
-- leaving arbitrary keyword searches, module conflicts and history intact.
local tasks={}
local function task(phrases,ids)
    local order={}
    local n=0
    for id in string.gfind(ids,"%S+") do
        n=n+1
        order[id]=n
    end
    for phrase in string.gfind(phrases,"%S+") do tasks[phrase]=order end
end

task("头像字体","Player.frameFont Target.frameFont Mini.frameFont")
task("头像文字颜色","Player.textColoringHealth Player.textColoringResource Target.textColoringHealth Target.textColoringResource")
task("玩家血量字体 自己血量字体","Player.healthSize Player.frameFont")
task("目标血量字体","Target.healthSize Target.frameFont")
task("头像大小 头像缩放","Player.frameScale Target.frameScale Mini.partyFrameScale Mini.petFrameScale Focus.focusFrameScale")
task("血条 血条大小 血条尺寸","full.nameplates.width full.nameplates.heighthealth Player.frameScale Target.frameScale Raid.width Raid.height")
task("头顶血条大小 姓名板大小 敌人血条大小 怪物血条大小","full.nameplates.width full.nameplates.heighthealth Nameplates.renderMode")
task("血条宽度 姓名板宽度 头顶血条宽度","full.nameplates.width")
task("血条高度 姓名板高度 头顶血条高度","full.nameplates.heighthealth")
task("姓名板字体 姓名板字号","full.global.font_unit full.global.font_unit_size full.nameplates.use_unitfonts")
task("姓名板透明度","full.nameplates.notargalpha")
task("姓名板点击穿透 姓名板鼠标穿透","full.nameplates.clickthrough")
task("头顶血条 姓名板","Nameplates.renderMode full.nameplates.showhostile full.nameplates.showfriendly Ui.showPlates")
task("敌人血条","Nameplates.renderMode full.nameplates.showhostile Ui.showPlates")
task("友方血条 友方姓名板","full.nameplates.showfriendly")
task("敌方血条 敌方姓名板","full.nameplates.showhostile")
task("玩家框体大小 自己头像 玩家头像大小 人物头像大小 自己头像大小 玩家血条大小 自己血条大小","Player.frameScale")
task("目标框体大小 目标头像大小 目标血条大小","Target.frameScale")
task("小队头像 小队头像大小 队伍头像大小 小队血条 小队血条大小","Mini.partyFrameScale Raid.partyMode")
task("队友血条太小","Mini.partyFrameScale Raid.width Raid.height Raid.scale")
task("宠物头像 宠物头像大小 宠物血条 宠物血条大小","Mini.petFrameScale")
task("焦点框体大小 焦点头像 焦点头像大小 焦点框架大小","Focus.focusFrameScale")
task("目标的目标 目标的目标大小","Mini.totFrameScale Tooltip.showTargetTarget")
task("团框大小 团队框体大小 团队框架大小 团框血条 团队血条大小 团队框架宽度","Raid.width Raid.height Raid.scale")
task("团队排序 团框排序 合并小队 组内排序 团队成员顺序 职责排序 姓名排序","Raid.combineGroups Raid.groupSortBy Raid.sortBy")
task("团框缩放 团队缩放","Raid.scale")
task("小队转团队 小队用团框 团队模式","Raid.partyMode Raid.hideParty")
task("治疗预读 预估治疗","HealPredict.enabled Raid.prediction Raid.healDisplay")
task("护盾条 护盾值","Shield.shieldShowBar Shield.shieldShowText")
task("低血量 低血量报警 残血提示","Ui.lowHpWarn Ui.lowHpThreshold Assist.safeHealth")
task("连击点 连击点显示","ComboPoints.enabled full.nameplates.cpdisplay ComboPoints.scale ComboPoints.color")
task("驱散助手 清洁术 解毒 解魔 解除诅咒","Dispel.enabled Dispel.solo Dispel.party Dispel.raid Dispel.scale")
task("个人战斗资源条 个人资源条 脚下血条","PersonalResource.enabled PersonalResource.combatOnly PersonalResource.combo")
task("重要增益 重要增益条","Auras.watchBars Auras.watchCombat Auras.watchKeep")

for unit,key in pairs({["玩家"]="player",["自己"]="player",["目标"]="target",["小队"]="party",["队伍"]="party",["宠物"]="pet"}) do
    local prefix="Auras."..key
    for _,kind in ipairs({"buff","debuff","增益","减益","光环"}) do
        local label=unit..kind
        local harmful=kind=="debuff" or kind=="减益"
        task(label,prefix..(harmful and "Debuffs" or "Buffs"))
        task(label.."大小 "..label.."图标大小",prefix.."AuraSize")
        task(label.."时间 "..label.."倒计时",prefix..(harmful and "ShowDebuffTimer" or "ShowBuffTimer"))
    end
    task(unit.."图标大小",prefix.."AuraSize")
end
task("buff大小 debuff大小 光环大小","Auras.playerAuraSize Auras.targetAuraSize Auras.partyAuraSize Auras.petAuraSize Auras.buffBarSize")
task("动作条透明度","Bars.mainBarAlpha Bars.multiBarOneAlpha Bars.multiBarTwoAlpha Bars.multiBarThreeAlpha Bars.multiBarFourAlpha")
task("动作条间距 技能栏间距","Bars.mainBarSpacing Bars.multiBarOneSpacing Bars.multiBarTwoSpacing Bars.multiBarThreeSpacing Bars.multiBarFourSpacing")
task("动作条布局","Bars.mainBarGrid Bars.multiBarOneGrid Bars.multiBarTwoGrid Bars.multiBarThreeGrid Bars.multiBarFourGrid")
task("宏文字","Bars.macroShow Bars.macroScale Bars.macroColour")
task("动作条大小 技能栏大小 技能条大小 动作条缩放","Bars.mainBarScale")
task("按键显示 动作条快捷键 快捷键 快捷键文字 隐藏快捷键","Bars.hotkeyShow Bars.hotkeyScale Bars.hotkeyFont")
task("技能冷却 冷却倒计时 技能倒计时 冷却数字 倒计时","Cooldowns.showText Cooldowns.fontSize Cooldowns.minDuration Cooldowns.lastSecondTenths")
task("最小显示时长 最小冷却时间 冷却阈值","Cooldowns.minDuration")
task("冷却小数 最后一秒 小数倒计时","Cooldowns.lastSecondTenths")
task("冷却字体 冷却字号","Cooldowns.fontSize")
task("读条时间 施法时间","Cast.showTime")
task("施法条高度 读条高度","Cast.barHeight")
task("施法条大小 读条大小 读条长度","Cast.barWidth Cast.barHeight")
task("目标读条 目标施法条","TargetCast.showBar")
task("怪物读条 敌人读条 怪物施法条","Nameplates.castbar full.nameplates.showcastbar TargetCast.showBar")
task("怪物读条太小","full.nameplates.heightcast TargetCast.showBar")
task("团队框体宽度 团框宽度","Raid.width")
task("只看能驱散 只显示可驱散 可驱散","Raid.dispel")
task("宏增强 宏命令","MacroTools.commands")
task("姓名板读条 姓名板施法条","Nameplates.castbar full.nameplates.showcastbar")
task("物品id 物品编号","Items.itemDetails")
task("鼠标提示跟随鼠标 提示框跟随鼠标","Tooltip.toolTipMouse")
task("背包大小 背包缩放 银行大小","Bags.inventoryScale")
task("背包合并 合并背包 整合背包 背包布局","Bags.inventoryMode")
task("银行合并 合并银行","Bags.mergeBank")
task("背包搜索 银行搜索 搜索物品","Items.bagSearch")
task("物品价格 商店价格 卖价","Items.vendorPrice")
task("物品对比 装备比较 装备对比","ItemCompare.enableItemCompare ItemCompare.alwaysCompare ItemCompare.showDelta")
task("装等 物品等级 装备等级 装备评分","Character.showItemLevel Items.itemDetails")
task("卖灰 卖垃圾 出售灰色物品","Assist.autoSell Items.sellJunkButton")
task("一键卖灰 一键卖垃圾 手动卖灰","Items.sellJunkButton")
task("自动卖灰 自动出售 自动卖垃圾","Assist.autoSell")
task("自动修理 自动修装备","Assist.autoRepair")
task("拾取","Loot.autoloot Loot.autopickup_bop Loot.scale Assist.autoRoll")
task("光环","Auras.playerBuffs Auras.targetBuffs Auras.partyBuffs Auras.petBuffs Auras.buffBarMode Raid.tracking")
task("诊断","Errors.bugOnlyDFUI Errors.bugAutoToast Errors.hideErrors")
task("自动拾取 自动捡东西 自动捡取 自动摸尸","Loot.autoloot")
task("拾取动画 拾取淡出 拾取停留","Loot.no_animation Loot.hold_time Loot.fade_time Loot.extend_quality")
task("拾取绑定 自动确认绑定","Loot.autopickup_bop")
task("自动投骰 自动roll 自动投点 自动掷骰","Assist.autoRoll Assist.rollGray Assist.rollGreen Assist.rollBlue Assist.rollEpic")
task("自动接任务","Assist.autoQuestAccept")
task("自动交任务","Assist.autoQuestTurnin")
task("聊天时间颜色","Chat.chatTimestampColor")
task("聊天时间格式","Chat.timestampFormat")
task("聊天时间 聊天时间戳 时间戳","Chat.chatTimestamps Chat.timestampFormat Chat.timestampBrackets Chat.chatTimestampColor")
task("聊天记录 聊天历史","Chat.history")
task("聊天字体","Chat.largeChat")
task("字太小","GUI-Dragonflight.guiFontScale Chat.largeChat Player.healthSize Target.healthSize")
task("自动攻击","Assist.autoAttack full.dfui.rightAttack")
task("小地图大小 小地图缩放","Map.mapSize")
task("地图坐标 大地图坐标 世界地图坐标","WorldMap.coordinates")
task("地图时间 小地图时间","Map.mapTime Map.timeFormat12h")
task("镜头距离 最远视距 拉远镜头","Ui.cameraDistanceFactor")
task("经验条大小","Xprep.xpBarWidth Xprep.xpBarHeight")
task("声望条大小","Xprep.repBarWidth Xprep.repBarHeight")
task("设置字体大小 插件设置字体大小 设置字号 界面字体大小 配置文字缩放 界面与字体","GUI-Dragonflight.guiFontScale")
task("插件报错 lua错误 报错 错误提示","Errors.hideErrors Errors.bugAutoToast Errors.bugOnlyDFUI Ui.hideErrorMessage")
task("伤害统计 dps统计","Meter.enabled")
task("姓名板减益 姓名板debuff","full.nameplates.showdebuffs full.nameplates.debuffsize")
task("姓名板减益大小 姓名板debuff大小","full.nameplates.debuffsize")
task("姓名板图标间距 姓名板减益横向间距 姓名板debuff间距","full.dfui.debuffSpacing")
task("姓名板血量 姓名板血量数字","full.nameplates.showhp full.nameplates.hptextformat")
task("姓名板仇恨颜色 仇恨变色","full.nameplates.barcombatstate full.nameplates.outcombatstate")
task("物品边框 品质边框 装备边框","Items.qualityBorders Character.showItemRarity Loot.quality_border")
task("背包新物品 新物品标记","Bags.markNew")
task("小号库存 其他角色库存","Items.stockDetails Bags.rememberStock")
task("装备属性对比 属性变化 装备差值","ItemCompare.showDelta ItemCompare.enableItemCompare")
task("自动对比 不按shift对比","ItemCompare.alwaysCompare")
task("地图按钮 小地图按钮 小地图缩放按钮","Map.showZoom Map.scaleZoom Collector.enabled")
task("小地图追踪 切换追踪","Map.trackCycle")
task("小地图标点 标点追踪 导航标记 小地图导航","Map.trackWaypoint")
task("队友信号 小地图信号 地图标记提示 ping","Map.showPing")
task("地名位置 信息栏位置 小地图信息栏 上下切换","Map.headerBelow")
task("自动切换声望 声望追踪","Xprep.autoTrack")
task("微型菜单大小 菜单栏大小","Micro.microScale")
task("帧率 延迟 fps","Micro.smallFPS")
task("聊天气泡","SuperWoW.chatBubbles")
task("法术链接 发送技能","SuperWoW.spellLink")
task("游戏后台声音 后台声音","SuperWoW.backgroundsound")
task("视野 视角范围 fov","SuperWoW.fov Ui.cameraDistanceFactor")
task("宏长度 宏字数","SuperWoW.macroExtend")
task("鼠标指向 鼠标指向施法","SuperWoW.mouseoverCast")
task("团框字体 团队名字大小","Raid.nameSize")
task("团框光环 团队增益","Raid.tracking Raid.trackSize Raid.buffs Raid.buffLayout")
task("完整优先 姓名优先 增益排布","Raid.buffLayout")
task("团队样式 巨龙10.1 小队网格 职业色 减益","Raid.dragon Raid.greenHealth Raid.debuffs")
task("团框蓝条 团队法力条","Raid.hidePower Raid.powerSize Raid.powerSide")
task("团框距离 超出距离变暗","Raid.rangeAlpha")
task("快捷键大小 按键字号","Bars.hotkeyScale")
task("宏名字 宏名称","Bars.macroShow Bars.macroScale")
task("自动下马 自动下坐骑","Assist.autoDismount")
task("技能升级 自动升级技能 自动替换技能 自动更新技能等级","Assist.autoLearnReplace")
task("已学配方 配方染色 已学图纸","Assist.uiMarkKnown")
task("自动开包 自动打开背包","Assist.autoBag")
task("目标箭头","Assist.uiTargetArrow Assist.targetArrowStyle")
task("技能施法追踪","SuperWoW.castTracking")
task("插件错误记录 错误日志","Errors.bugOnlyDFUI Errors.bugAutoToast")

local verbs={"关闭","关掉","开启","打开","调整","修改","改","设置","显示","隐藏"}
local function taskOrder(query)
    if tasks[query] then return tasks[query] end
    for _,verb in ipairs(verbs) do
        if string.find(query,verb,1,true)==1 then
            return tasks[string.sub(query,string.len(verb)+1)]
        end
    end
end

-- Display translated quick searches while preserving task aliases and ranking.
local topicAliases={}
for _,key in ipairs({"血条大小","姓名板","光环","拾取","卖灰","装备对比","低血量","宏命令","目标施法条","冷却数字","连击点","重要增益条","诊断","接管","插件接管","冲突","插件冲突"}) do
    topicAliases[string.lower(L(key))]=key
end
local function topicQuery(query)
    return topicAliases[string.lower(query or "")] or query
end
local function ownershipQuery(word)
    return word=="冲突" or word=="插件冲突" or word=="接管" or word=="插件接管"
end

local mainSwitch={TargetCast="showBar",ItemCompare="enableItemCompare",MacroTools="commands",
    Cooldowns="showText"}
-- Global controls have no individual persistent settings records. Like the
-- editor shortcuts they appear only on a named, unfiltered search.
local skillLink={id="open.skillAlerts",action="skillAlerts",topic="快捷操作",path="动作条"}
local function skillResult(query)
    local alerts=DFUI.SkillAlerts
    if not (alerts and alerts.L and alerts.Options) then return end
    local t=alerts.L
    if query=="dfalerts" or query=="/dfalerts" or query=="技能提醒" or query=="冷却管理器"
        or query=="冷却设置" or query=="高级冷却设置" or query==compactLabel(t.title)
        or query==compactLabel(t.manager) or query==compactLabel(t.settings) or query==compactLabel(t.advanced) then
        skillLink.title=t.title.." · "..t.manager
        return skillLink
    end
end
local appearanceLinks={}
local function appearanceResult(workspace,query)
    local page=DFUI.gui.GlobalLook
    if not (workspace and workspace.v2 and page and workspace.objects[page.name]) then return end
    local function matches(title)
        return query==compactLabel(title) or query==compactLabel(L(title))
    end
    -- Results(true) retains keyboard selection by record identity on reflow.
    if matches(page.name) or matches("全局外观") then
        if not appearanceLinks[page] then
            appearanceLinks[page]={id="open.appearance",action="appearance",title=page.name}
        end
        return appearanceLinks[page]
    end
    for _,group in ipairs(page.groups) do
        if matches(group.title) or group.key and matches("GUI-Dragonflight."..group.key) then
            if not appearanceLinks[group] then
                appearanceLinks[group]={id="open.appearance."..group.kind,action="appearance",title=group.title,group=group}
            end
            return appearanceLinks[group]
        end
    end
end
-- Search-only destinations stay out of the home shortcut grid and saved settings.
local setupLink={id="open.setup",action="setup"}
local undoLink={id="open.recent",action="recent"}
local scaleLink={id="open.uiScale",action="uiScale"}
local partyLink={id="open.partyGrid",action="partyGrid",title="小队框体（团队样式）"}
local function partyGridActive()
    return DFUI:GetTempDB("Raid","enabled") and not DFUI:GetTempDB("Raid","collapsed")
        and DFUI.Tweaks:LiveOption(51)
end
-- Commands are destinations, never synthetic entries in the settings database.
local commands={
    {action="library",title="我的预设",step="library",words="预设 保存预设 saved"},
    {action="import",title="导入配置",step="import",words="导入 导入预设 导入设置 import"},
    {action="export",title="导出配置",step="export",words="分享配置 导出 export"},
    {action="restore",title="恢复配置",step="restore",words="恢复设置 恢复默认 restore"},
    {action="compat",title="兼容检查",step="compat"},
    {action="reload",title="重载界面"},
    {action="favorites",title="我的收藏",page="我的收藏",words="收藏 favorites"},
    {action="profiles",title="档案与预设",page="档案",words="档案 账号档案 预设管理 profiles"},
    {action="directory",title="设置目录",words="目录 全部分类 directory"},
    {action="history",title="最近修改",words="修改历史 最近更改 recent"},
    {action="changed",title="仅显示已更改项",words="已更改项 查看已改"},
}
for _,r in ipairs(commands) do
    r.id,r.commandTitle="open."..r.action,r.title
end
local function named(query,key)
    return query==key or query==compactLabel(DFUI.Presets.L(key))
end
-- Build once per client locale. A translated alias can also be an ordinary
-- setting substring (for example Import and Important).
local commandByName
local function commandIndex()
    if commandByName then return commandByName end
    commandByName={}
    local function add(title,r)
        commandByName[title]=r
        commandByName[compactLabel(DFUI.Presets.L(title))]=r
    end
    for _,r in ipairs(commands) do
        for word in string.gfind(r.words or "","%S+") do add(word,r) end
    end
    for _,r in ipairs(commands) do add(r.title,r) end
    return commandByName
end
local function navigationResult(w,query)
    if not (w and w.v2) then return end
    local k=DFUI.Presets
    if k and k.Open and (named(query,"安装向导") or query=="向导" or query=="初始化" or query=="setup") then
        setupLink.title=k.L("安装向导")
        return setupLink
    end
    if k and (query=="撤销" or query==compactLabel(k.L("撤销"))) then
        undoLink.title=k.L("最近修改").." · "..k.L("撤销")
        return undoLink
    end
    local command=commandIndex()[query]
    if command then return command end
    local scale=UI_SCALE or "界面缩放"
    if query=="界面缩放" or query==compactLabel(scale) then
        scaleLink.title=L("系统").." · "..scale
        return scaleLink
    end
end
function S:Find(query)
    self:PrepareFilter()
    query=topicQuery(query)
    local words,found={},{}
    for word in string.gfind(string.lower(query or ""),"%S+") do table.insert(words,word) end
    local phrase=table.concat(words," ")
    local compact=table.concat(words,"")
    local joined=spoken(compact)
    local order=taskOrder(compact) or (joined~=compact and taskOrder(joined))
    local unfiltered=compact~="" and not self.changed and not self.recent and not self.pendingOnly
    local w=self.base.workspace
    local destination=compact~="" and navigationResult(w,compact)
    -- An instruction to undo must not find descriptions such as "无法撤销".
    if destination==undoLink then return unfiltered and {undoLink} or {} end
    if w and w.v2 and compact~="" then
        if named(compact,"字体大小") then order={["GUI-Dragonflight.guiFontScale"]=1} end
        for id,title in pairs(self.homeTitles) do
            if named(compact,title) then order={[id]=1} break end
        end
    end
    local prefix=string.find(phrase,"^[%a%d_%-]+%.$")
    local priority
    if order and order["Nameplates.castbar"] and DFUI.Plates.active then
        priority="full.nameplates.showcastbar"
    elseif order==tasks["怪物读条太小"] then
        -- Without the HUD editor the target switch only changes visibility.
        local height=self.entries["full.nameplates.heightcast"]
        if not (w and w.HUDTarget and w:HUDTarget("TargetCast.showBar")) then
            order={["full.nameplates.heightcast"]=1}
        elseif not height or not self:CanEditPlate(height) then
            priority="TargetCast.showBar"
        end
    elseif order==tasks["队友血条太小"] then
        local raid=GetNumRaidMembers and GetNumRaidMembers()>0
        local grid=partyGridActive()
        if raid or grid then order=tasks["团队框体大小"] end
        if not raid and grid and DFUIPartyGrid and w and w.hudTargets
            and DFUI.Interaction and DFUI.Interaction.OpenAt then
            destination=partyLink
        end
    end
    for _,r in pairs(self.entries) do
        self:Describe(r)
        local match=true
        -- The full editor is inaccessible under external ownership. List its parent once.
        local conflict=words[1] and r.m~="full" and self:Conflict(r)
        for _,word in ipairs(words) do
            if ownershipQuery(topicAliases[word] or word) then
                if not conflict then match=false break end
            elseif not string.find(r.search,word,1,true) and not (conflict and string.find(string.lower(conflict),word,1,true)) then
                match=false break
            end
        end
        local position=order and order[r.id] or r.comboOrder and r.comboOrder[compact]
        local combined=joined~="" and string.find(r.joined,joined,1,true)
        if prefix then match,position,combined=string.find(string.lower(r.id),phrase,1,true)==1,nil,nil end
        if (match or position or combined) and self:Include(r) then
            r.taskPosition=position and (r.id==priority and 0 or position) or nil
            r.rank=0
            if phrase~="" then
                if r.lower==phrase or r.lower==compact or string.lower(r.id)==phrase then r.rank=0
                elseif string.find(r.lower,phrase,1,true) then r.rank=1
                elseif combined then r.rank=2
                else
                    r.rank=2
                    for _,word in ipairs(words) do
                        if not string.find(r.visibleSearch,word,1,true) then r.rank=3 break end
                    end
                end
            end
            table.insert(found,r)
        end
    end
    -- Prefer the daily control on a named search. Keep management, key and change queries intact.
    if unfiltered and not prefix then
        local daily={}
        for _,r in ipairs(found) do
            if r.k and mainSwitch[r.m]==r.k and (r.taskPosition or r.lower==phrase) then daily[r.m]=true end
        end
        for i=table.getn(found),1,-1 do
            local r=found[i]
            if r.k=="enabled" and daily[r.m] and string.lower(r.id)~=phrase then table.remove(found,i) end
        end
    end
    table.sort(found,function(a,b)
        if self.recent and a.order~=b.order then return a.order<b.order end
        if a.taskPosition~=b.taskPosition then
            if not a.taskPosition then return false end
            if not b.taskPosition then return true end
            return a.taskPosition<b.taskPosition
        end
        if a.rank~=b.rank then return a.rank<b.rank end
        if a.path~=b.path then return a.path<b.path end
        -- Use the original page order within a section, even after folding the preview.
        if (a.listOrder or 0)~=(b.listOrder or 0) then return (a.listOrder or 0)<(b.listOrder or 0) end
        return a.id<b.id
    end)
    if unfiltered then
        destination=destination or skillResult(compact) or appearanceResult(w,compact)
        if destination then table.insert(found,1,destination) end
        local native=w and w.v2 and named(compact,"按键绑定")
        local quick=w and w.v2 and named(compact,"快捷绑定")
        for i=table.getn(interactions),1,-1 do
            local r=interactions[i]
            if named(compact,r.title) or r.commandTitle and named(compact,r.commandTitle)
                or native and (r.action=="native" or r.action=="binding")
                or string.find(r.keywords," "..compact.." ",1,true) then
                r.topic="快捷操作"
                local second=native and not quick and r.action=="binding"
                table.insert(found,second and 2 or 1,r)
            end
        end
    end
    return found
end

-- 紧凑模式不绘制巨龙样式和光环，这些设置没有效果。
local compactOff={dragon=true,greenHealth=true,debuffs=true,tracking=true,trackSize=true}
-- 玩家和小队框体光环的排列、计时设置，不含显隐开关。
local auraLayout={ShowBuffTimer=true,ShowDebuffTimer=true,ShowSpiral=true,AuraSize=true,AuraSpacing=true,
    AurasPerRow=true,GrowRight=true,TimerFontSize=true,TimerStyle=true,AuraX=true,AuraY=true}
local function auraReason(k)
    local _,_,unit,key=string.find(k,"^(p%l+)(%u.*)$")
    if not auraLayout[key or ""] then return end
    if unit=="party" then
        -- 巨龙小队头像未启用时，运行中直接使用增强布局，这些设置仍然有效。
        if DFUI.PartyArt and DFUI.PartyArt.active and not DFUI:GetTempDB("Auras","partyEnhanced") then
            return L("请先开启").."「"..S:Title(S.entries["Auras.partyEnhanced"]).."」","Auras.partyEnhanced"
        end
    elseif unit=="player" and not DFUI:GetTempDB("Auras","playerBuffs") and not DFUI:GetTempDB("Auras","playerDebuffs") then
        return "玩家框体光环已关闭。右上角增益请在「独立增益栏」中设置","Auras.playerBuffs"
    end
end

-- 小队由团队框体显示、原小队框隐藏时，原小队框的设置没有可见效果。
local partyKeys={partyFrameScale=true,noPartyPercent=true,miniPartyTextMaxShow=true}
local function raidShowsParty()
    return partyGridActive() and DFUI.Tweaks:LiveOption(59)
end

-- Only these modes make editing the underlying field meaningless.
-- 第二个返回值是需要先修改的设置。返回 false 表示没有可跳转的设置。
function S:ModeReason(m,k)
    if m=="Auras" then
        local reason,link=auraReason(k)
        if reason then return reason,link end
    elseif m=="Raid" then
        if compactOff[k] and DFUI:GetTempDB("Raid","compact") and self:PartyLayout("compact")~=false then
            return "紧凑模式下不生效","Raid.compact"
        elseif k=="rangeAlpha" and not SUPERWOW_VERSION then return "需要 SuperWoW",false
        elseif k=="dispel" and not DFUI.Raid.dispelKinds[1] then return "你的职业没有驱散法术",false
        elseif (k=="buffs" or k=="buffLayout") and not DFUI.Raid.buffIcons[1] then
            return "没有为你的职业预设增益",false
        end
    end
    if m=="Auras" and string.find(k,"^watch") then
        if DFUI:GetTempDB("Auras","buffBarMode")~="Buff Bar" then return "请先选择「独立增益栏」","Auras.buffBarMode" end
        if not DFUI:GetTempDB("Auras","buffBarShowBuffs") then return "请先开启显示增益","Auras.buffBarShowBuffs" end
    end
    if m=="Auras" and k~="buffBarMode" and string.find(k,"^buffBar")
        and DFUI:GetTempDB("Auras","buffBarMode")~="Buff Bar" then
        return "请先选择「独立增益栏」"
    elseif m=="Mini" and partyKeys[k] and raidShowsParty() then
        return "小队正在使用团队框体，请在「团队」中调整"
    elseif m=="Mini" and k=="miniPartyTextMaxShow" and not DFUI:GetTempDB("Mini","noPartyPercent") then
        return "请先勾选「隐藏队伍成员的生命值百分比」"
    elseif (m=="Player" or m=="Target") and (k=="textColoringHealth" or k=="textColoringResource")
        and DFUI.Tweaks:On(22)=="生命渐变与资源色" then
        return "请在「职业与资源颜色」中调整状态文字配色"
    elseif m=="Bars" and k=="mainBarBG" and math.floor(DFUI:GetTempDB("Bars","mainBarGrid")+.5)~=1 then
        return "只有 1×12 按钮布局会显示长条底板"
    elseif m=="Chat" and k=="copyButton" then
        -- 复制按钮只画在巨龙风格的左侧栏里。
        if not DFUI:GetTempDB("Chat","dockStyle") then return "请先开启「巨龙风格聊天窗口」"
        elseif not DFUI:GetTempDB("Chat","showButtons") then return "请先开启「显示聊天按钮」"
        elseif DFUI:GetTempDB("Chat","blizzardButtons") then return "请先取消勾选「使用暴雪原版聊天按钮」" end
    elseif m=="Raid" and k=="groupSortBy" and DFUI:GetTempDB("Raid","combineGroups") then
        return "关闭「合并小队」后可调整组内排序"
    elseif m=="Raid" and k=="headers" and DFUI:GetTempDB("Raid","combineGroups") then
        return "合并小队时隐藏标题，分开后恢复原设置"
    elseif m=="Raid" and (k=="height" or k=="rows") and DFUI:GetTempDB("Raid","compact") then
        return "紧凑模式下无法调整高度和行数"
    elseif m=="Raid" and (k=="powerSize" or k=="powerSide" or k=="hidePower") then
        if DFUI:GetTempDB("Raid","compact") then return "紧凑模式下不显示资源条" end
        if k~="hidePower" and DFUI:GetTempDB("Raid","hidePower") then return "请先取消勾选「隐藏资源条」" end
    elseif m=="Bags" and k=="bagAlpha" and DFUI:GetTempDB("Bags","hoverShow") then
        return "仅悬停显示时，按钮固定为不透明"
    elseif m=="Bags" and (k=="mergeBank" or k=="markNew" or k=="poisonClick") and DFUI:GetTempDB("Bags","inventoryMode")=="独立" then
        return "背包布局为「独立」时不生效"
    elseif m=="Bags" and k=="mergeBank" and not DFUI:GetTempDB("Bank","enabled") then
        return "需启用「银行」模块"
    elseif m=="Items" and k=="stockDetails" and not DFUI:GetTempDB("Bags","rememberStock") then
        return L("请先开启").."「"..S:Title(S.entries["Bags.rememberStock"]).."」"
    end
end

S.reasonText={
    reload="重载后生效",
}
-- Keep the module checkbox in management. The everyday control links back
-- when the module is off or has a pending reload, even if it has a widget.
local function moduleState(r)
    if mainSwitch[r.m]~=r.k then return end
    local id=r.m..".enabled"
    local w=S.base and S.base.workspace
    local enabled=DFUI:GetTempDB(r.m,"enabled")
    if w and w.pending and w.pending[id] then
        return enabled and "重载后启用 DFUI" or "重载后停用 DFUI"
    elseif not enabled then return "请先启用该模块并重载界面" end
end
local function hostileHidden(r)
    return r.id=="Ui.showPlates" and DFUI.Plates.active and DFUI.Plates.active.config.showHostile=="hide"
end
-- 草稿中的上级开关立即影响同页子项。
function S:PlateParent(r)
    local D,P=DFUI.PlateSettings,DFUI.Plates
    if not P.active then return end
    local w=self.base and self.base.workspace
    local c=w and w.draft and P:SceneBound(w.draft) and w.draft.config or P.active.config
    local key=D:Parent(r.field.def.key,c,DFUI:GetTempDB("Nameplates","classColor"))
    if not key then return nil,c end
    if key=="classColor" then return self.entries["Nameplates.classColor"],c end
    for _,field in ipairs(P.fields) do
        if field.def.key==key then return field.record,c end
    end
end
-- 自带控件的页面不经过普通依赖刷新，由工作区按此结果置灰。
function S:Blocked(r)
    if r.swLock then return true end
    if r.extension then return r.lock~=nil end
    if r.field then
        if not self:CanEditPlate(r) then return false end
        local parent,c=self:PlateParent(r)
        return parent~=nil or (r.field.def.key=="hiDPI" and c.plateLayout=="dragonflight")
    end
    return r.tab==17 and not DFUI:GetTempDB("Assist","enabled")
end
local pinnedLoot="已在编辑模式固定位置，重新勾选可恢复跟随"
function S:LocalReason(r)
    if r.swLock then return r.swLock end
    if r.extension then return r.lock end
    local mode=self:ModeReason(r.m,r.k)
    if mode then return mode end
    local state=moduleState(r)
    if state then return state end
    if hostileHidden(r) then return "敌对姓名板已设为隐藏" end
    if r.m=="full" then
        if not self:CanEditPlate(r) then return "请启用完整模式，关闭其他插件的姓名板功能并重载界面" end
        local d=r.field.def
        if DFUI.PlateSettings:RequiresEnhanced(d) and not SUPERWOW_VERSION then return "需要 SuperWoW" end
        if d.mod=="Cooldowns" and not DFUI.Plates.active.config.useSharedTimers then return "请先开启冷却样式共享" end
        local parent,c=self:PlateParent(r)
        if d.key=="hiDPI" and c and c.plateLayout=="dragonflight" then return "仅在「原有布局」下生效" end
        if parent then return L("请先开启").."「"..self:Title(parent).."」" end
        if d.key=="debuffBlacklist" and c.debuffFilter~="blacklist" then return "筛选模式选「黑名单」时生效" end
        if d.key=="debuffWhitelist" and c.debuffFilter~="whitelist" then return "筛选模式选「白名单」时生效" end
        if d.key=="showHostile" and c.showHostile~="hide" and DFUI:GetTempDB("Ui","enabled") and DFUI:GetTempDB("Ui","showPlates") then
            return "已开启「仅在战斗中显示敌对姓名板」，脱战时隐藏"
        end
        return "角色独立设置"
    elseif r.tab==6 and not SUPERWOW_VERSION then return "未检测到 SuperWoW"
    elseif r.tab==4 then return self.reasonText.reload
    elseif not r.widget and not r.pendingKind then
        if self.entries[r.m..".enabled"] then return "请先启用该模块并重载界面" end
        return "面板尚未就绪"
    elseif r.tab==17 and self:Blocked(r) then return "请先启用该模块并重载界面"
    elseif r.tab==17 and r.k~="masterOn" and not DFUI:GetTempDB("Assist","masterOn") then
        return "辅助功能总开关已关闭"
    elseif r.id=="Assist.linkItemEnUS" and not (LibStub and LibStub("LibItem-enUS-1.0",true)) then
        return "英文物品库（!Libs）未加载，该功能不可用。"
    elseif r.id=="Bags.inventoryScale" and DFUI:GetTempDB("Bags","inventoryMode")=="独立" then
        return "背包布局为「独立」时，只缩放背包与银行的记录窗口"
    elseif r.id=="Loot.mousecursor" and DFUI:GetTempDB("Loot","mousecursor") and DFUI_FRAMEPOS and DFUI_FRAMEPOS["DFUILootFrame"] then
        return pinnedLoot
    elseif r.id=="Nameplates.castbar" and DFUI.Plates.active then
        return "请在「完整姓名板」中设置施法条"
    elseif r.id=="Errors.bugAutoToast" and DFUI:GetTempDB("Errors","enabled") and DFUI:GetTempDB("Errors","hideErrors") then
        return "已关闭 DFUI 错误提示"
    elseif r.id=="Shield.shieldShowText" and not DFUI:GetTempDB("Player","textShow") then
        return "请先开启玩家数值"
    elseif r.m=="Loot" and self.lootChoices[r.k] then
        return (self:LootStatus(r.k))
    end
    local parent=self:RequiredSetting(r)
    if parent then return L("请先开启").."「"..self:Title(parent).."」" end
end

-- Link to the first switch the player can actually enable. A nested setting
-- can have several disabled ancestors, including one in a different group.
function S:RequiredSetting(r)
    local parent=r.dep
    local first
    for i=1,12 do
        if not parent then break end
        local row=self.entries[r.m.."."..parent]
        if not row then break end
        if not DFUI:ControlValue(r.m,parent) then first=row end
        parent=row.dep
    end
    return first
end

function S:Reason(r)
    local conflict,detail=self:Conflict(r)
    if not conflict then return self:LocalReason(r) end
    if r.m~="full" and r.tab~=4 and r.id~="Nameplates.castbar" then
        local reason=self:LocalReason(r)
        if reason then conflict=conflict.." · "..L(reason) end
    end
    return conflict,warning,detail
end

function S:Prerequisite(r)
    if moduleState(r) then return r.m..".enabled" end
    if hostileHidden(r) then return "full.nameplates.showhostile" end
    local _,link=self:ModeReason(r.m,r.k)
    if link~=nil then return link or nil end
    if r.m=="Auras" and self:ModeReason(r.m,r.k) then return "Auras.buffBarMode"
    elseif r.m=="Mini" and partyKeys[r.k] and self:ModeReason(r.m,r.k) then
        return raidShowsParty() and "Raid.partyMode" or "Mini.noPartyPercent"
    elseif r.id=="Chat.copyButton" and self:ModeReason(r.m,r.k) then
        for _,k in ipairs({"dockStyle","showButtons"}) do if not DFUI:GetTempDB("Chat",k) then return "Chat."..k end end
        return "Chat.blizzardButtons"
    elseif r.field then
        if r.field.def.mod=="Cooldowns" and DFUI.Plates.active and not DFUI.Plates.active.config.useSharedTimers then return "full.dfui.useSharedTimers" end
        local parent,c=S:PlateParent(r)
        if r.field.def.key=="hiDPI" and c and c.plateLayout=="dragonflight" then return "full.dfui.plateLayout" end
        return parent and parent.id
    elseif r.tab==17 and S:Blocked(r) then return "Assist.enabled"
    elseif r.id=="Bags.bagAlpha" and S:ModeReason(r.m,r.k) then return "Bags.hoverShow"
    elseif r.id=="Items.stockDetails" and S:ModeReason(r.m,r.k) then return "Bags.rememberStock"
    elseif (r.id=="Bags.mergeBank" or r.id=="Bags.markNew" or r.id=="Bags.poisonClick") and S:ModeReason(r.m,r.k) then
        return DFUI:GetTempDB("Bags","inventoryMode")=="独立" and "Bags.inventoryMode" or "Bank.enabled"
    elseif r.tab~=4 and S.entries[r.m..".enabled"] and not r.widget and not r.pendingKind then return r.m..".enabled"
    elseif r.tab==17 and r.k~="masterOn" and not DFUI:GetTempDB("Assist","masterOn") then return "Assist.masterOn"
    elseif (r.m=="Player" or r.m=="Target") and (r.k=="textColoringHealth" or r.k=="textColoringResource")
        and DFUI.Tweaks:On(22)=="生命渐变与资源色" then return "Colors.statusTextMode"
    elseif r.id=="Shield.shieldShowText" and not DFUI:GetTempDB("Player","textShow") then return "Player.textShow"
    elseif r.m=="Loot" and self.lootChoices[r.k] then
        local _,link=self:LootStatus(r.k)
        return link
    elseif r.id=="Nameplates.castbar" and DFUI.Plates.active then return "full.nameplates.showcastbar"
    elseif r.id=="Errors.bugAutoToast" and S:Reason(r) then return "Errors.hideErrors"
    elseif r.id=="Bars.mainBarBG" and S:ModeReason(r.m,r.k) then return "Bars.mainBarGrid"
    elseif r.m=="Raid" and S:ModeReason(r.m,r.k) then
        if r.k=="headers" or r.k=="groupSortBy" then return "Raid.combineGroups" end
        return DFUI:GetTempDB("Raid","compact") and "Raid.compact" or "Raid.hidePower"
    end
    local parent=self:RequiredSetting(r)
    return parent and parent.id
end

-- Display policy only. Keep the source notes intact for help, search and migration.
local modes,brief={},{}
S.hintModes=modes
local function classify(mode,ids)
    for id in string.gfind(ids,"%S+") do modes[id]=mode end
end
classify("hover",[[
Bars.highlightColor Bars.mainBarBG Xprep.showRepText Xprep.xprepColor Micro.smallFPS Cooldowns.fontSize
Xprep.showXpBar Bars.pagingSwap Bars.pagingX Bars.gryphoonX RangeIndicator.indicatorDark Cast.showIcon
WorldMap.coordinates Map.headerBelow Map.mapTime Map.timeFormat12h Map.mapAlpha Map.mapSize Map.showPing
Map.trackCycle Map.trackWaypoint Collector.collectDarkMode Chat.fadeChat Meter.enabled Raid.debuffs
Raid.dragon Mini.miniTextShow Auras.partyBuffs Auras.partyEnhanced Raid.combineGroups Raid.groupSortBy
Raid.nameSize Shield.shieldTrackWards Shield.shieldUncertainMark Shield.shieldShowText Shield.shieldGlow
Shield.shieldShowBar Shield.shieldTint HealPredict.predictOverheal HealPredict.showParty Raid.buffLayout
Raid.buffs Auras.buffBarFrameSpacing Auras.buffBarSortOrder Player.classPortrait Loot.extend_quality
Loot.fade_time Loot.hold_time Loot.no_animation Loot.autoloot Items.bagRightClick
Character.showItemLevel ItemCompare.alwaysCompare ItemCompare.enableItemCompare ItemCompare.showDelta
Tooltip.toolTipMouse Errors.bugAutoToast Assist.safeElite Assist.safeZone Assist.autoStand
Assist.uiAttackBar Assist.uiCombatAlert Assist.uiQuickMark Assist.uiTargetArrow Assist.uiMarkKnown
Assist.autoBag Assist.autoUnlock GUI-Dragonflight.homeTimeColor
]])
classify("group",[[
Bars.multiBarOneShow Bars.multiBarTwoShow Bars.multiBarThreeShow Bars.multiBarFourShow Bars.barsColor
Bars.barsDarkMode Cast.castColor Cast.castDarkMode Map.mapColor
Map.mapDarkMode Chat.chatTimestamps Chat.chatURLColor Chat.chatAbbreviate Colors.colorEnergy
Colors.colorFocus Colors.colorMana Colors.colorRage HealPredict.showFocus HealPredict.showTarget
Player.healthSize Player.manaSize Target.healthSize Target.manaSize Target.noPercent Target.textMaxShow
Mini.miniTotTextMaxShow Mini.noTotPercent Tooltip.toolTipX Tooltip.toolTipY
]])
classify("conditional",[[
Bars.multiBarOneAlpha Bars.multiBarOneGrid Bars.multiBarOneScale Bars.multiBarOneSpacing
Bars.multiBarTwoAlpha Bars.multiBarTwoGrid Bars.multiBarTwoScale Bars.multiBarTwoSpacing
Bars.multiBarThreeAlpha Bars.multiBarThreeGrid Bars.multiBarThreeScale Bars.multiBarThreeSpacing
Nameplates.castbar full.dfui.nameOnlyThrough full.appearance.cd.blizzard
full.appearance.cd.font_size_blizz full.appearance.cd.font_size_foreign full.appearance.cd.foreign
full.appearance.cd.hideanim full.appearance.cd.threshold full.nameplates.debuffs.blacklist
full.nameplates.debuffs.whitelist full.dfui.attackMarker full.dfui.controlMarker full.nameplates.barcombatstate
full.nameplates.ccombatcasting full.nameplates.ccombatnothreat full.nameplates.ccombatstun
full.nameplates.ccombatthreat full.nameplates.combatcasting full.nameplates.combatnothreat
full.nameplates.combatstun full.nameplates.combatthreat full.nameplates.outcombatstate
full.global.libhealth full.global.libhealth_dmg full.global.libhealth_hit full.nameplates.hptextformat
full.nameplates.hptextpos full.unitframes.abbrevnum full.nameplates.highlightcolor
full.nameplates.targetzoomval Chat.timestampBrackets Chat.timestampFormat Chat.chatTimestampColor
SuperWoW.clickthrough SuperWoW.lootSparkle SuperWoW.backgroundsound SuperWoW.uncapSounds
SuperWoW.castTracking SuperWoW.chatBubbles SuperWoW.enchantLink SuperWoW.guidCombatText
SuperWoW.macroExtend SuperWoW.mouseoverCast SuperWoW.spellLink SuperWoW.fov
SuperWoW.selectionCircleStyle Raid.trackSize Raid.pets Raid.sortBy Raid.rangeAlpha Auras.playerAuraSize
Auras.playerAuraSpacing Auras.playerAuraX Auras.playerAuraY Auras.playerAurasPerRow
Auras.playerGrowRight Auras.playerShowBuffTimer Auras.playerShowDebuffTimer Auras.playerShowSpiral
Auras.playerTimerFontSize Auras.playerTimerStyle Assist.targetArrowStyle Assist.linkItemEnUS
Assist.rollBlue Assist.rollEpic Assist.rollGray Assist.rollGreen Ui.darkTint
]])
classify("status",[[
Cooldowns.minDuration WorldMap.windowed Chat.blizzardButtons Chat.showButtons Auras.partyShowBuffTimer
Auras.partyShowDebuffTimer Shield.shieldTalentFix HealPredict.predictAlpha HealPredict.predictColor
Raid.dispel Auras.buffBarMode Player.frameScale Target.frameScale Auras.targetShowBuffTimer
Mini.noPartyPercent Assist.guildSimMode Assist.safeBreath Assist.safeHealth Assist.autoAttack
Assist.autoDismount Assist.autoStance Assist.uiMobInfo Assist.autoLearnReplace Assist.autoQuestAccept
Assist.autoQuestTurnin Assist.linkPfQuest Ui.turtleAdjustments Errors.hideErrors
]])
classify("warning",[[
Chat.history Raid.clickOnDown Raid.tracking Shield.shieldAutoCalibrate Shield.shieldSuppressCutout
Loot.autopickup_bop Bags.rememberStock Assist.guildCombatAlert Assist.autoRelease Assist.autoRepair
Assist.autoSell Assist.masterOn Assist.autoRoll
]])
brief["Cooldowns.minDuration"]="≤ 1.5 秒始终不显示"
brief["WorldMap.windowed"]="切换需重载"
brief["Chat.blizzardButtons"]="隐藏巨龙侧栏、滚动条和复制按钮"
brief["Chat.showButtons"]="关闭会隐藏侧栏和滚动条"
brief["Raid.clickOnDown"]="按下即生效，移开无法撤销"
brief["Raid.tracking"]="填写规则会停用巨龙样式及其减益图标"
brief["Auras.partyShowBuffTimer"]="需 SuperWoW"
brief["Auras.partyShowDebuffTimer"]="需 SuperWoW"
brief["Shield.shieldAutoCalibrate"]="关闭会清除校准记录"
brief["Shield.shieldTalentFix"]="关闭后保留旧校准值"
brief["HealPredict.predictAlpha"]="同时影响团框"
brief["HealPredict.predictColor"]="同时影响团框"
brief["Raid.dispel"]="仅本职业可驱散类型"
brief["Auras.buffBarMode"]="切换需重载"
brief["Player.frameScale"]="同时缩放宠物"
brief["Target.frameScale"]="同时缩放目标的目标"
brief["Auras.targetShowBuffTimer"]="需 SuperWoW"
brief["Mini.noPartyPercent"]="取消后只显示百分比"
brief["Bags.rememberStock"]="关闭会清除本角色的库存记录"
brief["Assist.guildSimMode"]="仅自己可见"
brief["Assist.autoAttack"]="双方均在战斗中"
brief["Assist.autoDismount"]="也会解除形态"
brief["Assist.autoStance"]="自动尝试切换一次"
brief["Assist.autoQuestAccept"]="Alt 暂停"
brief["Assist.autoQuestTurnin"]="Alt 暂停 · 奖励自选"
brief["Assist.linkPfQuest"]="需 pfQuest"

function S:RowHint(r,why,pending)
    local w=self.base and self.base.workspace
    if w and w.failed and w.failed[r.id] then return L("应用失败，请重载重试") end
    local mode=modes[r.id]
    local hint=""
    local passing=not why and r.m=="Assist" and string.find(r.k,"^roll") and self:Values(r)==0
    if r.id=="Loot.autoloot" and why=="按住 Shift 可快速拾取" then why=nil end
    if why=="玩家框体光环已关闭。右上角增益请在「独立增益栏」中设置" then why="玩家框体光环已关闭" end
    if why=="英文物品库（!Libs）未加载，该功能不可用。" then why="缺少 !Libs" end
    if passing then
        hint=L("选「放弃」会自动放弃物品")
    elseif mode=="warning" or mode=="status" then
        if r.id=="Assist.masterOn" then
            if not DFUI:GetTempDB("Assist","masterOn") then hint=L("已暂停") end
        elseif r.id=="Loot.autopickup_bop" then
            -- LootStatus reports effective overrides, including paused automation.
            if not self:LootStatus(r.k) then hint=self:ValueText(r) end
        else
            local label=brief[r.id] or r.status or ""
            if not pending or (label~="需重载" and label~="切换需重载") then hint=L(label) end
        end
    end
    local function append(value)
        if value and value~="" and value~=hint then
            hint=hint=="" and value or hint.." · "..value
        end
    end
    if why and why~="角色独立设置" and not (r.tab==4 and why==self.reasonText.reload) then append(L(why)) end
    if r.id=="Bars.showGryphoon" and DFUI.Presets:State().plainBar then append(L("紧凑布局已隐藏装饰")) end
    if pending then append(L(self.reasonText.reload)) end
    return hint,passing
end

-- Compare the profile's quick picks with the character's enabled personal
-- rules only when help is opened. Never change either list or its timers.
local function watchOverlap()
    local db,alerts=DFUI.tempDB.Auras,DFUI.SkillAlerts
    if not db or not db.watchBars or not db.buffBarShowBuffs or db.buffBarMode~="Buff Bar"
        or type(db.watchNames)~="string" or not alerts or not alerts.db or not alerts.db.enabled then return end
    local overlap={}
    for name in string.gfind(db.watchNames,"[^|]+") do
        for _,item in ipairs(alerts.items) do
            if item.kind=="buff" and item.name==name and not item.hidden and not item.team
                and (not item.gear or alerts.states[item] and alerts.states[item].worn) then
                table.insert(overlap,name)
                break
            end
        end
        if table.getn(overlap)==3 then break end
    end
    if overlap[1] then return L("技能提醒也在追踪").."  "..table.concat(overlap," / ").."  /dfalerts" end
end

local function settingBody(r,search)
    local lines={}
    if search and r.path then table.insert(lines,"|cffffd46b"..DFUI.LPath(r.path).."|r") end
    if not r.action then
        local reason,_,detail=S:Reason(r)
        if reason and reason~="角色独立设置" then table.insert(lines,"|cffff9933"..DFUI.L(reason).."|r") end
        if detail then table.insert(lines,DFUI.L(detail)) end
    end
    if r.id=="Meter.enabled" then
        table.insert(lines,L("隐藏统计窗仍会记录战斗。关闭统计模块可停止记录。"))
        table.insert(lines,"/dfmeter")
    elseif r.id=="Auras.watchBars" then
        local overlap=watchOverlap()
        if overlap then table.insert(lines,overlap) end
    elseif r.id=="ComboPoints.enabled" or r.id=="full.nameplates.cpdisplay" then
        table.insert(lines,L("独立连击点、姓名板和职业提示分别显示。"))
    elseif r.id=="Ui.lowHpWarn" or r.id=="Assist.safeHealth" then
        table.insert(lines,L("低血量红边与危急闪屏和声音可同时生效。"))
    end
    if r.id=="GUI-Dragonflight.homeTimeColor" then table.insert(lines,L("在档案与诊断 → 关于查看时间颜色")) end
    local detail=r.note and r.note~=r.title and S:Detail(r) or ""
    if detail~="" then table.insert(lines,detail) end
    if r.status and r.status~="" and not string.find(r.note or "",r.status,1,true) then table.insert(lines,"|cffffd46b"..L(r.status).."|r") end
    if not r.action then
        table.insert(lines,L("当前值").."  "..S:ValueText(r))
        table.insert(lines,"|cffc7bda6"..L("默认值").."  "..S:DefaultText(r).."|r")
        if search then table.insert(lines,r.id) end
    end
    return table.concat(lines,"\n")
end

function S:SettingTip(owner,r,search)
    if not r then return end
    local x=((owner:GetLeft() or 0)+(owner:GetWidth() or 0))*(owner:GetEffectiveScale() or 1)/(UIParent:GetEffectiveScale() or 1)
    T.ShowPanelTip(owner,x+320>(UIParent:GetWidth() or 0) and "ANCHOR_LEFT" or "ANCHOR_RIGHT",S:Title(r),settingBody(r,search))
end

-- The button is a sibling of the input so it remains readable on disabled rows.
function S:InlineHelp(r,panel,label,width)
    local w=math.ceil(label:GetStringWidth() or 0)
    if not width then w=math.max(w,label:GetWidth() or 0) end
    if r.icon then
        if not r.help then
            r.help=T.HelpButton(panel,nil,function() return S:Title(r),settingBody(r) end,r.icon)
        end
        r.help:ClearAllPoints()
        r.help:SetPoint("LEFT",label,"LEFT",math.min(width or w,w),0)
        w=w+24
    end
    return w
end

function S:CheckLayout(r,width)
    local cb=r.widget
    local panel=cb:GetParent()
    local label=cb.label
    local title=S:Title(r)
    if r.ownerLabel then
        local suffix="  "..string.format(L("%s 接管"),r.ownerLabel)
        local room=width-90-(r.k=="uiTargetArrow" and width>450 and 218 or 0)
        if DFUI.MeasureWidth(title..suffix,label)<=room then
            title=title.."|cffff9933"..suffix.."|r"
        end
    end
    label:SetText(title)
    local used=self:InlineHelp(r,panel,label)
    local h=math.max(34,T.ScaledSize(DFUI.Typography.style.check.size)+12)
    if r.status then
        if not r.caption then
            local color=r.icon=="warning" and DFUI.Typography.orange or DFUI.Typography.hint
            r.caption=T.CreateFont(panel,DFUI.Typography.style.note.size,L(r.status),color,"LEFT")
        end
        local t=r.caption
        t:SetJustifyH("LEFT")
        t:ClearAllPoints()
        local room=width-60
        if used+10+DFUI.MeasureWidth(L(r.status),t)>room then
            t:SetWidth(room)
            t:SetPoint("TOPLEFT",cb,"TOPLEFT",25,-h+6)
            h=h+math.max(T.ScaledSize(DFUI.Typography.style.note.size)+4,t:GetHeight() or 0)
        else
            t:SetWidth(math.max(1,room-used-10))
            t:SetPoint("LEFT",label,"LEFT",used+10,0)
        end
    end
    r.rowHeight=h
    return h
end

function S:GroupHelp(panel,anchor,title,body)
    title,body=L(title),L(body)
    local b=T.HelpButton(panel,title,body)
    b:SetPoint("LEFT",anchor,"RIGHT",0,0)
    local hover=CreateFrame("Frame",nil,panel)
    hover:SetAllPoints(anchor)
    hover:EnableMouse(true)
    hover:SetScript("OnEnter",function() T.ShowPanelTip(hover,"ANCHOR_RIGHT",title,body) end)
    hover:SetScript("OnLeave",T.LeavePanelTip)
    hover:SetScript("OnHide",T.LeavePanelTip)
    return b
end

function S:BindSettingTip(widget,r)
    if widget.dfSettingTip then return end
    widget.dfSettingTip=true
    DFUI.env.HookScript(widget,"OnEnter",function()
        if GameTooltip:IsOwned(widget) or T.DropDownOpen() then return end
        local work=S.base.workspace
        if work then
            -- Batch management and extension status host the original tab.
            -- Their controls are not the cloned controls in work.rows.
            local legacy=work.current and work.current.tab==r.tab and S.base.selectedTab==r.tab
                and not work.searching and not work.sheet
            local row=work.rows and work.rows[r.id]
            if not legacy and (not row or row.input~=widget or row.combo and row.combo:IsShown()) then return end
        end
        S:SettingTip(widget,r,work and work.searching)
    end)
    DFUI.env.HookScript(widget,"OnLeave",T.LeavePanelTip)
    DFUI.env.HookScript(widget,"OnHide",T.LeavePanelTip)
end

function S:Flash(widget)
    if widget.dfChip and not self.base.workspace then widget=widget.dfChip end
    local glow=self.glow
    if not glow then
        glow=CreateFrame("Frame",nil,widget)
        glow:EnableMouse(false)
        glow:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
        glow:SetBackdropColor(1,.7,.1,.15)
        glow:SetBackdropBorderColor(1,.8,.25,1)
        glow:SetScript("OnUpdate",function()
            this.ttl=this.ttl-arg1
            if this.ttl<=0 then this:Hide() end
        end)
        self.glow=glow
    end
    glow:ClearAllPoints()
    glow:SetParent(widget)
    glow:SetFrameLevel(widget:GetFrameLevel()+3)
    glow:SetPoint("TOPLEFT",widget,"TOPLEFT",-7,7)
    glow:SetPoint("BOTTOMRIGHT",widget,"BOTTOMRIGHT",7,-7)
    glow.ttl=2
    glow:Show()
end

function S:Jump(r)
    if not r then return end
    local w=self.base and self.base.workspace
    if w and w.v2 and w.searching and w.resultRows then
        for i,entry in ipairs(self.results) do
            if r==entry then w.resultIndex=i break end
        end
    end
    if r==setupLink or r.step and r.action then
        self.edit:ClearFocus()
        return DFUI.Presets:Open(r.step or "welcome")
    elseif r.action=="reload" then
        self.edit:ClearFocus()
        return w:RequestReload()
    elseif r.action=="directory" or r.action=="history" or r.action=="changed" then
        return w:OpenListCommand(r.action)
    elseif r.action and r.page then
        return w:OpenFromResults(r.page)
    elseif r==undoLink then
        local w=self.base.workspace
        w:OpenFromResults("概览")
        self.base:SyncScrollRange(w.recentTop)
        return
    elseif r==partyLink then
        return DFUI.Interaction:OpenAt(DFUIPartyGrid)
    end
    if r.action=="skillAlerts" then
        if self.edit then self.edit:ClearFocus() end
        return DFUI.SkillAlerts:Options()
    end
    if r.action=="appearance" then
        local w=self.base.workspace
        w.locating=true
        w:Open(DFUI.gui.GlobalLook.name)
        w.locating=nil
        local row=r.group and r.group.row
        w.base:SyncScrollRange(row and row.yTop-42 or 0)
        if row then self:Flash(row.input) end
        return
    end
    if r.action then
        if type(DFUI.Interaction)~="table" or type(DFUI.Interaction.Open)~="function" then
            local message=L("编辑与绑定模块未加载，请重启游戏后重试。")
            if self.base and self.base.workspace and self.base.mainFrame:IsShown() then
                self.base.workspace:Feedback(message,"error")
            elseif DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("DFUI "..message) end
            return
        end
        if self.edit then self.edit:ClearFocus() end
        DFUI.Interaction:Open(r.action)
        return
    end
    if self.base.workspace then return self.base.workspace:Locate(r) end
    local previous
    if self.panel and self.panel:IsShown() then
        previous={query=self.edit:GetText(),recent=self.recent,changed=self.changed,offset=self.offset,id=r.id}
    end
    if r.m=="full" then
        if self:CanEditPlate(r) then
            self:ShowPlate()
            self:LocatePlate(r)
            self:Follow(r)
            self:SearchReturn(previous)
            return
        end
        r=self.entries["Nameplates.renderMode"]
    end
    -- Resolve the full-editor fallback before testing module availability.
    if r.pendingKind then self:EnsureSettingsTab(r.tab) end
    if not r.widget then
        r=self.entries[r.m..".enabled"] or r
        if r.pendingKind then self:EnsureSettingsTab(r.tab) end
    end
    if not r.widget then
        if not self.panel or not self.panel:IsShown() then self:Open(r.id) end
        self.status:SetText(r.tab==6 and DFUI.L("需要 SuperWoW") or DFUI.L("面板尚未就绪"))
        return
    end
    if self.panel then self.panel:Hide() end
    self.base:SelectTab(r.tab)
    self:RevealTopic(r,false,previous)
    if r.raidPage then self.raidCard:Select(r.raidPage,r.k) end
    -- In an unfiltered list the result can switch the preview and reflow its rows.
    self:Follow(r)
    self.base:SyncScrollRange((r.top or 0)-math.min(100,self.base.scrollFrame:GetHeight()/3))
    self:Flash(r.widget)
    self.selected=r
    self:SearchReturn(previous)
end

function S:SearchReturn(previous)
    self.previousSearch=previous
    if previous then
        self.backToResults:Show()
        self.base.wheelHint:Hide()
    else
        self.backToResults:Hide()
        local tab=self.base.selectedTab
        if not self.detail and tab>=5 and tab<=15 then self.base.wheelHint:Show() end
    end
end

local function label(parent,x,y,size,color)
    local fs=T.CreateFont(parent,size,"",color)
    fs:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    fs:SetJustifyH("LEFT")
    return fs
end
local gold=DFUI.Typography.gold
local muted=DFUI.Typography.hint
function S:StepResult(delta)
    local n=table.getn(self.results)
    if n==0 then return end
    local index=(self.cursor or self.offset+1)+delta
    if index>n then index=1 elseif index<1 then index=n end
    if index<=self.offset or index>self.offset+self.pageSize then
        self.offset=math.floor((index-1)/self.pageSize)*self.pageSize
    end
    self.cursor=index
    self:Draw()
end

-- Only mirror standard option checkboxes. Module toggles and custom editors
-- have their own load, commit or inversion rules.
local function canToggle(r)
    -- Both callers also check Reason, including conflicts and dependencies.
    if r.pendingKind then return r.pendingKind=="checkbox" and type(S:Values(r))=="boolean" end
    local control=S.elements and S.elements.controls[r.id]
    return control and control.widget==r.widget and r.m~="Raid" and control.data.elementType=="checkbox"
        and not r.widget.isDisabled and not r.widget.dfExternal and type(S:Values(r))=="boolean"
end

-- 固定位置只是提示，搜索结果里仍要能重新勾选。
local function canRepin(r)
    return r.id=="Loot.mousecursor" and S:Reason(r)==pinnedLoot
end

local function resultCheckbox(row)
    local box=CreateFrame("CheckButton",nil,row,"UICheckButtonTemplate")
    box:SetWidth(30)
    box:SetHeight(29)
    box:SetPoint("RIGHT",row,"RIGHT",-122,0)
    skin.Checkbox(box)
    function box:showTip()
        S:SettingTip(self,row.entry,true)
    end
    box:SetScript("OnEnter",function() this:showTip() end)
    box:SetScript("OnLeave",T.LeavePanelTip)
    box:SetScript("OnHide",T.LeavePanelTip)
    box:SetScript("OnClick",function()
        local r=row.entry
        if not r or S.base.workspace or S.confirm:IsShown() or not S.panel:IsShown() then return end
        local value=box:GetChecked() and true or false
        -- State may have changed since the last draw (e.g. an external shortcut).
        if not canToggle(r) or (S:Reason(r) and not canRepin(r)) or value==S:Values(r) then S:Refresh(true) return end
        S.cursor=S.offset+row.resultIndex
        if S:GuardChoice(r.m,r.k,value,true) then
            box:SetChecked(S:Values(r))
            S:Draw()
            return
        end
        S:Shortcut(r.m,r.k,value)
    end)
    box:Hide()
    return box
end

function S:ResultParent(r,why)
    if why then return self.entries[self:Prerequisite(r)] end
    if not r.dep then return end
    local parent=self.entries[r.m.."."..r.dep]
    if not parent then return end
    -- Keep a way to reach a parent excluded by the query or on another page.
    for i=1,self.pageSize do
        if self.results[self.offset+i]==parent then return end
    end
    return parent
end

-- Keep the ranked order and keyboard indices. Add headings only when every
-- section fits on the current page without squeezing rows or splitting a group.
local function resultSection(r)
    if r.tab==4 then return "模块开关" end
    if r.field or r.m=="Nameplates" or r.id=="Ui.showPlates" then return "头顶姓名板" end
    if r.topic=="玩家框体" or r.topic=="目标框体" then return "玩家和目标框体" end
    if r.tab==5 then return "团队框体" end
    return r.topic or S.base.tabs[r.tab]
end
local function resultHeadings(s,n)
    if s.base.workspace or s.recent or s.changed or n<2 or n>s.pageSize or s.offset~=0 then return end
    local labels,seen,last,count={},{},nil,0
    for i,r in ipairs(s.results) do
        local section=resultSection(r)
        if section~=last then
            if not section or seen[section] then return end
            labels[i],seen[section],last=section,true,section
            count=count+1
        end
    end
    if count>1 and n*55+count*27<=446 then return labels end
end

function S:Draw()
    local n=table.getn(self.results)
    self.offset=math.max(0,self.offset)
    if self.offset>=n then self.offset=math.floor(math.max(n-1,0)/self.pageSize)*self.pageSize end
    if self.cursor and (self.cursor<=self.offset or self.cursor>math.min(n,self.offset+self.pageSize)) then self.cursor=nil end
    if not self.base.workspace then
        local title="搜索结果"
        local query=self.edit:GetText()
        if ownershipQuery(topicQuery(query)) then
            title="插件接管 · 悬停查看恢复方法"
        end
        if self.recent and self.changed then title="最近修改且尚未恢复默认的设置"
        elseif self.recent then title=self.tabLabels.recent
        elseif self.changed then title="已更改的设置" end
        self.heading:SetText(L(title))
        if n>0 then self.keyHint:Show() else self.keyHint:Hide() end
    end
    if self.offset>0 then self.prevPage:Enable() else self.prevPage:Disable() end
    if self.offset+self.pageSize<n then self.nextPage:Enable() else self.nextPage:Disable() end
    if n==0 then
        local message="未找到符合条件的设置"
        local query=string.gsub(topicQuery(self.edit:GetText()),"%s+","")
        if (ownershipQuery(topicQuery(query)))
            and not self.changed and not self.recent and not self.pendingOnly then
            message="未检测到由其他插件接管的设置。"
        elseif query=="小地图坐标" then
            message="坐标显示仅适用于世界地图。请搜索「地图坐标」。"
        elseif query=="" then
            if self.pendingOnly then message="没有需要重载界面的更改"
            elseif self.recent and self.changed then message="没有同时符合这两个条件的设置"
            elseif self.changed then message="所有设置均为默认值"
            elseif self.recent then message="暂无修改记录" end
        end
        self.empty:SetText(L(message))
        self.empty:Show()
    else self.empty:Hide() end
    self.status:SetText(n==0 and "0" or (self.offset+1).."–"..math.min(n,self.offset+self.pageSize).." / "..n)
    local headings=resultHeadings(self,n)
    local top=102
    for i,b in ipairs(self.rows) do
        local heading=headings and headings[i]
        if heading then
            b.section:ClearAllPoints()
            b.section:SetPoint("TOPLEFT",self.panel,"TOPLEFT",28,-top-3)
            b.section:SetText(L(heading))
            b.section:Show()
            top=top+27
        else b.section:Hide() end
        if not self.base.workspace then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",self.panel,"TOPLEFT",16,-top)
            top=top+55
        end
        local r=self.results[self.offset+i]
        local owner=GameTooltip:IsOwned(b) and b or GameTooltip:IsOwned(b.reset) and b.reset
            or GameTooltip:IsOwned(b.parentLink) and b.parentLink
            or GameTooltip:IsOwned(b.toggle) and b.toggle
        b.entry=r
        if r and not self.base.workspace and (self.cursor or self.offset+1)==self.offset+i then b.marker:Show() else b.marker:Hide() end
        if r and r.action then
            b.parentLink.entry=nil
            b.parentLink:Hide() b.reset:Hide() b.toggle:Hide() b.value:Hide()
            b.title:SetText(S:Title(r))
            b.title:SetTextColor(DFUI.Typography.Color("rowMain"))
            b.path:SetText(DFUI.LPath(r.path))
            b.path:SetTextColor(unpack(muted))
            b.go:SetText(L("打开 ›")) b.go:Show()
            b:Show()
        elseif r then
            local why,conflict=self:Reason(r)
            b.path:SetTextColor(unpack(conflict or muted))
            local object=r.object
            if r.tab==4 then object="模块开关"
            elseif not self.base.workspace and r.repeated then
                object=r.topic or self.base.tabs[r.tab] or "完整姓名板"
            end
            local name=(object and L(object).." · " or "")..S:Title(r)
            local value=self:ValueText(r)
            self:PaintActions(b,r)
            local space=math.min(600,b:GetWidth()-140)
            if self.base.workspace then
                b.value:Hide()
                b.toggle:Hide()
                b.parentLink:Hide()
                if self.base.workspace.pending[r.id] then why=conflict and (self.reasonText.reload.." · "..why) or self.reasonText.reload end
                local suffix="    "..DFUI.TruncateToWidth(value,225,b.title)
                b.title:SetText(DFUI.TruncateToWidth(name,600-DFUI.MeasureWidth(suffix,b.title),b.title)..suffix)
            else
                local parent=self:ResultParent(r,why)
                b.parentLink.entry=parent
                if parent and (parent.widget or parent.pendingKind or (parent.field and self:CanEditPlate(parent))) then b.parentLink:Show() else b.parentLink:Hide() end
                b.parentLink:ClearAllPoints()
                b.parentLink:SetPoint("RIGHT",b,"RIGHT",-6,b.reset:IsShown() and -13 or 0)
                b.reset:ClearAllPoints()
                b.reset:SetPoint("RIGHT",b,"RIGHT",-6,b.parentLink:IsShown() and 13 or 0)
                local editable=(not why or canRepin(r)) and canToggle(r)
                local valueWidth=editable and 30 or math.min(math.max(48,math.ceil(DFUI.MeasureWidth(value,b.value))+4),math.floor(b:GetWidth()*.24))
                space=b:GetWidth()-valueWidth-140
                if editable then
                    b.value:Hide()
                    b.toggle:SetChecked(self:Values(r))
                    b.toggle:Show()
                else
                    b.toggle:Hide()
                    b.value:SetText(DFUI.TruncateToWidth(value,valueWidth,b.value))
                    b.value:SetTextColor(unpack(why and DFUI.Typography.hint or DFUI.Typography.white))
                    b.value:Show()
                end
                b.title:SetText(DFUI.TruncateToWidth(name,space,b.title))
                b.title:SetTextColor(DFUI.Typography.Color("rowMain"))
            end
            if not self.base.workspace and not b.parentLink:IsShown() and not b.reset:IsShown() then
                b.go:SetText(r.field and not self:CanEditPlate(r) and L("选择模式 ›") or L("前往设置 ›"))
                b.go:Show()
            else b.go:Hide() end
            local state=why and "  ·  "..DFUI.TruncateToWidth(L(why),math.min(335,space*.62),b.path) or ""
            b.path:SetText(DFUI.TruncateToWidth(DFUI.LPath(r.path),space-DFUI.MeasureWidth(state,b.path),b.path)..state)
            b:Show()
        else
            b.parentLink.entry=nil
            b.toggle:Hide()
            b:Hide()
        end
        if owner then
            if r and owner:IsShown() then owner.showTip(owner) else GameTooltip:Hide() end
        end
    end
end
function S:Refresh(keep)
    local selected=keep and self.cursor and self.results[self.cursor]
    self.cursor=nil
    if not keep then self.offset=0 end
    self.results=self:Find(self.edit:GetText())
    if selected and not self.base.workspace then
        for i,r in ipairs(self.results) do
            if r==selected then
                self.cursor=i
                if i<=self.offset or i>self.offset+self.pageSize then
                    self.offset=math.floor((i-1)/self.pageSize)*self.pageSize
                end
                break
            end
        end
    end
    self:Draw()
end

function S:Tabs()
    if self.base.workspace then return end
    local show=self.panel:IsShown()
    skin.Tab(self.settingsTab,not show or not (self.recent or self.changed))
    skin.Tab(self.recentButton,show and self.recent)
    skin.Tab(self.changedButton,show and self.changed)
end

function S:Build()
    local base=self.base
    local p=CreateFrame("Frame","DFUISettingsSearch",base.mainFrame)
    self.panel=p
    p:Hide()
    p:SetFrameStrata("FULLSCREEN_DIALOG")
    p:SetPoint("TOPLEFT",base.mainFrame,"TOPLEFT",1,-2)
    p:SetHeight(base.mainFrame:GetHeight()-4)
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    p:SetBackdropColor(9/255,5/255,3/255,1)
    self.headerLine=skin.Divider(p,22,54)
    self.footerLine=skin.Divider(p,22,551)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",function()
        if self.confirm:IsShown() then return end
        if arg1<0 and self.offset+self.pageSize>=table.getn(self.results) then return end
        self.cursor=nil
        self.offset=self.offset-arg1*3
        self:Draw()
    end)
    table.insert(UISpecialFrames,"DFUISettingsSearch")
    local edit=T.CreateEditBox(base.titleFrame,350,22,nil,nil,96)
    skin.Search(edit)
    self.edit=edit
    edit:SetPoint("BOTTOMRIGHT",base.titleFrame,"BOTTOMRIGHT",-18,8)
    edit.hint:SetText(L("搜索设置，如血条大小、自动拾取"))
    edit:SetText("")
    edit:SetScript("OnEditFocusGained",function() edit.hint:Hide() end)
    edit:SetScript("OnEditFocusLost",function()
        if edit:GetText()=="" then edit.hint:Show() end
    end)
    edit:SetScript("OnTextChanged",function()
        if edit:GetText()=="" then edit.clearButton:Hide() else edit.clearButton:Show() end
        if self.updatingQuery or self.confirm:IsShown() then return end
        if not string.find(edit:GetText(),"%S") and not self.recent and not self.changed then
            self.keepFocus=true
            p:Hide()
            self.keepFocus=nil
        elseif p:IsShown() then self:Refresh()
        else self:Open(nil,true) end
    end)
    edit:SetScript("OnEscapePressed",function()
        if p:IsShown() then p:Hide() else edit:ClearFocus() end
    end)
    edit:SetScript("OnTabPressed",function()
        if not base.workspace and p:IsShown() and not self.confirm:IsShown() then
            self:StepResult(IsShiftKeyDown() and -1 or 1)
        end
    end)
    edit:SetScript("OnEnterPressed",function()
        if p:IsShown() and not self.confirm:IsShown() then self:Jump(self.results[self.cursor or self.offset+1]) end
    end)
    p:SetScript("OnHide",function()
        self.cursor=nil
        if not self.keepFocus then edit:ClearFocus() end
        if not base.workspace then
            self.recent,self.changed=nil,nil
            self.updatingQuery=true
            edit:SetText("")
            self.updatingQuery=nil
            if not self.keepFocus then edit.hint:Show() end
            self:Tabs()
        end
        for _,b in ipairs(self.rows) do
            if GameTooltip:IsOwned(b) or GameTooltip:IsOwned(b.reset) or GameTooltip:IsOwned(b.parentLink)
                or GameTooltip:IsOwned(b.toggle) then GameTooltip:Hide() break end
        end
        if self.confirm then self.confirm:Hide() end
    end)
    local function button(text,x,y,w,click)
        local b=T.CreateButton(p,text,w,28)
        b:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y)
        b:SetScript("OnClick",click)
        return b
    end
    local function right(text,x,y,w,click)
        local b=T.CreateButton(p,text,w,28)
        b:SetPoint("TOPRIGHT",p,"TOPRIGHT",-x,-y)
        b:SetScript("OnClick",click)
        return b
    end
    self.clearButton=right("清除筛选",100,17,96,function()
        self.recent,self.changed=nil,nil
        self:Open("")
    end)
    self.clearButton:SetScript("OnEnter",function()
        T.ShowPanelTip(this,"ANCHOR_RIGHT",L("清除筛选"),L("清除搜索词和所有筛选条件，显示全部设置。"))
    end)
    self.clearButton:SetScript("OnLeave",T.LeavePanelTip)
    self.closeButton=right("返回",20,17,72,function() p:Hide() end)
    self.heading=label(p,22,17,21,DFUI.Typography.white)
    self.heading:SetText(L("搜索结果"))
    self.empty=T.CreateText(p,"note")
    self.empty:SetPoint("CENTER",p,"CENTER",0,0)
    self.empty:Hide()
    self.status=label(p,23,573,DFUI.Typography.style.note.size,muted)
    self.keyHint=T.CreateText(p,"note","Tab 切换   Enter 定位   Esc 返回")
    self.keyHint:SetPoint("TOP",p,"TOP",-20,-573)
    self.quickLabel=label(p,23,70,13,muted)
    self.quickLabel:SetText(L("常用搜索"))
    self.quickButtons={}
    local x=math.max(106,math.ceil(DFUI.MeasureWidth(L("常用搜索"),self.quickLabel))+40)
    local function topic(name,width,title)
        width=width or 74
        local topicButton=button(title or name,x,64,width,function()
            edit:SetText(L(name))
            edit:SetFocus()
            edit:HighlightText()
        end)
        x=x+width+6
        table.insert(self.quickButtons,topicButton)
        return topicButton
    end
    topic("血条大小",96)
    topic("姓名板")
    topic("光环")
    topic("拾取")
    topic("卖灰")
    topic("装备对比",96)
    topic("诊断")
    self.conflictButton=topic("接管",96,"插件接管")
    self.conflictButton.text:SetTextColor(unpack(warning))
    self.prevPage=right("上一页",103,566,78,function() self.cursor=nil self.offset=self.offset-self.pageSize self:Draw() end)
    self.nextPage=right("下一页",20,566,78,function() self.cursor=nil self.offset=self.offset+self.pageSize self:Draw() end)
    for i=1,self.pageSize do
        local b=T.CreateButton(p,"",768,54,true)
        skin.Navigation(b)
        b.marker:SetDrawLayer("BACKGROUND")
        self.rows[i]=b
        b.resultIndex=i
        b:SetPoint("TOPLEFT",p,"TOPLEFT",16,-102-(i-1)*55)
        b.section=label(p,28,0,13,DFUI.Typography.gold)
        b.section:Hide()
        b.go=T.CreateFont(b,12,"",DFUI.Typography.gold)
        b.go:SetPoint("RIGHT",b,"RIGHT",-14,0)
        b.go:Hide()
        b.title=label(b,12,5,DFUI.Typography.style.rowMain.size,DFUI.Typography.white)
        b.path=label(b,12,29,DFUI.Typography.style.rowSub.size,muted)
        b.value=T.CreateFont(b,13,"",DFUI.Typography.white)
        b.value:SetPoint("RIGHT",b,"RIGHT",-122,0)
        b.toggle=resultCheckbox(b)
        local link=T.CreateButton(b,"查看相关设置",104,24,true,DFUI.Typography.gold)
        b.parentLink=link
        skin.ListEntry(link)
        link.text:SetFont(T.GUIFont(),math.min(16,T.ScaledSize(12)),"")
        DFUI.Typography.Shadow(link.text)
        link:SetScript("OnClick",function() if link.entry then self:Jump(link.entry) end end)
        function link:showTip()
            if self.entry then T.ShowPanelTip(self,"ANCHOR_RIGHT",L("前往").." "..S:Title(self.entry),L("查看影响当前选项的设置。")) end
        end
        link:SetScript("OnEnter",function() this:showTip() end)
        link:SetScript("OnLeave",T.LeavePanelTip)
        link:SetScript("OnHide",T.LeavePanelTip)
        link:Hide()
        b:SetScript("OnClick",function() self:Jump(this.entry) end)
        function b:showTip()
            S:SettingTip(self,self.entry,true)
        end
        b:SetScript("OnEnter",function() this:showTip() end)
        b:SetScript("OnLeave",function() if GameTooltip:IsOwned(this) then GameTooltip:Hide() end end)
    end
    self:BuildActions()
    self:SizeResults()
    self:Tabs()
end

function S:SizeResults()
    local width=self.base.mainFrame:GetWidth()-20
    self.panel:SetWidth(width)
    self.confirm.message:SetWidth(width-64)
    for _,row in ipairs(self.rows) do row:SetWidth(width-32) end
end

function S:Open(query,typing)
    if self.base.workspace then return self.base.workspace:Search(query) end
    if self.previousSearch then self:SearchReturn(nil) end
    T.CloseDropDown()
    if self.confirm:IsShown() then self.edit:ClearFocus() return end
    if not self.base.mainFrame:IsShown() and self.base.OpenConfig then self.base:OpenConfig() end
    if self.base.workspace then return self.base.workspace:Search(query) end
    self:SizeResults()
    self.panel:Show()
    self.edit.hint:Hide()
    self:Tabs()
    if query then
        self.updatingQuery=true
        self.edit:SetText(query)
        self.updatingQuery=nil
    end
    self:Refresh()
    if not typing then
        self.edit:SetFocus()
        self.edit:HighlightText()
    end
end

function S:Init(base)
    self.base=base
    self:HomeLinks(base.scrollChildren[1])
    local back=T.CreateButton(base.subFrame,"返回搜索结果",146,26,true,DFUI.Typography.gold)
    self.backToResults=back
    back:SetPoint("CENTER",base.subFrame,"CENTER",0,0)
    skin.ListEntry(back)
    back:Hide()
    back:SetScript("OnClick",function()
        local previous=self.previousSearch
        if not previous then return end
        self.recent,self.changed=previous.recent,previous.changed
        self:Open(previous.query)
        -- Values and filters can change while editing. Restore by key, not row number.
        for i,r in ipairs(self.results) do
            if r.id==previous.id then
                self.offset=previous.offset
                if i<=self.offset or i>self.offset+self.pageSize then
                    self.offset=math.floor((i-1)/self.pageSize)*self.pageSize
                end
                self.cursor=i
                self:Draw()
                break
            end
        end
    end)
    local tab=T.CreateButton(base.titleFrame,self.tabLabels.settings,73,37,true)
    self.settingsTab=tab
    tab:SetPoint("BOTTOMLEFT",base.titleFrame,"BOTTOMLEFT",32,0)
    tab:SetScript("OnClick",function()
        if not base.mainFrame:IsShown() and base.OpenConfig then base:OpenConfig() end
        self.edit:ClearFocus()
        self:Dismiss()
    end)
    self:Build()
end

function S:Dismiss()
    if self.previousSearch then self:SearchReturn(nil) end
    self.selected=nil
    if self.edit and not self.base.workspace and not self.panel:IsShown() then self.edit:ClearFocus() end
    if self.panel then self.panel:Hide() end
    if self.glow then self.glow:Hide() end
end
