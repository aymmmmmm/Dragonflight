-- 右侧任务日志。只读当前地图的节点，搜索和滚动不调用 pfQuest 的数据库搜索。
setfenv(1,DFUI:GetEnv())
local N,T,S=DFUI.Tweaks,DFUI.Typography,DFUI.MapStyle
DFUI:NewDefaults("WorldMap",{questSidebar={true}})

local P=DFUI.MapQuestCompat
local titleAt,journalID=N.JournalTitle,N.JournalID

local function byLevel(a,b)
    if a.level~=b.level then return a.level<b.level end
    if a.name~=b.name then return a.name<b.name end
    return (a.index or a.id)<(b.index or b.id)
end

local function objectives(q,complete,countsOnly,watch)
    local skip=N:SkipMapObjectives(q.id,q.name)
    local count=not skip and GetNumQuestLeaderBoards and GetNumQuestLeaderBoards(q.index)
    q.protected,q.complete=skip,complete
    q.failed=complete==-1
    -- 无计数的送信任务沿用 pfQuest 的交付判断。特殊任务只信日志完成标志。
    q.ready=not q.failed and (complete==1 or complete==true or (not skip and count==0))
    if countsOnly then return end
    q.goals={}
    if watch and (q.failed or q.ready) then return end
    for i=1,count or 0 do
        local text,kind,done=GetQuestLogLeaderBoard(i,q.index)
        q.goals[i]={text=text and text~="" and text or kind or (DFUI.L("目标").." "..i),kind=kind,slot=i,done=done and done~=0}
    end
end

local function collect(zone,targets,offers)
    local groups={{},{},{},{}}
    local entries,total=GetNumQuestLogEntries()
    local header,used,names=nil,{},{}
    local lookup=N:JournalIDs()
    local visible=0
    for index=1,entries or 0 do
        local name,level,tag,isHeader,_,complete=titleAt(index)
        if isHeader then header=name
        elseif name then
            visible=visible+1
            local id=journalID(index,name,lookup)
            if id then used[id]=true else names[name]=true end
            -- 已完成后 pfQuest 可能只在交付区保留图钉。临时定位期间在来源区保留这条任务。
            local inZone=not zone or header==zone or targets[id] or N:IsLocatedQuest(index,id,name)
            local q={index=index,name=name,id=id,level=tonumber(level) or 0,pinned=targets[id],zone=header,tag=tag}
            objectives(q,complete)
            -- 异区日志仍可搜索和展开，不能在原生日志中切换选中项来读取正文。
            table.insert(groups[not inZone and 4 or q.ready and 3 or 2],q)
        end
    end
    for id,meta in pairs(offers) do
        local q=not used[id] and P.Offer(id,meta,targets[id])
        if q and not names[q.name] then table.insert(groups[1],q) end
    end
    table.sort(groups[1],byLevel)
    return groups,total or visible,lookup
end

local function label(parent,role)
    return S.Text(parent:CreateFontString(nil,"OVERLAY"),role)
end

local offerHeader=DFUI.L("可接任务")
local function caption(q)
    return (q.level>0 and ("["..q.level.."] ") or "")..q.name
end
local function valid(q,strictID)
    if not q.index then return true end
    if q.index<1 or (GetNumQuestLogEntries and q.index>GetNumQuestLogEntries()) then return false end
    local title,level,_,header,_,complete=titleAt(q.index)
    if header or not title or title~=q.name then return false end
    if q.level and q.level>0 and tonumber(level)~=q.level then return false end
    return (not strictID and not q.id) or journalID(q.index,title)==q.id,complete
end

-- 独立的任务提示，避免接管 pfQuest 的 WorldMapTooltip 或改变全局 GameTooltip。
local function makeTip(side)
    local tip=CreateFrame("Frame",nil,side)
    side.tip=tip
    tip:SetWidth(269)
    tip:SetFrameStrata("TOOLTIP")
    tip:SetClampedToScreen(true)
    tip:EnableMouse(false)
    tip:Hide()
    local bg=tip:CreateTexture(nil,"BACKGROUND")
    bg:SetTexture(.063,.047,.031,.94)
    bg:SetPoint("TOPLEFT",tip,"TOPLEFT",3,-3)
    bg:SetPoint("BOTTOMRIGHT",tip,"BOTTOMRIGHT",-3,3)
    local center=S.Image(tip,"tip","BORDER")
    center:SetPoint("TOPLEFT",tip,"TOPLEFT",6,-6)
    center:SetPoint("BOTTOMRIGHT",tip,"BOTTOMRIGHT",-6,6)
    center:SetAlpha(.13)
    for _,v in ipairs({{"TL","TOPLEFT"},{"TR","TOPRIGHT"},{"BL","BOTTOMLEFT"},{"BR","BOTTOMRIGHT"}}) do
        local corner=S.Image(tip,"tip"..v[1],"ARTWORK",7,7)
        corner:SetPoint(v[2],tip,v[2],0,0)
    end
    for _,v in ipairs({{"T","TOPLEFT","TOPRIGHT"},{"B","BOTTOMLEFT","BOTTOMRIGHT"},
        {"L","TOPLEFT","BOTTOMLEFT"},{"R","TOPRIGHT","BOTTOMRIGHT"}}) do
        local edge=S.Image(tip,"tip"..v[1],"ARTWORK")
        local dx,dy=0,0
        if v[1]=="T" or v[1]=="B" then dx=7 edge:SetHeight(7)
        else dy=7 edge:SetWidth(7) end
        edge:SetPoint(v[2],tip,v[2],dx,-dy)
        edge:SetPoint(v[3],tip,v[3],-dx,dy)
    end
    -- 提示框浮在地图上，文字用描边。1.12 的描边文字两端约有 1.5 个单位留白，锚点相应左移。
    local textInset=1.5
    local lines,n,y={}
    local function add(text,color,space,size)
        n=n+1
        local fs=lines[n]
        if not fs then
            fs=label(tip,"alert")
            fs:SetJustifyH("LEFT")
            fs:SetWidth(243)
            lines[n]=fs
        end
        size=size or T.dense
        T.Apply(fs,"alert",nil,nil,size)
        fs:SetTextColor(unpack(color))
        fs:SetText(text)
        fs:SetPoint("TOPLEFT",tip,"TOPLEFT",13-textInset,-y)
        fs:Show()
        y=y+math.max(size,fs.GetStringHeight and fs:GetStringHeight() or 0)+space
    end
    return function(row,q,pin)
        n,y=0,11
        tip:ClearAllPoints()
        if pin then tip:SetPoint("TOPLEFT",row,"TOPRIGHT",5,2)
        else tip:SetPoint("TOPRIGHT",side,"TOPLEFT",-3,3-row.rowTop) end
        add(caption(q),T.gold,10,T.body)
        if q.detail then add(q.detail,T.white,6) end
        for _,goal in ipairs(q.goals or {}) do
            if not goal.done then add(goal.text,T.white,6)
            elseif not pin then add(goal.text,T.green,6) end
        end
        if q.failed then add(DFUI.L("任务失败"),T.red,6)
        elseif q.ready then add(DFUI.L("可交付"),T.green,6) end
        y=y+7
        if not pin and row.line and row.line.goal then
            add(DFUI.L("左键查看详情并定位  ·  右键更多操作"),T.hint,0,T.dense)
            add(DFUI.L("Shift + 左键切换追踪"),T.hint,0,T.dense)
        elseif pin then
            add(DFUI.L("左键查看详情  ·  右键更多操作"),T.hint,0,T.dense)
            if q.index then add(DFUI.L("Shift + 左键切换追踪"),T.hint,0,T.dense) end
        elseif q.pinned and DFUI.tempDB.WorldMap.questPulse then
            add(DFUI.L("左键查看详情并定位  ·  右键更多操作"),T.hint,0,T.dense)
        else add(DFUI.L("左键查看详情  ·  右键更多操作"),T.hint,0,T.dense) end
        for i=n+1,table.getn(lines) do lines[i]:Hide() end
        tip:SetHeight(y+14)
        tip:Show()
    end
end

local function canWatch(q)
    if not (q.index and IsQuestWatched and AddQuestWatch and RemoveQuestWatch) then return false end
    local watched=IsQuestWatched(q.index)
    return watched or (not q.failed and not q.ready),watched
end

-- 两个窗口共用原生日志索引。刷新时只读状态，点击前重新核对任务。
function N:JournalEntry(index,lookup,mode)
    if not index or index<1 or (GetNumQuestLogEntries and index>GetNumQuestLogEntries()) then return end
    local name,level,_,header,_,complete=titleAt(index)
    if not name or header then return end
    local q={index=index,name=name,level=tonumber(level) or 0,id=journalID(index,name,lookup)}
    if mode then
        objectives(q,complete,mode=="actions",mode=="watch")
        q.watchable=canWatch(q)
    end
    return q
end

function N:JournalSelection(lookup,mode)
    return self:JournalEntry(GetQuestLogSelection and GetQuestLogSelection(),lookup,mode)
end

-- 原生 QUEST_WATCH_LIST 的数组位置和日志索引不同。只移除该任务的旧计时。
local function clearWatchTimer(index)
    if not AutoQuestWatch_Insert or type(QUEST_WATCH_LIST)~="table" then return end
    for i=table.getn(QUEST_WATCH_LIST),1,-1 do
        local entry=QUEST_WATCH_LIST[i]
        if type(entry)=="table" and entry.index==index then table.remove(QUEST_WATCH_LIST,i) end
    end
end

function N:ToggleJournalWatch(q)
    if not q or not q.index then return end
    local live,complete=valid(q)
    if not live then return end
    -- 事件和下一帧重绘之间可能已经完成或失败。不要用旧行的 ready 状态决定是否能添加。
    local current={index=q.index,name=q.name,id=q.id}
    objectives(current,complete,true)
    local enabled,watched=canWatch(current)
    if not enabled then return end
    if watched then
        clearWatchTimer(q.index)
        RemoveQuestWatch(q.index)
    elseif GetNumQuestWatches and MAX_WATCHABLE_QUESTS and GetNumQuestWatches()>=MAX_WATCHABLE_QUESTS then
        if UIErrorsFrame and QUEST_WATCH_TOO_MANY then
            UIErrorsFrame:AddMessage(format(QUEST_WATCH_TOO_MANY,MAX_WATCHABLE_QUESTS),1,.1,.1)
        end
        return
    else
        clearWatchTimer(q.index)
        -- 原生插入函数在表满时会替换别的限时任务。计时表不同步时沿用直接追踪。
        if AutoQuestWatch_Insert and QUEST_WATCH_NO_EXPIRE and MAX_WATCHABLE_QUESTS
            and type(QUEST_WATCH_LIST)=="table" and table.getn(QUEST_WATCH_LIST)<MAX_WATCHABLE_QUESTS then
            AutoQuestWatch_Insert(q.index,QUEST_WATCH_NO_EXPIRE)
        else AddQuestWatch(q.index) end
    end
    if QuestWatch_Update then QuestWatch_Update() end
    if QuestLogFrame and QuestLogFrame:IsShown() then
        local journal=QuestLogFrame.dfJournal
        if journal then journal:RefreshWatch(q.index)
        elseif QuestLog_Update then QuestLog_Update() end
    end
    if self.journalSidebar then self.journalSidebar:ScheduleWatch() end
    return true
end

function N:JournalProgress(text)
    local _,_,ratio=string.find(text,"(%d+%s*/%s*%d+)%s*$")
    if not ratio then return text end
    local label=string.gsub(text,"%s*%d+%s*/%s*%d+%s*$","")
    label=string.gsub(string.gsub(label,"：%s*$",""),":%s*$","")
    if label=="" then return text end
    return label,ratio
end

local function shareable(q)
    return q.index and not N:SkipMapObjectives(q.id,q.name) and QuestLogPushQuest and GetQuestLogPushable and GetNumPartyMembers
        and GetNumPartyMembers()>0 and (GetQuestLogSelection()~=q.index or GetQuestLogPushable())
end

local function canAbandon(q)
    return q.index and SetAbandonQuest and GetAbandonQuestName and StaticPopup_Show
end

local function canLocate(q)
    return q.pinned or (q.index and P.Button("buttonShow") and not N:SkipMapObjectives(q.id,q.name))
end

function N:LocateJournalQuest(q)
    if not q or not q.index or GetQuestLogSelection()~=q.index or not valid(q)
        or self:SkipMapObjectives(q.id,q.name) then return end
    return P.Click("buttonShow")
end

local function watchLabel(watched)
    return watched and DFUI.L("取消追踪") or DFUI.L("追踪")
end

