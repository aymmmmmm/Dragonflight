-- The panel owns the sample viewport. A separate selection never changes a unit or action slot.
local P,S,T=DFUI.gui.Samples,DFUI.gui.Settings,DFUI.tools
P.units={"player","target","pet","party","buffBar","tot","focus","overflow","combat","resting","colors","overheal","dispel"}
P.bars={"mainBar","multiBarOne","multiBarTwo","multiBarThree","multiBarFour","petbar","shapeshift","gryphon","combo"}
local scenes={
    Raid={tab=5,title="团队",options={"单人","五人队","四十人团"}},
    Cast={tab=9,title="施法条",wide=true,options={"普通施法","引导","中断","目标施法"}},
    Unit={tab=14,title="单位框体",options={"玩家","目标","宠物","队伍","独立增益栏","目标的目标","焦点","满血护盾","战斗","休息","职业与资源","过量治疗","驱散助手"}},
    Bars={tab=7,title="动作条",wide=true,options={"主动作条","左下动作条","右下动作条","右侧动作条 2","右侧动作条","宠物动作条","姿态条","狮鹫","连击点"}},
    Plate={tab=9,title="姓名板",options={"敌对玩家","友方玩家","未选中","敌对生物","友方生物","中立生物","精英生物"}},
}
-- Session-only preferences, keyed by preview (two tabs contain multiple scenes).
for _,key in ipairs(DFUI.PlateSettings.sceneOrder) do
    table.insert(scenes.Plate.options,key)
end
local state,tabs={},{}
for kind,info in pairs(P.pages) do scenes[kind]=info end
for kind,info in pairs(scenes) do
    state[kind]={mode=kind=="Raid" and 3 or 1}
    tabs[info.tab]=kind
end
local combined={[7]="Bars",[8]="Bags",[9]="Cast",[11]="Tooltip"}
local function pageScene(tab,topic)
    if tab==5 and not S.raidCard then return end
    if tab==7 or tab==8 then
        if topic=="全部" then return combined[tab] end
        if tab==8 then return topic=="物品提示" and "Tips" or "Bags" end
        return (topic=="冷却数字" or topic=="距离提示" or topic=="个人战斗资源条") and "Cooldown" or "Bars"
    end
    if tab==9 then
        if S.detail or topic=="姓名板" then return "Plate" end
        return topic=="全部" and combined[9] or "Cast"
    end
    if tab==11 then
        if topic=="拾取与投骰" then return "Loot" end
        if topic=="鼠标提示" or topic=="装备与对比" then return "Tooltip" end
        if topic=="全部" then return combined[11] end
    elseif tab==17 then
        local L=DFUI.Assist.L
        if topic==L.grpUI or topic==L.grpSafety or topic=="全部" then return "Assist" end
    elseif tab~=13 or topic~="世界地图" then return tabs[tab] end
end
local function prefixIndex(keys,k)
    for i,prefix in ipairs(keys) do if string.sub(k,1,string.len(prefix))==prefix then return i end end
end
local function route(m,k)
    if m=="Items" and not S.base.workspace then
        if k=="professionDetails" or k=="stockDetails" then return "Tips",2 end
        if k=="itemDetails" or k=="vendorPrice" then return "Tips" end
    end
    if m=="Items" or m=="Bags" then
        if k=="mergeBank" then return "Bags",2 end
        if k=="markNew" then return "Bags",1 end
        return "Bags"
    end
    if m=="Loot" then
        if k=="roll_rarity_timer" then return "Loot",2 end
        if k=="mousecursor" then return "Loot",1 end
        return "Loot"
    end
    if m=="ItemCompare" then return "Tooltip",3 end
    if m=="Character" then return "Tooltip",4 end
    if m=="Tooltip" then return "Tooltip",P.kind=="Tooltip" and P.mode==2 and 2 or 1 end
    if m=="Assist" then
        local warning=({safeHealth=3,safeBreath=4,safeElite=5,safeZone=6})[k]
        if warning then return "Assist",warning end
        if k=="uiCombatAlert" or k=="uiAttackBar" then return "Assist",1 end
        if k=="targetArrowStyle" or k=="uiTargetArrow" or k=="uiMobInfo" then
            return "Assist",P.kind=="Assist" and P.mode==2 and 2 or 1
        end
        if k=="masterOn" then return "Assist" end
        return
    end
    if m=="Xprep" then
        if k=="showRepOnGain" or k=="autoTrack" then return "Xprep",4 end
        if string.find(k,"Text") or k=="barFont" then return "Xprep",2 end
        if string.find(k,"^hover") then return "Xprep",2 end
        if string.find(k,"^[xX]pBar") or k=="showXpBar" then return "Xprep",1 end
    end
    if P.pages[m] then return m end
    if m=="Raid" then
        if string.find(k,"^track") then return "Raid",1 end
        if k=="partyMode" or k=="hideParty" or k=="pets" or k=="smartCenter" or k=="rangeAlpha" then return "Raid",2 end
        if k=="flow" or k=="gap" or k=="combat" or k=="lowMana" or k=="combineGroups" or k=="sortBy" or k=="groupSortBy" then return "Raid",3 end
        return "Raid"
    end
    if m=="Cast" then
        if k=="showPushback" then return "Cast",1 end
        -- While folded the last rendered canvas can lag behind search and edits.
        local current=P.shown and P.kind=="Cast" and P.mode or state.Cast.mode
        return "Cast",current==4 and 1 or nil
    end
    if m=="TargetCast" then return "Cast",4 end
    if m=="Player" then
        if string.find(k,"^resting") or k=="frameHide" then return "Unit",10 end
        if string.find(k,"^glow") or k=="combatGlow" or k=="energyTick" then return "Unit",9 end
        return "Unit",1
    end
    if m=="Target" then return "Unit",2 end
    if m=="Mini" then
        local key=string.lower(k)
        if string.find(key,"party") or k=="colorClass" then return "Unit",4 end
        if string.find(key,"tot") or k=="colorReaction" then return "Unit",6 end
        if not string.find(key,"pet") and P.kind=="Unit" and (P.mode==4 or P.mode==6) then return "Unit",P.mode end
        return "Unit",3
    end
    if m=="Focus" then return "Unit",7 end
    if m=="Dispel" then return "Unit",13 end
    if m=="Auras" then return "Unit",string.find(k,"^watch") and 5 or prefixIndex(P.units,k) end
    if m=="Shield" then
        if string.find(k,"^shieldGlow") or k=="shieldTextShort" then return "Unit",8 end
        return "Unit",1
    end
    if m=="HealPredict" then
        if k=="predictOverheal" then return "Unit",12 end
        local mode=({showPlayer=1,showTarget=2,showParty=4,showFocus=7})[k]
        if not mode and P.kind=="Unit" and (P.mode==2 or P.mode==4 or P.mode==7) then mode=P.mode end
        return "Unit",mode or 1
    end
    if m=="Colors" then return "Unit",string.find(k,"^color") and 11 or 1 end
    if m=="PVPIcon" then return "Unit",9 end
    if m=="Bars" then
        local mode=prefixIndex(P.bars,k)
        if string.find(string.lower(k),"gryphoon") then mode=8 end
        if string.find(k,"^paging") then mode=1 end
        if not mode and P.kind=="Bars" and P.mode<=5 then mode=P.mode end
        return "Bars",mode or 1
    end
    if m=="ComboPoints" then return "Bars",9 end
    if m=="PersonalResource" then return "Cooldown",4 end
    if m=="Cooldowns" or m=="RangeIndicator" then
        local topic=S.topicPage and S.topicPage.current
        if not S.base.workspace and (topic=="冷却数字" or topic=="距离提示" or topic=="全部") then
            return "Cooldown",m=="RangeIndicator" and 2 or 1
        end
        return "Bars",P.kind=="Bars" and (P.mode==4 or P.mode==5) and P.mode or 1
    end
    if m=="full" then return "Plate",S:PlateMode(k) or (P.kind=="Plate" and P.mode>=8 and 4 or nil) end
    if m=="Nameplates" and P.kind=="Plate" and P.mode>=8 and k~="renderMode" then return "Plate",1 end
    if m=="Nameplates" and k=="classColor" and P.kind=="Plate" and P.mode>=4 then return "Plate",1 end
    if m=="Nameplates" or (m=="Ui" and k=="showPlates") then return "Plate" end
