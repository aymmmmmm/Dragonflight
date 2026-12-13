-- The panel owns the sample viewport. A separate selection never changes a unit or action slot.
local P,S,T=DFUI.gui.Samples,DFUI.gui.Settings,DFUI.tools
P.units={"player","target","pet","party","buffBar","tot","focus","overflow","combat","resting","colors","overheal"}
P.bars={"mainBar","multiBarOne","multiBarTwo","multiBarThree","multiBarFour","petbar","shapeshift","orbs","combo"}
local scenes={
    Raid={tab=5,title="团队",options={"单人","五人队","四十人团"}},
    Cast={tab=9,title="施法条",options={"普通施法","引导","中断","目标施法"}},
    Unit={tab=14,title="头像",options={"玩家","目标","宠物","队伍","独立增益栏","目标的目标","焦点","满血护盾","战斗","休息","职业与资源","过量治疗"}},
    Bars={tab=7,title="动作条",options={"主动作条","左下动作条","右下动作条","左侧动作条","右侧动作条","宠物动作条","姿态条","血球与蓝球","连击点"}},
    Plate={tab=9,title="姓名板",options={"敌对玩家","友方玩家","未选中","敌对生物"}},
}
local tabs={[5]="Raid",[7]="Bars",[9]="Cast",[14]="Unit"}
for kind,info in pairs(P.pages) do scenes[kind]=info end
local folded,lastMode={},{}
local interfaceScene="Tooltip"
local function pageScene(tab)
    local page=S.topicPage
    local topic=page and page.tab==tab and page.current
    if tab==11 then
        if topic=="拾取与投骰" then return "Loot" end
        if topic=="提示与装备" then return "Tooltip" end
        if topic=="全部" then return interfaceScene end
    elseif tab==17 then
        local L=DFUI.Assist.L
        if topic==L.grpUI or topic==L.grpSafety or topic=="全部" then return "Assist" end
    elseif tab~=13 or topic~="世界地图" then return P.pageTabs[tab] end
end
local function prefixIndex(keys,k)
    for i,prefix in ipairs(keys) do if string.sub(k,1,string.len(prefix))==prefix then return i end end
end
local function route(m,k)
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
    if m=="ItemCompare" or m=="Character" then return "Tooltip",3 end
    if m=="Tooltip" then return "Tooltip",P.kind=="Tooltip" and P.mode==2 and 2 or 1 end
    if m=="Assist" then
        if k=="safeHealth" then return "Assist",3 end
        if k=="uiCombatAlert" or k=="uiAttackBar" then return "Assist",1 end
        if k=="targetArrowStyle" or k=="uiTargetArrow" or k=="uiMobInfo" or k=="masterOn" then return "Assist" end
        return
    end
    if m=="Xprep" then
        if k=="showXpOnGain" then return "Xprep",3 end
        if k=="showRepOnGain" or k=="autoTrack" then return "Xprep",4 end
        if string.find(k,"Text") or k=="barFont" then return "Xprep",2 end
        if string.find(k,"^hover") then return "Xprep",1 end
    end
    if P.pages[m] then return m end
    if m=="Raid" then
        if string.find(k,"^track") then return "Raid",1 end
        if k=="partyMode" or k=="hideParty" or k=="pets" or k=="smartCenter" or k=="rangeAlpha" then return "Raid",2 end
        if k=="flow" or k=="gap" or k=="combat" or k=="lowMana" then return "Raid",3 end
        return "Raid"
    end
    if m=="Cast" then return "Cast" end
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
    if m=="Auras" then return "Unit",prefixIndex(P.units,k) end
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
        if not mode and (string.find(string.lower(k),"gryphoon") or string.find(k,"^paging")) then mode=1 end
        if not mode and P.kind=="Bars" and P.mode<=5 then mode=P.mode end
        return "Bars",mode or 1
    end
    if m=="Orbs" then return "Bars",8 end
    if m=="ComboPoints" then return "Bars",9 end
    if m=="Cooldowns" or m=="RangeIndicator" then return "Bars",1 end
    if m=="full" then return "Plate",S:PlateMode(k) end
    if m=="Nameplates" or (m=="Ui" and k=="showPlates") then return "Plate" end
