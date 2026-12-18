-- One record per persistent key. Locations are attached separately as panels load.
local S = { entries={}, rows={}, offset=0, pageSize=8 }
local firstTitle={}
DFUI.gui.Settings = S
local T = DFUI.tools
local skin = DFUI.gui.SettingsSkin
local aliases = {
    Meter="伤害统计 DPS HPS 仇恨 治疗 承伤 打断 驱散 damage threat /dfmeter",
    Auras="光环 buff debuff 增益 减益", Cast="玩家 读条 施法条 引导",
    TargetCast="目标 读条 施法条 引导", Raid="团框 团队框体 团队框架",
    Player="玩家头像", Target="目标头像", Mini="队伍 宠物 头像", Focus="焦点头像",
    Nameplates="姓名板 血条", Loot="拾取 投骰 roll", Errors="诊断 报错 lua 错误",
    Orbs="血球 蓝球", Collector="小地图 按钮收纳", Map="小地图",
}
local tags = {
    ["Errors.bugOnlyDFUI"]="只看 DFUI",
    ["Assist.autoRelease"]="自动释放灵魂（回尸）",
    ["Assist.autoStance"]="自动切换姿态",
    ["Assist.masterOn"]="辅助总开关（启用已勾选的功能）",
    ["Assist.targetArrowStyle"]="样式",
    ["Errors.bugAutoToast"]="新错误屏幕弹通知",
    ["SuperWoW.autoloot"]="自动拾取",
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
    ["Loot.autopickup_bop"]="自动拾取 绑定确认 自动拾取绑定",
    ["Assist.autoBoP"]="自动拾取 自动拾取绑定 拾取绑定 自动确认 自动确认绑定拾取", ["Assist.autoRoll"]="自动投骰 自动 Roll 拾取 手动投骰 不自动",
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
    ["Cast.barWidth"]="读条长度 施法条长度",
    ["Bags.inventoryScale"]="背包大小 放大背包",
    ["Items.itemDetails"]="物品等级 物品ID",
    ["Items.sellJunkButton"]="手动卖灰 手动出售 商人 灰色物品 卖垃圾",
    ["Mini.enabled"]="小型框架",
    ["Assist.rollGray"]="自动投骰 / 灰白 自动 Roll",
    ["Assist.rollGreen"]="自动投骰 / 绿 自动 Roll",
    ["Assist.rollBlue"]="自动投骰 / 蓝 自动 Roll",
    ["Assist.rollEpic"]="自动投骰 / 紫橙 自动 Roll",
    ["SuperWoW.shiftloot"]="自动拾取 Shift手动拾取模式", ["Ui.showPlates"]="姓名板 战斗",
    ["Errors.hideErrors"]="隐藏所有Lua错误",
    ["Chat.timestampFormat"]="时间格式", ["Chat.timestampBrackets"]="时间括号",
}
-- Home links only locate a setting. They never enable a module or change a value.
local shortcuts={
    {"头像大小","Player.frameScale","自己头像 人物头像"},
    {"目标增益与减益","Auras.targetBuffs","目标buff"},
    {"团队框架大小","Raid.width","团框大小 团队血条"},
    {"姓名板模式","Nameplates.renderMode","头顶血条 敌人血条 姓名版"},
    {"动作条大小","Bars.mainBarScale","技能栏大小 技能条大小"},
    {"背包布局","Bags.inventoryMode","整合背包 合并背包 大背包"},
    {"地图坐标","WorldMap.coordinates","显示坐标"},
    {"设置字体大小","GUI-Dragonflight.guiFontScale","放大设置 菜单字号"},
}
for _,link in ipairs(shortcuts) do
    tags[link[2]]=link[1].." "..link[3].." "..(tags[link[2]] or "")
end