local function updateWatchButton(button,q)
    local enabled,watched=canWatch(q)
    button:SetLabel(watchLabel(watched))
    button:SetEnabledDF(enabled)
    return enabled
end

local function updateWatchCheck(check,q)
    local enabled,watched=canWatch(q)
    if enabled then
        check:SetChecked(watched)
        if not check:IsShown() then check:Show() end
    elseif check:IsShown() then check:Hide() end
end

local function selectedEntry(q)
    return GetQuestLogSelection()==q.index and valid(q,true)
end

-- 原生接口都依赖全局选中行。取正文、取奖励、提交显示前分别复核，预览只取本地文本。
local function detailText(q)
    local body,objective
    local protected=N:SkipMapObjectives(q.id,q.name)
    local rewards={}
    if q.index and not protected then
        if not selectedEntry(q) then return end
        if GetQuestLogQuestText then body,objective=GetQuestLogQuestText() end
        if not selectedEntry(q) then return end
        local function items(count,info,kind)
            if not count or not info then return end
            for i=1,count() or 0 do
                local name,icon,amount,quality=info(i)
                local text=(name or DFUI.L("物品"))..(amount and amount>1 and (" × "..amount) or "")
                table.insert(rewards,{kind=kind,index=i,text=text,name=name,amount=amount,icon=icon,quality=quality})
            end
        end
        items(GetNumQuestLogChoices,GetQuestLogChoiceInfo,"choice")
        items(GetNumQuestLogRewards,GetQuestLogRewardInfo,"reward")
        if GetQuestLogRewardSpell then
            local icon,name=GetQuestLogRewardSpell()
            if icon and name then table.insert(rewards,{kind="spell",text=name,icon=icon}) end
        end
        local money=GetQuestLogRewardMoney and GetQuestLogRewardMoney()
        if money and money>0 then rewards.money=money end
        local cost=GetQuestLogRequiredMoney and GetQuestLogRequiredMoney()
        if cost and cost>0 then rewards.cost=DFUI.Inventory:VendorMoney(cost) end
    end
    body,objective=P.Detail(q.id,body,objective)
    if q.index and not selectedEntry(q) then return end
    return body or q.detail,objective,rewards
end

-- 独立滚动区复用侧栏书页和 10.1 滚动条，底部操作不随正文移动。
local function pressKey(q,goal)
    if q then return q.index,q.id,q.name,q.level,goal and goal.text,goal and goal.slot,goal and goal.kind end
end

local function questRegion(side,id)
    return side.areas and side.areas.regions[id] or (side.goalRegion and side.goalRegion.id==id and side.goalRegion)
end

local prompts={
    zhCN={"左键点击，在地图上查看","暂无该目标的位置数据","任务物品"},
    zhTW={"左鍵點擊，在地圖上查看","尚無此目標的位置資料","任務物品"},
    enUS={"Click to show on map","No location data for this objective","Quest item"},
    deDE={"Klicken, um das Ziel auf der Karte anzuzeigen","Keine Position für dieses Ziel verfügbar","Questgegenstand"},
    frFR={"Cliquez pour afficher sur la carte","Position de cet objectif inconnue","Objet de quête"},
    esES={"Haz clic para ver en el mapa","No hay ubicación para este objetivo","Objeto de misión"},
    ruRU={"Нажмите, чтобы показать на карте","Нет данных о местоположении цели","Предмет задания"},
    koKR={"클릭하여 지도에 표시","이 목표의 위치 정보가 없습니다","퀘스트 아이템"},
}
local hint=prompts[GetLocale()] or prompts.enUS

local function goalTip(owner,q,g,anchor)
    if not q or not g or not GameTooltip then return end
    local target=P.GoalTarget(q,g)
    local item=target and target.item
    local tip=GameTooltip
    tip:SetOwner(owner,anchor or "ANCHOR_RIGHT")
    if item and GetItemInfo and GetItemInfo(item) and tip.SetHyperlink then
        tip:SetHyperlink("item:"..item..":0:0:0")
    else
        tip:SetText(N:JournalProgress(g.text),1,.82,0)
        if item or g.kind=="item" then tip:AddLine(hint[3],1,1,1) end
    end
    local pos=target and target.point
    if pos then tip:AddLine(string.format("%s  %.1f, %.1f",P.GoalZone(pos[3]),pos[1],pos[2]),1,1,1) end
    tip:AddLine(hint[1],1,.83,.42,1)
    tip:Show()
end

-- 点击时只核对当前这一行。不要因完成而改查交任务 NPC，也不要按旧索引跳图。
function N:LocateJournalGoal(q,g)
    if not q or not g or not q.index or not g.slot or GetQuestLogSelection()~=q.index
        or not valid(q) or self:SkipMapObjectives(q.id,q.name) then return end
    if g.slot>(GetNumQuestLeaderBoards(q.index) or 0) then return end
    local text,kind=GetQuestLogLeaderBoard(g.slot,q.index)
    if text~=g.text or kind~=g.kind then return end
    local target=P.GoalTarget(q,g,true)
    if GetQuestLogSelection()~=q.index or not valid(q) then return end
    self:ClearGoalLocation()
    if target and self:ShowGoalLocation(q,target,g) then return true end
    if UIErrorsFrame then UIErrorsFrame:AddMessage(hint[2],1,.75,.25)
    elseif DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage(hint[2]) end
end

function N:JournalGoalButton(parent)
    local b=CreateFrame("Button",nil,parent)
    b:RegisterForClicks("LeftButtonUp")
    local shine=S.Image(b,"shine","HIGHLIGHT")
    shine:SetAllPoints(b)
    shine:SetBlendMode("ADD")
    shine:SetAlpha(.24)
    b:SetScript("OnEnter",function() goalTip(b,b.quest,b.goal) end)
    b:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
    b:SetScript("OnHide",DFUI.tools.LeavePanelTip)
    b:SetScript("OnClick",function()
        if arg1 and arg1~="LeftButton" then return end
        DFUI.tools.LeavePanelTip()
        local q=b.quest
        if not N:LocateJournalGoal(q,b.goal) then return end
        local side=N.journalSidebar
        if side and side:IsShown() then side:FollowSelection(q) end
        if QuestLogFrame and QuestLogFrame:IsShown() then HideUIPanel(QuestLogFrame) end
    end)
    DFUI.GuardPanelPress(b,function() return pressKey(b.quest,b.goal) end)
    function b:Bind(q,g)
        if self.goal and (not g or self.goal.text~=g.text or self.quest.index~=q.index or self.quest.id~=q.id)
            and GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        self.quest,self.goal=q,g
        if g then self:Show() else self:Hide() end
    end
    b:Hide()
    return b
end

-- 共用 10.1 小滚动条。列表、正文和右侧空隙都消费滚轮，避免指针靠边时缩放地图。
local function journalScroll(parent,view,bottomInset,delta,absolute,wheel)
    local sb=DFUI.CreateMinimalScrollbar(parent,view,{
        textures=S.scroll,slim=true,thumbMinH=23,width=17,arrowH=11,gap=2,xOffset=19.5,
        arrowTopPad=0,arrowBotPad=0,topInset=4,botInset=bottomInset,
        onScrollDelta=delta,onScrollAbs=absolute,
    })
    view.scrollbar=sb
    for _,f in ipairs({view,sb}) do
        f:EnableMouseWheel(true)
        f:SetScript("OnMouseWheel",wheel)
    end
    sb:Hide()
    return function(offset,limit,visible,total)
        if limit<=0 then
            if sb:IsShown() then sb:Hide() end
            return
        end
        if not sb:IsShown() then sb:Show() end
        sb.UpdateThumb(offset,limit,visible,total)
    end
end

-- 复用日志的完成勾，不使用字体中可能缺失的勾号，也不增加可点击控件。
local function goalCheck(row,done,x,y)
    if not done then
        if row.doneMark then row.doneMark:Hide() end
        return
    end
    local mark=row.doneMark
    if not mark then
        mark=row:CreateTexture(nil,"ARTWORK")
        mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        mark:SetWidth(16) mark:SetHeight(16)
        row.doneMark=mark
    end
    mark:SetPoint("TOPLEFT",row,"TOPLEFT",x,y)
    mark:Show()
end

-- 对应 10.1 的 SmallItemButtonTemplate。图标、名称框共用同一高度和中心线。
local rewardSize,rewardStep=30,36
local function rewardFace(row)
    row:SetHeight(rewardSize)
    row.backing=S.TryImage(row,"rewardItem","BACKGROUND") or S.Image(row,"story","BACKGROUND")
    row.backing:SetPoint("TOPLEFT",row,"TOPLEFT",rewardSize+2,0)
    row.backing:SetPoint("BOTTOMRIGHT",row,"BOTTOMRIGHT",0,0)
    row.icon=row:CreateTexture(nil,"ARTWORK")
    row.icon:SetWidth(rewardSize) row.icon:SetHeight(rewardSize)
    row.icon:SetPoint("LEFT",row,"LEFT",0,0)
    DFUI.ItemArt.Icon(row.icon)
    row.border=row:CreateTexture(nil,"OVERLAY")
    DFUI.ItemArt.FitBorder(row.border,row.icon,rewardSize)
end

-- 旧端没有行内贴图，按实际字宽拼接金额。金币奖励不能占用物品的索引或点击热区。
local function makeMoneyRow(sheet)
    local row=CreateFrame("Frame",nil,sheet)
    rewardFace(row)
    row.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
    DFUI.ItemArt.Border(row.border,1)
    local units={}
    for i,key in ipairs({"gold","silver","copper"}) do
        local coin=row:CreateTexture(nil,"ARTWORK")
        coin:SetTexture(DFUI.Inventory.art..key..".tga")
        coin:SetWidth(13) coin:SetHeight(13)
        units[i]={coin=coin,value=label(row,"rowMain")}
    end
    row.units=units
    function row:Layout(amount)
        local x=rewardSize+6
        for i,unit in ipairs(units) do
            local v=math.floor(amount/10000)
            if i==2 then v=math.mod(math.floor(amount/100),100)
            elseif i==3 then v=math.mod(amount,100) end
            local fs,coin=unit.value,unit.coin
            if v>0 then
                fs:SetText(tostring(v))
                fs:SetPoint("LEFT",self,"LEFT",x,0)
                fs:Show()
                x=x+math.ceil(fs:GetStringWidth())+2
                coin:SetPoint("LEFT",self,"LEFT",x,0)
                coin:Show()
                x=x+17
            else
                fs:Hide() coin:Hide()
            end
        end
        return x
    end
    return row
end

