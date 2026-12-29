-- Lua 5.0.3. Optional extracted 1.12 QuestLogFrame.lua and QuestFrame.lua.
local log,source=print,arg[2]
local file=assert(io.open("tests/ui_interaction.lua","r"))
local code=file:read("*a")
file:close()
local prefix=string.sub(code,1,assert(string.find(code,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
DFUI:InitTempDB()
local create=CreateFrame
function CreateFrame(kind,name,parent)
    local f=create(kind,name,parent)
    function f:GetFont() return "test",12,"" end
    function f:GetStringWidth() return string.len(self:GetText())*5 end
    function f:IsEnabled() return not self.disabled and 1 or 0 end
    function f:Click() if not self.disabled then call(self,"OnClick") end end
    function f:GetNumPoints() return 0 end
    function f:GetButtonState() return "NORMAL" end
    return f
end
local frame=CreateFrame("Frame","QuestLogFrame",UIParent)
frame:SetWidth(768) frame:SetHeight(512)
frame:Hide()
local function widget(key,parent)
    return CreateFrame("Button","QuestLog"..key,parent or frame)
end
for _,name in ipairs({"FrameCloseButton","FrameAbandonButton","TitleText","ListScrollFrame","ListScrollFrameScrollBar",
    "DetailScrollFrame","DetailScrollFrameScrollBar","HighlightFrame","SkillHighlight","Track","ExpandButtonFrame",
    "CountRight","CountMiddle","QuestCount","DummyText","CollapseAllButton","DetailScrollChildFrame"}) do widget(name) end
CreateFrame("Frame","EmptyQuestLogFrame",frame)
CreateFrame("Button","QuestFramePushQuestButton",frame)
CreateFrame("Button","QuestFrameExitButton",frame)
local page=QuestLogDetailScrollChildFrame
for _,name in ipairs({"QuestTitle","ObjectivesText","TimerText","DescriptionTitle","QuestDescription",
    "RewardTitleText","RequiredMoneyText","RequiredMoneyFrame","MoneyFrame","SpacerFrame"}) do widget(name,page) end
for i=1,10 do CreateFrame("FontString","QuestLogObjective"..i,page) widget("Item"..i,page) end
QuestLogRequiredMoneyText:Hide()
QuestLogTimerText:Hide()
for i=1,24 do
    local b=widget("Title"..i)
    b:SetID(i)
    for _,suffix in ipairs({"NormalText","Tag","GroupMates","Check","Highlight"}) do widget("Title"..i..suffix,b) end
end
local entries={{"Valley",true},{"First"},{"Hills",true},{"Lost [A]"},{"Completed",false,1},{"Protected"}}
for i=7,22 do table.insert(entries,{"Quest "..i}) end
local selection,watched,offset,limit,goalCount=2,nil,0,0,1
function GetQuestLogSelection() return selection end
function SelectQuestLogEntry(i) selection=i end
function GetNumQuestLogEntries() return table.getn(entries),20 end
function GetQuestLogTitle(i)
    local e=entries[i]
    if e then return e[1],60,nil,e[2],e.folded,e[3] end
end
function GetNumQuestLeaderBoards(i)
    assert((i or selection)~=6,"unsafe quest objectives")
    return goalCount
end
local goalReads=0
function GetQuestLogLeaderBoard(i,index)
    goalReads=goalReads+1
    if i==2 then return "Found: 2/2","item",true end
    return "Tablet： 0/1","item",false
end
function GetQuestLogQuestText() return "Story","Goal" end
function IsQuestWatched(i) return watched==i end
function AddQuestWatch(i) watched=i end
function RemoveQuestWatch(i) watched=nil end
function GetNumQuestWatches() return limit end
function GetNumPartyMembers() return 0 end
GetQuestLogRequiredMoney,GetNumQuestLogRewards,GetNumQuestLogChoices,GetQuestLogRewardMoney=GetNumPartyMembers,GetNumPartyMembers,GetNumPartyMembers,GetNumPartyMembers
IsCurrentQuestFailed,GetQuestLogTimeLeft,GetQuestLogPushable,IsShiftKeyDown=noop,noop,noop,noop
QuestFrameItems_Update,FauxScrollFrame_Update=noop,noop
function FauxScrollFrame_GetOffset() return offset end
function QuestLogListScrollFrameScrollBar:SetValue(v)
    offset=v/QUESTLOG_QUEST_HEIGHT
    QuestLog_Update()
end
COMPLETE,FAILED,QUEST_LOG_COUNT_TEMPLATE="Complete","Failed","%d/%d"
HIGHLIGHT_FONT_COLOR={r=1,g=1,b=1}
strlen=string.len
if source then
    dofile(source)
    if arg[3] then
        dofile(arg[3])
        for _,key in ipairs({"ItemChooseText","SpellLearnText","ItemReceiveText"}) do widget(key,page) end
        for i=1,10 do
            local key="Item"..i
            local item=_G["QuestLog"..key]
            widget(key.."IconTexture",item)
            local plate=widget(key.."NameFrame",item)
            function plate:SetTexCoord(...) self.uv=arg end
            function item:CreateTexture()
                local rim=CreateFrame("Texture",nil,self)
                function rim:SetTexCoord(...) self.uv=arg end
                return rim
            end
            local name=widget(key.."Name",item)
            function name:SetTextColor(r,g,b) self.rgb={r,g,b} end
        end
        GetQuestBackgroundMaterial,GetQuestLogRewardSpell=noop,noop
        function GetMaterialTextColors() return {1,1,1},{1,1,1} end
        SetItemButtonCount,SetItemButtonTexture=noop,noop
        function SetItemButtonTextureVertexColor(b,r,g) b.iconGreen=g end
        function SetItemButtonNameFrameVertexColor(b,r,g) b.plateGreen=g end
        function MoneyFrame_Update(key) _G[key]:SetWidth(100) end
        REWARD_ITEMS_ONLY,REWARD_ITEMS,REWARD_SPELL="Receive","Also receive","Learn"
    end
    -- pfQuest 拦截特殊任务，跳过客户端的目标与物品查询。
    local original=QuestLog_UpdateQuestDetails
    function QuestLog_UpdateQuestDetails(keepScroll)
        if selection~=6 then original(keepScroll) end
    end
else
    QUESTS_DISPLAYED,MAX_OBJECTIVES,MAX_WATCHABLE_QUESTS=24,10,5
    QuestLog_Update,QuestLog_UpdateQuestDetails=noop,noop
    -- 1.12 找不到任务时返回最后遍历的索引，即最后一个分组标题。
    function QuestLog_GetFirstSelectableQuest()
        for i,e in ipairs(entries) do if not e[2] then return i end end
        return table.getn(entries)
    end
    function GetDifficultyColor() return HIGHLIGHT_FONT_COLOR end
    function QuestLogTitleButton_OnClick()
        SelectQuestLogEntry(this:GetID()+offset)
        QuestLog_UpdateQuestDetails()
        QuestLog_Update()
    end
end
QuestWatch_Update=noop
pfQuest={questlog={},TurtleSafeQuestID=function(_,id,name) return name=="Protected" end}
-- pfQuest 在原生事件之后才发布新的任务序号。扫描本身不触发 QuestLog_Update。
function pfQuest:UpdateQuestlog()
    local nextLog={}
    for i,e in ipairs(entries) do
        if e.id then nextLog[e.id]={title=e[1],qlogid=i} end
    end
    self.questlog=nextLog
    return true
end
pfDatabase={GetQuestIDs=function() error("read-only refresh selected a quest") end}
local clicked={}
for _,key in ipairs({"buttonShow","buttonHide","buttonClean","buttonReset","buttonOnline","buttonLanguage"}) do
    local b=widget(key,page)
    pfQuest[key]=b
    b.txt=b:CreateFontString()
    local action=key
    b:SetScript("OnClick",function() clicked[action]=selection end)
end
DFUI_QuestXPDB={[91]={100,60,46500}}
DFUI_QuestXPNames={First=91}
for _,b in ipairs({QuestLogTitle1,QuestLogTitle2,QuestLogTitle3,QuestLogTitle4}) do
    b:SetScript("OnClick",function() QuestLogTitleButton_OnClick(arg1) end)
end
local abandoned,confirmations=nil,0
QuestLogFrameAbandonButton:SetScript("OnClick",function()
    abandoned=selection
    confirmations=confirmations+1
end)
function UpdateUIPanelPositions() frame.x,frame.y=0,0 end
run("QuestLog")
-- 经验条先于任务列表初始化。汇总不能依赖列表启用，不能选择任务或展开分组。
do
    local oldXP,oldNames,oldLog=DFUI_QuestXPDB,DFUI_QuestXPNames,pfQuest.questlog
    local oldCount,oldTitle,oldGoals,oldLevel=GetNumQuestLogEntries,GetQuestLogTitle,GetNumQuestLeaderBoards,UnitLevel
    local oldSelect,oldExpand=SelectQuestLogEntry,ExpandQuestHeader
    local touched,objectives,player=0,0,35
    local sample={{"Zone",header=true,folded=true},{"Alfa",1},{"Beta",true},{"Gamma",1},
        {"One"},{"Two"},{"Three"},{"Four"},{"Five"},{"Failed",-1}}
    function UnitLevel() return player end
    function SelectQuestLogEntry() touched=touched+1 end
    ExpandQuestHeader=SelectQuestLogEntry
    function GetNumQuestLogEntries() return table.getn(sample) end
    function GetQuestLogTitle(i)
        local q=sample[i]
        return q[1],q.level or 35,nil,q.header,q.folded,q[2]
    end
    function GetNumQuestLeaderBoards(i)
        local q=sample[i]
        objectives=objectives+1
        return q.goals or 1
    end
    pfQuest.questlog={}
    DFUI_QuestXPDB,DFUI_QuestXPNames={},{}
    for i,xp in ipairs({0,3000,3000,2600,2400,2500,2500,2500,2500,100}) do
        DFUI_QuestXPDB[i]={xp,35,0}
        DFUI_QuestXPNames[sample[i][1]]=i
    end
    local function expect(a,b,c,d,e,f)
        local ready,n,pending,m,unknown,other=DFUI.XPQuestTotals()
        assert(ready==a and n==b and pending==c and m==d and unknown==(e or 0) and other==(f or 0),
            string.format("XP totals %s %s %s %s %s %s",ready,n,pending,m,unknown,other))
    end
    expect(8600,3,12400,5)
    sample[2][2],sample[3][2],sample[4][2]=nil,nil,nil
    expect(0,0,21000,8)
    sample={{"Same",1},{"Same",1,level=34},{"Unknown",true},{"Unknown"},{"Zone",1}}
    DFUI_QuestXPNames.Same={2,4,12}
    DFUI_QuestXPDB[12]={1700,34,0}
    expect(1700,2,0,0,2,1) -- 同名同级、未知、已知零经验
    pfQuest.questlog[4]={title="Same",qlogid=1}
    expect(4300,3,0,0,1,1)
    pfQuest.questlog[4].title="Previous"
    expect(1700,2,0,0,2,1)
    -- 35 级日志中只有一项打勾。探索任务也可能没有计数目标，不能当作完成。
    local explore={"来自大海的怀疑",level=30,goals=0}
    sample={{"北风领",header=true},{"需要蹄铁"},{"铭记逝者"},{"安伯郡的光"},{"感恩死者"},{"援助学校"},
        {"比铁还要黑"},{"制奴者"},{"我们边境的兽人"},{"舍伍德采石场的苦难"},
        {"巴洛",header=true},{"最后几行"},{"无尽风暴"},{"巴洛自有月光照"},explore,
        {"污秽精华"},{"真菌热"},{"刺痛的催眠曲"},{"阿拉希高地",header=true},
        {"一位母亲的关心",1,level=34,goals=0}}
    DFUI_QuestXPNames["一位母亲的关心"]=40448
    DFUI_QuestXPDB[40448]={750,34,4500}
    expect(750,1,0,0,0,16)
    explore[2]=true
    expect(750,1,0,0,1,15)
    explore[2]=-1
    expect(750,1,0,0,0,15)
    sample={{"Protected",goals=0},{"The Withered Den",goals=0},{"One",goals=0},{"Two",2},{"Three",false,goals=0}}
    expect(0,0,7400,3,0,2)
    assert(objectives==0,"XP totals must use the same complete flag as the journal")
    sample={{"Alfa",1,level=7}}
    expect(1800,1,0,0)
    player=60
    expect(0,0,0,0)
    player=35
    GetQuestLogTitle=nil
    expect(0,0,0,0)
    assert(touched==0 and selection==2)
    SelectQuestLogEntry,ExpandQuestHeader=oldSelect,oldExpand
    GetNumQuestLogEntries,GetQuestLogTitle,GetNumQuestLeaderBoards,UnitLevel=oldCount,oldTitle,oldGoals,oldLevel
    DFUI_QuestXPDB,DFUI_QuestXPNames,pfQuest.questlog=oldXP,oldNames,oldLog
end
run("QuestLogXP")
frame:Show()
call(frame,"OnShow")
local s=assert(frame.dfJournal)
do
    local drag
    for _,f in ipairs(frames) do
        if f.parent==frame and f:GetScript("OnDragStart") then drag=f end
    end
    assert(drag)
    local active
    function frame:StartMoving() active=true end
    function frame:StopMovingOrSizing() active=false end
    function frame:GetLeft() return active and 155 or 0 end
    function frame:GetTop() return active and 620 or 0 end
    call(drag,"OnDragStart")
    assert(active)
    call(drag,"OnDragStop")
    UpdateUIPanelPositions()
    assert(not active and frame.x==155 and frame.y==620)
    call(drag,"OnDragStart")
    call(frame,"OnHide")
    assert(not active)
    call(frame,"OnShow")
end
assert(s.total==22 and QUESTS_DISPLAYED==19 and not QuestLogTitle20:IsShown())
-- 原生刷新和悬停会重新设置颜色。不能靠初始化时设置一次透明度隐藏文字。
for _,fs in ipairs({QuestLogTitle1NormalText,QuestLogTitle2NormalText,QuestLogTitle5Tag}) do
    fs:Show()
    fs:SetAlpha(1)
end
QuestLog_Update()
QuestLogTitle5Tag:SetTextColor(1,1,1)
assert(not QuestLogTitle1NormalText:IsShown() and not QuestLogTitle2NormalText:IsShown()
    and not QuestLogTitle5Tag:IsShown(),"native text painted over journal rows")
assert(QuestLogTitle2:GetText()=="First","native button text required for quest links")
do
    local list,detail=QuestLogListScrollFrame,QuestLogDetailScrollFrame
    local driver,bars=nil,{}
    for _,f in ipairs(frames) do
        if f.parent==frame and f:GetScript("OnUpdate") then driver=f end
        if rawget(f,"track") and rawget(f,"UpdateThumb") then bars[f.parent]=f end
    end
    local height,scroll=nil,0
    local function instrument(sb)
        local update=sb.UpdateThumb
        sb.writes=0
        sb.track.GetTop=function() return height end
        sb.track.GetBottom=function() return 0 end
        sb.UpdateThumb=function(pos,limit,visible,total)
            sb.writes=sb.writes+1
            update(pos,limit,visible,total)
        end
    end
    local left,right=assert(bars[list]),assert(bars[detail])
    instrument(left)
    instrument(right)
    local range,offset=detail.GetVerticalScrollRange,detail.GetVerticalScroll
    detail.GetVerticalScrollRange=function() return 100 end
    detail.GetVerticalScroll=function() return scroll end
    call(driver,"OnUpdate",.11)
    assert(left.writes==0 and right.writes==0,"unpositioned scrollbar was cached")
    height=200
    for i=1,100 do call(driver,"OnUpdate",.11) end
    assert(left.writes==1 and right.writes==1,"idle scrollbar geometry was rewritten")
    scroll=30
    call(driver,"OnUpdate",.11)
    assert(left.writes==1 and right.writes==2 and right.lastOffset==30)
    height=180
    call(driver,"OnUpdate",.11)
    assert(left.writes==2 and right.writes==3,"track resize ignored")
    detail.GetVerticalScrollRange,detail.GetVerticalScroll=range,offset
end
assert(not QuestLogTrack:IsShown() and not pfQuest.buttonShow:IsShown())
assert(DFUI.QuestRewardText(2,"First",60) and not DFUI.QuestRewardText(4,"Lost [A]",60))
pfQuest.questlog[91]={title="Lost [A]",qlogid=4}
assert(DFUI.QuestRewardText(4,"Lost [A]",60))
assert(not DFUI.QuestRewardText(4,"Different",60))
local title,count=DFUI.Tweaks:JournalProgress("Text: 2 / 3")
assert(title=="Text" and count=="2 / 3")
assert(DFUI.Tweaks:JournalProgress("Deliver a letter")=="Deliver a letter")
local saved={font="custom",profile="test",hotkey="L",x=42}
DFUI_CharacterDB={unrelated=saved}
local checks=0
local function checkRewards()
    if not arg[3] then return end
    local b=QuestLogItem1
    local quality=2
    function GetNumQuestLogRewards() return 1 end
    function GetQuestLogRewardMoney() return 44600 end
    function GetQuestLogRewardInfo(i) assert(i==1) return "Blade","icon",1,quality,nil end
    function b.dfQuestRim:SetTexture(path) self.path=path end
    function QuestLogItem4.dfQuestRim:SetTexture(path) self.path=path end
    QuestFrameItems_Update("QuestLog")
    assert(b:GetWidth()*2+1==283 and b:GetHeight()==45 and QuestLogItem1NameFrame:GetWidth()==119)
    assert(QuestLogItem1IconTexture:GetWidth()==35 and b.dfQuestRim:GetWidth()==39)
    local plate,rim=QuestLogItem1NameFrame,b.dfQuestRim
    assert(plate.anchorTarget==rim and plate.anchorPoint=="LEFT" and plate.relativePoint=="RIGHT" and plate.y==0)
    assert(plate:GetHeight()==rim:GetHeight() and plate.uv[1]==0 and plate.uv[2]==1)
    -- 比较实际描边所在的纹素中心，等高的控件也可能有不同的透明留白。
    local function edge(tex,row)
        return tex:GetHeight()*((row+.5)/64-tex.uv[3])/(tex.uv[4]-tex.uv[3])
    end
    assert(math.abs(edge(plate,11)-edge(rim,13))<.001)
    assert(math.abs(edge(plate,51)-edge(rim,49))<.001)
    assert(QuestLogItem1IconTexture.x==2 and QuestLogItem1IconTexture.y==-2)
    assert(b.anchorTarget==QuestLogItemReceiveText and b.x==0 and b.y==-9)
    assert(QuestLogItemReceiveText.x==0 and QuestLogMoneyFrame.anchorPoint=="LEFT" and QuestLogMoneyFrame.x==41)
    assert(string.find(b.dfQuestRim.path,"slot_green.tga",1,true) and QuestLogItem1Name.rgb[1]==.12)
    assert(b.iconGreen==0 and b.plateGreen==0)
    quality=nil
    QuestFrameItems_Update("QuestLog")
    assert(string.find(b.dfQuestRim.path,"slot_neutral.tga",1,true) and QuestLogItem1Name.rgb[1]==1)
    quality=3
    function GetNumQuestLogChoices() return 2 end
    function GetQuestLogChoiceInfo(i) assert(i<=2) return "Choice","icon",1,2,true end
    function GetQuestLogRewardSpell() return "icon","Spell" end
    REWARD_ITEMS=string.rep("W",40)
    QuestFrameItems_Update("QuestLog")
    assert(QuestLogSpellLearnText.anchorTarget==b and QuestLogItem3.anchorTarget==QuestLogSpellLearnText)
    assert(QuestLogItemReceiveText.anchorTarget==QuestLogItem3 and QuestLogMoneyFrame.anchorPoint=="TOPLEFT")
    assert(QuestLogItem4.anchorTarget==QuestLogMoneyFrame and QuestLogItem4:GetID()==1)
    assert(string.find(QuestLogItem4.dfQuestRim.path,"slot_blue.tga",1,true))
    GetNumQuestLogChoices,GetNumQuestLogRewards=GetNumPartyMembers,GetNumPartyMembers
    QuestFrameItems_Update("QuestLog")
    assert(not b.type and b:GetID()==0 and b.iconGreen==1 and b.plateGreen==1 and QuestLogItem1Name.rgb[1]==1)
    assert(QuestLogSpacerFrame.anchorTarget==QuestLogMoneyFrame)
    GetQuestLogRewardSpell,GetQuestLogRewardMoney=noop,GetNumPartyMembers
    QuestFrameItems_Update("QuestLog")
    assert(not b:IsShown() and not QuestLogRewardTitleText:IsShown())
end
for _,screen in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,zoom in ipairs({.8,1}) do
        local pixels=screen[2]/768*zoom
        UIParent:SetWidth(screen[1]/pixels)
        UIParent:SetHeight(screen[2]/pixels)
        UIParent:SetScale(zoom)
        for scale=7,15 do
            DFUI.tempDB["GUI-Dragonflight"].guiFontScale=scale/10
            assert(DFUI.tools.ScaledSize(20)==scale*2)
            QuestLog_Update()
            QuestLog_UpdateQuestDetails(true)
            checkRewards()
            assert(frame:GetWidth()<=UIParent:GetWidth() and frame:GetHeight()<=UIParent:GetHeight())
            assert(s.search.x+s.search.width<=frame.width/2)
            local edge=0
            for _,b in ipairs({QuestLogFrameAbandonButton,QuestFramePushQuestButton,QuestFrameExitButton,s.locate,s.watch,s.more}) do
                local x=b.anchorPoint=="LEFT" and edge+b.x or b.x
                assert(x>=edge and b.height<=24)
                edge=x+b.width
            end
            assert(edge<=frame.width-91 and QuestLogListScrollFrame.height==QUESTS_DISPLAYED*QUESTLOG_QUEST_HEIGHT)
            assert(-QuestLogListScrollFrame.y+QuestLogListScrollFrame.height<=frame.height-56-s.watch.height)
            assert(-QuestLogDetailScrollFrame.y+QuestLogDetailScrollFrame.height<=frame.height-56-s.watch.height)
            checks=checks+1
        end
    end
end
assert(DFUI_CharacterDB.unrelated==saved and saved.x==42 and saved.font=="custom" and saved.hotkey=="L" and saved.profile=="test")
log("PASS: quest journal offline layout",GetLocale(),checks)
local function search(value)
    s.search:SetText(value)
    call(s.search,"OnTextChanged")
end
s:Scroll(3)
assert(offset==3 and QuestLogTitle1:GetText()=="Lost [A]")
s:Reveal(2)
assert(offset==1)
s:Reveal(22)
assert(offset==3)
do
    local slider=QuestLogListScrollFrameScrollBar
    local set,original,before=slider.SetValue,entries,s.revision
    entries={}
    for i=1,10 do entries[i]=original[i] end
    function slider:SetValue(value)
        self.SetValue=set
        error("journal scroll fault")
    end
    local ok,err=pcall(s.Refresh,s)
    assert(not ok and string.find(tostring(err),"journal scroll fault",1,true))
    assert(not s.refreshing and s.revision==before and s.total==22)
    QuestLog_Update()
    assert(offset==0 and s.total==10 and s.revision==before+1)
    assert(QuestLogTitle1:GetText()=="Valley" and QuestLogTitle2:GetID()==2 and selection==2)
    entries=original
    QuestLog_Update()
    s:Scroll(3)
    assert(offset==3 and s.total==22)
end
if QuestLogTitle2:GetScript("OnMouseDown") then call(QuestLogTitle2,"OnMouseDown","LeftButton") end
local beforeFilter=s.revision
search("[a]")
assert(s.revision==beforeFilter+1,"search rendered twice while resetting the scroll bar")
call(QuestLogTitle2,"OnClick","LeftButton")
assert(selection==2,"filter transferred a press to another quest")
assert(offset==0 and s.total==2 and QuestLogTitle1:GetID()==3 and QuestLogTitle2:GetID()==4)
assert(selection==2 and not clicked.buttonShow)
entries[4][1]="Replacement"
call(QuestLogTitle2,"OnMouseDown","LeftButton")
call(QuestLogTitle2,"OnClick","LeftButton")
assert(selection==2,"a stale row opened a different quest before repaint")
entries[4][1]="Lost [A]"
QuestLog_Update()
call(QuestLogTitle2,"OnMouseDown","LeftButton")
pfQuest.questlog[92],pfQuest.questlog[91]=pfQuest.questlog[91],nil
call(QuestLogTitle2,"OnClick","LeftButton")
assert(selection==2,"same-title replacement inherited a row press")
pfQuest.questlog[91],pfQuest.questlog[92]=pfQuest.questlog[92],nil
call(QuestLogTitle2,"OnMouseDown","LeftButton")
call(QuestLogTitle2,"OnClick","LeftButton")
assert(selection==4 and QuestLogObjective1:GetText()=="Tablet")
if source then
    IsShiftKeyDown=function() return true end
    ChatFrameEditBox=CreateFrame("EditBox")
    gsub=string.gsub
    this=QuestLogTitle2
    QuestLogTitleButton_OnClick()
    assert(ChatFrameEditBox:GetText()=="Lost [A]")
    IsShiftKeyDown=noop
end
goalCount=2
QuestLog_UpdateQuestDetails(true)
assert(QuestLogObjective2:GetText()=="Found" and QuestLogObjective2.anchorTarget==QuestLogObjective1)
assert(QuestLogDescriptionTitle.anchorTarget==QuestLogObjective2)
dofile("tests/quest_targets.lua")(s,entries[4],frames,call,log)
goalCount=0
QuestLog_UpdateQuestDetails(true)
assert(not s.goalRows[1].hit:IsShown() and not s.goalRows[2].hit.goal)
assert(not QuestLogObjective1:IsShown() and not QuestLogObjective2:IsShown())
goalCount=1
QuestLog_UpdateQuestDetails(true)
local beforeGoals,beforeRows=goalReads,s.revision
if source then
    QUEST_WATCH_LIST={{index=2,timer=25},{index=4,timer=3}}
end
s.watch:Click()
assert(watched==4 and not clicked.buttonShow)
assert(s.revision==beforeRows and goalReads==beforeGoals and QuestLogTitle2Check:IsShown())
if source then
    assert(table.getn(QUEST_WATCH_LIST)==2 and QUEST_WATCH_LIST[1].timer==25)
    assert(QUEST_WATCH_LIST[2].index==4 and QUEST_WATCH_LIST[2].timer==QUEST_WATCH_NO_EXPIRE)
end
local stale={index=4,name="Old"}
DFUI.Tweaks:ToggleJournalWatch(stale)
assert(watched==4)
if source then
    ChatFrameEditBox:Hide()
    IsShiftKeyDown=function() return true end
    call(QuestLogTitle2,"OnClick","LeftButton")
    IsShiftKeyDown=noop
else
    DFUI.Tweaks:ToggleJournalWatch({index=4,name="Lost [A]"})
end
assert(not watched)
assert(not QuestLogTitle2Check:IsShown() and s.revision==beforeRows and goalReads==beforeGoals)
if source then assert(table.getn(QUEST_WATCH_LIST)==1 and QUEST_WATCH_LIST[1].index==2) end
entries[4][3]=1
s.watch:Click()
assert(not watched,"completion changed before redraw")
entries[4][3]=nil
QuestLogFrameAbandonButton:Click()
assert(abandoned==4)
abandoned=nil
pfQuest.questlog[92],pfQuest.questlog[91]=pfQuest.questlog[91],nil
QuestLogFrameAbandonButton:Click()
s.locate:Click()
s.watch:Click()
assert(not abandoned and not clicked.buttonShow and not watched,"same title with a different quest ID")
pfQuest.questlog[91],pfQuest.questlog[92]=pfQuest.questlog[92],nil
call(QuestLogFrameAbandonButton,"OnMouseDown","LeftButton")
selection=2
QuestLog_Update()
QuestLogFrameAbandonButton:Click()
assert(not abandoned,"selection changed during mouse press")
selection=4
QuestLog_Update()
limit=5
s.watch:Click()
assert(not watched)
s.locate:Click()
assert(clicked.buttonShow==4)
s.more:Click()
s.hide:Click()
assert(clicked.buttonHide==4 and not clicked.buttonClean and not clicked.buttonReset)
selection=2
s.locate:Click()
assert(clicked.buttonShow==4,"stale action")
QuestLog_Update()
search("unknown")
assert(s.total==0 and not QuestLogTitle1:IsShown() and selection==2)
search("")
assert(QuestLogTitle2:GetID()==2 and QuestLogTitle2:GetText()=="First")
selection=5
QuestLog_Update()
assert(s.watch.dfDisabled)
selection=6
QuestLog_UpdateQuestDetails(true)
QuestLog_Update()
assert(s.locate.dfDisabled and not QuestLogObjective1:IsShown() and not QuestLogRewardTitleText:IsShown())
assert(not s.goalRows[1].hit.quest and not s.goalRows[1].hit:IsShown())
do
    local original,oldLog=entries,pfQuest.questlog
    local button=QuestLogFrameAbandonButton
    -- pfQuest 特殊任务跳过原生 QuestLog_Update，不能继承折叠时的禁用状态。
    selection=1
    s:Actions()
    assert(button.disabled)
    selection=6
    s:Actions()
    assert(not button.disabled and QuestFramePushQuestButton.disabled)
    local function click(b)
        call(b,"OnMouseDown","LeftButton")
        b:Click()
    end
    local function confirm(id)
        assert(abandoned==selection and entries[abandoned].id==id)
        table.remove(entries,abandoned)
        abandoned=nil
        if source then
            selection=0
            QuestLog_OnEvent("QUEST_LOG_UPDATE")
        else
            selection=2
            QuestLog_Update()
            QuestLog_UpdateQuestDetails(true)
        end
    end
    entries={{"Group",true},{"One",id=101},{"Two",id=102},{"Three",id=103},{"Four",id=104}}
    selection,abandoned,limit=2,nil,0
    pfQuest:UpdateQuestlog()
    QuestLog_Update()
    local before=confirmations
    click(button)
    assert(abandoned==2 and confirmations==before+1)
    abandoned=nil -- 取消确认后重试
    click(button)
    assert(confirmations==before+2)
    confirm(101)
    assert(not s.id and s.name=="Two")
    assert(pfQuest:UpdateQuestlog())
    assert(selection==2 and s.id==102 and s.goalRows[1].hit.quest.id==102)
    click(button)
    assert(abandoned==2,"the reselected quest did not accept a new press")
    abandoned=nil
    click(QuestLogTitle3)
    assert(selection==3 and s.name=="Three","shifted quest was unclickable after abandon")
    click(button)
    confirm(103)
    search("Four")
    pfQuest:UpdateQuestlog()
    click(QuestLogTitle2)
    assert(selection==3 and s.id==104 and s.goalRows[1].hit.quest.id==104)
    search("")
    click(button)
    confirm(104)
    pfQuest:UpdateQuestlog()
    assert(s.id==102 and s.goalRows[1].hit.quest.id==102)
    local revision=s.revision
    pfQuest:UpdateQuestlog()
    assert(revision==s.revision,"unchanged ID scan repainted the list")
    click(s.watch)
    assert(watched==2)
    click(s.watch)
    assert(not watched)
    click(s.locate)
    assert(clicked.buttonShow==2)
    call(button,"OnMouseDown","LeftButton")
    entries[2].id=202
    pfQuest:UpdateQuestlog()
    button:Click()
    assert(not abandoned,"a replacement inherited a pending abandon")
    click(button)
    assert(abandoned==2 and s.id==202,"new press did not recover")
    revision=s.revision
    frame:Hide()
    entries[2].id=203
    pfQuest:UpdateQuestlog()
    assert(not s.lookup and revision==s.revision,"pfQuest repainted a hidden log")
    frame:Show()
    call(frame,"OnShow")
    assert(s.id==203)
    entries,pfQuest.questlog,abandoned=original,oldLog,nil
    log("PASS: abandon, cancel, delayed pfQuest reindex, filtered rows and held presses",GetLocale())
end
pfQuest=nil
selection=2
QuestLog_Update()
assert(s.locate.dfDisabled and not s.more:IsShown() and not s.watch.dfDisabled)
-- 无外部 FrameXML 时也验证默认回归中的自动选择边界。
local smith={"锻造",true,folded=true}
local forest={"艾尔文森林",true,folded=true}
selection,entries=0,{smith}
assert(QuestLog_GetFirstSelectableQuest()==0,"auto-selection reopened the only group")
entries={smith,forest}
assert(QuestLog_GetFirstSelectableQuest()==0,"auto-selection reopened the last group")
forest.folded=nil
entries[3]={"金牙"}
assert(QuestLog_GetFirstSelectableQuest()==3,"first visible quest skipped")
if source then
    -- 每组一条任务。折叠移除子行并清空选中项，由原生刷新决定是否重选。
    smith.child={"赤脊山的补给"}
    local expansions=0
    function CollapseQuestHeader(index)
        for i=table.getn(entries),1,-1 do
            local h=entries[i]
            if h[2] and not h.folded and (index==0 or index==i) then
                h.child,h.folded=table.remove(entries,i+1),true
            end
        end
        selection=0
    end
    function ExpandQuestHeader(index)
        expansions=expansions+1
        selection=0
        for i=table.getn(entries),1,-1 do
            local h=entries[i]
            if h.folded and (index==0 or index==i) then
                table.insert(entries,i+1,h.child)
                h.folded=nil
            end
        end
    end
    local all=QuestLogCollapseAllButton
    all:SetScript("OnClick",QuestLogCollapseAllButton_OnClick)
    local function click(b)
        if b:GetScript("OnMouseDown") then call(b,"OnMouseDown","LeftButton") end
        call(b,"OnClick","LeftButton")
        QuestLog_OnEvent("QUEST_LOG_UPDATE")
        QuestLog_OnEvent("QUEST_LOG_UPDATE")
    end
    local function folded(count,expected)
        assert(expansions==expected and selection==0 and s.total==count and all.collapsed)
        assert(not QuestLogDetailScrollFrame:IsShown() and not s.index and s.watch.dfDisabled)
        assert(QuestLogFrameAbandonButton.disabled and QuestFramePushQuestButton.disabled)
    end
    entries={smith}
    QuestLog_Update()
    folded(1,0)
    click(QuestLogTitle1)
    assert(selection==2 and s.name=="赤脊山的补给" and not all.collapsed)
    click(QuestLogTitle1)
    folded(1,1)
    click(all)
    assert(selection==2 and QuestLogDetailScrollFrame:IsShown() and not QuestLogFrameAbandonButton.disabled)
    table.insert(entries,forest)
    table.insert(entries,{"金牙"})
    QuestLog_Update()
    click(QuestLogTitle1)
    assert(selection==3 and s.name=="金牙" and not all.collapsed)
    click(QuestLogTitle2)
    folded(2,2)
    click(all)
    assert(selection==2 and s.total==4 and not all.collapsed)
    click(all)
    folded(2,3)
    search("艾尔文")
    assert(QuestLogTitle1:GetID()==2)
    click(QuestLogTitle1)
    assert(selection==3 and s.name=="金牙" and s.total==2 and smith.folded)
    search("")
end
selection,entries=0,{}
QuestLog_Update()
assert(QuestLog_GetFirstSelectableQuest()==0)
assert(s.total==0 and s.watch.dfDisabled and QuestLogFrameAbandonButton.disabled)
frame:Hide()
assert(not s.lookup and not s.filtered,"closed journal retained its indexes")
log("PASS: quest log selection, collapse, search, scroll, watch, map delegation, protected and empty log",GetLocale())