end

local function clear()
    if P.plateOutline then P.plateOutline:Hide() end
    P.canvas:SetScript("OnUpdate",nil)
    for i=1,P.nt or 0 do P.textures[i]:Hide() end
    for i=1,P.nf or 0 do P.texts[i]:Hide() end
    for i=1,P.ns or 0 do P.spirals[i]:Hide() end
    P.ns=0
    P.nt,P.nf,P.factor,P.requested=0,0,1,1
    P.canvas:SetScale(1)
    P.canvas:SetAlpha(1)
end
local function canCopy()
    return (P.kind=="Unit" and P.mode<=4 and DFUI.tempDB.Auras.enabled)
        or (P.kind=="Bars" and P.mode>=2 and P.mode<=5 and DFUI.tempDB.Bars.enabled)
end
local function refresh()
    if not P.shown then return end
    clear()
    local info=scenes[P.kind]
    local caption=P[P.kind](P,P.mode)
    if P.pages[P.kind] then caption="模拟  ·  "..caption end
    if P.pageKind then
        for i,b in ipairs(P.pageDock.buttons) do P:MarkRaidChoice(b,i==P.mode) end
    elseif P.docked then
        P:SyncRaidDock()
    elseif P.kind=="Raid" and not DFUI.Tweaks:Own(50) then caption="DFUI 预览 · "..caption end
    if P.kind=="Raid" and P.mode==2 then
        local raid=DFUI.tempDB.Raid
        caption=caption..(raid.partyMode and "  ·  小队启用" or "  ·  小队未启用")..(raid.hideParty and "  ·  隐藏原生队伍" or "")
        if P.editKey=="pets" then caption=(raid.pets and "宠物格开启" or "宠物格关闭").."  ·  "..caption end
    end
    if P.kind=="Raid" and P.editKey=="clique" then
        caption=(not DFUI.tempDB.Raid.clique and "默认点击" or
            Clique and type(Clique.OnClick)=="function" and "Clique 已接入" or "未检测到 Clique，保留默认点击").."  ·  "..caption
    end
    if P.kind=="Plate" and P.editKey=="showPlates" then
        caption=(DFUI.tempDB.Ui.showPlates and "仅战斗显示" or "不限制战斗状态").."  ·  "..caption
    end
    if P.kind~="Cast" then P:FitContent() end
    if P.kind=="Unit" and (P.editKey=="shieldAutoCalibrate" or P.editKey=="shieldTalentFix"
        or P.editKey=="shieldTrackWards" or P.editKey=="shieldDebug") then
        caption=caption.."  ·  样例使用固定吸收量，实际数值与日志需进游戏验证"
    end
    local suffix=P.factor<P.requested-.001 and "  ·  适配预览区" or ""
    if (P.kind=="Plate" or S.base.workspace) and P.large and P.nt>0 and suffix=="" then suffix="  ·  2 倍预览" end
    if not P.docked and canCopy() then
        P.copy:Show()
        P.copy.text:SetText(P.source and (P.source==P.mode and "取消复制" or "应用样式") or "复制样式")
        if P.source then caption="来源  "..info.options[P.source].."    切换对象后应用，仅复制外观与布局" end
    else P.copy:Hide() end
    if S.base.workspace and P.nt>0 and (P.large or suffix~="") then
        local percent=math.floor(P.factor*100+.5)
        suffix=(P.large and "  ·  放大" or "")..(P.factor<P.requested-.001 and "  ·  适配" or "  ·  ")..percent.."%"
    end
    P.caption:SetText(DFUI.TruncateToWidth(caption,(P.limit or 786)-DFUI.MeasureWidth(suffix,P.caption),P.caption)..suffix)
    for name,picker in pairs(P.pickers) do
        if name==P.kind and not P.docked and not P.pageKind then
            picker.selectedValue=info.options[P.mode]
            picker.text:SetText(picker.selectedValue)
            if S.base.workspace then
                S.base.workspace:Font(picker.text,13,picker:GetWidth()-14)
                picker.text:SetText(DFUI.TruncateToWidth(picker.selectedValue,picker:GetWidth()-14,picker.text))
            end
            picker:Show()
        else picker:Hide() end
    end
    for name,b in pairs(P.buttons) do
        local selected=P.kind==name
        b.text:SetTextColor(unpack(selected and DFUI.Typography.selected or DFUI.Typography.white))
    end