local function makeDetails(side,perform,actions)
    local panel=CreateFrame("Frame",nil,side)
    panel:SetAllPoints(side)
    -- 黑字必须有独立的浅色底。即使客户端回读了文件名却没绘出贴图，也不能透出列表书页。
    local base=panel:CreateTexture(nil,"BACKGROUND")
    base:SetTexture(.93,.77,.52,1)
    base:SetPoint("TOPLEFT",panel,"TOPLEFT",3,-43)
    base:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-3,3)
    panel.paper=S.TryImage(panel,"detailPaper","BORDER")
    if panel.paper then
        panel.paper:SetPoint("TOPLEFT",panel,"TOPLEFT",3,-39)
        panel.paper:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-3,3)
    else
        panel.paper=DFUI.CreateParchment(panel,{3,-39,-3,3})
        panel.paper:SetDrawLayer("BORDER")
    end
    local top=S.TryImage(panel,"detailTop","ARTWORK") or S.Image(panel,"story","ARTWORK")
    top:SetHeight(51)
    top:SetPoint("TOPLEFT",panel,"TOPLEFT",3,-2)
    top:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-3,-2)
    local back=S.Button(panel,90,DFUI.L("‹  返回列表"),function() side:Back() end,nil,T.dense)
    back:SetHeight(22)
    back:SetPoint("TOPLEFT",panel,"TOPLEFT",13,-17)
    panel.back=back
    local view=CreateFrame("ScrollFrame",nil,panel)
    view:SetPoint("TOPLEFT",panel,"TOPLEFT",14,-49)
    view:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-22,-49)
    local page=CreateFrame("Frame",nil,view)
    page:SetWidth(230) page:SetHeight(1)
    view:SetScrollChild(page)
    local offset,limit,height,scroll=0,0,0
    local headings={}
    local function move(value)
        offset=math.max(0,math.min(limit,value))
        view:SetVerticalScroll(offset)
        -- 分节标题与分隔线一起进出视口，避免留下半行墨迹。正文仍可逐像素滚动。
        for _,fs in ipairs(headings) do
            if fs.sectionTop>=offset and fs.sectionBottom<=offset+height then
                fs:Show()
                if fs.hasRule then fs.rule:Show() end
            else
                fs:Hide()
                fs.rule:Hide()
            end
        end
        scroll(offset,limit,height,height+limit)
    end
    scroll=journalScroll(panel,view,5,
        function(d) move(offset+d*23) end,
        function(r) move(math.floor(limit*r+.5)) end,
        function() if limit>0 then move(offset-arg1*46) end end)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel",view:GetScript("OnMouseWheel"))
    panel.view=view
    local buttons={}
    local function action(key,title)
        local b=S.Button(panel,60,title,function() perform(key,panel.quest) end,nil,T.dense)
        DFUI.GuardPanelPress(b,function() return pressKey(panel.quest) end)
        b.action=key
        buttons[key]=b
    end
    action("locate",DFUI.L("定位"))
    buttons.locate:SetHeight(22)
    buttons.locate:SetPoint("LEFT",back,"RIGHT",5,0)
    action("watch",DFUI.L("追踪"))
    action("share",DFUI.L("共享"))
    action("abandon",DFUI.L("放弃…"))
    HookScript(buttons.locate,"OnEnter",function()
        local q=panel.quest
        if not q then return end
        local text=DFUI.L("高亮地图上的任务目标")
        if not DFUI.tempDB.WorldMap.questPulse then text=DFUI.L("请先在筛选中开启任务目标高亮")
        elseif not q.pinned then text=canLocate(q) and DFUI.L("用 pfQuest 查找并切换到目标地图") or DFUI.L("当前地图没有可见的匹配点") end
        DFUI.tools.ShowPanelTip(buttons.locate,"ANCHOR_LEFT",text)
    end)
    HookScript(buttons.locate,"OnLeave",DFUI.tools.LeavePanelTip)
    HookScript(buttons.locate,"OnHide",DFUI.tools.LeavePanelTip)
    panel.buttons=buttons
    local footer=panel:CreateTexture(nil,"ARTWORK")
    footer:SetTexture(.09,.07,.05,1)
    footer:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",3,3)
    footer:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-3,3)
    footer:SetHeight(27)
    local badge=CreateFrame("Frame",nil,page)
    badge:SetWidth(24) badge:SetHeight(24)
    badge:SetPoint("TOPLEFT",page,"TOPLEFT",0,-4)
    if side.areas then N:QuestBadge(badge,34) end
    local fields={}
    panel.fields=fields
    local width,y,n
    -- 羊皮纸底上用深色字，不加描边和阴影。color 只用于已完成和失败。
    local function line(text,role,gap,indent,right,color)
        if not text or text=="" then return end
        n=n+1
        local fs=fields[n]
        if not fs then
            fs=label(page,role)
            fs:SetJustifyH("LEFT")
            fs:SetJustifyV("TOP")
            if fs.SetSpacing then fs:SetSpacing(4) end
            fields[n]=fs
        end
        y=y+gap
        S.Text(fs,role)
        if color then fs:SetTextColor(unpack(color)) end
        fs:SetWidth(width-6-(indent or 0)-(right or 0))
        fs:SetPoint("TOPLEFT",page,"TOPLEFT",indent or 0,-y)
        fs:SetText(text)
        fs:Show()
        local textHeight=math.max(S.sizes[role],fs.GetStringHeight and fs:GetStringHeight() or 0,fs:GetHeight() or 0)
        if role=="inkSection" then
            fs.sectionTop,fs.sectionBottom=y,y+textHeight
            table.insert(headings,fs)
            local start=DFUI.MeasureWidth(text,fs)+8
            if not fs.rule then
                fs.rule=page:CreateTexture(nil,"ARTWORK")
                fs.rule:SetTexture(.36,.17,.05,.52)
                fs.rule:SetHeight(1)
            end
            fs.hasRule=start<width-20
            if fs.hasRule then
                fs.rule:SetPoint("TOPLEFT",page,"TOPLEFT",start,-y-textHeight/2)
                fs.rule:SetWidth(width-6-start)
                fs.rule:Show()
            else fs.rule:Hide() end
        elseif fs.rule then fs.rule:Hide() end
        y=y+textHeight+6
    end
    -- 目标热区随多行文字实高变化，保留滚轮交给父级 ScrollFrame。
    local goals={}
    panel.goals=goals
    local goalTop=4
    local goalCenter=goalTop+S.sizes.inkBody/2
    -- 定位、普通目标和悬停共用首行的图标位，换行只缩进正文。
    local function goalIcon(row,layer,path,size)
        local icon=row:CreateTexture(nil,layer)
        icon:SetTexture(DFUI:GetInfoOrCons("media")..path)
        icon:SetWidth(size) icon:SetHeight(size)
        icon:SetPoint("CENTER",row,"TOPLEFT",8,-goalCenter)
        return icon
    end
    function panel:RefreshGoalRows()
        local slot=N:LocatedJournalGoal(self.quest)
        for i,row in ipairs(goals) do
            if row.goal and slot==i then
                row.located:Show() row.bullet:Hide()
            else
                row.located:Hide() row.bullet:Show()
            end
        end
        if self.noPins then
            if slot then self.noPins:Hide() else self.noPins:Show() end
        end
    end
    local function goalRow(i,goal)
        local row=goals[i]
        if not row then
            row=CreateFrame("Button",nil,page)
            row:RegisterForClicks("LeftButtonUp","RightButtonUp")
            row.count=label(row,"inkState")
            row.count:SetPoint("TOPRIGHT",row,"TOPRIGHT",0,-goalTop)
            row.bullet=goalIcon(row,"ARTWORK","plates\\img\\dot.tga",5)
            row.bullet:SetVertexColor(unpack(T.ink))
            row.located=goalIcon(row,"ARTWORK","map\\waypoint.tga",16)
            row.located:Hide()
            goalIcon(row,"HIGHLIGHT","map\\quest-ping.tga",18)
            row:SetScript("OnEnter",function()
                local q=panel.quest
                goalTip(row,q,row.goal,"ANCHOR_LEFT")
                if q and q.pinned and row.goal and not row.goal.done then
                    row.preview=true
                    actions.preview(q.id,q.name,q.level,q.pinned,row.goal)
                end
            end)
            local function leave()
                DFUI.tools.LeavePanelTip()
                if row.preview then row.preview=nil actions.leave() end
            end
            row:SetScript("OnLeave",leave)
            row:SetScript("OnHide",leave)
            row:SetScript("OnClick",function()
                local q=panel.quest
                if not q then return end
                if arg1=="RightButton" then side:OpenMenu(row,{q},row.goal)
                else perform("goal",q,row.goal) end
            end)
            DFUI.GuardPanelPress(row,function() return pressKey(panel.quest,row.goal) end)
            goals[i]=row
        end
        row.goal=goal
        local top=y
        local text,ratio=N:JournalProgress(goal.text)
        local countWidth=ratio and math.ceil(DFUI.MeasureWidth(ratio,row.count)) or 0
        row.count:SetText(ratio or "")
        -- 完成勾跟随进度，定位已完成的目标时仍可同时看到两种状态。
        local checkInset=countWidth+(ratio and 18 or 16)
        goalCheck(row,goal.done,width-6-checkInset,8-goalCenter)
        if goal.done then
            row.count:SetTextColor(unpack(T.moss))
            line(text,"inkState",goalTop,19,checkInset+8,T.moss)
        else
            row.count:SetTextColor(T.Color("inkState"))
            line(text,"inkBody",goalTop,19,ratio and countWidth+10 or 0)
        end
        row:SetPoint("TOPLEFT",page,"TOPLEFT",0,-top)
        row:SetWidth(width-6) row:SetHeight(y-top)
        row:Show()
    end
    local dock=CreateFrame("Frame",nil,panel)
    dock:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",3,30)
    dock:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-3,30)
    -- 接取人和奖励用浅色字，底色与正文分开。上盖、纸面、奖励分别处理缺图。
    local backing=dock:CreateTexture(nil,"BACKGROUND")
    backing:SetTexture(.18,.105,.06,1)
    local bg=S.TryImage(dock,"rewardPaper","BORDER")
    -- 原图上沿 10 点为羊皮纸到奖励栏的过渡，标题带在第 12～41 行。
    backing:SetPoint("TOPLEFT",dock,"TOPLEFT",0,bg and -10 or 0)
    backing:SetPoint("BOTTOMRIGHT",dock,"BOTTOMRIGHT",0,0)
    if bg then
        bg:SetAllPoints(dock)
        local edge=S.TryImage(dock,"rewardEdge","ARTWORK")
        if edge then
            edge:SetHeight(46)
            edge:SetPoint("BOTTOMLEFT",dock,"BOTTOMLEFT",0,0)
            edge:SetPoint("BOTTOMRIGHT",dock,"BOTTOMRIGHT",0,0)
        end
    else
        local ribbon=S.Image(dock,"story","BORDER",nil,38)
        ribbon:SetPoint("TOPLEFT",dock,"TOPLEFT",0,0)
        ribbon:SetPoint("TOPRIGHT",dock,"TOPRIGHT",0,0)
    end
    local title=label(dock,"groupTitle")
    title:SetPoint("CENTER",dock,"TOP",0,bg and -26 or -19)
    dock.title=title
    title:SetTextColor(unpack(T.rewardTitle))
    local items=CreateFrame("ScrollFrame",nil,dock)
    items:SetPoint("TOPLEFT",dock,"TOPLEFT",10,-44)
    items:SetPoint("TOPRIGHT",dock,"TOPRIGHT",-22,-44)
    local sheet=CreateFrame("Frame",nil,items)
    sheet:SetWidth(230) sheet:SetHeight(1)
    items:SetScrollChild(sheet)
    local pos,maximum,visible,scrollItems=0,0,0
    local function moveItems(value)
        pos=math.max(0,math.min(maximum,value))
        items:SetVerticalScroll(pos)
        scrollItems(pos,maximum,visible,visible+maximum)
    end
    scrollItems=journalScroll(dock,items,1,
        function(d) moveItems(pos+d*rewardStep) end,
        function(r) moveItems(math.floor(maximum*r+.5)) end,
        function() if maximum>0 then moveItems(pos-arg1*rewardStep) else move(offset-arg1*46) end end)
    local moneyRow=makeMoneyRow(sheet)
    panel.moneyRow=moneyRow
    local rewardRows,captions={},{}
    panel.rewardRows,panel.dock,panel.items=rewardRows,dock,items
    local function rewardButton(i)
        local row=rewardRows[i]
        if not row then
            row=CreateFrame("Button",nil,sheet)
            rewardFace(row)
            row.nameText=label(row,"rowMain")
            row.nameText:SetPoint("LEFT",row,"LEFT",rewardSize+6,0)
            row.count=label(row,"stack")
            row.count:SetPoint("BOTTOMRIGHT",row.icon,"BOTTOMRIGHT",-1,1)
            row:SetScript("OnEnter",function()
                local q=panel.quest
                if not row.item or not q or not selectedEntry(q) then return end
                GameTooltip:SetOwner(row,"ANCHOR_LEFT")
                if row.item.kind=="spell" then GameTooltip:SetQuestLogRewardSpell()
                else GameTooltip:SetQuestLogItem(row.item.kind,row.item.index) end
            end)
            row:SetScript("OnClick",function()
                local q=panel.quest
                if row.item and q and selectedEntry(q) and QuestLogRewardItem_OnClick then
                    QuestLogRewardItem_OnClick()
                end
            end)
            DFUI.GuardPanelPress(row,function() return panel.quest,row.item end)
            row:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
            row:SetScript("OnHide",DFUI.tools.LeavePanelTip)
            rewardRows[i]=row
        end
        return row
    end
    local function rewardRow(i,item,x,at,w)
        local row=rewardButton(i)
        row.item=item
        row.rewardType=item.kind=="spell" and "spell" or "item"
        row.type=item.kind
        row:SetID(item.index or 1)
        row:SetWidth(w)
        row:SetPoint("TOPLEFT",sheet,"TOPLEFT",x,-at-3)
        row.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
        DFUI.ItemArt.Border(row.border,item.quality)
        local color=ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item.quality]
        if color then row.nameText:SetTextColor(color.r,color.g,color.b)
        else row.nameText:SetTextColor(T.Color("rowMain")) end
        row.nameText:SetText(DFUI.TruncateToWidth(item.name or item.text,w-40,row.nameText))
        row.count:SetText(item.amount and item.amount>1 and tostring(item.amount) or "")
        row:Show()
    end
    -- 10.1 奖励区最高 275。小窗口给正文保留空间，溢出的奖励独立滚动。
    local function layoutDock(q,rewards,giver,turnIn,location,fresh)
        local w=side:GetWidth()-40
        local bodyHeight,used=0,0
        local function note(text)
            used=used+1
            local fs=captions[used] or label(sheet,"rowMain")
            captions[used]=fs
            fs:SetPoint("TOPLEFT",sheet,"TOPLEFT",0,-bodyHeight)
            fs:SetWidth(w)
            fs:SetJustifyH("LEFT")
            fs:SetText(text)
            fs:Show()
            bodyHeight=bodyHeight+math.max(S.sizes.rowMain,fs:GetHeight() or 0,fs.GetStringHeight and fs:GetStringHeight() or 0)+5
        end
        sheet:SetWidth(w)
        moneyRow:Hide()
        if q.index then
            title:SetText(REWARDS or DFUI.L("任务奖励"))
            local beside
            if rewards.money then
                local mw=moneyRow:Layout(rewards.money)
                local only=rewards[1]
                if only and not rewards[2] and only.kind=="reward" then
                    -- 用即将显示的名称测宽。未测到有效字宽时保留整行。
                    local name=rewardButton(1).nameText
                    name:SetText(only.name or only.text)
                    local measured=math.ceil(name:GetStringWidth() or 0)
                    local need=measured+40
                    if measured>0 and mw+8+need<=w then
                        mw=math.max(mw,math.min(math.floor((w-8)/2),w-8-need))
                        beside=mw+8
                    end
                end
                moneyRow:SetPoint("TOPLEFT",sheet,"TOPLEFT",0,-3)
                moneyRow:SetWidth(beside and mw or math.max(mw,math.min(134,w)))
                moneyRow:Show()
                if not beside then bodyHeight=rewardStep end
            end
            local kind,second
            for i,item in ipairs(rewards) do
                if kind~=item.kind then
                    kind,second=item.kind,false
                    if kind=="choice" then note(DFUI.L("奖励物品（任选一件）"))
                    elseif kind=="spell" then note(DFUI.L("学会法术"))
                    elseif i>1 then note(DFUI.L("奖励物品")) end
                end
                local nextItem=rewards[i+1]
                local pair=second or (w>=272 and nextItem and nextItem.kind==kind)
                local cell=pair and math.floor((w-6)/2) or w
                if second then rewardRow(i,item,cell+6,bodyHeight-rewardStep,cell)
                else
                    local x=beside or 0
                    rewardRow(i,item,x,bodyHeight,cell-x)
                    bodyHeight=bodyHeight+rewardStep
                end
                second=pair and not second
            end
        elseif giver or location then
            title:SetText(giver and giver==turnIn and DFUI.L("接取与交付") or DFUI.L("接取人"))
            if giver then note(giver) end
            if location then note((side.zoneLabel or "").."  "..location) end
        end
        for i=used+1,table.getn(captions) do captions[i]:Hide() end
        for i=table.getn(rewards)+1,table.getn(rewardRows) do
            rewardRows[i]:Hide()
            rewardRows[i].item=nil
        end
        local bottom=q.index and 30 or 3
        if bodyHeight==0 then dock:Hide() return bottom end
        local h=math.min(275,math.max(90,side.height-bottom-165),bodyHeight+49)
        dock:SetHeight(h)
        dock:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",3,bottom)
        dock:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-3,bottom)
        if bg then bg:SetTexCoord(1/512,288/512,1/512,(1+h)/512) end
        dock:Show()
        visible=h-49
        maximum=math.max(0,bodyHeight-visible)
        items:SetHeight(visible)
        sheet:SetHeight(math.max(bodyHeight,visible))
        items:UpdateScrollChildRect()
        moveItems(fresh and 0 or pos)
        return bottom+h
    end
    local function section(title,text)
        if not text or text=="" then return end
        line(title,"inkSection",11)
        line(text,"inkBody",2)
    end
    function panel:RefreshActions()
        local q=self.quest
        if not q then return end
        updateWatchButton(buttons.watch,q)
        if canLocate(q) then buttons.locate:Show() else buttons.locate:Hide() end
        buttons.locate:SetEnabledDF(canLocate(q) and DFUI.tempDB.WorldMap.questPulse)
        buttons.share:SetEnabledDF(shareable(q))
        buttons.abandon:SetEnabledDF(canAbandon(q))
    end
    function panel:Display(q,fresh)
        local prior=self.quest
        local language=P.Language()
        if self.language~=language or not prior or prior.index~=q.index or prior.id~=q.id
            or prior.name~=q.name or prior.level~=q.level or prior.protected~=q.protected then
            self.dirty=true
        end
        self.language=language
        local region=questRegion(side,q.id)
        local number=region and region.number
        self.quest=q
        if side.areas then side.areas:Detail(q.id) end
        if fresh or self.dirty or prior.detail~=q.detail then
            local body,objective,rewards=detailText(q)
            -- 读取期间日志切换或索引移位时丢弃整批数据，不能把新奖励配给旧标题。
            if not rewards then
                side:Back(true)
                side:Schedule(false,true)
                return
            end
            self.body,self.objective,self.rewards=body,objective,rewards
        end
        local location=not q.index and P.OfferLocation(q)
        -- 同区图钉池更新常常只换了按钮对象，保留正文、滚动位置和奖励控件。
        if not fresh and not self.dirty and prior and prior.index==q.index and number==self.number
            and (prior.pinned==nil)==(q.pinned==nil) and prior.level==q.level
            and prior.ready==q.ready and prior.failed==q.failed and prior.detail==q.detail
            and prior.tag==q.tag and prior.minLevel==q.minLevel and self.location==location
            and width==side:GetWidth()-36 and self.lastHeight==side.height then
            local same=table.getn(prior.goals or {})==table.getn(q.goals or {})
            for i,goal in ipairs(q.goals or {}) do
                if not same or prior.goals[i].text~=goal.text or prior.goals[i].done~=goal.done
                    or prior.goals[i].kind~=goal.kind then same=false break end
            end
            if same then self:RefreshGoalRows() self:RefreshActions() return end
        end
        self:Show()
        width,y,n=side:GetWidth()-36,0,0
        headings={}
        self.lastHeight,self.location=side.height,location
        page:SetWidth(width)
        self.number=number
        if number then badge:PaintBadge(number,true) badge:Show() else badge:Hide() end
        local inset=number and 28 or 0
        line(caption(q),"inkTitle",4,inset)
        if q.failed then line(DFUI.L("任务失败"),"inkState",2,inset,0,T.crimson)
        elseif q.ready then line(DFUI.L("可交付"),"inkState",2,inset,0,T.moss)
        elseif q.index then line(q.tag and q.tag~="" and q.tag or DFUI.L("进行中"),"inkState",2,inset)
        else
            local requirement=q.minLevel and ("  ·  "..format(DFUI.L("需要等级 %d"),q.minLevel)) or ""
            line(DFUI.L("可接任务")..requirement,"inkState",2,inset)
        end
        self.dirty=nil
        local body,objective,rewards=self.body,self.objective,self.rewards
        local giver=not q.index and P.Giver(q.id)
        local turnIn=P.TurnIn(q.id)
        if (q.ready or not q.index) and turnIn and giver~=turnIn then
            line(DFUI.L("交付人").."  "..turnIn,"inkState",4)
        end
        section(DFUI.L("任务目标"),objective)
        self.timer=nil
        if q.index and not q.protected and GetQuestLogTimeLeft and SecondsToTime then
            local seconds=GetQuestLogTimeLeft()
            if seconds and seconds>0 then
                line(TIME_REMAINING.." "..SecondsToTime(seconds),"inkState",3,0,0,T.crimson)
                self.timer=fields[n]
            end
        end
        self:SetScript("OnUpdate",self.timer and self.Tick or nil)
        for i,goal in ipairs(q.goals or {}) do goalRow(i,goal) end
        if q.goals and q.goals[1] then y=y+3 end
        for i=table.getn(q.goals or {})+1,table.getn(goals) do
            goals[i]:Hide()
            goals[i].goal=nil
        end
        if rewards.cost then line(DFUI.L("所需金钱").."  "..rewards.cost,"inkState",4) end
        if body~=giver then section(DFUI.L("任务描述"),body) end
        local bottom=layoutDock(q,rewards,giver,turnIn,location,fresh)
        height=math.max(1,side.height-49-bottom-6)
        view:SetHeight(height)
        self.noPins=nil
        if not q.pinned then
            line(DFUI.L("当前地图没有可见的匹配点"),"inkState",10)
            self.noPins=fields[n]
        elseif not body and not objective and not (q.goals and q.goals[1]) then
            line(DFUI.L("暂无任务说明，可在地图上查看位置。"),"inkState",10)
        end
        for i=n+1,table.getn(fields) do
            fields[i]:Hide()
            if fields[i].rule then fields[i].rule:Hide() end
        end
        self:RefreshGoalRows()
        page:SetHeight(math.max(height,y+5))
        view:UpdateScrollChildRect()
        limit=math.max(0,y+5-height)
        move(fresh and 0 or offset)
        -- 10.1 的地图操作在返回键旁，日志操作按放弃、共享、追踪排列。
        local w=math.floor((side:GetWidth()-14)/3)
        for i,key in ipairs({"abandon","share","watch"}) do
            local b=buttons[key]
            b:SetWidth(i==2 and side:GetWidth()-14-2*w or w)
            b:SetHeight(22)
            local left=5+(i-1)*(w+2)
            if i==3 then left=side:GetWidth()-5-w end
            b:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",left,5.5)
            if q.index then b:Show() else b:Hide() end
        end
        if q.index then footer:Show() else footer:Hide() end
        self:RefreshActions()
    end
    function panel.Tick()
        panel.elapsed=(panel.elapsed or 0)+arg1
        if panel.elapsed<1 then return end
        panel.elapsed=0
        local q=panel.quest
        if not q or not selectedEntry(q) then
            panel:SetScript("OnUpdate",nil)
            side:Schedule()
            return
        end
        local seconds=GetQuestLogTimeLeft()
        if seconds and seconds>0 then panel.timer:SetText(TIME_REMAINING.." "..SecondsToTime(seconds))
        else
            panel:SetScript("OnUpdate",nil)
            panel.dirty=true
            side:Schedule()
        end
    end
    function panel:Release()
        self:SetScript("OnUpdate",nil)
        self.timer,self.elapsed=nil,nil
        if side.areas then side.areas:Detail(nil) end
        self.quest,self.body,self.objective,self.rewards=nil,nil,nil,nil
        self:Hide()
        for _,row in ipairs(goals) do row.goal=nil end
        for _,row in ipairs(rewardRows) do row.item=nil end
    end
    return panel