function S:HomeLinks(parent)
    self.homeLinks={}
    T.CreateGroupTitle(parent,"常用设置",35)
    for i,link in ipairs(shortcuts) do
        local id=link[2]
        local button=T.CreateButton(parent,link[1],176,34)
        button:SetPoint("TOPLEFT",parent,"TOPLEFT",35+math.mod(i-1,4)*185,-44-math.floor((i-1)/4)*42)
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
    buffBarSortOrder={Default="默认",["Duration ascending"]="时长从短到长",["Duration descending"]="时长从长到短"},
    playerTimerStyle=timerColors,targetTimerStyle=timerColors,partyTimerStyle=timerColors,
    petTimerStyle=timerColors,buffBarTimerStyle=timerColors,
}
local quality={[0]="粗糙","普通","优秀","精良","史诗","传说"}
function S:DisplayValue(m,k,v)
    if m=="Bars" and string.find(k,"Grid$") then
        local grid=DFUI.BarLayouts[v]
        if grid then return grid.rows.."×"..grid.cols end
    elseif m=="Raid" and k=="rangeAlpha" then
        return tostring(v).."%"
    elseif type(v)=="number" and m~="full" and (k=="scale" or string.find(k,"Scale$") or string.find(k,"Alpha$")
        or (m=="Map" and (k=="scaleZoom" or k=="alphaZoom" or k=="alphaShadow"))
        or (m=="GUI-Dragonflight" and k=="sideView") or (m=="Orbs" and k=="lowHealthAlert")
        or string.find(k,"DarkMode$")) then
        return string.format("%.0f%%",v*100)
    elseif m=="Loot" and k=="glow_threshold" then return quality[v]
    elseif m=="Assist" and k=="targetArrowStyle" then
        for _,style in ipairs(DFUI.Assist.TargetArrowStyles) do
            if style.name==v then return (GetLocale()=="zhCN" or GetLocale()=="zhTW") and style.zh or style.en end
        end
    elseif m~="full" and choices[k] and (GetLocale()=="zhCN" or GetLocale()=="zhTW") then return choices[k][v] end
end

-- Short labels on the player page. Keep full names in results and tooltips.
local playerLabels={
    eliteBorder="头像边框样式", frameScale="框架大小", classPortrait="使用职业图标作为头像",
    frameHide="非战斗时满血隐藏框架", textShow="显示生命值和资源值", textMaxShow="显示最大值",
    textColoringHealth="按生命值比例调整文字颜色", textColoringResource="按资源比例调整文字颜色",
}
function S:Add(m,k,tab,group,title,note,dependency)
    local id=m.."."..k
    local r=self.entries[id] or {id=id,m=m,k=k}
    self.entries[id]=r
    r.tab,r.group,r.title,r.note,r.dep=tab,group or "",title or k,note or "",dependency
    if m=="Player" then r.short=playerLabels[k] end
    local display=DFUI.gui.SettingTitles and DFUI.gui.SettingTitles[id]
    if display then r.legacy=r.title r.title=display end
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
    ["Bags.markNew"]=true,["Items.bagSearch"]=true,["Items.bagRightClick"]=true,["Assist.autoBag"]=true,
}
local tipKeys={itemDetails=true,stockDetails=true,professionDetails=true}
local warning={1,.61,.22}
-- A loaded addon can suppress DFUI without actually providing the same feature.
local function conflictWith(addon,detail)
    return "与外部插件 "..addon.." 冲突",detail
end
function S:Conflict(r)
    if bagKeys[r.id] and DFUI.Inventory:External() then
        return conflictWith("Bagshui","此项设置会保存，当前不生效。\n停用 Bagshui 并重载后生效。")
    end
    if r.m=="Items" and tipKeys[r.k] and DFUI.ItemInfo.externalTips then
        return conflictWith("S_ItemTip","此项设置会保存，当前不生效。\n停用 S_ItemTip 并重载后生效。")
    end
    -- The arrow supports pfUI even while the DFUI plate renderer is inactive.
    if ShaguPlates and (r.id=="Assist.uiTargetArrow" or r.id=="Assist.targetArrowStyle") then
        return conflictWith("ShaguPlates","DFUI 目标箭头暂停显示，设置仍会保存。")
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
            return conflictWith(owner,"两套外部团队框架同时启用，DFUI 已暂停。请只保留一套并重载。")
        elseif owner then
            return conflictWith(owner,"DFUI 团队框架已暂停，设置仍会保存。\n如需使用 DFUI，请关闭外部团队框架并重载。")
        end
        return
    end
    if id and not n:Own(id) then
        return conflictWith(id<=35 and "ShaguTweaks" or "ShaguTweaks-extras",
            "DFUI 已暂停此功能，设置仍会保存。\n如需使用 DFUI，请关闭重复功能并重载。")
    end
    if r.id=="Chat.playerColors" and Prat then
        return conflictWith("Prat","DFUI 暂停聊天着色，社交面板着色仍可用。")
    end