end
function P:Select(kind,mode,key)
    if not self.shown or not kind then return end
    if not scenes[kind] or (mode and not scenes[kind].options[mode]) then return end
    if self.kind~=kind or (mode and self.mode~=mode) then self:ReleasePageInputs() end
    self.editKey=key
    if self.kind~=kind then self.source=nil self.mode=1 end
    self.kind,self.mode=kind,mode or self.mode
    if self.pages[kind] then lastMode[kind]=self.mode end
    if self.docked and kind=="Raid" then self.raidMode=self.mode end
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
    local workspace=S.base.workspace
    if workspace then workspace.batch=true workspace:Invalidate() end
    self.source=nil
    self.ask:Hide()
    for _,suffix in ipairs(copies[self.kind]) do
        local k=dst..suffix
        local v=DFUI:GetTempDB(m,src..suffix)
        if v~=nil and DFUI:GetTempDB(m,k)~=v then
            S:Write(m,k,v)
            S:Sync(S.entries[m.."."..k])
        end
    end
    if workspace then workspace.batch=nil end
    refresh()
end

local function jumpObject()
    if S.detail or S.base.workspace then return end
    local keys=P.kind=="Unit" and P.units or P.bars
    local id
    if P.kind=="Unit" then
        id=({"Player.frameScale","Target.frameScale","Mini.petFrameScale","Mini.partyFrameScale",
            "Auras.buffBarMode","Mini.totFrameScale","Focus.focusFrameScale","Shield.shieldGlow","Player.combatGlow","Player.restingGlow","Colors.colorScheme","HealPredict.predictOverheal"})[P.mode]
        -- Switching the unit while editing auras keeps the equivalent aura controls in view.
        local page=S.topicPage
        local current=page and page.first[page.current]
        if current and current.m=="Auras" and P.mode<=4 then id="Auras."..keys[P.mode].."Buffs" end
    elseif P.kind=="Bars" then
        id=({[6]="Bars.petbarScale",[7]="Bars.shapeshiftScale",[8]="Orbs.showOrbs",[9]="ComboPoints.scale"})[P.mode]
            or "Bars."..keys[P.mode]..(P.mode==1 and "BG" or "Show")
    elseif P.kind=="Plate" then id="Nameplates.renderMode"
    elseif P.kind=="Cast" then id=P.mode==4 and "TargetCast.showBar" or "Cast.barWidth"
    else return end  -- Changing raid sample size keeps the current settings section.
    local r=S.entries[id]
    S.selected=nil
    if r and r.tab==S.base.selectedTab and r.widget then
        S:RevealTopic(r)
        S.base:SyncScrollRange(r.top-70)
        S:Flash(r.widget)
        S.selected=r
    end
end

function P:StylePanel(panel)
    panel:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
    panel:SetBackdropColor(.035,.05,.07,.96)
    panel:SetBackdropBorderColor(.55,.45,.22,.9)