end

-- Keep labels outside the scaled art so the two sides remain legible at any zoom.
function P:PlateColumns(work,left,right,leftInfo,rightInfo)
    local panel=self.panel
    local dock=self.plateColumns
    if not dock then
        dock=CreateFrame("Frame",nil,panel)
        self.plateColumns=dock
        dock:SetAllPoints(panel)
        dock:EnableMouse(false)
        dock.rule=dock:CreateTexture(nil,"ARTWORK")
        dock.rule:SetTexture(.85,.70,.43,.32)
        dock.rule:SetWidth(1)
        dock.rule:SetPoint("TOP",dock,"TOP",0,-43)
        for i=1,2 do
            local heading=T.CreateText(dock,"groupTitle")
            local detail=T.CreateText(dock,"note")
            if i==1 then heading:SetTextColor(unpack(DFUI.Typography.previewTitle))
            else heading:SetTextColor(unpack(DFUI.Typography.gold)) end
            detail:SetTextColor(unpack(DFUI.Typography.previewNote))
            dock[i]={heading=heading,detail=detail}
        end
    end
    local w=panel:GetWidth()/2
    dock.rule:SetHeight(panel:GetHeight()-74)
    for i,column in ipairs(dock) do
        local x=(i-1.5)*w
        local function label(fs,value,where,y,size,width)
            fs:ClearAllPoints()
            fs:SetPoint("CENTER",dock,where,x,y)
            fs:SetJustifyH("CENTER")
            fs:SetText(value)
            work:Font(fs,size,width)
            fs:SetText(DFUI.TruncateToWidth(value,width,fs))
        end
        label(column.heading,i==1 and left or right,"TOP",-52,13,w-24)
        label(column.detail,i==1 and leftInfo or rightInfo,"BOTTOM",16,12,w-80)
    end
    dock:Show()
end
local function clear()
    if P.xpSample then P:ClearXPSample() end
    if P.plateColumns then P.plateColumns:Hide() end
    if P.plateOutline then P.plateOutline:Hide() end
    if P.actorOutlines then
        for _,frame in pairs(P.actorOutlines) do frame:Hide() end
    end
    P.canvas:SetScript("OnUpdate",nil)
    P.canvas.dfArrowPreview=nil
    for i=1,P.nt or 0 do P.textures[i]:Hide() end
    for i=1,P.nf or 0 do P.texts[i]:Hide() end
    for i=1,P.ns or 0 do P.spirals[i]:Hide() end
    for i=1,P.hitCount or 0 do
        local b=P.hits[i]
        b:Hide()
        b.action,b.index=nil,nil
        b:ClearAllPoints()
    end
    P.hitCount=0
    P.ns=0
    P.nt,P.nf,P.factor,P.requested=0,0,1,1
    P.canvas:SetScale(1)
    P.canvas:SetAlpha(1)
end
local function canCopy()
    return (P.kind=="Unit" and P.mode<=4 and DFUI.tempDB.Auras.enabled)
        or (P.kind=="Bars" and P.mode>=2 and P.mode<=5 and DFUI.tempDB.Bars.enabled)
end
local function clippedTip(owner,label)
    if not label or not GameTooltip or not GameTooltip.SetOwner then return end
    GameTooltip:SetOwner(owner,"ANCHOR_TOP")
    GameTooltip:SetText(label,1,.86,.6,1,true)
    GameTooltip:Show()