end

-- Textures leave the original click, wheel and focus areas intact.
function S:MarkConflict(r)
    local w=r.widget
    -- The raid page has one owner warning above the entire section.
    if r.raidPage and not self.base.workspace then return end
    local reason=self:Conflict(r)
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
            GameTooltip:SetText(why,unpack(warning))
            GameTooltip:AddLine(detail,1,1,1,1)
            GameTooltip:Show()
        end)
        DFUI.env.HookScript(w,"OnLeave",function()
            if band:IsShown() and not S.base.workspace and GameTooltip:IsOwned(w) then GameTooltip:Hide() end
        end)
    end
    r.band:Show() r.stripe:Show()
end

function S:RefreshConflicts(tab)
    if tab==5 and self.raidCard then self.raidCard:Refresh() end
    for _,r in pairs(self.entries) do
        if r.tab==tab and r.widget then self:MarkConflict(r) end
    end
end

function S:Bind(m,k,widget,top,desc,height)
    local r=self.entries[m.."."..k]
    if r then
        r.widget,r.top,r.desc,r.rowHeight=widget,top,desc,height
        -- Do not let an expanded hit area reach the next column or an inline selector.
        if widget.label and widget.SetChecked and (r.tab==4 or r.tab==6 or r.tab==16 or r.tab==17) then
            local limit=r.tab==4 and widget.labelLimit or (r.tab==16 and (k=="bugOnlyDFUI" and 170 or 280) or 385)
            local width=math.min(limit or 175,math.ceil(widget.label:GetStringWidth() or 0)+8)
            T.CheckboxArea(widget,0,width,1)
        end
        if self.base and self.base.workspace then self.base.workspace:Registered(r)
        elseif self.base and self.base.selectedTab==r.tab then self:MarkConflict(r) end
    end
end

-- Classify existing cards, keeping shared switches and their dependent rows together.
-- Use the source module even when categoryOverride places a card under another frame.
local topics={
    [7]={Bars="主动作条",["主动作条装饰"]="装饰与翻页",["主动作条翻页"]="装饰与翻页",
        ["多功能条 1"]="下方动作条",["多功能条 2"]="下方动作条",
        ["多功能条 3"]="侧边动作条",["多功能条 4"]="侧边动作条",
        ["动作信息"]="快捷键与宏",["文字设置"]="快捷键与宏",["宠物条"]="宠物与姿态",["变形条"]="宠物与姿态",
        Orbs="血球与蓝球",Cooldowns="冷却与战斗提示",RangeIndicator="冷却与战斗提示",ComboPoints="冷却与战斗提示"},
    [8]={Bags="背包按钮",["物品窗口"]="背包与银行",Items="物品与商人"},
    [9]={Cast="施法条",TargetCast="施法条",Nameplates="姓名板",Ui="姓名板"},
    [10]={Chat="聊天窗口",["时间戳"]="时间显示",["聊天交互"]="输入与交互"},
    [11]={["GUI-Dragonflight"]="设置窗口",Ui="界面与提醒",Errors="界面与提醒",MacroTools="界面与提醒",
        Tooltip="提示与装备",ItemCompare="提示与装备",Character="提示与装备",Loot="拾取与投骰"},
    [13]={Map="小地图",Collector="小地图",WorldMap="世界地图",
        ["顶部面板"]="地区与时间",["小地图文字设置"]="地区与时间",["顶部面板区域"]="地区与时间",["顶部面板时间"]="地区与时间"},
    [14]={Player="玩家头像",Target="目标头像",Mini="队伍与宠物",Focus="焦点头像",
        ["战斗效果"]="战斗与休息",["休息效果"]="战斗与休息",PVPIcon="战斗与休息",
        ["玩家"]="玩家光环",["目标"]="目标光环",["队伍"]="队伍光环",["宠物"]="宠物光环",
        Auras="独立增益栏",Colors="职业与资源颜色",HealPredict="治疗预读",Shield="护盾吸收"},
    [15]={Xprep="外观与字体",["经验条"]="经验条",["声望条"]="声望条"},
}
local pages={}
function S:TabHint(tab,button)
    local page=pages[tab]
    if not page or table.getn(page.names)<2 then return end
    GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
    GameTooltip:SetText(self.base.tabs[tab])
    for i=1,table.getn(page.names),3 do
        GameTooltip:AddLine(table.concat(page.names,"  ·  ",i,math.min(i+2,table.getn(page.names))),1,1,1)
    end
    GameTooltip:Show()