end
-- Reuse the sample canvas and its pools. The dock is a sibling of the scrolling
-- settings, with its own scene controls and no live unit or combat handlers.
function P:BuildRaidDock()
    local dock=CreateFrame("Frame",nil,self.panel)
    self.raidDock=dock
    dock:SetAllPoints(self.panel)
    dock.buttons={}
    dock.title=T.CreateFont(dock,13,"DFUI 预览",DFUI.Typography.gold)
    dock.title:SetPoint("TOPLEFT",dock,"TOPLEFT",16,-18)
    local function line(x,y,w,h,r,g,b,a)
        local t=dock:CreateTexture(nil,"BACKGROUND")
        t:SetTexture(r,g,b,a)
        t:SetPoint("TOPLEFT",dock,"TOPLEFT",x,-y)
        t:SetWidth(w) t:SetHeight(h)
        return t
    end
    for i=0,16 do
        local edge=i==0 or i==16
        line(12+i*25,52,1,401,.82,.69,.36,edge and .35 or .065)
        line(12,52+i*25,401,1,.82,.69,.36,edge and .35 or .065)
    end
    for i,label in ipairs({"单人","5 人","40 人"}) do
        local mode=i
        local b=T.CreateButton(dock,label,72,30)
        dock.buttons[i]=b
        b:SetPoint("TOPLEFT",dock,"TOPLEFT",184+(i-1)*76,-12)
        b:SetScript("OnClick",function() P:Select("Raid",mode) end)
    end
    local combat=T.CreateIndiCheckbox(dock,nil,"模拟战斗")
    dock.combat=combat
    combat:SetPoint("TOPLEFT",dock,"TOPLEFT",16,-462)
    T.CheckboxArea(combat,0,87,4)
    combat:SetChecked(true)
    combat:SetScript("OnClick",function()
        P.raidCalm=not combat:GetChecked()
        refresh()
    end)
    dock.legend=T.CreateFont(dock,11,"",DFUI.Typography.hint)
    dock.legend:SetPoint("TOPRIGHT",dock,"TOPRIGHT",-16,-464)
    dock:Hide()
end
function P:MarkRaidChoice(b,selected)
    b.text:SetTextColor(unpack(selected and DFUI.Typography.gold or DFUI.Typography.white))
    if selected then
        b:SetBackdropBorderColor(.95,.73,.23,1)
        b:SetBackdropColor(.35,.20,.02,.75)
    else
        b:SetBackdropBorderColor(.5,.5,.5,1)
        b:SetBackdropColor(0,0,0,.5)
    end
end
function P:SyncRaidDock()
    local dock=self.raidDock
    local d=S.raidCard.draft or DFUI.tempDB.Raid
    local legend="|cffffd343□ 目标|r"
    if not self.raidCalm then
        if d.aggro then legend=legend.."   |cffff6255● 仇恨|r" end
        if d.prediction and DFUI.tempDB.HealPredict.enabled then legend=legend.."   |cff82ed91治疗预读|r" end
    end
    dock.legend:SetText(legend)
    dock.title:SetText(DFUI.Tweaks:Own(50) and "DFUI 预览" or "DFUI 模拟预览")
    for i,b in ipairs(dock.buttons) do self:MarkRaidChoice(b,i==self.mode) end
end
function P:SetRaidDock(docked)
    if not self.raidDock and not docked then return end
    if not self.raidDock then self:BuildRaidDock() end
    self.docked=docked
    self.panel:ClearAllPoints()
    self.canvas:ClearAllPoints()
    if docked then
        self.panel:SetPoint("TOPRIGHT",S.base.mainFrame,"TOPRIGHT",-16,-70)
        self.panel:SetWidth(424) self.panel:SetHeight(512)
        self.canvas:SetPoint("CENTER",self.panel,"CENTER",0,4)
        self.limit,self.room=384,384
        self.raidDock:Show()
    else
        self.raidDock:Hide()
        self.panel:SetPoint("TOP",S.base.mainFrame,"TOP",0,-55)
        self.panel:SetWidth(840)
        self.canvas:SetPoint("CENTER",self.panel,"CENTER",0,-6)
        self.limit=nil
    end
    local function normal(b) if docked then b:Hide() else b:Show() end end
    for _,b in pairs(self.buttons) do normal(b) end
    normal(self.previous) normal(self.object) normal(self.resize)
    S.raidCard:Columns(docked)