end

-- 共用筛选菜单的外部点击和 Esc 处理。条目复用，不把行按钮或图钉作为任务身份。
local function makeQuestMenu(side,perform,tracker)
    local anchor=CreateFrame("Frame",nil,side)
    anchor:SetPoint("TOPLEFT",side,"TOPLEFT",0,0)
    anchor:SetWidth(1) anchor:SetHeight(1)
    local toggle,cover,menu=S.Filter(anchor,80,"",208)
    toggle:Hide()
    S.Inset(menu)
    cover.BeforeOpen=function() end
    local title=label(menu,"groupTitle")
    title:SetPoint("TOPLEFT",menu,"TOPLEFT",12,-11)
    local pool,n={},0
    menu.items=pool
    local function release(b)
        b.quest,b.fullName=nil,nil
    end
    function menu:Release()
        if not self.choices then return end
        self.choices,self.goal=nil,nil
        for _,b in ipairs(pool) do release(b) end
    end
    HookScript(cover,"OnHide",function() menu:Release() end)
    local function add(key,text,q,enabled)
        n=n+1
        local b=pool[n]
        if not b then
            b=S.Button(menu,192,"",function(button)
                local action,quest,goal=button.action,button.quest,menu.goal
                cover:Hide()
                perform(action,quest,goal)
            end,"menu",T.dense)
            DFUI.GuardPanelPress(b,function(button) return button.action,pressKey(button.quest,menu.goal) end)
            b.divider=b:CreateTexture(nil,"BACKGROUND")
            b.divider:SetTexture(.8,.63,.37,.36)
            b.divider:SetHeight(1)
            b.divider:SetPoint("TOPLEFT",b,"TOPLEFT",4,3)
            b.divider:SetPoint("TOPRIGHT",b,"TOPRIGHT",-4,3)
            HookScript(b,"OnEnter",function()
                if b.fullName then DFUI.tools.ShowPanelTip(b,"ANCHOR_LEFT",b.fullName) end
            end)
            HookScript(b,"OnLeave",DFUI.tools.LeavePanelTip)
            HookScript(b,"OnHide",DFUI.tools.LeavePanelTip)
            local shine=S.Image(b,"shine","HIGHLIGHT")
            shine:SetAllPoints(b)
            shine:SetBlendMode("ADD")
            shine:SetAlpha(.35)
            pool[n]=b
        end
        b.action,b.quest=key,q
        local gap=key=="abandon" and 6 or 0
        b:SetPoint("TOPLEFT",menu,"TOPLEFT",8,-32-(n-1)*24-gap)
        if gap>0 or n==1 then b.divider:Show() else b.divider:Hide() end
        local short=DFUI.TruncateToWidth(text,173,b.label)
        b.fullName=short~=text and text or nil
        b:SetLabel(short)
        b:SetEnabledDF(enabled)
        b:SetAlpha(enabled and 1 or .5)
        b:Show()
    end
    -- 共享点菜单的翻页键固定在底部，最后一页不移动到任务按钮的位置。
    local function turn(delta)
        menu:Page(menu.first+delta)
    end
    function menu:Page(first)
        if not self.choices then return end
        self.first=first
        n=0
        local choices=self.choices
        local count=table.getn(choices)
        local paged=count>8
        if not paged and self.prev then self.prev:Hide() self.next:Hide() self.page:Hide() end
        if count>1 then
            title:SetText(DFUI.L("关联任务").."  ("..count..")")
            for i=first,math.min(first+7,count) do add("details",caption(choices[i]),choices[i],true) end
            if paged then
                if not self.prev then
                    self.prev=S.Button(self,68,DFUI.L("‹ 上页"),function() turn(-8) end,nil,T.dense)
                    self.next=S.Button(self,68,DFUI.L("下页 ›"),function() turn(8) end,nil,T.dense)
                    self.prev:SetPoint("BOTTOMLEFT",self,"BOTTOMLEFT",8,8)
                    self.next:SetPoint("BOTTOMRIGHT",self,"BOTTOMRIGHT",-8,8)
                    self.page=label(self,"note")
                    self.page:SetPoint("BOTTOM",self,"BOTTOM",0,13)
                end
                self.prev:SetEnabledDF(first>1)
                self.next:SetEnabledDF(first+8<=count)
                self.page:SetText((math.floor((first-1)/8)+1).."/"..math.ceil(count/8))
                self.prev:Show() self.next:Show() self.page:Show()
            end
        else
            local q=choices[1]
            title:SetText(DFUI.TruncateToWidth(caption(q),184,title))
            add("details",DFUI.L("任务详情"),q,true)
            if tracker then
                if canLocate(q) then add("locate",DFUI.L("用 pfQuest 定位"),q,P.Enabled("buttonShow")) end
            else
                add("locate",(self.goal or q.pinned or not P.Available()) and DFUI.L("高亮地图位置") or DFUI.L("用 pfQuest 定位"),q,
                    self.goal~=nil or (canLocate(q) and DFUI.tempDB.WorldMap.questPulse))
            end
            if q.index then
                local enabled,watched=canWatch(q)
                add("watch",watchLabel(watched),q,enabled)
                add("share",DFUI.L("共享任务"),q,shareable(q))
                add("abandon",DFUI.L("放弃任务…"),q,canAbandon(q))
            end
        end
        for i=n+1,table.getn(pool) do pool[i]:Hide() release(pool[i]) end
        self:SetHeight(paged and 259 or 39+n*24+(pool[n].action=="abandon" and 6 or 0))
    end
    menu:EnableMouseWheel(true)
    menu:SetScript("OnMouseWheel",function()
        if not menu.choices or table.getn(menu.choices)<=8 then return end
        if arg1>0 and menu.first>1 then turn(-8)
        elseif arg1<0 and menu.first+8<=table.getn(menu.choices) then turn(8) end
    end)
    function menu:Open(owner,choices,goal)
        self.choices,self.goal=choices,goal
        self:ClearAllPoints()
        -- 锚在指针旁，避免滚动列表和 pfQuest 回收图钉时带动菜单。
        local x,y=GetCursorPosition()
        local scale=self:GetEffectiveScale()
        if x and y and scale and scale>0 then
            self:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",x/scale+3,y/scale-3)
        else self:SetPoint("TOPRIGHT",owner,"TOPLEFT",-3,2) end
        self:Page(1)
        if not cover:IsShown() then toggle:GetScript("OnClick")() end
    end
    menu.cover=cover
    return menu