end

function S:AddTopicCard(tab,panel,category,rows,top,gap)
    local names=topics[tab]
    if panel and not names and tab~=4 and tab~=17 then return end
    local topic=names and (names[category] or names[rows[1].m] or "其他") or (panel and category)
    local page=pages[tab] or {cards={},names={},counts={},first={},total=0,gap=gap,top=top}
    if panel then page.bottom=top+panel:GetHeight()+gap else page.pending=true end
    pages[tab]=page
    local card={panel=panel,topic=topic,rows=rows}
    table.insert(page.cards,card)
    -- The micro menu has cards but no topic picker.
    if not topic then return card end
    if not page.counts[topic] then
        table.insert(page.names,topic)
        page.counts[topic]=0
    end
    for _,r in ipairs(rows) do
        r.topic,r.search=topic,nil
        if panel then r.cardOffset=r.top-top end
        page.first[topic]=page.first[topic] or r
        page.counts[topic]=page.counts[topic]+1
        page.total=page.total+1
    end
    return card
end

-- Keep the index and the tab hint live. Only the first actual visit needs
-- measured labels, control frames and final scroll offsets.
function S:EnsureSettingsTab(tab)
    local page=pages[tab]
    if not page or not page.pending then return end
    local y,added=page.top,{}
    for _,card in ipairs(page.cards) do
        if card.build then
            card.panel=card.build(y)
            card.build=nil
            for _,r in ipairs(card.rows) do
                r.pendingKind=nil
                if card.topic then r.cardOffset=r.top-y end
                added[r.id]=self.elements.controls[r.id]
            end
        end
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
    self.elements:DependencyHandler(added)
end

local function updateHeader(page,topic)
    if page.buttons then
        for name,b in pairs(page.buttons) do
            DFUI.gui.SettingsSkin.Tab(b,name==topic)
        end
    else
        page.picker.selectedValue=topic
        DFUI.gui.SettingsSkin.ChoiceLabel(page.picker,topic)
    end
    page.toggle.text:SetText(topic=="全部" and "返回分类" or "全部 "..page.total)
end

-- Keep fixed controls (reload, master switch) above the first card in both views.
local function layout(page,topic)
    local child=page.child
    local y=page.top
    for _,card in ipairs(page.cards) do
        local panel=card.panel
        if topic=="全部" or topic==card.topic then
            if panel.shortTitle then panel.heading:SetText(topic=="全部" and panel.fullTitle or panel.shortTitle) end
            panel:ClearAllPoints()
            if page.tab==4 or page.tab==17 then panel:SetPoint("TOP",child,"TOP",0,-y)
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
    child:SetHeight(y+page.tail)
    page.current=topic
    if topic~="全部" then page.last=topic end
    updateHeader(page,topic)
end

-- Resize the existing widgets in place. Keep the first visible row anchored
-- when a wrapped description changes height, including in the full list.
function S:PreviewColumns(narrow,scroll,folded)
    local page=self.topicPage
    if not page or page.tab==4 then return scroll end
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
        header:SetWidth(tab==9 and 300 or 172)
        header:SetHeight(30)
        local toggle
        if tab==9 then
            page.buttons={}
            for i,name in ipairs(page.names) do
                local topic=name
                local button=T.CreateButton(header,topic,92,30,true)
                button:SetPoint("TOPLEFT",header,"TOPLEFT",(i-1)*98,0)
                button:SetScript("OnClick",function() selectTopic(page,topic) end)
                page.buttons[topic]=button
            end
            toggle=T.CreateButton(header,"",100,30)
            toggle:SetPoint("TOPLEFT",header,"TOPLEFT",196,0)
        else
            local picker=T.CreateIndiDropDown(header,nil,page.names,168,35,function(value) selectTopic(page,value) end)
            page.picker=picker
            skin.MenuArrow(picker)
            picker:SetPoint("TOPLEFT",header,"TOPLEFT",0,2)
            picker.text:SetTextColor(unpack(DFUI.Typography.gold))
            picker.choiceLabel=function(name) return name.."  ("..page.counts[name]..")" end
            toggle=T.CreateButton(picker.popup,"",162,28,true,DFUI.Typography.gold)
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