end
function P:EnsurePicker(key)
    if self.pickers[key] then return self.pickers[key] end
    local options=scenes[key].options
    local picker=T.CreateIndiDropDown(self.panel,nil,options,132,26,function(value)
        for mode,label in ipairs(options) do
            if label==value then P:Select(key,mode) jumpObject() return end
        end
    end)
    self.pickers[key]=picker
    return picker
end
function P:Build()
    local panel=CreateFrame("Frame",nil,S.base.mainFrame)
    self.panel=panel
    panel:Hide()
    panel:SetWidth(840) panel:SetHeight(176)
    panel:SetPoint("TOP",S.base.mainFrame,"TOP",0,-55)
    self:StylePanel(panel)
    local canvas=CreateFrame("Frame",nil,panel)
    self.canvas=canvas
    canvas:SetWidth(1) canvas:SetHeight(1)
    canvas:SetPoint("CENTER",panel,"CENTER",0,-6)
    canvas:EnableMouse(false)
    self.labels=CreateFrame("Frame",nil,canvas)
    self.labels:SetAllPoints(canvas)
    self.labels:SetFrameLevel(canvas:GetFrameLevel()+3)
    self.labels:EnableMouse(false)
    self.caption=T.CreateFont(panel,11,"",{.8,.85,.9})
    self.caption:SetPoint("BOTTOM",panel,"BOTTOM",0,8)
    self.buttons,self.pickers={},{}
    local function button(name,x,w,fn)
        local b=T.CreateButton(panel,name,w,26)
        b:SetPoint("TOPLEFT",panel,"TOPLEFT",x,-10)
        b:SetScript("OnClick",fn)
        return b
    end
    for i,name in ipairs({"Raid","Cast","Unit","Bars","Plate"}) do
        local key=name
        local info=scenes[key]
        local picker=self:EnsurePicker(key)
        picker:SetPoint("TOPLEFT",panel,"TOPLEFT",528,-10)
        self.buttons[key]=button(info.title,13+(i-1)*84,81,function()
            if S.detail and key~="Plate" then S:LeavePlate() end
            -- Explicit preview requests override a previous collapse. Tab navigation
            -- alone keeps it, and Tab(5) restores the last raid size.
            if key=="Raid" and not S.base.workspace then
                P.raidFolded=false
                S.base:SelectTab(info.tab)
                return
            end
            if S.base.selectedTab~=scenes[key].tab then S.base:SelectTab(scenes[key].tab) end
            P:Select(key,1)
            jumpObject()
        end)
    end
    local function cycle(step)
        local low,high=1,table.getn(scenes[P.kind].options)
        if P.source then
            if P.kind=="Unit" then high=4 else low,high=2,5 end
        end
        local nextMode=P.mode+step
        if nextMode>high then nextMode=low elseif nextMode<low then nextMode=high end
        P:Select(P.kind,nextMode)
        jumpObject()
    end
    self.resize=button("放大",435,60,function()
        local base=S.base
        if base.workspace then P.large=not P.large base.workspace:Refresh() return end
        local r=S.selected
        local y=r and r.top-base.scrollFrame:GetVerticalScroll()
        local visible=y and y>=0 and y<base.scrollFrame:GetHeight()
        P.large=not P.large
        P:Layout()
        if visible and y+30>base.scrollFrame:GetHeight() then base:SyncScrollRange(r.top-70) end
        refresh()
    end)
    self.previous=button("<",498,27,function() cycle(-1) end)
    self.object=button(">",663,27,function() cycle(1) end)
    self.copy=button("",695,131,function()
        if not P.source then P.source=P.mode refresh()
        elseif P.source==P.mode then P.source=nil refresh()
        else
            local options=scenes[P.kind].options
            P.question:SetText(options[P.source].." → "..options[P.mode].."    覆盖目标样式？")
            P.ask:Show()
        end
    end)
    local ask=CreateFrame("Frame",nil,panel)
    self.ask=ask
    ask:SetFrameLevel(panel:GetFrameLevel()+6)
    ask:SetAllPoints(panel)
    ask:EnableMouse(true)
    ask:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8"})
    ask:SetBackdropColor(.04,.05,.07,.98)
    self.question=T.CreateFont(ask,14,"",{1,.82,.3})
    self.question:SetPoint("CENTER",ask,"CENTER",0,25)
    local yes=T.CreateButton(ask,"确认复制",120,28)
    yes:SetPoint("CENTER",ask,"CENTER",-70,-22)
    yes:SetScript("OnClick",function() P:Copy() end)
    local cancel=T.CreateButton(ask,"取消",120,28)
    cancel:SetPoint("CENTER",ask,"CENTER",70,-22)
    cancel:SetScript("OnClick",function() P.source=nil ask:Hide() refresh() end)
    ask:Hide()