end

local function selectEntry(q,explicit,strictID)
    if not q.index then return true end
    local changed=GetQuestLogSelection()~=q.index
    local open=QuestLogFrame and QuestLogFrame:IsShown()
    local journal=open and QuestLogFrame.dfJournal
    local stale=journal and (journal.index~=q.index or journal.name~=q.name or journal.id~=q.id)
    if changed then
        SelectQuestLogEntry(q.index)
        if GetQuestLogSelection()~=q.index then return false end
    end
    if open and (changed or stale) then
        QuestLog_Update()
        if GetQuestLogSelection()~=q.index or not valid(q,strictID) then return false end
        QuestLog_UpdateQuestDetails()
    end
    if journal and (changed or explicit) then journal:Reveal(q.index) end
    return (not changed and not stale) or (GetQuestLogSelection()==q.index and valid(q,strictID))
end

local function partyAction(action,q)
    -- 1.12 的操作都以当前选中项为准。最后一次检查在切换选中项之后。
    if action=="share" then
        if shareable(q) then QuestLogPushQuest()
        elseif UIErrorsFrame then UIErrorsFrame:AddMessage(DFUI.L("当前任务无法共享"),1,.25,.2) end
    elseif action=="abandon" and canAbandon(q) then
        SetAbandonQuest()
        -- 与原版一致：会销毁任务物品时，用列出物品的确认框。
        local items=GetAbandonQuestItems and GetAbandonQuestItems()
        if items then StaticPopup_Show("ABANDON_QUEST_WITH_ITEMS",GetAbandonQuestName(),items)
        else StaticPopup_Show("ABANDON_QUEST",GetAbandonQuestName()) end
    end
end

-- HUD 与地图共用任务操作和确认框，弹出菜单期间日志行可能已被回收。
function N:CurrentJournalWatch(q,strictID)
    return q and valid(q,strictID) and IsQuestWatched(q.index)
end

function N:TrackerAction(action,q)
    -- Reuse the sidebar's identity rule for actions on the selected row.
    -- A delayed pfQuest reindex can change the ID while selecting the entry.
    local party=action=="abandon" or action=="share"
    if not self:CurrentJournalWatch(q,party) then return end
    if action=="link" then
        if not P.InsertLink(q.id,q.name) and ChatFrameEditBox.Insert then
            ChatFrameEditBox:Insert("["..q.name.."]")
        end
        return
    end
    if action=="watch" then return self:ToggleJournalWatch(q) end
    if not selectEntry(q,true,party) or GetQuestLogSelection()~=q.index or not self:CurrentJournalWatch(q,party) then return end
    if action=="details" then
        if not QuestLogFrame:IsShown() then ShowUIPanel(QuestLogFrame) end
        local journal=QuestLogFrame.dfJournal
        if journal and GetQuestLogSelection()==q.index and valid(q) then journal:Reveal(q.index) end
        return GetQuestLogSelection()==q.index and valid(q)
    elseif action=="locate" then
        if self:LocateJournalQuest(q) and WorldMapFrame and WorldMapFrame:IsShown() and QuestLogFrame:IsShown() then
            HideUIPanel(QuestLogFrame)
        end
    else partyAction(action,q) end
end

function N:TrackerMenu(parent)
    return makeQuestMenu(parent,function(action,q) N:TrackerAction(action,q) end,true)
end

local function atMap(c,z,file)
    return GetCurrentMapContinent()==c and GetCurrentMapZone()==z and GetMapInfo()==file
end