end
local function leaveTip()
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(this) then GameTooltip:Hide() end
end
local function refresh()
    if not P.shown then return end
    clear()
    local info=scenes[P.kind]
    local ws=S.base.workspace
    local caption
    if P.kind=="Plate" and ws and ws.v2 then caption=P:PlateView(P.mode,ws)
    else caption=P[P.kind](P,P.mode) end
    local plates=P.kind=="Plate" and DFUI.PlateSettings
    if P.pages[P.kind] then caption=(plates and plates:SceneText("mock") or "模拟").."  ·  "..caption end
    if P.pageKind then
        for i,b in ipairs(P.pageDock.buttons) do P:MarkRaidChoice(b,(b.mode or i)==P.mode) end
        if P.docked then P:SyncRaidDock() end
    elseif P.kind=="Raid" and not DFUI.Tweaks:Own(50) then caption="DFUI 预览 · "..caption end
    if P.kind=="Raid" and P.mode==2 then
        local raid=DFUI.tempDB.Raid
        if ws and ws.v2 and ws.current and ws.current.name=="团队" then
            caption=DFUI.Presets.L(raid.partyMode and "小队和团队共用此样式" or "小队使用独立框体").."  ·  "..caption
        else
            caption=caption..(raid.partyMode and "  ·  小队启用" or "  ·  小队未启用")
        end
        caption=caption..(raid.hideParty and "  ·  隐藏原生队伍" or "")
        if P.editKey=="pets" then caption=(raid.pets and "宠物格开启" or "宠物格关闭").."  ·  "..caption end
    end
    if P.kind=="Raid" and P.editKey=="clickOnDown" then
        caption=(DFUI.tempDB.Raid.clickOnDown and "按下触发" or "松开触发").."  ·  "..caption
    elseif P.kind=="Raid" and P.editKey=="clique" then
        caption=(not DFUI.tempDB.Raid.clique and "默认点击" or
            Clique and type(Clique.OnClick)=="function" and "Clique 已接入" or "未检测到 Clique，保留默认点击").."  ·  "..caption
    end
    if P.kind=="Plate" and P.editKey=="showPlates" then
        caption=plates:SceneText(DFUI.tempDB.Ui.showPlates and "combatOnly" or "always").."  ·  "..caption
    end
    local split=P.plateColumns and P.plateColumns:IsShown()
    if P.kind~="Cast" and not split then P:FitContent() end
    if P.kind=="Unit" and (P.editKey=="shieldAutoCalibrate" or P.editKey=="shieldTalentFix"
        or P.editKey=="shieldTrackWards" or P.editKey=="shieldDebug") then
        caption=caption.."  ·  模拟吸收量"
    end
    local suffix=P.factor<P.requested-.001 and "  ·  "..(plates and plates:SceneText("fit") or "适配预览区") or ""
    if P.large and P.nt>0 and suffix=="" then suffix=plates and "  ·  2×" or "  ·  2 倍预览" end
    if P.detailView then suffix="" end
    if not P.docked and canCopy() then
        P.copy:Show()
        P.copy.text:SetText(P.source and (P.source==P.mode and DFUI.L("取消复制") or DFUI.L("应用样式")) or DFUI.L("复制样式"))
        T.FitCaption(P.copy.text,P.copy:GetWidth()-12,T.GUIFont(),T.ScaledSize(13),"")
        if P.source then caption="来源  "..info.options[P.source].."    切换对象后应用，仅复制外观与布局" end
    else P.copy:Hide() end
    if S.base.workspace and P.nt>0 and (P.large or suffix~="" or plates and S.base.workspace.v2) then
        local percent=math.floor(P.factor*100+.5)
        local zoom=plates and plates:SceneText("zoom") or "放大"
        local fit=plates and plates:SceneText("fit") or "适配"
        suffix=(P.large and "  ·  "..zoom or "")..(P.factor<P.requested-.001 and "  ·  "..fit or "  ·  ")..percent.."%"
    end
    if split then caption,suffix="",string.format("%.2f×",P.factor) end
    -- The picker above the small canvas already names the unit. Keep
    -- the configured scale and the fitted preview scale distinguishable.
    if ws and ws.unitSide and P.kind=="Unit" and not P.source then
        local prefix=info.options[P.mode].."  ·  "
        if string.sub(caption,1,string.len(prefix))==prefix then
            caption=string.sub(caption,string.len(prefix)+1)
        end
    end
    caption,suffix=P:SampleText(caption),P:SampleText(suffix)
    local limit=P.limit or 786
    local full=caption..suffix
    -- Preserve the scale at the right and expose any hidden detail without
    -- making the rest of the preview intercept clicks.
    suffix=DFUI.TruncateToWidth(suffix,limit,P.caption)
    local shown=DFUI.TruncateToWidth(caption,limit-DFUI.MeasureWidth(suffix,P.caption),P.caption)..suffix
    P.caption:SetText(shown)
    P.captionTip:Hide()
    P.captionTip.full=nil
    if shown~=full then
        P.captionTip.full=full
        P.captionTip:Show()
    end
    for name,picker in pairs(P.pickers) do
        if name==P.kind and (S.base.workspace or P.usePicker) then
            picker.selectedValue=info.options[P.mode]
            local label=plates and plates:ModeLabel(P.mode) or DFUI.L(picker.selectedValue)
            if S.base.workspace then
                picker.text:SetText(label)
                T.FitCaption(picker.text,picker:GetWidth()-22,T.GUIFont(),T.ScaledSize(13),"")
            else DFUI.gui.SettingsSkin.ChoiceLabel(picker,label) end
            picker:Show()
        else picker:Hide() end
    end
end
-- Preview-only targets are anchored to the pooled artwork. They follow FitContent
-- and canvas scale without ever binding a unit, action or saved setting.
function P:Repaint()
    refresh()
end
DFUI_Libs.libnameplate.onVisibilityChanged=function()
    if P.shown and P.kind=="Plate" then P:Repaint() end
end