end
-- Use the same canvas in the fixed right column and the two landscape previews.
function P:PageLayout(kind)
    local panel=self.panel
    if not self.pageDock then
        local dock=CreateFrame("Frame",nil,panel)
        self.pageDock=dock
        dock:SetAllPoints(panel)
        dock.title=T.CreateFont(dock,13,"",DFUI.Typography.gold)
        dock.title:SetPoint("TOPLEFT",dock,"TOPLEFT",15,-17)
        dock.buttons={}
        for i=1,4 do
            local mode=i
            local b=T.CreateButton(dock,"",70,28)
            dock.buttons[i]=b
            b:SetScript("OnClick",function() P:Select(P.pageKind,mode) end)
        end
        dock.lines={}
        for i=1,32 do
            local line=dock:CreateTexture(nil,"BACKGROUND")
            line:SetTexture(.86,.74,.44,.06)
            dock.lines[i]=line
        end
    end
    local dock=self.pageDock
    local function legacy(w) if kind then w:Hide() else w:Show() end end
    for _,b in pairs(self.buttons) do legacy(b) end
    legacy(self.resize) legacy(self.previous) legacy(self.object)
    panel:ClearAllPoints()
    self.canvas:ClearAllPoints()
    self.pageMounted=kind
    if not kind then
        dock:Hide()
        self.pageSide=nil
        panel:SetWidth(840)
        panel:SetPoint("TOP",S.base.mainFrame,"TOP",0,-55)
        self.canvas:SetPoint("CENTER",panel,"CENTER",0,-6)
        self.limit=nil
        return
    end
    local info=scenes[kind]
    local wide=info.wide or (kind=="Assist" and S.topicPage.current=="全部")
    local w,h=wide and 840 or 354,wide and (info.wide and 196 or 294) or 512
    self.pageSide=not wide
    panel:SetWidth(w) panel:SetHeight(h)
    if wide then panel:SetPoint("TOP",S.base.mainFrame,"TOP",0,-58)
    else panel:SetPoint("TOPRIGHT",S.base.mainFrame,"TOPRIGHT",-16,-70) end
    self.limit,self.room=w-36,h-86
    self.canvas:SetPoint("CENTER",panel,"CENTER",0,-8)
    local n=table.getn(info.options)
    local step=wide and 105 or math.floor((w-112)/n)
    local function fit(fs,value,size,width)
        local path=T.GUIFont()
        fs:SetFont(path,DFUI.Typography.Fit(value,width,path,T.ScaledSize(size),"OUTLINE",10),"OUTLINE")
        fs:SetText(value)
    end
    fit(dock.title,info.title.."预览",13,w-step*n-34)
    for i,b in ipairs(dock.buttons) do
        if i<=n then
            fit(b.text,info.options[i],12,step-14)
            b:SetWidth(step-4)
            b:ClearAllPoints()
            b:SetPoint("TOPRIGHT",dock,"TOPRIGHT",-12-(n-i)*step,-10)
            b:Show()
        else b:Hide() end
    end
    for i,line in ipairs(dock.lines) do
        line:ClearAllPoints()
        local vert=i<=16
        local p=math.mod(i-1,16)/15
        line:SetWidth(vert and 1 or w-24)
        line:SetHeight(vert and h-74 or 1)
        line:SetPoint("TOPLEFT",dock,"TOPLEFT",12+(vert and (w-24)*p or 0),-45-(vert and 0 or (h-74)*p))
    end
    dock:Show()