local function makeList(side,actions)
    local tooltip=makeTip(side)
    local list=CreateFrame("Frame",nil,side)
    list:SetPoint("TOPLEFT",side,"TOPLEFT",9,-9)
    list:SetPoint("BOTTOMRIGHT",side,"BOTTOMRIGHT",-24,8)
    local pool,folded,lines={},{},{}
    local offset,limit,totalHeight,pageHeight=0,0,0,0
    local browseFolds,savedOffset=folded,nil
    local selected,hovered,hot,lastSelection,renderedGroups,followIndex
    local scroll,render,rebuild
    side.rows=pool

    local function titleColor(q,hover)
        if q.failed then return unpack(T.red) end
        local c=DFUI.tempDB.WorldMap.questDifficulty and S.QuestColor(q.level,hover)
        if c then return c.r,c.g,c.b end
        return T.Color("rowMain")
    end
    local function mark()
        local focus=hot and hot.line and hot.line.q or selected
        local previous,slot
        for _,b in ipairs(pool) do
            local q=b.line and b.line.q
            if previous~=q then previous,slot=q,N:LocatedJournalGoal(q) end
            local goal=b.line and b.line.goal
            local located=slot and goal and goal.slot==slot or false
            local active=q and ((hovered and q.id and hovered[q.id]) or (not hovered and q==focus))
            active=active and true or false
            local chosen=q and q==selected or false
            local hover=active and (hot or hovered) and true or false
            if b.active~=active or b.chosen~=chosen or b.hovered~=hover or b.located~=located or b.focusSlot~=slot then
                b.active,b.chosen,b.hovered,b.located,b.focusSlot=active,chosen,hover,located,slot
                if located or (goal and active and not slot) then b.wash:Show() else b.wash:Hide() end
                if q and not b.line.goal then
                    if b.badge and b.badge:IsShown() then b.badge:PaintBadge(b.badge.number,chosen,false,hover) end
                    -- 选中底纹与指针亮边分别维护，浏览其他任务时仍可定位当前任务。
                    if chosen then b.selection:Show() else b.selection:Hide() end
                    if hover then b.glow:Show() else b.glow:Hide() end
                    -- 旧端等级是辅助信息，任务名独立表达难度和失败状态。
                    b.prefix:SetTextColor(T.Color("rowSub"))
                    b.textLabel:SetTextColor(titleColor(q,hover))
                else
                    if located then b.glow:Show() else b.glow:Hide() end
                    b.selection:Hide()
                    if q and b.line.goal then
                        local red,green,blue=unpack(b.line.goal.done and T.green or T.style.rowSub.color)
                        b.prefix:SetTextColor(red,green,blue)
                        b.textLabel:SetTextColor(red,green,blue)
                        b.count:SetTextColor(red,green,blue)
                    end
                end
            end
        end
    end
    function side:RefreshGoalRows()
        if self.detail and self.detail.quest then self.detail:RefreshGoalRows()
        elseif self.list:IsShown() then mark() end
    end
    function side:AreaHover(id,pin)
        if self.rareOpen then return end
        if self.areaTip then self.tip:Hide() self.areaTip=nil end
        if not self:IsShown() then return end
        hovered=id and {[id]=true} or nil
        if not (self.detail and self.detail.quest) then mark() end
        local q=id and self.byID and self.byID[id]
        if q and pin and not (self.context and self.context.cover:IsShown()) then
            self.areaTip=pin
            tooltip(pin,q,true)
            return true
        end
    end
    function side:PinHover(pin)
        if self.areas then self.areas:Hover(pin) end
        if self.rareOpen then return end
        if not self:IsShown() then return end
        hovered=nil
        local linked=false
        if pin then
            hovered={}
            for _,id in P.Nodes(pin) do hovered[id]=true end
            for id in pairs(hovered) do
                if self.byID and self.byID[id] and self:BindPin(pin) then
                    linked=true
                    break
                end
            end
        end
        self:SetPinHint(linked)
        if not (self.detail and self.detail.quest) then mark() end
    end

    local function toggleWatch(q,check)
        N:ToggleJournalWatch(q)
        if check and valid(q) then check:SetChecked(IsQuestWatched(q.index)) end
    end
    function side:Back(skipRender)
        if not self.detail or not self.detail.quest then return end
        local preview=not self.detail.quest.index
        local trip=self.trip
        self.trip=nil
        self.detail.back:SetLabel(DFUI.L("‹  返回列表"))
        self.detail:Release()
        self.heading:Hide()
        self.search:Show()
        list:Show()
        if preview then
            actions.stop()
            -- 预览没有改动日志选中项。返回列表时同一帧恢复高亮与底栏。
            if not skipRender then
                selected=nil
                local index=GetQuestLogSelection()
                for _,group in ipairs(self.groups or {}) do
                    for _,q in ipairs(group) do
                        if q.index and q.index==index then selected=q break end
                    end
                    if selected then break end
                end
                if self.areas then self.areas:Select(selected and selected.id) end
            end
            if DFUI.tempDB.WorldMap.questSummary then actions.summary(not skipRender and selected or nil) end
        end
        if skipRender then return end
        if trip and atMap(trip.c,trip.z,trip.file) then
            self.returning=trip
            if trip.fromC==0 then SetMapZoom(0)
            elseif trip.fromZ==0 then SetMapZoom(trip.fromC)
            else SetMapZoom(trip.fromC,trip.fromZ) end
            self:Schedule(true)
        else rebuild() end
    end

    local function perform(action,q,goal)
        if not q then return end
        DFUI.tools.LeavePanelTip()
        if action=="locate" and not goal and not DFUI.tempDB.WorldMap.questPulse then return end
        if q.id then
            local live=side.byID[q.id]
            if not live or live.name~=q.name or live.index~=q.index then side:Schedule() return end
            q=live
        end
        if action=="watch" then
            if canWatch(q) then toggleWatch(q) end
            return
        end
        local party=action=="abandon" or action=="share"
        if not valid(q,party) or not selectEntry(q,action=="details",party) then
            side:Schedule()
            return
        end
        if party then
            partyAction(action,q)
            side:Schedule(false,DFUI.tempDB.WorldMap.questSummary)
            return
        end
        side:ClearInteraction()
        selected=q
        if side.areas then side.areas:Select(q.id) end
        lastSelection=GetQuestLogSelection()
        mark()
        -- 右键菜单的「高亮地图位置」仍可预览现有图钉。已完成行始终回查来源。
        local source=goal and (action=="goal" or (action=="locate" and (q.ready or goal.done
            or not q.pinned or not DFUI.tempDB.WorldMap.questPulse)))
        if source or (action=="locate" and not q.pinned and canLocate(q)) then
            -- 只有显式请求定位才交给 pfQuest 搜索、切图。普通详情不重建路线。
            local c,z,file=GetCurrentMapContinent(),GetCurrentMapZone(),GetMapInfo()
            if goal then
                if actions.stop then actions.stop() end
                if not N:LocateJournalGoal(q,goal) then return end
            elseif not N:LocateJournalQuest(q) then side:Schedule() return end
            -- 原版返回按钮恢复来源地图。只记住详情里主动定位产生的同步切图。
            if side.detail and side.detail.quest==q and q.id and c and c>=0 and z and z>=0
                and SetMapZoom and not atMap(c,z,file) then
                local trip=side.trip or {fromC=c,fromZ=z,fromFile=file}
                trip.c,trip.z,trip.file=GetCurrentMapContinent(),GetCurrentMapZone(),GetMapInfo()
                side.trip=trip
                side.detail.back:SetLabel(DFUI.L("‹  返回原图"))
                side:Schedule(true)
            end
            return
        end
        actions.select(q,goal)
        if action=="details" then
            if side.rareOpen then side:SetRare(false) end
            if side.trip and side.detail.quest.id~=q.id then
                side.trip=nil
                side.detail.back:SetLabel(DFUI.L("‹  返回列表"))
            end
            side.search:ClearFocus()
            side.search:Hide()
            side.heading:Show()
            list:Hide()
            if not side.detail then side.detail=makeDetails(side,perform,actions) end
            side.detail:Display(q,true)
        end
    end
    function side:OpenMenu(owner,choices,goal)
        side:ClearInteraction()
        side.search:ClearFocus()
        if not side.context then side.context=makeQuestMenu(side,perform) end
        side.context:Open(owner,choices,goal)
    end
    local function choose(row,q,button)
        local goal=row.line and row.line.goal
        if button=="RightButton" then
            if not valid(q) then side:Schedule() return end
            side:OpenMenu(row,{q},goal)
        elseif IsShiftKeyDown() then
            if ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
                if not valid(q) then side:Schedule() return end
                if not P.InsertLink(q.id,q.name) and ChatFrameEditBox.Insert then
                    ChatFrameEditBox:Insert("["..q.name.."]")
                end
            elseif canWatch(q) then toggleWatch(q) end
        else
            perform("details",q,goal)
            if goal and side.detail and side.detail.quest==q then perform("goal",q,goal) end
        end
    end
    function side:AreaClick(owner,id,button)
        if self.areaTip then self.tip:Hide() self.areaTip=nil end
        if not self:IsShown() then self.toggle:Click() end
        local q=self.byID and self.byID[id]
        if q then choose(owner,q,button) end
    end

    -- 标准 pfQuest 图钉的左键和修饰键全部保留；只在首次悬停时加一个右键抬起处理。
    -- 节点池会复用同一按钮，点击时重新读取 node，绝不保存上次悬停的任务 ID。
    local function pinUp()
        local pin=this
        if arg1~="RightButton" or IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown()
            or not side:IsShown() or not WorldMapFrame:IsShown()
            or not P.Clickable(pin) or not P.WorldPin(pin) or pin:GetAlpha()==0 then return end
        local seen,choices={},{}
        for _,id in P.Nodes(pin) do
            local q=side.byID and side.byID[id]
            if q and not seen[id] then
                seen[id]=true
                table.insert(choices,q)
            end
        end
        if choices[2] then
            table.sort(choices,byLevel)
            side:OpenMenu(pin,choices)
        elseif choices[1] then perform("details",choices[1]) end
    end
    function side:BindPin(pin)
        if not P.Clickable(pin) then return end
        if not pin:GetScript("OnMouseUp") then pin:SetScript("OnMouseUp",pinUp) end
        return pin:GetScript("OnMouseUp")==pinUp
    end

    local function press(b,down)
        if not b.line or not (b.line.group or b.line.q) or b.pressed==down then return end
        b.pressed=down
        local d=down and 1 or 0
        b.textLabel:SetPoint("LEFT",b,"LEFT",b.textX+d,b.textY-d)
    end
    -- 悬停只提亮折叠图标。行会复用，每次都重设文字颜色。
    local function paintHeader(b,hover)
        b.textLabel:SetTextColor(T.Color("groupTitle"))
        b.count:SetTextColor(T.Color("note"))
        b.fold:SetAlpha(hover and 1 or .8)
    end
    local function create(i)
        local b=CreateFrame("Button",nil,list)
        b:SetHeight(23)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.bg=S.Image(b,"divider","BACKGROUND",nil,32)
        b.bg:SetPoint("TOPLEFT",b,"TOPLEFT",0,-5)
        b.bg:SetPoint("TOPRIGHT",b,"TOPRIGHT",0,-5)
        b.bg:SetAlpha(.95)
        b.wash=b:CreateTexture(nil,"BACKGROUND")
        b.wash:SetTexture(.66,.46,.1,.09)
        b.wash:SetPoint("TOPLEFT",b,"TOPLEFT",-2,0)
        b.wash:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",2,0)
        b.selection=S.Image(b,"mapSelected","BACKGROUND")
        b.selection:SetPoint("TOPLEFT",b,"TOPLEFT",-2,0)
        b.selection:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",2,0)
        b.selection:SetAlpha(.82)
        b.glow=S.Image(b,"shine","BORDER")
        b.glow:SetBlendMode("ADD")
        b.glow:SetPoint("TOPLEFT",b,"TOPLEFT",-1,0)
        b.glow:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",2,0)
        b.glow:SetVertexColor(1,.714,.165,.36)
        b.icon=S.Image(b,"offer","ARTWORK",21,21)
        -- 分类图标、追踪框和完成勾共享末列，组名与折叠按钮共用中心线。
        b.icon:SetPoint("RIGHT",b,"RIGHT",-3,2)
        b.fold=b:CreateTexture(nil,"ARTWORK")
        b.fold:SetWidth(16) b.fold:SetHeight(16)
        b.fold:SetPoint("LEFT",b,"LEFT",4,2)
        b.textLabel=label(b,"rowMain")
        b.prefix=label(b,"rowSub")
        b.count=label(b,"rowSub")
        local check=CreateFrame("CheckButton",nil,b)
        check:SetWidth(21) check:SetHeight(21)
        check:SetPoint("RIGHT",b,"RIGHT",-3,0)
        local path=DFUI:GetInfoOrCons("tex").."panels\\df\\professions\\recipe\\checkbox-"
        local normal=S.Image(check,"check","ARTWORK")
        normal:SetAllPoints(check)
        check:SetNormalTexture(normal)
        check:SetPushedTexture(path.."down.tga")
        check:SetHighlightTexture(path.."highlight.tga","ADD")
        check:SetCheckedTexture(path.."check.tga")
        check:SetScript("OnEnter",function()
            DFUI.tools.ShowPanelTip(check,"ANCHOR_LEFT",IsQuestWatched(b.line.q.index) and DFUI.L("取消追踪") or DFUI.L("追踪任务"),
                DFUI.L("Shift + 左键点击任务或目标也可切换追踪"))
        end)
        check:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
        check:SetScript("OnHide",DFUI.tools.LeavePanelTip)
        check:SetScript("OnClick",function() if b.line and b.line.q then toggleWatch(b.line.q,check) end end)
        local function lineKey()
            if b.line then return b.line.group,pressKey(b.line.q,b.line.goal) end
        end
        DFUI.GuardPanelPress(check,lineKey)
        b:SetScript("OnMouseDown",function() press(b,true) end)
        b:SetScript("OnMouseUp",function() press(b,false) end)
        b.check=check
        local function enter()
            local q=b.line and b.line.q
            if not q then
                if b.line and b.line.group then
                    paintHeader(b,true)
                end
                return
            end
            hot=b
            mark()
            tooltip(b,q)
            if q.pinned then actions.preview(q.id,q.name,q.level,q.pinned,b.line.goal) end
        end
        b.enter=enter
        HookScript(b,"OnEnter",enter)
        local function leave()
            if b.pressed then press(b,false) end
            if b.line and b.line.group then
                paintHeader(b,false)
            end
            if hot==b then
                hot=nil
                mark()
                side.tip:Hide()
                actions.leave()
            end
        end
        b.leave=leave
        HookScript(b,"OnLeave",leave)
        HookScript(b,"OnHide",leave)
        b:SetScript("OnClick",function()
            local line=b.line
            if not line then return end
            if line.group and arg1~="RightButton" then
                folded[line.foldKey]=not line.collapsed
                rebuild()
            elseif line.q then choose(b,line.q,arg1) end
        end)
        DFUI.GuardPanelPress(b,lineKey)
        pool[i]=b
        return b
    end

    local function paint(b,line,top,h)
        local q,g,goal=line.q,line.group,line.goal
        if b.rowTop~=top then
            b.rowTop=top
            b:SetPoint("TOPLEFT",list,"TOPLEFT",0,-top)
            b:SetPoint("TOPRIGHT",list,"TOPRIGHT",0,-top)
        end
        if b:GetHeight()~=h then b:SetHeight(h) end
        local region=q and questRegion(side,q.id)
        local indent=line.indent or 0
        if region and not goal then
            if not b.badge then
                b.badge=CreateFrame("Frame",nil,b)
                b.badge:SetWidth(21) b.badge:SetHeight(22)
                b.badge:SetPoint("LEFT",b,"LEFT",4,0)
                N:QuestBadge(b.badge,30)
            end
            b.badge.number=region.number
            b.badge:Show()
        elseif b.badge then b.badge:Hide() end
        b.line,b.active,b.pressed=line,nil,false
        b.icon:Hide() b.fold:Hide() b.bg:Hide()
        b.count:SetText("")
        b.prefix:SetText("")
        b.check:Hide()
        goalCheck(b,goal and goal.done,44+indent,-math.floor((h-16)/2))
        local text,x,right=line.message,9,6
        local fs=b.textLabel
        local role=g and "groupTitle" or goal and "rowSub" or q and "rowMain" or "note"
        if b.role~=role then S.Text(fs,role) b.role=role end
        b.count:ClearAllPoints()
        if g then
            b.bg:Show()
            local foldID=line.collapsed and "plus" or "minus"
            if b.foldID~=foldID then
                b.fold:SetTexture(DFUI:GetInfoOrCons("tex").."meter\\"..foldID..".tga")
                b.foldID=foldID
            end
            if g==1 then S.Set(b.icon,"offer") b.icon:Show() end
            b.fold:Show()
            paintHeader(b,false)
            b.count:SetPoint("RIGHT",b,"RIGHT",g==1 and -29 or -5,2)
            b.count:SetText("("..line.n..")")
            text,x,right=line.title,26,DFUI.MeasureWidth(b.count:GetText(),b.count)+(g==1 and 36 or 12)
        elseif goal then
            b.prefix:SetPoint("LEFT",b,"LEFT",47+indent,-.5)
            if not goal.done then b.prefix:SetText("-") end
            text,x=goal.text,59+indent
            local ratio
            text,ratio=N:JournalProgress(text)
            if ratio then
                b.count:SetPoint("RIGHT",b,"RIGHT",-5,-.5)
                b.count:SetText(ratio)
                right=DFUI.MeasureWidth(ratio,b.count)+16
            end
        elseif q then
            b.prefix:SetPoint("LEFT",b,"LEFT",11+indent,-.5)
            b.prefix:SetText(q.level>0 and ("["..q.level.."]") or "")
            text,x,right=q.name,47+indent,33
            if q.ready then
                S.Set(b.icon,"ready")
                b.icon:Show()
            else updateWatchCheck(b.check,q) end
        else fs:SetTextColor(T.Color("note")) end
        b.textX,b.textY=x,g and 2 or -.5
        fs:SetPoint("LEFT",b,"LEFT",b.textX,b.textY)
        fs:SetText(DFUI.TruncateToWidth(text,side:GetWidth()-33-x-right,fs))
        b:Show()
    end
    local function rowHeight(line) return line.group and 31 or 23 end
    -- 若一屏的最后一行只能放标题，将其和第一条目标一起留到下次滚动。
    -- 同理，展开的分组标题至少要带一条任务；多个目标仍可逐行滚动。
    local function requiredHeight(i)
        local line,after=lines[i],lines[i+1]
        local needed=rowHeight(line)
        if line.group and after and not after.group then
            needed=needed+rowHeight(after)
            line,after=after,lines[i+2]
        end
        if line.q and not line.goal and after and after.goal then needed=needed+23 end
        return needed
    end
    render=function(value)
        local available,n=side.height-17,table.getn(lines)
        offset=math.max(0,math.min(limit,value))
        local used,visible,regular=0,0,0
        while visible+offset<n do
            local i=visible+offset+1
            local line=lines[i]
            local h=rowHeight(line)
            if used+h>available or (visible>0 and used+requiredHeight(i)>available) then break end
            visible=visible+1
            used=used+h
            if not line.group then regular=regular+1 end
        end
        -- 整组换页时把余量分给正文行，每行最多加 2，短列表和分组标题保持原高。
        local spare=limit>0 and math.min(regular*2,math.floor(available-used)) or 0
        local index,added=0,0
        used=0
        for i=1,visible do
            local line=lines[offset+i]
            local h=rowHeight(line)
            if spare>0 and not line.group then
                index=index+1
                local nextAdded=math.floor(spare*index/regular)
                h=h+nextAdded-added
                added=nextAdded
            end
            local b=pool[i] or create(i)
            local old=b.line and b.line.q
            local oldGoal=b.line and b.line.goal
            paint(b,line,used,h)
            if b==hot then
                if old and line.q and old.id==line.q.id and old.name==line.q.name
                    and (oldGoal==line.goal or (oldGoal and line.goal and oldGoal.text==line.goal.text
                        and oldGoal.kind==line.goal.kind)) then tooltip(b,line.q)
                else
                    b.leave()
                    if line.q then b.enter() end
                end
            end
            used=used+h
        end
        for i=visible+1,table.getn(pool) do
            local b=pool[i]
            if b==hot then b.leave() end
            b.line=nil b:Hide()
        end
        mark()
        -- 以末页完整行计算比例，溢出不足一行时仍有可拖动的行程。
        scroll(offset,limit,pageHeight,totalHeight)
    end
    local function scrollTo(value)
        followIndex=nil
        value=math.max(0,math.min(limit,value))
        if value~=offset then render(value) end
    end
    -- 仅响应日志中的主动选择。保持可见标题的位置，搜索或折叠排除的任务不强行展开。
    local function revealSelection()
        if not selected or not list:IsShown() or limit==0 then return end
        for _,b in ipairs(pool) do
            if b.line and b.line.q==selected and not b.line.goal then return end
        end
        for i,line in ipairs(lines) do
            if line.q==selected then
                scrollTo(lines[i-1] and lines[i-1].group and i-2 or i-1)
                return true
            end
        end
    end
    side.list=list
    scroll=journalScroll(list,list,5,
        function(d) scrollTo(offset+d) end,
        function(r) scrollTo(math.floor(limit*r+.5)) end,
        function() if list:IsShown() then scrollTo(offset-arg1*3) end end)
    side:EnableMouseWheel(true)
    side:SetScript("OnMouseWheel",list:GetScript("OnMouseWheel"))
    local function matchesSearch(q,needle)
        if needle=="" then return true end
        if not q.searchTitle then q.searchTitle=string.lower(caption(q)) end
        if string.find(q.searchTitle,needle,1,true) then return true end
        if q.goals then
            for _,goal in ipairs(q.goals) do
                if not goal.searchText then goal.searchText=string.lower(goal.text) end
                if string.find(goal.searchText,needle,1,true) then return true end
            end
        end
    end
    rebuild=function()
        renderedGroups=side.groups
        lines={}
        local headings=0
        local needle=string.lower(side.taskQuery or side.search:GetText() or "")
        -- 按原生日志标题及行号排列，进行中和可交付共用一个地区。
        -- 地图独立折叠，不能调用原生折叠接口改变 QuestLog 的序号。
        local sections,byZone={},{}
        local groups=side.groups or {}
        for i=2,4 do
            for _,q in ipairs(groups[i] or {}) do
                local zone=q.zone or side.zoneLabel or DFUI.L("任务日志")
                local section=byZone[zone]
                if not section then
                    section={title=zone,key=zone,first=q.index or 0,away=i==4}
                    byZone[zone]=section
                    table.insert(sections,section)
                end
                section.first=math.min(section.first,q.index or 0)
                table.insert(section,q)
            end
        end
        table.sort(sections,function(a,b)
            if a.away~=b.away then return not a.away end
            return a.first<b.first
        end)
        local nextGroup=1
        for _,group in ipairs(sections) do
            table.sort(group,function(a,b) return (a.index or a.id)<(b.index or b.id) end)
            if not group.away then nextGroup=nextGroup+1 end
        end
        if groups[1] then table.insert(sections,nextGroup,groups[1]) end
        for _,group in ipairs(sections) do
            local g=group.key or 1
            local matches=group
            if needle~="" then
                matches={}
                for _,q in ipairs(group) do
                    if matchesSearch(q,needle) then table.insert(matches,q) end
                end
            end
            local n=table.getn(matches)
            if n>0 or (needle=="" and g==1 and P.GiversOff()) then
                headings=headings+1
                -- 远区收起不影响该区后来出现本图目标时的展开状态。
                local foldKey=group.away and ("remote\031"..g) or g
                local collapsed=folded[foldKey]
                if collapsed==nil then collapsed=group.away and needle=="" end
                table.insert(lines,{group=g,n=n,title=group.title or offerHeader,collapsed=collapsed,foldKey=foldKey})
                if not collapsed then
                    -- 同一组共享编号列，滚动或搜索时不随可见行改变缩进。
                    local indent=0
                    local regions=side.areas and side.areas.regions
                    if regions then
                        for _,q in ipairs(group) do
                            if questRegion(side,q.id) then indent=20 break end
                        end
                    end
                    for _,q in ipairs(matches) do
                        table.insert(lines,{q=q,indent=indent})
                        if g~=1 then
                            for _,goal in ipairs(q.goals or {}) do
                                -- 旧端可回查已完成目标的来源，保留对应的点击行。
                                table.insert(lines,{q=q,goal=goal,indent=indent})
                            end
                        end
                    end
                    if n==0 and g==1 and P.GiversOff() then
                        table.insert(lines,{message=DFUI.L("可在 pfQuest 开启可接任务显示")})
                    end
                end
            end
        end
        if not lines[1] then table.insert(lines,{message=needle=="" and DFUI.L("本区暂无任务") or DFUI.L("没有匹配的任务")}) end
        limit=table.getn(lines)
        totalHeight=limit*23+headings*(31-23)
        local used=0
        while limit>0 and used+rowHeight(lines[limit])<=side.height-17 do
            used=used+rowHeight(lines[limit])
            limit=limit-1
        end
        pageHeight=used
        render(offset)
    end
    function side:ClearInteraction()
        self.areaTip=nil
        hovered=nil
        if hot then hot.leave() end
        self.tip:Hide()
        if self.context then
            self.context.cover:Hide()
            self.context:Release()
        end
        self:SetPinHint(false)
    end
    -- 保留搜索、折叠状态和滚动位置，仅释放本轮数据。行池仍可复用。
    function side:ReleaseList()
        if self.rareOpen then self:SetRare(false) end
        self:SetScript("OnUpdate",nil)
        self:ClearInteraction()
        self:Back(true)
        self.groups,self.byID,self.targets,self.returning,self.lookup=nil,nil,nil,nil,nil
        self.summaryPending=nil
        selected,lastSelection,renderedGroups,followIndex=nil,nil,nil,nil
        lines={}
        for _,b in ipairs(pool) do
            b.line=nil
            b:Hide()
        end
    end
    -- 日志主动选择应当结束可接任务预览。预览本身从未改动原生选中项，
    -- 所以即使再次点击同一任务，也不能只比较 GetQuestLogSelection()。
    function side:FollowSelection(q,refresh)
        followIndex=nil
        self:ClearInteraction()
        local detail=self.detail and self.detail.quest
        if detail and (not q or detail.index~=q.index or detail.id~=q.id or detail.name~=q.name) then
            self:Back(true)
        end
        -- 只切换选中项时，复用当前页的任务和目标。若事件已排队、详情期间列表
        -- 已换批或原生索引改变，仍由下一帧统一读取，不能沿用旧的进度。
        local current=q and q.id and self.byID and self.byID[q.id]
        if not refresh and current and current.index==q.index and current.name==q.name
            and current.level==q.level and self.targets and renderedGroups==self.groups
            and not self:GetScript("OnUpdate") and not self.summaryPending then
            selected,lastSelection=current,current.index
            if self.areas then self.areas:Select(current.id) end
            if not revealSelection() then mark() end
            if DFUI.tempDB.WorldMap.questSummary then actions.summary(current) end
            return
        end
        if not refresh and q then followIndex=q.index end
        lastSelection=nil
        self:Schedule(false,DFUI.tempDB.WorldMap.questSummary)
    end
    function side:Search()
        followIndex=nil
        -- 搜索有独立的分组状态，退出后回到原列表的位置。
        if (self.search:GetText() or "")~="" then
            savedOffset=savedOffset or offset
            folded,offset={},0
        else
            folded,offset,savedOffset=browseFolds,savedOffset or 0,nil
        end
        rebuild()
    end
    function side:Populate(groups,reset)
        local follow=followIndex
        followIndex=nil
        local detail=self.detail and self.detail.quest
        self.byID={}
        if reset then
            offset,savedOffset=0,nil
            self:ClearInteraction()
        end
        local current=GetQuestLogSelection()
        local offer=not reset and current==lastSelection and selected and not selected.index and selected.id
        lastSelection=current
        selected=nil
        for _,group in ipairs(groups) do
            for _,q in ipairs(group) do
                if q.id then self.byID[q.id]=q end
                if offer and q.id==offer then selected=q
                elseif not selected and q.index and q.index==current then selected=q end
            end
        end
        self.groups=groups
        if self.areaTip then
            local q=self.byID[self.areaTip.id]
            if q and self.areaTip:IsShown() then tooltip(self.areaTip,q,true)
            else self.tip:Hide() self.areaTip=nil end
        end
        if self.areas then self.areas:Select(selected and selected.id) end
        if self.context and self.context.choices then
            for _,q in ipairs(self.context.choices) do
                if not valid(q,true) then
                    self.context.cover:Hide()
                    self.context:Release()
                    break
                end
            end
        end
        if detail and not reset and selected and selected.name==detail.name
            and (selected.index==nil)==(detail.index==nil) then
            -- 扫描前打开的详情还没有 ID，只在同一行、同名同等级时补齐。
            if (detail.id and selected.id==detail.id)
                or (not detail.id and detail.index==selected.index and detail.level==selected.level) then
                if selected.id~=detail.id then self.detail.dirty=true end
                self.detail:Display(selected,false)
                return selected
            end
        end
        self:Back(true)
        rebuild()
        if follow and selected and selected.index==follow then revealSelection() end
        return selected
    end