function S:RevealTopic(r,fromPreview)
    local page=self.topicPage
    if page and r.topic and page.tab==r.tab and page.current~="全部" and r.topic~=page.current then
        layout(page,r.topic)
        self.base.scrollFrame:UpdateScrollChildRect()
        if not fromPreview then DFUI.gui.Samples:Tab(r.tab) end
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
        if r.group~=r.topic then r.path=r.path.." / "..r.group end
    end
    if route then
        r.path=route.object.section.." / "..route.object.name.." / "..route.name
        r.object=route.object.name
    end
    r.lower=string.lower(r.title)
    r.search=string.lower(table.concat({r.title,r.path,original,r.id,r.note,r.short or "",r.legacy or "",r.oldGroup or "",aliases[r.m] or "",tags[r.id] or ""}," "))
end

function S:Find(query)
    self:PrepareFilter()
    local words,found={},{}
    for word in string.gfind(string.lower(query or ""),"%S+") do table.insert(words,word) end
    local phrase=table.concat(words," ")
    local compact=table.concat(words,"")
    for _,r in pairs(self.entries) do
        self:Describe(r)
        local match=true
        -- The full editor is inaccessible under external ownership. List its parent once.
        local conflict=words[1] and r.m~="full" and self:Conflict(r)
        for _,word in ipairs(words) do
            if word=="冲突" or word=="插件冲突" then
                if not conflict then match=false break end
            elseif not string.find(r.search,word,1,true) and not (conflict and string.find(string.lower(conflict),word,1,true)) then
                match=false break
            end
        end
        if match and self:Include(r) then
            r.rank=0
            if phrase~="" then
                if r.id=="Assist.autoRoll" and (phrase=="自动投骰" or phrase=="自动 roll") then r.rank=-1
                elseif r.lower==phrase or r.lower==compact or string.lower(r.id)==phrase then r.rank=0
                elseif string.find(r.lower,phrase,1,true) then r.rank=1
                else r.rank=2 end
            end
            table.insert(found,r)
        end
    end
    table.sort(found,function(a,b)
        if self.recent and a.order~=b.order then return a.order<b.order end
        if a.rank~=b.rank then return a.rank<b.rank end
        if a.path~=b.path then return a.path<b.path end
        return a.id<b.id
    end)
    return found
end

-- Only these modes make editing the underlying field meaningless.
function S:ModeReason(m,k)
    if m=="Auras" and k~="buffBarMode" and string.find(k,"^buffBar")
        and DFUI:GetTempDB("Auras","buffBarMode")~="Buff Bar" then
        return "请先选择「独立增益栏」"
    elseif (m=="Player" or m=="Target") and (k=="textColoringHealth" or k=="textColoringResource")
        and DFUI.Tweaks:On(22)=="生命渐变与资源色" then
        return "请在「职业与资源颜色」中调整状态文字配色"
    elseif m=="Raid" and (k=="height" or k=="rows") and DFUI:GetTempDB("Raid","compact") then
        return "紧凑模式下无法调整高度和行数"
    elseif m=="Raid" and (k=="powerSize" or k=="powerSide" or k=="hidePower") then
        if DFUI:GetTempDB("Raid","compact") then return "紧凑模式下不显示资源条" end
        if k~="hidePower" and DFUI:GetTempDB("Raid","hidePower") then return "请先取消勾选「隐藏资源条」" end
    end
end