function P:Hit(region,index,action)
    self.hits=self.hits or {}
    self.hitCount=self.hitCount+1
    local b=self.hits[self.hitCount]
    if not b then
        b=CreateFrame("Button",nil,self.canvas)
        self.hits[self.hitCount]=b
        local flash=b:CreateTexture(nil,"HIGHLIGHT")
        flash:SetAllPoints(b)
        flash:SetTexture(1,.84,.48,.21)
        flash:SetBlendMode("ADD")
        b:SetScript("OnClick",function()
            if not P.shown or not b:IsShown() or P.ask:IsShown() then return end
            if b.action then
                if b.action(b.index) then return end
            elseif P.kind=="Raid" then P.focusGroup=b.index
            else P.focusButton=b.index end
            refresh()
        end)
    end
    b.index,b.action=index,action
    b:SetAllPoints(region)
    b:Show()
end

local function layoutMode(kind,mode)
    if kind=="Bars" and (mode==4 or mode==5) then return "sideBar" end
    if kind=="Tooltip" and mode>=3 then return "gear" end
    if kind=="Raid" and mode==3 then return "group" end
    if kind=="Assist" and mode>=3 then return "warning" end
end

function P:Select(kind,mode,key)
    if not self.shown or not kind then return end
    if kind=="Plate" and S.base.workspace and S.base.workspace.v2 and mode and mode>7 then return end
    if not scenes[kind] or (mode and not scenes[kind].options[mode]) then return end
    if self.kind~=kind or (mode and self.mode~=mode) then
        self:ReleasePageInputs()
        self.coolTime,self.coolElapsed=nil,nil
    end
    self.editKey=key
    if kind=="Unit" and key then
        self.auraView=DFUI.defaults.Auras[key]~=nil
    end
    if self.kind~=kind then self.source=nil self.mode=1 end
    self.kind,self.mode=kind,mode or self.mode
    if kind==self.pageKind then
        state[kind].mode=self.mode
        state[kind].topic=S.topicPage and S.topicPage.current
        -- An offset is previewed on the unit frame. Restore that context
        -- when returning from another tab until the user switches controls.
        if kind=="Unit" then
            state.Unit.offsetKey=key and string.find(key,"Aura[XY]$") and key or nil
        end
        if kind=="Tooltip" and self.mode<=2 then state[kind].unitMode=self.mode end
        if self.detailView~=layoutMode(kind,self.mode) then self:Layout() end
    end
    if not canCopy() then self.source=nil end
    self.ask:Hide()
    refresh()
end

local copies={
    Unit={"AuraSize","AuraSpacing","AurasPerRow","GrowRight","TimerFontSize","TimerStyle","ShowSpiral"},
    Bars={"Scale","Spacing","Alpha","Grid"},
}
function P:Copy()
    if not self.shown or not canCopy() or not self.source or self.mode==self.source then return end
    local m=self.kind=="Unit" and "Auras" or "Bars"
    local keys=m=="Auras" and self.units or self.bars
    local src,dst=keys[self.source],keys[self.mode]
    local workspace,failed=S.base.workspace,nil
    if workspace then workspace.batch=true workspace:Invalidate() end
    self.source=nil
    self.ask:Hide()
    for _,suffix in ipairs(copies[self.kind]) do
        local k=dst..suffix
        local v=DFUI:GetTempDB(m,src..suffix)
        if v~=nil and DFUI:GetTempDB(m,k)~=v then
            if S:Write(m,k,v)==false then failed=true end
            S:Sync(S.entries[m.."."..k])
        end
    end
    if workspace then workspace.batch=nil end
    refresh()
    if workspace and failed then workspace:Feedback("应用失败，请重载重试","error") end
end

local function jumpObject()
    if S.detail or S.base.workspace then return end
    local keys=P.kind=="Unit" and P.units or P.bars
    local id
    if P.kind=="Unit" then
        id=({"Player.frameScale","Target.frameScale","Mini.petFrameScale","Mini.partyFrameScale",
            "Auras.buffBarMode","Mini.totFrameScale","Focus.focusFrameScale","Shield.shieldGlow","Player.combatGlow","Player.restingGlow","Colors.colorScheme","HealPredict.predictOverheal","Dispel.solo"})[P.mode]
        -- Switching the unit while editing auras keeps the equivalent aura controls in view.
        local page=S.topicPage
        local current=page and page.first and page.first[page.current]
        if current and current.m=="Auras" and P.mode<=4 then id="Auras."..keys[P.mode].."Buffs" end
    elseif P.kind=="Bars" then
        id=({[6]="Bars.petbarScale",[7]="Bars.shapeshiftScale",[8]="Bars.gryphoonScale",[9]="ComboPoints.scale"})[P.mode]
            or "Bars."..keys[P.mode]..(P.mode==1 and "BG" or "Show")
    elseif P.kind=="Plate" then id="Nameplates.renderMode"
    elseif P.kind=="Cast" then id=P.mode==4 and "TargetCast.showBar" or "Cast.barWidth"
    else return end  -- Changing raid sample size keeps the current settings section.
    local r=S.entries[id]
    S.selected=nil
    if r and r.tab==S.base.selectedTab and r.widget then
        S:RevealTopic(r,true)
        state[P.kind].topic=S.topicPage and S.topicPage.current
        S.base:SyncScrollRange(r.top-70)
        S:Flash(r.widget)
        S.selected=r
    end
end

function P:StylePanel(panel,opacity)
    panel:SetBackdropBorderColor(.46,.38,.28,.14)
    panel:SetBackdropColor(.13,.115,.105,opacity or DFUI:GetTempDB("GUI-Dragonflight","sideView") or .3)