end

function N:MapQuestSidebar(host,actions)
    if not GetNumQuestLogEntries or not GetQuestLogSelection then return end
    local map,button=WorldMapFrame,WorldMapButton
    local db=DFUI.tempDB.WorldMap
    local side=DFUI.CreateRetailInset(host,{levelOffset=6})
    host.journal=side
    N.journalSidebar=side
    -- 旧客户端 /reload 仍可能使用启动时的 TOC。区域脚本缺席时继续使用原始图钉。
    local areas=P.HasMap() and P.Available() and N.MapQuestAreas and N.QuestBadge and N.QuestAreaTile and N:MapQuestAreas(button,side)
    side.areas=areas
    side:ClearAllPoints()
    side:EnableMouse(true)
    S.Inset(side)
    S.Set(side.bg,"book")
    local heading=label(side,"windowTitle")
    side.heading=heading
    -- 侧栏上沿比地图高 2，顶栏控件共用地名的中心线。
    side.headerY=N.mapInsets.navY-2
    heading:SetPoint("LEFT",side,"TOPLEFT",35,side.headerY)
    heading:Hide()
    local search=CreateFrame("EditBox",nil,side)
    local pinHint=label(side,"note")
    side.pinHint=pinHint
    pinHint:SetPoint("LEFT",side,"TOPLEFT",35,side.headerY)
    pinHint:Hide()
    function side:SetPinHint(linked)
        if linked then
            pinHint:SetText(DFUI.TruncateToWidth(DFUI.L("右键查看关联任务"),search:GetWidth(),pinHint))
            pinHint:Show()
            heading:Hide()
            search:Hide()
        else
            pinHint:Hide()
            if self.detail and self.detail.quest then heading:Show() else search:Show() end
        end
    end
    side.search=search
    search:SetAutoFocus(false)
    search:SetMaxLetters(64)
    search:SetWidth(222) search:SetHeight(21)
    search:SetPoint("LEFT",side,"TOPLEFT",35,side.headerY)
    local hint,clear=DFUI.StylePanelSearch(search,T.dense)
    search:SetTextInsets(20,20,0,0)
    S.Set(search.capLeft,"searchL"):SetHeight(21)
    S.Set(search.center,"searchM"):SetHeight(21)
    S.Set(search.capRight,"searchR"):SetHeight(21)
    search.capLeft:SetPoint("LEFT",search,"LEFT",0,0)
    search.center:SetPoint("LEFT",search,"LEFT",8,0)
    S.Set(search.glass,"glass"):SetPoint("LEFT",search,"LEFT",3,0)
    search.glass:SetWidth(13) search.glass:SetHeight(13)
    hint:SetPoint("LEFT",search,"LEFT",21,-.5)
    hint:SetText(DFUI.L("搜索任务或目标"))
    local total=label(side,"note")
    total:SetPoint("RIGHT",side,"TOPRIGHT",-5,side.headerY)
    local toggle=CreateFrame("Button",nil,host)
    toggle:SetFrameLevel(host:GetFrameLevel()+9)
    toggle:SetWidth(25) toggle:SetHeight(25)
    local icon=S.Image(toggle,"hide","ARTWORK")
    icon:SetAllPoints(toggle)
    local function face(pressed)
        local id=db.questSidebar and "hide" or "show"
        S.Set(icon,pressed and (id.."Down") or id)
    end
    toggle:SetScript("OnMouseDown",function() face(true) end)
    toggle:SetScript("OnMouseUp",function() face(false) end)
    toggle:SetScript("OnHide",function() face(false) DFUI.tools.LeavePanelTip() end)
    DFUI.MapButtonFeedback(toggle,"OVERLAY")
    local function updateTitle()
        if WorldMapFrameTitle then
            WorldMapFrameTitle:SetText(db.questSidebar and DFUI.L("地图和任务日志") or (WORLD_MAP or DFUI.L("世界地图")))
        end
    end
    local c,z,file,zone,offers
    local function layout()
        local ratio=button:GetEffectiveScale()/host:GetEffectiveScale()
        local compact=ratio<.9
        local w=compact and 284 or 350
        -- 10.1 缩小窗口的 questLogWidth 为 290，计入地图与书页间的 6 单位间隙。
        local gap=compact and 6 or 9
        side:SetPoint("TOPLEFT",button,"TOPRIGHT",gap,2)
        local extra=db.questSidebar and w+gap or 0
        host:ClearAllPoints()
        host:SetPoint("TOPLEFT",button,"TOPLEFT",-N.mapInsets.side,N.mapInsets.top)
        host:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",N.mapInsets.side+extra,-N.mapInsets.bottom)
        toggle:ClearAllPoints()
        face(false)
        if extra>0 then
            toggle:SetPoint("LEFT",side,"TOPLEFT",0,side.headerY)
            search:SetWidth(w-128)
            search.center:SetWidth(w-144)
            side:SetWidth(w)
            side.height=button:GetHeight()*ratio+26
            side:SetHeight(side.height)
            side:Show()
            if side.RareMapChanged then side:RareMapChanged() end
        else
            local anchor=host.foldAnchor or host.regionButton
            toggle:SetPoint("RIGHT",anchor,"LEFT",-6,0)
            search:ClearFocus()
            side:ReleaseList()
            offers=nil
            side:Hide()
        end
        updateTitle()
        if N:Own(11) then
            map.dfSidebarWidth=extra
            local ins=N.mapInsets
            if compact then
                -- 原生缩小态仍按旧边距 15、33 放置地图。按外框实际宽高限制拖动区域。
                map:SetWidth(button:GetWidth()*ratio+ins.side*2+extra)
                map:SetHeight(button:GetHeight()*ratio+ins.top+ins.bottom)
                if WorldMapDetailFrame then
                    WorldMapDetailFrame:ClearAllPoints()
                    WorldMapDetailFrame:SetPoint("TOPLEFT",map,"TOPLEFT",ins.side/ratio,-ins.top/ratio)
                end
                if map.dfLimitJournal then map.dfLimitJournal() end
            elseif WorldMapPositioningGuide then
                -- 1.12 原生地形从 1024×768 定位框顶部偏移 (-502,-69)。
                local x,y=-extra/2,0
                if button:GetWidth()==1002 and WorldMapPositioningGuide:GetHeight()==768 then
                    x=x+502-button:GetWidth()/2
                    y=(button:GetHeight()+ins.bottom-ins.top)/2+69-384
                end
                WorldMapPositioningGuide:ClearAllPoints()
                WorldMapPositioningGuide:SetPoint("CENTER",map,"CENTER",x,y)
                if map.dfFitJournal then map.dfFitJournal() end
            end
        end
    end
    -- 收起日志后只绘制地图，不读任务正文、可接条件或原生日志。
    local function mapOnly()
        areas:SetScript("OnUpdate",nil)
        if not map:IsShown() or db.questSidebar then return end
        if areas:Begin() then
            for _,pin in ipairs(P.Pins() or {}) do
                if P.WorldPin(pin) then areas:Add(pin) end
            end
            areas:Finish()
        end
        if actions.refreshLocation then actions.refreshLocation() end
    end
    local function refresh()
        side:SetScript("OnUpdate",nil)
        if not map:IsShown() or not db.questSidebar then return end
        local a,b,f=GetCurrentMapContinent(),GetCurrentMapZone(),GetMapInfo()
        local changed=c~=a or z~=b or file~=f
        if changed or not side.targets then
            c,z,file=a,b,f
            zone=nil
            if c and c>0 and z and z>0 then zone=({GetMapZones(c)})[z] end
            if areas then areas:SetScript("OnUpdate",nil) end
            side.targets,offers=P.IndexPins(areas)
            actions.reindex(side.targets)
        end
        local trip,back=side.trip,side.returning
        side.returning=nil
        if trip and not atMap(trip.c,trip.z,trip.file) then side.trip,trip=nil,nil end
        local restored=back and atMap(back.fromC,back.fromZ,back.fromFile)
        local groups,n,lookup=collect(zone,side.targets,offers)
        side.lookup=lookup
        side.zoneLabel=zone or DFUI.L("任务日志")
        heading:SetText(DFUI.TruncateToWidth(side.zoneLabel,search:GetWidth(),heading))
        side:SetPinHint(not changed and pinHint:IsShown())
        local amount=n..(MAX_QUESTLOG_QUESTS and ("/"..MAX_QUESTLOG_QUESTS) or "")
        local text=DFUI.L("任务 ")..amount
        total:SetText(side.rareToggle and DFUI.MeasureWidth(text,total)>55 and amount or text)
        local current=side:Populate(groups,changed and not trip and not restored)
        if side.summaryPending then
            side.summaryPending=nil
            actions.summary(current and current.index and current or nil)
        end
    end
    function side:RefreshActions()
        if self.detail and self.detail.quest then self.detail:RefreshActions() end
        if self.context and self.context.cover:IsShown() then self.context.cover:Hide() end
    end
    -- 原生计时到期和手动勾选只改变追踪。任务进度、图钉事件优先完整刷新。
    local function refreshWatch()
        side:SetScript("OnUpdate",nil)
        if not db.questSidebar or not map:IsShown() then return end
        for _,b in ipairs(side.rows) do
            local q=b.line and b.line.q
            if q and q.index and not b.line.goal and not q.ready then
                updateWatchCheck(b.check,q)
            end
        end
        local detail,menu=side.detail,side.context
        if detail and detail.quest then updateWatchButton(detail.buttons.watch,detail.quest) end
        if menu and menu.cover:IsShown() then
            for _,button in ipairs(menu.items) do
                if button.action=="watch" and button.quest then
                    local enabled=updateWatchButton(button,button.quest)
                    button:SetAlpha(enabled and 1 or .5)
                end
            end
        end
    end
    function side:ScheduleWatch()
        if areas and map:IsShown() then areas:RefreshWatch() end
        if db.questSidebar and map:IsShown() and not self:GetScript("OnUpdate") then
            self:SetScript("OnUpdate",refreshWatch)
        end
    end
    function side:Schedule(nodes,updateSummary)
        if updateSummary then self.summaryPending=true end
        if nodes then
            self.targets=nil
            if areas then
                areas:Clear()
                if not db.questSidebar and map:IsShown() then
                    if db.questAreas then areas:SetScript("OnUpdate",mapOnly)
                    elseif actions.refreshLocation then actions.refreshLocation() end
                end
            end
        end
        if db.questSidebar and map:IsShown() and self:GetScript("OnUpdate")~=refresh then
            self:SetScript("OnUpdate",refresh)
        end
    end
    -- 手动追踪模式下 pfQuest 更新序号后可能不刷新图钉，跨区任务也要重新关联。
    P.BindJournal(function()
        if db.questSidebar and map:IsShown() and side.lookup and N:ChangedJournalIDs(side.lookup) then
            side:Schedule(true,db.questSummary)
        end
    end)
    toggle:SetScript("OnClick",function()
        DFUI.tools.LeavePanelTip()
        DFUI:SetTempDB("WorldMap","questSidebar",not db.questSidebar)
        if not db.questSidebar then actions.close() end
        if not db.questSidebar and side.summaryPending then
            side.summaryPending=nil
            actions.summary()
        end
        local rebuildAreas=not side.targets
        layout()
        host.layoutMapHeader()
        if db.questSidebar then
            side.targets=nil
            refresh()
        elseif rebuildAreas then side:Schedule(true) end
    end)
    side.toggle=toggle
    HookScript(toggle,"OnEnter",function()
        DFUI.tools.ShowPanelTip(toggle,"ANCHOR_LEFT",db.questSidebar and DFUI.L("收起任务日志") or DFUI.L("展开任务日志"))
    end)
    HookScript(toggle,"OnLeave",function() face(false) DFUI.tools.LeavePanelTip() end)
    makeList(side,actions)
    if DFUI.Rares then DFUI.Rares:Attach(side,hint,total) end
    search:SetScript("OnTextChanged",function()
        if (search:GetText() or "")=="" then hint:Show() clear:Hide()
        else hint:Hide() clear:Show() end
        if side.rareOpen then side.rarePanel:Refresh()
        elseif not side.taskQuery then side:Search() end
    end)
    local function clearSearch() search:SetText("") search:ClearFocus() end
    clear:SetScript("OnClick",clearSearch)
    search:SetScript("OnEscapePressed",clearSearch)
    search:SetScript("OnEnterPressed",function() search:ClearFocus() end)
    N:After(_G,"WorldMapFrame_SetMapName",updateTitle)
    HookScript(map,"OnShow",function()
        layout()
        side:Schedule(true)
    end)
    HookScript(map,"OnHide",function()
        search:ClearFocus()
        side:ReleaseList()
        offers=nil
        if areas then areas:SetScript("OnUpdate",nil) areas:Clear() areas:Select(nil) end
    end)
    layout()
    side:Schedule(true)
    return side
end