S.reasonText={
    reload="重载后生效",
    shiftLoot="按住 Shift 时优先手动拾取",
    autoLoot="SuperWoW 已开启自动拾取",
    autoBoP="辅助功能已开启自动确认拾取绑定",
}
function S:LocalReason(r)
    local mode=self:ModeReason(r.m,r.k)
    if mode then return mode end
    if r.m=="full" then
        if not self:CanEditPlate(r) then return "请启用完整模式，关闭其他插件的姓名板功能并重载界面" end
        local d=r.field.def
        if DFUI.PlateSettings:RequiresEnhanced(d) and not SUPERWOW_VERSION then return "需要 SuperWoW" end
        if d.mod=="Cooldowns" and not DFUI.Plates.active.config.useSharedTimers then return "请先开启冷却样式共享" end
        return "角色独立设置"
    elseif r.tab==6 and not SUPERWOW_VERSION then return "未检测到 SuperWoW"
    elseif r.tab==6 and (r.k=="autoloot" or r.k=="shiftloot") and type(SetAutoloot)~="function" then
        return "当前版本的 SuperWoW 不支持自动拾取"
    elseif r.tab==4 then return self.reasonText.reload
    elseif not r.widget and not r.pendingKind then
        if self.entries[r.m..".enabled"] then return "请先启用该模块并重载界面" end
        return "面板尚未就绪"
    elseif r.tab==17 and r.k~="masterOn" and not DFUI:GetTempDB("Assist","masterOn") then
        return "辅助功能总开关已关闭"
    elseif r.id=="Nameplates.castbar" and DFUI.Plates.active then
        return "请在「完整姓名板」中设置施法条"
    elseif r.id=="Errors.bugAutoToast" and DFUI:GetTempDB("Errors","enabled") and DFUI:GetTempDB("Errors","hideErrors") then
        return "已关闭 DFUI 错误提示"
    elseif r.id=="Loot.autopickup_bop" and DFUI.Assist:IsEnabled("autoBoP") then
        return self.reasonText.autoBoP
    elseif r.id=="Loot.autoloot" and SUPERWOW_VERSION and type(SetAutoloot)=="function" then
        if DFUI:GetTempDB("SuperWoW","shiftloot") then return self.reasonText.shiftLoot end
        if DFUI:GetTempDB("SuperWoW","autoloot") then return self.reasonText.autoLoot end
    end
    local parent=r.dep
    for i=1,12 do
        if not parent then break end
        local row=self.entries[r.m.."."..parent]
        if not DFUI:GetTempDB(r.m,parent) then return "请先开启「"..(row and row.title or parent).."」" end
        parent=row and row.dep
    end
end

function S:Reason(r)
    local conflict,detail=self:Conflict(r)
    if not conflict then return self:LocalReason(r) end
    if r.m~="full" and r.tab~=4 and r.id~="Nameplates.castbar" then
        local reason=self:LocalReason(r)
        if reason then conflict=conflict.." · "..reason end
    end
    return conflict,warning,detail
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
    if self.base.workspace then return self.base.workspace:Locate(r) end
    if r.m=="full" then
        if self:CanEditPlate(r) then
            self:ShowPlate()
            self:LocatePlate(r)
            self:Follow(r)
            return
        end
        r=self.entries["Nameplates.renderMode"]
    end
    if r.pendingKind then self:EnsureSettingsTab(r.tab) end
    if not r.widget then r=self.entries[r.m..".enabled"] or r end
    if not r.widget then
        if not self.panel then self:Open(r.id) end
        self.status:SetText(r.tab==6 and "需要 SuperWoW" or "面板尚未就绪")
        return
    end
    if self.panel then self.panel:Hide() end
    self.base:SelectTab(r.tab)
    self:RevealTopic(r)
    if r.raidPage then self.raidCard:Select(r.raidPage,r.k) end
    -- In an unfiltered list the result can switch the preview and reflow its rows.
    self:Follow(r)
    self.base:SyncScrollRange((r.top or 0)-math.min(100,self.base.scrollFrame:GetHeight()/3))
    self:Flash(r.widget)
    self.selected=r
end

local function label(parent,x,y,size,color)
    local fs=T.CreateFont(parent,size,"",color)
    fs:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    fs:SetJustifyH("LEFT")
    return fs