end
-- Raid-specific controls live below the common grid.
function P:BuildRaidDock()
    local dock=CreateFrame("Frame",nil,self.pageDock)
    self.raidDock=dock
    dock:SetAllPoints(self.pageDock)
    local combat=T.CreateIndiCheckbox(dock,nil,"模拟战斗")
    dock.combat=combat
    T.CheckboxArea(combat,0,87,4)
    combat:SetChecked(true)
    combat:SetScript("OnClick",function()
        P.raidCalm=not combat:GetChecked()
        refresh()
    end)
    local function step(dir,x)
        local b=T.CreateButton(dock,dir<0 and "<" or ">",26,24,true)
        DFUI.gui.SettingsSkin.Button(b,true)
        b:SetPoint("TOP",dock,"TOP",x,-46)
        b:SetScript("OnClick",function()
            P.focusGroup=math.mod((P.focusGroup or 2)+dir+7,8)+1
            refresh()
        end)
        return b
    end
    dock.prev,dock.next=step(-1,-85),step(1,85)
    dock.group=T.CreateText(dock,"body")
    dock.group:SetPoint("TOP",dock,"TOP",0,-50)
    local path=T.GUIFont()
    dock.group:SetFont(path,DFUI.Typography.Fit("第 8 小队 / 共 8 队",136,path,T.ScaledSize(13),"",10),"")
    dock.legend=T.CreateText(dock,"note")
    dock:Hide()
end
function P:MarkRaidChoice(b,selected)
    DFUI.gui.SettingsSkin.Tab(b,selected)
end
function P:SyncRaidDock()
    local dock=self.raidDock
    local d=S.raidCard.draft or DFUI.tempDB.Raid
    local legend="|cffffd13d□ 目标|r"
    if not self.raidCalm then
        if d.aggro then legend=legend.."   |cffff6666● 仇恨|r" end
        if d.prediction and DFUI.tempDB.HealPredict.enabled then legend=legend.."   |cff66ff66治疗预读|r" end
    end
    if self.detailView=="group" then
        dock.prev:Show() dock.next:Show() dock.group:Show()
        dock.group:SetText(string.format(DFUI.L("第 %d 小队 / 共 8 队"),self.focusGroup or 2))
    else dock.prev:Hide() dock.next:Hide() dock.group:Hide() end
    dock.legend:SetText(P:SampleText(legend))
end
local function chooseSample(key,mode)
    local ws=S.base.workspace
    if key=="Plate" and ws and ws.v2 and ws.candidate then ws.manualSample=true end
    if key=="Plate" and mode>=8 and DFUI.Plates:SelectScene(mode-7) then return end
    P:Select(key,mode)
    jumpObject()
end
function P:EnsurePicker(key)
    local samplesOnly=key=="Plate" and S.base.workspace and S.base.workspace.v2
    if self.pickers[key] and (not samplesOnly or self.pickers[key].samplesOnly) then return self.pickers[key] end
    if self.pickers[key] then self.pickers[key]:Hide() end
    local options=scenes[key].options
    if samplesOnly then
        options={}
        for i=1,7 do options[i]=scenes.Plate.options[i] end
    end
    local picker=T.CreateIndiDropDown(self.panel,nil,options,132,26,function(value)
        for mode,label in ipairs(options) do
            if label==value then chooseSample(key,mode) return end
        end
    end)
    if key=="Plate" then
        picker:SetChoiceHover(function(_,index)
            DFUI.Plates:HoverScene(index and DFUI.PlateSettings.sceneOrder[index-7] or nil)
        end)
        picker.choiceLabel=function(value,index)
            if not index then for i,v in ipairs(options) do if value==v then index=i break end end end
            return index and DFUI.PlateSettings:ModeLabel(index) or value
        end
    end
    self.pickers[key]=picker
    picker.samplesOnly=samplesOnly
    return picker
end
function P:Build()
    local panel=CreateFrame("Frame",nil,S.base.mainFrame)
    self.panel=panel
    panel:Hide()
    DFUI.gui.SettingsSkin.Inset(panel,.06)
    local top=DFUI.gui.SettingsSkin.Divider(panel,1,0)
    local bottom=DFUI.gui.SettingsSkin.Divider(panel,1,0,nil,true)
    for _,line in ipairs({top,bottom}) do line:SetVertexColor(.85,.72,.55,.66) end
    self:StylePanel(panel)
    local canvas=CreateFrame("Frame",nil,panel)
    self.canvas=canvas
    canvas:SetWidth(1) canvas:SetHeight(1)
    canvas:EnableMouse(false)
    self.labels=CreateFrame("Frame",nil,canvas)
    self.labels:SetAllPoints(canvas)
    self.labels:SetFrameLevel(canvas:GetFrameLevel()+3)
    self.labels:EnableMouse(false)
    self.caption=T.CreateText(panel,"note")
    self.caption:SetPoint("BOTTOM",panel,"BOTTOM",0,8)
    self.captionTip=CreateFrame("Frame",nil,panel)
    self.captionTip:SetAllPoints(self.caption)
    self.captionTip:EnableMouse(true)
    self.captionTip:SetScript("OnEnter",function() clippedTip(this,this.full) end)
    self.captionTip:SetScript("OnLeave",leaveTip)
    self.captionTip:SetScript("OnHide",leaveTip)
    self.captionTip:Hide()
    self.pickers={}
    local function button(name,w,fn)
        local b=T.CreateButton(panel,name,w,26,true,DFUI.Typography.gold)
        DFUI.gui.SettingsSkin.Button(b,true)
        b:SetScript("OnClick",fn)
        return b
    end
    local function cycle(step)
        local low,high=1,table.getn(scenes[P.kind].options)
        if P.kind=="Plate" and S.base.workspace and S.base.workspace.v2 then high=7 end
        if P.source then
            if P.kind=="Unit" then high=4 else low,high=2,5 end
        end
        local nextMode=P.mode+step
        if nextMode>high then nextMode=low elseif nextMode<low then nextMode=high end
        chooseSample(P.kind,nextMode)
    end
    self.resize=button("放大",60,function()
        local base=S.base
        T.CloseDropDown()
        if base.workspace then P.large=not P.large base.workspace:Refresh() return end
        P.large=not P.large
        state[P.pageKind].large=P.large
        P:Layout()
        refresh()
    end)
    self.previous=button("<",27,function() cycle(-1) end)
    self.object=button(">",27,function() cycle(1) end)
    self.copy=button("",110,function()
        if not P.source then P.source=P.mode refresh()
        elseif P.source==P.mode then P.source=nil refresh()
        else
            local options=scenes[P.kind].options
            T.CloseDropDown()
            P.question:SetText(DFUI.L(options[P.source]).." → "..DFUI.L(options[P.mode]).."    "..DFUI.L("覆盖目标样式？"))
            T.FitCaption(P.question,math.max(100,panel:GetWidth()-26),T.GUIFont(),T.ScaledSize(14),"")
            P.ask:Show()
        end
    end)
    local ask=CreateFrame("Frame",nil,panel)
    self.ask=ask
    ask:SetFrameLevel(panel:GetFrameLevel()+6)
    ask:SetAllPoints(panel)
    ask:EnableMouse(true)
    ask:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    ask:SetBackdropColor(.055,.042,.034,1)
    self.question=T.CreateText(ask,"body")
    self.question:SetPoint("CENTER",ask,"CENTER",0,25)
    ask:SetScript("OnEnter",function() clippedTip(ask,P.question.dfFullCaption) end)
    ask:SetScript("OnLeave",leaveTip)
    ask:SetScript("OnHide",leaveTip)
    local yes=T.CreateButton(ask,"确认复制",104,28)
    yes:SetPoint("CENTER",ask,"CENTER",-56,-22)
    yes:SetScript("OnClick",function() P:Copy() end)
    local cancel=T.CreateButton(ask,"取消",104,28)
    cancel:SetPoint("CENTER",ask,"CENTER",56,-22)
    cancel:SetScript("OnClick",function() P.source=nil ask:Hide() refresh() end)
    ask:Hide()