end
function P:Viewport(show)
    if not show and not self.shown then return end
    if show==self.shown then
        if show and not S.base.workspace and (self.pageKind or self.pageMounted
            or (self.docked or false)~=(S.base.selectedTab==5)) then self:Layout() end
        return
    end
    if show and not self.panel then self:Build() end
    self.shown=show
    if show then self.panel:Show()
    elseif self.panel then
        self:ReleasePageInputs()
        clear()
        self.panel:Hide()
        self.source=nil
        self.ask:Hide()
    end
    self:Layout()
end
-- Reserve editing space when the plate detail page shares the preview.
local function extraHeight()
    if not P.large then return 0 end
    return S.detail and 64 or 148
end
function P:ContentTop()
    if self.pageKind then return self.pageSide and 60 or self.panel:GetHeight()+66 end
    if not self.shown or self.docked then return 60 end
    return 237+extraHeight()
end
function P:Layout()
    local base=S.base
    if base.workspace then return end
    local docked=self.shown and base.selectedTab==5
    if not self.shown then self.pageKind=nil end
    if not self.pageKind and self.pageMounted then self:PageLayout(nil) end
    if (self.docked or false)~=docked then self:SetRaidDock(docked) end
    if self.pageKind then self:PageLayout(self.pageKind)
    elseif not docked then
        local extra=extraHeight()
        self.room=104+extra
        self.panel:SetHeight(176+extra)
    end
    self.resize.text:SetText(self.large and "缩小" or "放大")
    local scroll=base.scrollFrame
    local position=S:PreviewColumns(self.pageSide,scroll:GetVerticalScroll())
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT",base.mainFrame,"TOPLEFT",10,-self:ContentTop())
    scroll:SetPoint("BOTTOMRIGHT",base.mainFrame,"BOTTOMRIGHT",docked and -484 or self.pageSide and -414 or -30,10)
    scroll:UpdateScrollChildRect()
    base:SyncScrollRange(position)
    if S.detail then S.detail:Layout() end
    self.toggle.text:SetText(self.shown and "收起预览" or "实时预览")
end
function P:Tab(tab,requested)
    if self.pageTabs[tab] and S.base and not S.base.workspace and not S.detail then
        local kind=requested or pageScene(tab)
        if tab==11 and kind then interfaceScene=kind end
        self.pageKind=kind and not folded[kind] and kind or nil
        self:Viewport(self.pageKind~=nil)
        if self.pageKind then self:Select(kind,lastMode[kind] or 1) end
        return
    end
    local leaving=self.pageKind
    self.pageKind=nil
    if tab==5 and not S.base.workspace and S.raidCard then
        self:Viewport(not self.raidFolded)
        if self.shown then self:Select("Raid",self.raidMode or 3) end
        return
    end
    if (self.docked or leaving) and not self.enabled then self:Viewport(false) end
    if not self.enabled then return end
    local kind=S.detail and "Plate" or tabs[tab]
    self:Viewport(kind~=nil)
    if not kind then return end
    local page=S.topicPage
    local first=not S.detail and page and page.first[page.current]
    if first then
        local scene,mode=route(first.m,first.k)
        if first.m=="Shield" then mode=8 elseif first.m=="HealPredict" then mode=12 end
        self:Select(scene or kind,mode or 1)
    else self:Select(kind,1) end
end
function P:Close()
    self.enabled=false
    if self.shown then self:Viewport(false) end