end
local gold=DFUI.Typography.selected
local muted=DFUI.Typography.hint
function S:Draw()
    local n=table.getn(self.results)
    self.offset=math.max(0,self.offset)
    if self.offset>=n then self.offset=math.floor(math.max(n-1,0)/self.pageSize)*self.pageSize end
    if self.offset>0 then self.prevPage:Enable() else self.prevPage:Disable() end
    if self.offset+self.pageSize<n then self.nextPage:Enable() else self.nextPage:Disable() end
    if n==0 then
        local message="未找到符合条件的设置"
        if not string.find(self.edit:GetText(),"%S") then
            if self.pendingOnly then message="没有需要重载界面的更改"
            elseif self.recent and self.changed then message="没有同时符合这两个条件的设置"
            elseif self.changed then message="所有设置均为默认值"
            elseif self.recent then message="暂无修改记录" end
        end
        self.empty:SetText(message)
        self.empty:Show()
    else self.empty:Hide() end
    self.status:SetText(n==0 and "0 项" or (self.offset+1).."–"..math.min(n,self.offset+self.pageSize).." / "..n)
    for i,b in ipairs(self.rows) do
        local r=self.results[self.offset+i]
        local owner=GameTooltip:IsOwned(b) and b or GameTooltip:IsOwned(b.reset) and b.reset
        b.entry=r
        if r then
            local why,conflict=self:Reason(r)
            b.path:SetTextColor(unpack(conflict or muted))
            local object=r.object
            if not self.base.workspace and r.repeated then
                object=r.topic or self.base.tabs[r.tab] or "完整姓名板"
            end
            local name=(object and object.." · " or "")..r.title
            local value=self:ValueText(r)
            if self.base.workspace then
                if self.base.workspace.pending[r.id] then why=conflict and (self.reasonText.reload.." · "..why) or self.reasonText.reload end
                local suffix="    "..DFUI.TruncateToWidth(value,225,b.title)
                b.title:SetText(DFUI.TruncateToWidth(name,600-DFUI.MeasureWidth(suffix,b.title),b.title)..suffix)
            else
                b.title:SetText(DFUI.TruncateToWidth(name.."    "..value,b:GetWidth()-140,b.title))
            end
            local state=why and "  ·  "..DFUI.TruncateToWidth(why,335,b.path) or ""
            b.path:SetText(DFUI.TruncateToWidth(r.path,math.min(600,b:GetWidth()-140)-DFUI.MeasureWidth(state,b.path),b.path)..state)
            self:PaintActions(b,r)
            b:Show()
        else b:Hide() end
        if owner then
            if r and owner:IsShown() then owner.showTip(owner) else GameTooltip:Hide() end
        end
    end