end
function P:PreviewGrid(dock,panel,w,h,top,bottom)
    local gridW,gridH=w-24,h-top-bottom
    local nx,ny=math.floor(gridW/26),math.floor(gridH/26)
    dock.lines=dock.lines or {}
    for i=1,math.max(nx+ny,table.getn(dock.lines)) do
        local line=dock.lines[i]
        if not line then
            line=dock:CreateTexture(nil,"BACKGROUND")
            line:SetTexture(.86,.74,.52,.032)
            dock.lines[i]=line
        end
        if i>nx+ny then line:Hide()
        else
            local vert=i<=nx
            local x=vert and math.floor((gridW-(nx-1)*26)/2)+(i-1)*26 or 0
            local y=not vert and math.floor((gridH-(ny-1)*26)/2)+(i-nx-1)*26 or 0
            line:SetWidth(vert and 1 or gridW)
            line:SetHeight(vert and gridH or 1)
            line:ClearAllPoints()
            line:SetPoint("TOPLEFT",panel,"TOPLEFT",12+x,-top-y)
            line:Show()
        end
    end
end
-- One header, grid and sample pool for both orientations.
function P:PageLayout(kind)
    local panel=self.panel
    if not self.pageDock then
        local dock=CreateFrame("Frame",nil,panel)
        self.pageDock=dock
        dock:SetAllPoints(panel)
        dock.title=T.CreateText(dock,"groupTitle")
        dock.title:SetPoint("TOPLEFT",dock,"TOPLEFT",15,-17)
        dock.rule=DFUI.gui.SettingsSkin.Divider(dock,15,25)
        dock.rule:ClearAllPoints()
        dock.rule:SetPoint("LEFT",dock.title,"RIGHT",14,0)
        dock.rule:SetPoint("RIGHT",dock,"RIGHT",-15,0)
        dock.buttons={}
        for i=1,3 do
            local b=T.CreateButton(dock,"",70,28,true)
            dock.buttons[i]=b
            b:SetScript("OnClick",function() P:Select(P.pageKind,b.mode) end)
        end
        dock.lines={}
        for i=1,48 do
            local line=dock:CreateTexture(nil,"BACKGROUND")
            line:SetTexture(.86,.74,.52,.032)
            dock.lines[i]=line
        end
    end
    local dock=self.pageDock
    local info=scenes[kind]
    local raid=kind=="Raid"
    self.detailView=layoutMode(kind,state[kind].mode)
    local sideBar=self.detailView=="sideBar"
    local group=self.detailView=="group"
    local wide=info.wide and not sideBar
    local side=not self.large and not wide and not S.detail
        and not (kind=="Assist" and S.topicPage.current=="全部")
    local unit=side and kind=="Unit"
    local w=side and (raid and 424 or unit and 313 or 354) or 840
    local h=side and 524 or wide and 196 or 294
    local expanded=(wide or kind=="Unit" or kind=="Plate") and 319 or 424
    if self.large then h=expanded end
    -- The full plate editor also reserves space for its style manager.
    if S.detail then h=self.large and 240 or 176 end
    self.pageSide=side
    panel:ClearAllPoints()
    panel:SetWidth(w) panel:SetHeight(h)
    if side then panel:SetPoint("TOPRIGHT",S.base.mainFrame,"TOPRIGHT",unit and -41 or -26,-70)
    else panel:SetPoint("TOP",S.base.mainFrame,"TOP",0,S.detail and -55 or -58) end

    local n=table.getn(info.options)
    local scoped=kind=="Tooltip" and S.topicPage and S.topicPage.current~="全部"
    local offset=scoped and self.detailView=="gear" and 2 or 0
    if scoped then n=2 end
    self.usePicker=n>3
    local second=side and not raid
    local top=(second or group) and 80 or 46
    local bottom=unit and 80 or raid and side and 58 or 30
    self.limit,self.room=w-(raid and 40 or 36),h-top-bottom-10
    -- A tall sample must still gain space when moved from the side to the top.
    if side and not sideBar then self.room=expanded-100 end
    self.canvas:ClearAllPoints()
    self.canvas:SetPoint("CENTER",panel,"CENTER",0,(bottom-top)/2)
    local function at(widget,x,y)
        widget:ClearAllPoints()
        widget:SetPoint("TOPLEFT",panel,"TOPLEFT",x,-y)
    end
    local function fit(fs,value,size,width)
        local path=T.GUIFont()
        DFUI.Typography.Shadow(fs)
        fs:SetText(P:SampleText(value))
        T.FitCaption(fs,width,path,T.ScaledSize(size),"")
    end
    at(self.resize,w-74,11)
    at(self.copy,w-190,11)
    self.copy:SetWidth(110)
    if unit then
        at(self.copy,49,h-71)
        at(self.resize,174,h-71)
        self.resize:SetWidth(90)
    else self.resize:SetWidth(60) end
    self.caption:ClearAllPoints()
    self.caption:SetPoint("BOTTOM",panel,"BOTTOM",0,unit and 20 or 8)
    if group then self.resize:SetWidth(82) at(self.resize,w-94,11) end
    fit(self.resize.text,DFUI.L(self.large and "还原" or group and "只看小队" or "放大"),13,self.resize:GetWidth()-12)
    local title=unit and "实时预览" or DFUI.L(info.title)..(GetLocale()=="zhCN" and "" or " ")..DFUI.L("预览")
    local page=S.topicPage
    local first=page and page.first and page.first[page.current]
    if kind=="Unit" and first and first.m=="Auras" and state.Unit.mode<=4 then title="光环排列预览" end
    if self.detailView=="gear" then title="装备预览" end
    if sideBar then title="侧边动作条" end
    if self.detailView=="warning" then title="危险警报预览" end
    if raid then title=DFUI.Tweaks:Own(50) and "DFUI 预览" or "DFUI 模拟预览" end
    if unit then dock.rule:Show() else dock.rule:Hide() end
    fit(dock.title,title,14,side and (raid and 125 or 144) or 222)
    if n>3 then
        local x,y=math.floor((w-194)/2),second and 46 or 11
        at(self.previous,x,y)
        at(self:EnsurePicker(kind),x+31,y)
        at(self.object,x+167,y)
        self.previous:Show() self.object:Show()
    else
        self.previous:Hide() self.object:Hide()
    end
    local step=raid and (group and 59 or 66) or side and math.floor((w-28)/n) or 105
    local start=second and 16 or w-(group and 100 or 80)-n*step
    for i,button in ipairs(dock.buttons) do
        if n<=3 and i<=n then
            button.mode=i+offset
            local label=raid and ({"单人","5 人","40 人"})[i] or info.options[button.mode]
            fit(button.text,label,12,step-14)
            button:SetWidth(step-4)
            at(button,start+(i-1)*step,second and 45 or 10)
            button:Show()
        else button:Hide() end
    end
    self:PreviewGrid(dock,panel,w,h,top,bottom)
    if raid then
        if not self.raidDock then self:BuildRaidDock() end
        local combat,legend=self.raidDock.combat,self.raidDock.legend
        combat:ClearAllPoints()
        legend:ClearAllPoints()
        if side then
            combat:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",16,31)
            legend:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-16,33)
        else
            combat:SetPoint("TOPLEFT",panel,"TOPLEFT",176,-14)
            legend:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-292,-17)
        end
        self.raidDock:Show()
    elseif self.raidDock then self.raidDock:Hide() end
    if side and (group or self.detailView=="gear") then
        if not dock.hint then dock.hint=T.CreateText(dock,"note") end
        dock.hint:ClearAllPoints()
        dock.hint:SetPoint("BOTTOM",panel,"BOTTOM",0,bottom+6)
        fit(dock.hint,group and "点击成员查看所在小队" or "调整设置时，预览会切换到对应的装备",11,w-34)
        dock.hint:Show()
    elseif dock.hint then dock.hint:Hide() end
    dock:Show()