end
function P:Toggle()
    local base=S.base
    if base.workspace then base.workspace:ToggleSample() return end
    local tab=base.selectedTab
    if self.pageTabs[tab] then
        S:Dismiss()
        T.CloseDropDown()
        local kind=pageScene(tab)
        if not kind then
            local id=({[11]="Tooltip.toolTipMouse",[13]="Map.mapSize",[17]="Assist.uiTargetArrow"})[tab]
            local r=S.entries[id]
            if not r or not r.widget then return end
            folded[self.pageTabs[tab]]=nil
            if not base.mainFrame:IsShown() then base:OpenConfig() end
            S:Jump(r)
            return
        end
        folded[kind]=self.shown and base.mainFrame:IsShown() and true or nil
        if not base.mainFrame:IsShown() then base:OpenConfig(tab) else self:Tab(tab) end
        return
    end
    if base.selectedTab==5 then
        if not base.mainFrame:IsShown() and base.OpenConfig then
            self.raidFolded=false
            base:OpenConfig(5)
            return
        end
        T.CloseDropDown()
        self.raidFolded=self.shown and true or false
        self:Tab(5)
        return
    end
    if self.shown then self:Close() return end
    if S.detail then
        S:Dismiss()
        self.enabled=true
        self:Viewport(true)
        self:Select("Plate")
        return
    end
    local selected=S.selected
    if selected then
        local y=selected.top-base.scrollFrame:GetVerticalScroll()
        if y<0 or y>=(base.scrollFrame:GetHeight() or 0) then selected=nil end
    end
    S:Dismiss()
    if not base.mainFrame:IsShown() and base.OpenConfig then base:OpenConfig() end
    self.enabled=true
    if not tabs[base.selectedTab] then base:SelectTab(14) else self:Tab(base.selectedTab) end
    if selected and selected.tab==base.selectedTab then
        base:SyncScrollRange(selected.top-100)
        S:Flash(selected.widget)
        S.selected=selected
        S:Follow(selected)
    end
end
function P:Init(base)
    self.toggle=T.CreateButton(base.titleFrame,"实时预览",132,26)
    self.toggle:SetPoint("CENTER",base.titleFrame,"CENTER",34,0)
    self.toggle:SetScript("OnClick",function() P:Toggle() end)
end

-- The full Interface list contains both editors. Remember the selected one
-- independently of whether its preview is currently collapsed.
local function followInterface(kind)
    if (kind=="Loot" or kind=="Tooltip") and S.base.selectedTab==11 and not S.base.workspace
        and S.topicPage and S.topicPage.current=="全部" and interfaceScene~=kind then
        P:Tab(11,kind)
    end
end
function S:Follow(r)
    local kind,mode=route(r.m,r.k)
    followInterface(kind)
    if P.shown then
        if P.pageKind and P.pageKind~=kind then return end
        if r.m=="Cast" and P.kind=="Cast" and P.mode==4 then mode=1 end
        P:Select(kind,mode,r.k)
    end
end
function S:OnEdit(m,k)
    if self.base and self.base.workspace then
        local w=self.base.workspace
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
            if m=="Cast" and P.kind=="Cast" and P.mode==4 then mode=1 end
            if scene==P.kind then P:Select(scene,mode,k)
            elseif P.kind=="Raid" and (m=="Colors" or m=="HealPredict") then P:Select("Raid") end
        end
        return
    end
    if not self.base then return end
    local scene,mode=route(m,k)
    if self.base.mainFrame:IsShown() then followInterface(scene) end
    if not P.shown or not scene then return end
    local record=self.entries[m.."."..k]
    if record and record.tab~=self.base.selectedTab and m~="full" then
        if P.kind=="Raid" and (m=="Colors" or m=="HealPredict") then P:Select("Raid") end
        return
    end
    if m=="Cast" and P.kind=="Cast" and P.mode==4 then mode=1 end
    if P.pageKind and P.pageKind~=scene then return end
    P:Select(scene,mode,k)
end