end
function S:Refresh(keep)
    if not keep then self.offset=0 end
    self.results=self:Find(self.edit:GetText())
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
    p:SetWidth(810) p:SetHeight(518)
    p:SetPoint("TOP",base.mainFrame,"TOP",0,-62)
    DFUI.gui.SettingsSkin.Inset(p,.09)
    DFUI.gui.SettingsSkin.Divider(p,16,50)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",function()
        if arg1<0 and self.offset+self.pageSize>=table.getn(self.results) then return end
        self.offset=self.offset-arg1*3
        self:Draw()
    end)
    table.insert(UISpecialFrames,"DFUISettingsSearch")
    local edit=T.CreateEditBox(base.titleFrame,350,22,nil,nil,96)
    skin.Search(edit)
    self.edit=edit
    edit:SetPoint("BOTTOMRIGHT",base.titleFrame,"BOTTOMRIGHT",-18,8)
    edit.hint:SetText("搜索设置")
    edit:SetText("")
    edit:SetScript("OnEditFocusGained",function()
        edit.hint:Hide()
        if not p:IsShown() then self:Open() end
    end)
    edit:SetScript("OnEditFocusLost",function()
        if edit:GetText()=="" then edit.hint:Show() end
    end)
    edit:SetScript("OnTextChanged",function()
        if edit:GetText()=="" then edit.clearButton:Hide() else edit.clearButton:Show() end
        if p:IsShown() and not self.confirm:IsShown() then self:Refresh() end
    end)
    edit:SetScript("OnEscapePressed",function() p:Hide() end)
    edit:SetScript("OnEnterPressed",function() if not self.confirm or not self.confirm:IsShown() then self:Jump(self.rows[1].entry) end end)
    p:SetScript("OnHide",function()
        edit:ClearFocus()
        if not base.workspace then
            self.recent,self.changed=nil,nil
            edit:SetText("")
            edit.hint:Show()
            self:Tabs()
        end
        for _,b in ipairs(self.rows) do
            if GameTooltip:IsOwned(b) or GameTooltip:IsOwned(b.reset) then GameTooltip:Hide() break end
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
    self.clearButton=right("清除筛选",100,14,96,function()
        self.recent,self.changed=nil,nil
        self:Open("")
    end)
    self.clearButton:SetScript("OnEnter",function()
        T.ShowPanelTip(this,"ANCHOR_RIGHT","清除筛选","清除搜索词和所有筛选条件，显示全部设置。")
    end)
    self.clearButton:SetScript("OnLeave",T.LeavePanelTip)
    self.closeButton=right("返回",20,14,72,function() p:Hide() end)
    self.heading=label(p,23,17,16,DFUI.Typography.white)
    self.heading:SetText("搜索结果")
    self.empty=T.CreateFont(p,14,"",muted)
    self.empty:SetPoint("CENTER",p,"CENTER",0,0)
    self.empty:Hide()
    self.status=label(p,23,477,12,gold)
    local function topic(name,x,title)
        local topicButton=button(title or name,x,471,title and 96 or 65,function()
            edit:SetText(name)
            edit:SetFocus()
            edit:HighlightText()
        end)
        if base.workspace then base.workspace:Skin(topicButton) end
        return topicButton
    end
    topic("拾取",128)
    topic("姓名板",196)
    topic("诊断",264)
    topic("光环",332)
    self.conflictButton=topic("冲突",400,"插件冲突")
    self.conflictButton.text:SetTextColor(unpack(warning))
    self.prevPage=right("上一页",99,471,76,function() self.offset=self.offset-self.pageSize self:Draw() end)
    self.nextPage=right("下一页",20,471,76,function() self.offset=self.offset+self.pageSize self:Draw() end)
    for i=1,self.pageSize do
        local b=T.CreateButton(p,"",768,50,true)
        DFUI.gui.SettingsSkin.ListEntry(b)
        self.rows[i]=b
        b:SetPoint("TOPLEFT",p,"TOPLEFT",20,-58-(i-1)*51)
        b.title=label(b,6,3,DFUI.Typography.body,gold)
        b.path=label(b,6,26,DFUI.Typography.secondary,muted)
        b:SetScript("OnClick",function() self:Jump(this.entry) end)
        function b:showTip()
            local r=self.entry
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(r.title)
            GameTooltip:AddLine(r.path,1,.85,.45)
            GameTooltip:AddLine(r.id,.7,.8,.85)
            GameTooltip:AddLine("当前值  "..S:ValueText(r),.9,.95,1)
            if r.note~="" then GameTooltip:AddLine(r.note,1,1,1,1) end
            local reason,_,detail=S:Reason(r)
            if reason then GameTooltip:AddLine(reason,1,.65,.25,1) end
            if detail then GameTooltip:AddLine(detail,1,1,1,1) end
            GameTooltip:Show()
        end
        b:SetScript("OnEnter",function() this:showTip() end)
        b:SetScript("OnLeave",function() if GameTooltip:IsOwned(this) then GameTooltip:Hide() end end)
    end
    self:BuildActions()
    self:Tabs()
end

function S:SizeResults()
    local width=math.min(810,self.base.mainFrame:GetWidth()-48)
    self.panel:SetWidth(width)
    for _,row in ipairs(self.rows) do row:SetWidth(width-42) end
end

function S:Open(query)
    if self.base.workspace then return self.base.workspace:Search(query) end
    T.CloseDropDown()
    if self.confirm:IsShown() then self.edit:ClearFocus() return end
    if not self.base.mainFrame:IsShown() and self.base.OpenConfig then self.base:OpenConfig() end
    self:SizeResults()
    self.panel:Show()
    self.edit.hint:Hide()
    self:Tabs()
    if query then self.edit:SetText(query) end
    self:Refresh()
    self.edit:SetFocus()
    self.edit:HighlightText()
end

function S:Init(base)
    self.base=base
    self:HomeLinks(base.scrollChildren[1])
    local tab=T.CreateButton(base.titleFrame,self.tabLabels.settings,73,37,true)
    self.settingsTab=tab
    tab:SetPoint("BOTTOMLEFT",base.titleFrame,"BOTTOMLEFT",32,0)
    tab:SetScript("OnClick",function()
        if not base.mainFrame:IsShown() and base.OpenConfig then base:OpenConfig() end
        self:Dismiss()
    end)
    self:Build()
end

function S:Dismiss()
    self.selected=nil
    if self.panel then self.panel:Hide() end
    if self.glow then self.glow:Hide() end
end