end
function P:Viewport(show)
    -- Switching from a folded preview to a topic without one still resizes the rows.
    if not show and not self.shown then self:Layout() return end
    if show and not self.panel then self:Build() end
    self.shown=show
    if show then
        -- A page reuses the previous canvas. Reveal it only after Select has
        -- drawn the new scene so an interrupted layout cannot show stale art.
        if self.pageKind then self.panel:Hide() else self.panel:Show() end
    else
        self:ReleasePageInputs()
        clear()
        self.panel:Hide()
        self.source=nil
        self.ask:Hide()
        self.pageKind,self.pageSide,self.limit,self.detailView=nil,nil,nil,nil
        if self.pageDock then self.pageDock:Hide() end
        if self.raidDock then self.raidDock:Hide() end
    end
    self:Layout()
end
function P:ContentTop()
    if not self.shown or self.pageSide then return 60 end
    return self.panel:GetHeight()+(S.detail and 61 or 66)
end
function P:Layout()
    local base=S.base
    if base.workspace then return end
    local scroll=base.scrollFrame
    local r=not S.detail and S.selected
    local y=r and r.tab==base.selectedTab and r.top and r.top-scroll:GetVerticalScroll()
    local visible=y and y>=0 and y<scroll:GetHeight()
    local wasRaid=self.docked
    self.docked=self.pageKind=="Raid"
    if self.pageKind then self:PageLayout(self.pageKind) end
    local folded=self.folded and S.topicPage and S.topicPage.tab>=7 and S.topicPage.tab<=15 and not S.detail
    base:FitContent(folded)
    local offset=scroll:GetVerticalScroll()
    local inset=self.pageSide and (self.docked and 484 or 414) or 54
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT",base.mainFrame,"TOPLEFT",10,-self:ContentTop())
    scroll:SetPoint("BOTTOMRIGHT",base.mainFrame,"BOTTOMRIGHT",-inset,28)
    if self.docked or wasRaid then S.raidCard:Columns(self.docked and self.pageSide) end
    local position=S:PreviewColumns(self.pageSide,offset,folded)
    scroll:UpdateScrollChildRect()
    if visible and (r.top<position or r.top-position+36>scroll:GetHeight()) then
        position=r.top-math.min(70,scroll:GetHeight()/3)
    end
    base:SyncScrollRange(position)
    if S.detail then S.detail:Layout() end
    self.toggle.text:SetText(self.shown and DFUI.L("收起预览") or DFUI.L("展开预览"))
end

function P:Tab(tab,requested)
    if not self.toggle or not S.base or S.base.workspace then return end
    local page=S.topicPage
    local topic=page and page.tab==tab and page.current
    local kind=requested or pageScene(tab,topic)
    if not kind then
        self.folded=nil
        self:Viewport(false)
        self.toggle:Hide()
        return
    end
    if combined[tab] and not S.detail then combined[tab]=kind end
    local pref=state[kind]
    if pref.foldedTopic~=topic then pref.foldedKey=nil end
    -- Reopening a tab keeps manual choices. Changing the editing topic follows it.
    if kind=="Cooldown" and pref.topic~=topic then
        if topic=="距离提示" then pref.mode=2 elseif topic=="冷却数字" then pref.mode=1
        elseif topic=="个人战斗资源条" then pref.mode=4 end
        pref.topic=topic
    elseif kind=="Assist" and pref.topic~=topic then
        local L=DFUI.Assist.L
        if topic==L.grpSafety then pref.mode=3 elseif topic==L.grpUI then pref.mode=1 end
        pref.topic=topic
    end
    if kind=="Tooltip" and topic and pref.topic~=topic then
        if topic=="装备与对比" then pref.mode=3
        elseif topic=="鼠标提示" then pref.mode=pref.unitMode or 1 end
        pref.topic=topic
    end
    if (kind=="Unit" or kind=="Bars") and topic and pref.topic~=topic then
        pref.offsetKey=nil
        local first=page.first[topic]
        if first then
            local _,mode=route(first.m,first.k)
            if first.m=="Shield" then mode=8 elseif first.m=="HealPredict" then mode=12 end
            pref.mode=mode or 1
        end
        pref.topic=topic
    end
    self.toggle:Show()
    self.large=pref.large or false
    self.folded=pref.folded
    self.pageKind=not pref.folded and kind or nil
    self:Viewport(not pref.folded)
    if self.shown then
        self:Select(kind,pref.mode,pref.foldedKey or pref.offsetKey)
        pref.foldedKey,pref.foldedTopic=nil,nil
        self.panel:Show()
    else self.toggle.text:SetText(DFUI.L("展开预览")) end
end
function P:Close()
    self.folded=nil
    if self.shown then self:Viewport(false) end
end
function P:Toggle()
    local base=S.base
    if base.workspace then base.workspace:ToggleSample() return end
    local tab=base.selectedTab
    local kind=pageScene(tab,S.topicPage and S.topicPage.current)
    if not kind then return end
    T.CloseDropDown()
    local selected=not S.detail and S.selected
    S:Dismiss()
    S.selected=selected
    local pref=state[kind]
    pref.folded=self.shown and base.mainFrame:IsShown() or false
    -- A mode alone cannot distinguish unit offsets from the aura grid.
    if pref.folded then
        pref.foldedKey=self.editKey
        pref.foldedTopic=S.topicPage and S.topicPage.current
    end
    if not base.mainFrame:IsShown() then base:OpenConfig(tab) else self:Tab(tab) end
end
function P:Init(base)
    self.toggle=T.CreateButton(base.mainFrame,"展开预览",96,25,true)
    DFUI.gui.SettingsSkin.Button(self.toggle,false)
    self.toggle:SetPoint("TOPRIGHT",base.mainFrame,"TOPRIGHT",-41,-20)
    self.toggle:SetScript("OnClick",function() P:Toggle() end)
    T.ButtonRole(self.toggle,"button")
    self:Tab(base.selectedTab)
end

-- In an unfiltered list, edits decide which preview owns the shared viewport.
local function followCombined(kind)
    local tab=S.base.selectedTab
    if combined[tab] and scenes[kind] and scenes[kind].tab==tab and not S.base.workspace
        and S.topicPage and S.topicPage.current=="全部" and combined[tab]~=kind then
        P:Tab(tab,kind)
    end
end
local function rememberFolded(kind,mode,key)
    if not kind or not mode or P.shown or not state[kind].folded then return end
    local page=S.topicPage
    local tab=S.base.selectedTab
    if kind~=pageScene(tab,page and page.current) then return end
    local pref=state[kind]
    pref.mode,pref.foldedKey,pref.foldedTopic=mode,key,page and page.current
end
function S:Follow(r)
    local kind,mode=route(r.m,r.k)
    followCombined(kind)
    rememberFolded(kind,mode,r.k)
    if P.shown then
        if P.pageKind and P.pageKind~=kind then return end
        P:Select(kind,mode,r.k)
    end
end
function S:OnEdit(m,k)
    if self.base and self.base.workspace then
        local w=self.base.workspace
        if w.writingGroup then return end
        if not self.base.mainFrame:IsShown() then return end
        if m=="full" and w.current.name=="完整姓名板" and not w.searching then
            local rec=self.entries["full."..k]
            local row=rec and w.rows[rec.id]
            -- Avoid remounting the entire editor on every picker tick.
            if row and rec.kind=="color" and row:IsShown() and self:CanEditPlate(rec) then
                row:Sync(DFUI.Plates.active.config)
                w:Actions(row,rec)
            else w:Refresh() end
        end
        if P.shown then
            local scene,mode=route(m,k)
            if scene==P.kind then P:Select(scene,mode,k)
            elseif P.kind=="Raid" and (m=="Colors" or m=="HealPredict") then P:Select("Raid") end
        end
        return
    end
    if not self.base then return end
    local scene,mode=route(m,k)
    if self.base.mainFrame:IsShown() then
        followCombined(scene)
        rememberFolded(scene,mode,k)
    end
    if not P.shown or not scene then return end
    local record=self.entries[m.."."..k]
    if record and record.tab~=self.base.selectedTab and m~="full" then
        if P.kind=="Raid" and (m=="Colors" or m=="HealPredict") then P:Select("Raid") end
        return
    end
    if P.pageKind and P.pageKind~=scene then return end
    P:Select(scene,mode,k)
end
