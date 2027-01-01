-- Lua 5.0.3. Optional second argument is a directory of extracted Turtle FrameXML.
local log=print
local file=assert(io.open("tests/ui_interaction.lua","r"))
local src=file:read("*a")
file:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local client=arg[2]
-- Match /reload: FrameXML defines the menu functions before core/compat.lua.
if client then dofile(client.."/UIDropDownMenu.lua") end
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
if client then assert(UIDROPDOWNMENU_OPEN_MENU==nil,"compat invented a menu owner at load") end
local create=CreateFrame
function CreateFrame(kind,name,parent)
    local f=create(kind,name,parent)
    function f:SetAlpha(a) self.alpha=a end
    function f:GetAlpha() return self.alpha or 1 end
    function f:SetTexture(t) self.texture=t end
    function f:SetTexCoord(...) self.crop=arg end
    function f:SetPoint(a,b,c,x,y) self.pt,self.relative,self.rp,self.x,self.y=a,b,c,x,y end
    function f:GetPoint() error("unexpected queue anchor read") end
    function f:GetLeft() return self.x or 0 end
    function f:GetTop() return 768+(self.y or 0) end
    function f:GetParent() return self.parent end
    function f:IsEnabled() if not self.disabled then return 1 end end
    function f:CreateFontString() return CreateFrame("FontString",nil,self) end
    function f:CreateTexture() return CreateFrame("Texture",nil,self) end
    function f:SetTextColor(r,g,b) self.rgb={r,g,b} end
    return f
end
local function widget(name,parent)
    local b=CreateFrame("Button",name,parent)
    b.label=b:CreateFontString()
    function b:GetFontString() return self.label end
    return b
end
local function child(parent,kind)
    for _,w in ipairs(frames) do
        if w.parent==parent and w.kind==kind then return w end
    end
end
local function contains(parent,token)
    for _,w in ipairs(frames) do
        if w.parent==parent and w.content and string.find(w.content,token,1,true) then return true end
    end
end

MAX_WORLDSTATE_SCORE_BUTTONS=22
MAX_NUM_STAT_COLUMNS=7
MAX_BATTLEFIELD_QUEUES=3
BATTLEFIELD_ZONES_DISPLAYED=12
BATTLEFIELD_ZONES_HEIGHT=20
MINIMAP_BATTLEGROUND_WARSONG="Warsong Gulch"
MINIMAP_BATTLEGROUND_THORNGORGE="Thorn Gorge"
MINIMAP_BATTLEGROUND_ARATHI="Arathi Basin"
MINIMAP_BATTLEGROUND_ALTERAC="Alterac Valley"
ARENA="Arena"
BATTLEFIELDS="Battlegrounds"
FACTION_ALLIANCE="Alliance"
FACTION_HORDE="Horde"
SCORE_FLAGS_CAPTURED="Flag"
STAT_TEMPLATE="%s"
TIME_ELAPSED="Elapsed"
FLAG_COUNT_TEMPLATE="x%d"
FIRST_AVAILABLE="First available"
VICTORY_TEXT0="Horde wins"
VICTORY_TEXT1="Alliance wins"
local wsg,ab=MINIMAP_BATTLEGROUND_WARSONG,MINIMAP_BATTLEGROUND_ARATHI
local queues={{"queued",wsg,1},{"none","",0},{"queued",ab,0}}
function GetBattlefieldStatus(i) return unpack(queues[i]) end
function GetBattlefieldTimeWaited(i) return i==1 and 138000 or 54000 end
function GetBattlefieldEstimatedWaitTime(i) return i==1 and 240000 or 0 end
local expires={41601,0,1234}
function GetBattlefieldPortExpiration(i) return expires[i] end
local selected,leader,winner,count,stats,me=0,false,nil,25,2,4
function GetSelectedBattlefield() return selected end
function SetSelectedBattlefield(i) selected=i end
function GetBattlefieldInfo() return wsg,"Rules" end
local available=20
function GetNumBattlefields() return available end
function GetBattlefieldInstanceInfo(i) return i end
function CanJoinBattlefieldAsGroup() return true end
function GetNumPartyMembers() return 2 end
function GetNumRaidMembers() return 0 end
function IsPartyLeader() return leader end
function FauxScrollFrame_GetOffset(f) return f.offset or 0 end
function FauxScrollFrame_SetOffset(f,v) f.offset=v end
function FauxScrollFrame_OnVerticalScroll(step,refresh)
    _G[this:GetName().."ScrollBar"]:SetValue(arg1)
    this.offset=floor(arg1/step+.5)
    refresh()
end
FauxScrollFrame_Update=noop
function GetNumBattlefieldScores() return count end
function GetNumBattlefieldStats() return stats end
function GetBattlefieldScore(i) return i==me and "player" or "P"..i,4,6,2,104,math.mod(i,2),0,"Human","Mage" end
function GetBattlefieldStatInfo() return "Flag","icon" end
function GetBattlefieldStatData(i,j) return j==1 and 0 or 2 end
function GetBattlefieldWinner() return winner end
function GetBattlefieldInstanceRunTime() return 744000 end
local shutdown=84000
function GetBattlefieldInstanceExpiration() return shutdown end
function GetZoneText() return wsg end
function GetPVPRankInfo() return "R",0 end
function GetText() return "%d" end
function SecondsToTime(t) return tostring(t) end
function PanelTemplates_SetTab(f,id) f.selectedTab=id end
local filter,joins
function SetBattlefieldScoreFaction(id) filter=id end
function JoinBattlefield(id,group) joins={id,group} end
PlaySound=noop
function ShowUIPanel(f) f:Show() end
function HideUIPanel(f) f:Hide() end
function StaticPopup_Resize(d,k) d.maxHeightSoFar=70; d:SetHeight(70) end
function ShowTWBGQueueMenu() end
function BattlefieldFrame_Update()
    if leader then BattlefieldFrameGroupJoinButton:Enable() else BattlefieldFrameGroupJoinButton:Disable() end
end
function WorldStateScoreFrameTab_OnClick(t)
    WorldStateScoreFrame.selectedTab=t:GetID()
end
function WorldStateScoreFrame_Update()
    if winner then WorldStateScoreWinnerFrame:Show() else WorldStateScoreWinnerFrame:Hide() end
    if count>22 then WorldStateScoreScrollFrame:Show() else WorldStateScoreScrollFrame:Hide() end
end
if client then
    dofile(client.."/patch-9-UIPanelTemplates.lua")
    dofile(client.."/patch-9-Minimap.lua")
    dofile(client.."/patch-9-BattlefieldFrame.lua")
    dofile(client.."/patch-9-WorldStateFrame.lua")
    REMOVE_GUILDMEMBER_LABEL="%s"
    dofile(client.."/StaticPopup.lua")
end
GameTooltip=widget("GameTooltip")
function GameTooltip:IsOwned(f) return true end
local mini=widget("MiniMapBattlefieldFrame")
local clicks=0
local function click() clicks=clicks+1 end
mini:SetScript("OnClick",click)
local list=widget("DropDownList1")
local backing=widget("DropDownList1MenuBackdrop",list)
list:SetWidth(190); list:SetHeight(102)
local function button(n,text)
    local b=widget("DropDownList1Button"..n,list)
    b:SetPoint("TOPLEFT",list,"TOPLEFT",11,-n*16)
    b:SetWidth(170); b:SetHeight(16); b:SetText(text)
    widget(b:GetName().."NormalText",b)
    b:SetScript("OnClick",click)
end
for i,text in ipairs({BATTLEFIELDS,"",ARENA,wsg,ab,MINIMAP_BATTLEGROUND_THORNGORGE,MINIMAP_BATTLEGROUND_ALTERAC}) do button(i,text) end
list.numButtons=7
if client then
    local makeInfo,addButton=UIDropDownMenu_CreateInfo,UIDropDownMenu_AddButton
    local items,level={},29
    function UnitLevel() return level end
    function UIDropDownMenu_CreateInfo() return {} end
    function UIDropDownMenu_AddButton(info) tinsert(items,info) end
    UIDROPDOWNMENU_MENU_LEVEL=1
    BuildTWBGQueueMenu()
    assert(getn(items)==5 and items[3].hasArrow and items[4].disabled and items[5].disabled)
    items={}; level=30
    BuildTWBGQueueMenu()
    assert(getn(items)==6 and items[6].arg1=="ThornGorge")
    items={}; level=51
    BuildTWBGQueueMenu()
    assert(getn(items)==7 and items[7].arg1=="Alterac")
    for i,item in ipairs(items) do
        local b=_G["DropDownList1Button"..i]
        assert(item.text==b:GetText())
        b.func,b.arg1=item.func,item.arg1
    end
    UIDropDownMenu_CreateInfo,UIDropDownMenu_AddButton=makeInfo,addButton
end
local officer=widget("BattlefieldFrame")
for _,s in ipairs({"FrameLabel","NameHeader","ZoneDescription","CloseButton","JoinButton","GroupJoinButton","CancelButton"}) do
    widget("BattlefieldFrame"..s,officer)
end
local zones=widget("BattlefieldListScrollFrame",officer)
for i=1,12 do
    local b=widget("BattlefieldZone"..i,officer)
    widget(b:GetName().."Highlight",b)
    widget(b:GetName().."Status",b)
end
local score=widget("WorldStateScoreFrame")
local scroll=widget("WorldStateScoreScrollFrame",score)
local function faux(frame)
    local key=frame:GetName()
    local bar=widget(key.."ScrollBar",frame)
    widget(key.."ScrollBarScrollUpButton",bar)
    widget(key.."ScrollBarScrollDownButton",bar)
    widget(key.."ScrollChildFrame",frame)
    function bar:SetValueStep(step) self.step=step end
    function bar:SetMinMaxValues(low,high) self.low,self.high=low,high end
    frame.offset=0
    bar:SetValue(0)
    return bar
end
local slider=faux(scroll)
faux(zones)
-- Patch 9's score XML uses SkillFrame's 15 while the score Lua sets a step of 16.
SKILLFRAME_SKILL_HEIGHT=15
scroll:SetScript("OnVerticalScroll",function()
    FauxScrollFrame_OnVerticalScroll(SKILLFRAME_SKILL_HEIGHT,WorldStateScoreFrame_Update)
end)
score.numTabs=3
score:SetWidth(684)
for _,key in ipairs({"FrameCloseButton","FrameTopBackground","FrameLabel","FrameLeaveButton","FrameName","FrameTimerLabel","FrameTimer","PlayerCount","BattlegroundRunTime","WinnerFrame","WinnerFrameText","WinnerFrameLeft","WinnerFrameRight"}) do
    widget("WorldStateScore"..key,score)
end
local function col(name)
    widget(name,score)
    widget(name.."Text",_G[name])
end
for _,k in ipairs({"KB","Deaths","HK","HonorGained"}) do col("WorldStateScoreFrame"..k) end
for i=1,7 do col("WorldStateScoreColumn"..i) end
for i=1,3 do
    local b=widget("WorldStateScoreFrameTab"..i,score)
    b:SetID(i)
    widget(b:GetName().."Text",b)
    for _,part in ipairs({"Left","Middle","Right","LeftDisabled","MiddleDisabled","RightDisabled","HighlightTexture"}) do
        widget(b:GetName()..part,b)
    end
end
for i=1,22 do
    local b=widget("WorldStateScoreButton"..i,score)
    for _,k in ipairs({"RankButton","RankButtonIcon","NameButton","NameButtonName","KillingBlows","Deaths","HonorableKills","HonorGained","FactionLeft","FactionRight"}) do
        widget(b:GetName()..k,b)
    end
    for j=1,7 do
        widget(b:GetName().."Column"..j.."Text",b)
        widget(b:GetName().."Column"..j.."Icon",b)
    end
end
assert(DFUI.tempDB.Battlegrounds.enabled)
run("Battlegrounds")

UIDROPDOWNMENU_OPEN_MENU="Other"
call(list,"OnShow")
assert(list.width==190)
UIDROPDOWNMENU_OPEN_MENU="TWBGQueueMinimapMenuFrame"
call(list,"OnShow")
local b=DropDownList1Button4
assert(b.dfBGRow and b.dfBGRow:IsShown() and b.height==38 and strfind(b.dfBGRow.state:GetText(),"02:18"))
assert(b:GetScript("OnClick")==click and backing.alpha==0)
if client then assert(b.func==JoinBattlegroundQueue and b.arg1=="Warsong") end
assert(strfind(DropDownList1Button6.dfBGRow.bg.texture,"Rock"))
for i=3,7 do
    local crop=_G["DropDownList1Button"..i].dfBGRow.icon.crop
    assert(crop[1]==4/64 and crop[2]==60/64 and crop[3]==crop[1] and crop[4]==crop[2])
end
local total=table.getn(frames)
for i=1,3 do
    call(list,"OnHide")
    assert(not b.dfBGRow:IsShown() and b.height==16 and b.y==-64 and backing.alpha==1)
    assert(list.width==190 and list.height==102 and DropDownList1Button4NormalText.alpha==1)
    list.numButtons=5
    call(list,"OnShow")
    assert(list.height==176)
end
call(list,"OnHide")
assert(total==table.getn(frames))
call(mini,"OnEnter")
local tip=assert(child(mini,"Frame"))
assert(tip:IsShown() and tip.height==167)
local r=child(tip,"Frame")
assert(contains(r,"04:00") and contains(r,"02:18"))
queues[2]={"confirm",MINIMAP_BATTLEGROUND_THORNGORGE,5}
expires[2]=1
call(mini,"OnEnter")
assert(tip.height==223)
local ready,last
for _,w in ipairs(frames) do
    if w.parent==tip and w.elapsed then
        if w.map==MINIMAP_BATTLEGROUND_THORNGORGE then ready=w end
        if w.map==ab then last=w end
    end
end
assert(ready and contains(ready,"00:01") and strfind(ready.bg.texture,"Rock"))
assert(last and not strfind(last.average.content,"00:00") and contains(last,"00:54"))
queues[1]={"none","",0}
queues[2]={"none","",0}
call(mini,"OnEnter")
assert(tip.height==111 and r.map==ab and not ready:IsShown() and not last:IsShown())
assert(contains(r,"00:54") and not contains(r,"04:00"))
call(mini,"OnLeave")
assert(not tip:IsShown())
call(mini,"OnEnter")
call(mini,"OnClick")
assert(clicks==1 and not tip:IsShown())
queues[1]={"confirm",wsg,2}
queues[3]={"confirm",ab,1}
local pop="CONFIRM_BATTLEFIELD_ENTRY"
local function show(slot)
    local d=widget("StaticPopup"..slot)
    widget(d:GetName().."Text",d):SetHeight(9)
    widget(d:GetName().."Button1",d):SetHeight(21)
    d.which=pop; d.data=slot
    StaticPopup_Resize(d,pop)
    StaticPopup_Resize(d,pop)
    assert(d.height==104)
    local timer=d.dfBGTimer
    assert(timer.pt=="BOTTOMRIGHT" and timer.x==-16 and timer.y==42)
    assert(timer.y>16+21 and d.height-timer.y-timer.height>16+9)
    return d
end
local a,c=show(1),show(3)
assert(strfind(a.dfBGTimer.label.content,"00:42") and strfind(c.dfBGTimer.label.content,"00:02"))
expires[1]=1000
a.dfBGTimer:Refresh()
assert(strfind(a.dfBGTimer.label.content,"00:01") and strfind(c.dfBGTimer.label.content,"00:02"))
if client then
    local accepted
    function AcceptBattlefieldPort(index,ok) accepted={index,ok} end
    StaticPopup_OnClick(a,2)
    assert(not accepted and not a:IsShown())
    StaticPopup_OnClick(c,1)
    assert(accepted[1]==3 and accepted[2]==1)
    c:Show()
    StaticPopup_Resize(c,pop)
    StaticPopupDialogs.OTHER={}
    a.maxHeightSoFar=0
else a:Hide() end
a.which="OTHER"
StaticPopup_Resize(a,"OTHER")
assert(not a.dfBGTimer:IsShown() and a.height==70 and c.dfBGTimer:IsShown())
local reuse=a.dfBGTimer
a.which=pop; a.data=3; a:Show()
StaticPopup_Resize(a,pop)
assert(a.dfBGTimer==reuse and reuse:IsVisible() and reuse.map==ab and strfind(reuse.label.content,"00:02"))
a:Hide()
queues[1]={"active",wsg,2}
queues[3]={"none","",0}
c.dfBGTimer:Refresh()
call(mini,"OnEnter")
assert(not c.dfBGTimer:IsShown() and not tip:IsShown())
log("PASS battleground queues: dropdown restore, level gates, mixed slots, timers, popup reuse, native clicks")
zones.offset=4
selected=5
BattlefieldFrame_Update()
assert(BattlefieldZone2.dfSelected:IsShown() and not BattlefieldZone1.dfSelected:IsShown())
assert(BattlefieldFrameGroupJoinButton.disabled and BattlefieldFrameGroupJoinButton._dfActionSkin)
leader=true
selected=4
BattlefieldFrame_Update()
assert(not BattlefieldZone2.dfSelected:IsShown() and BattlefieldZone1.dfSelected:IsShown())
assert(not BattlefieldFrameGroupJoinButton.disabled)
if client then
    BattlefieldButton_OnClick(3)
    BattlefieldFrameJoinButton_OnClick(1)
    assert(joins[1]==6 and joins[2]==1)
end
officer:Show()
available=0; selected=0
BattlefieldFrame_Update()
assert(zones.offset==0 and BattlefieldZone1.dfSelected:IsShown())
if client then assert(BattlefieldZone1.title==FIRST_AVAILABLE and not BattlefieldZone2:IsShown()) end
local function update()
    this=score
    if client then WorldStateScoreFrame_Resize() end
    WorldStateScoreFrame_Update()
end
update()
local row1=WorldStateScoreButton1
assert(row1.y==-75 and WorldStateScoreButton22.y-15==WorldStateScoreFrameTab1.y)
assert(WorldStateScoreFrameTab1.y==-405 and WorldStateScoreFrameTab2.x==85)
assert(WorldStateScoreFrameTab1.LeftActive.height==42 and WorldStateScoreFrameTab1Text.y==-3)
assert(WorldStateScoreFrameTab2Text.y==2 and WorldStateScoreFrameTab2.height==32)
assert(WorldStateScoreFrameTab2:GetText()==FACTION_ALLIANCE.." ("..math.ceil(count/2)..")")
assert(WorldStateScoreFrameTab3:GetText()==FACTION_HORDE.." ("..math.floor(count/2)..")")
local selfText=({zhCN="我",zhTW="我",deDE="Ich",frFR="Moi",esES="Yo",ruRU="Я",koKR="나"})[GetLocale()] or "Me"
assert(WorldStateScoreFrameTab1._dfSelState and contains(WorldStateScoreButton4,selfText))
assert(WorldStateScoreButton1Column1Text.content==0 and WorldStateScoreButton1Column2Text.content==2)
assert(not WorldStateScoreButton1Column2Icon:IsShown() and not WorldStateScoreWinnerFrame:IsShown())
assert(strfind(WorldStateScoreBattlegroundRunTime.content,"12:24"))
assert(WorldStateScoreFrameHonorGained.x==577 and WorldStateScoreButton1HonorGained.x==565)
scroll.offset=3
update()
local function marked(b)
    for _,w in ipairs(frames) do if w.parent==b and w.content==selfText and w:IsShown() then return true end end
    return false
end
assert(marked(row1) and not marked(WorldStateScoreButton4))
count=80; me=80; scroll.offset=0
update()
if client then assert(slider.step==16 and slider.high==928) end
for i=0,58 do
    call(scroll,"OnVerticalScroll",i*16)
    assert(scroll.offset==i,"score row "..i.." scrolled to "..scroll.offset)
    if client then
        assert(WorldStateScoreButton1NameButton.name=="P"..(i+1))
        assert(WorldStateScoreButton22:IsShown())
    end
    assert(marked(WorldStateScoreButton22)==(i==58))
end
count=40; me=40
update()
assert(scroll.offset==18 and slider:GetValue()==288 and marked(WorldStateScoreButton22))
WorldStateScoreFrameTab_OnClick(WorldStateScoreFrameTab3)
assert(WorldStateScoreFrameTab3._dfSelState and not WorldStateScoreFrameTab1._dfSelState)
if client then assert(filter==0) end
count=4; me=9; stats=1
if client then score.customData={id=6,status=0,P1={3}} end
update()
assert(not marked(row1) and WorldStateScoreFrameHonorGained.x==500)
assert(scroll.offset==0 and slider:GetValue()==0)
if client then
    assert(WorldStateScoreButton1Column1Text.content==3 and not WorldStateScoreColumn2:IsShown())
    score.customData=nil
end
winner=0; stats=2
update()
local finalTimer
for _,w in ipairs(frames) do
    if w.parent==score and w.relative==WorldStateScoreFrameTimerLabel then finalTimer=w end
end
assert(WorldStateScoreWinnerFrame:IsShown() and contains(finalTimer,"01:24") and WorldStateScoreFrameTimer.alpha==0)
shutdown=0
update()
assert(not finalTimer:IsShown() and WorldStateScoreFrameTimer.alpha==1)
shutdown=60001; winner=1
update()
assert(finalTimer:IsShown() and contains(finalTimer,"01:01"))
if client then assert(WorldStateScoreWinnerFrameText.content==VICTORY_TEXT1) end
winner=nil
count=0
update()
assert(not WorldStateScoreWinnerFrame:IsShown() and WorldStateScoreFrameTimer.alpha==1 and not finalTimer:IsShown())
if client then
    for _,n in ipairs({0,1,21,22,23,40,80,1}) do
        count=n
        for _,k in ipairs({7,1,2,0}) do
            stats=k
            update()
            assert(WorldStateScoreFrameHonorGained.x==423+77*k)
            assert(WorldStateScoreFrameHonorGained.x+35<score.width-30)
            assert(WorldStateScoreColumn1:IsShown()==(k>0) and WorldStateScoreColumn7:IsShown()==(k==7))
            assert(row1:IsShown()==(n>0) and WorldStateScoreButton22:IsShown()==(n>=22))
            assert(scroll:IsShown()==(n>22))
        end
    end
    for _,id in ipairs({2,3,1}) do
        local tab=_G["WorldStateScoreFrameTab"..id]
        WorldStateScoreFrameTab_OnClick(tab)
        assert(tab._dfSelState and tab.disabled and filter==({[2]=1,[3]=0})[id])
    end
    function wipe(t) for k,v in pairs(t) do t[k]=nil end end
    local members={"P1","P2"}
    function explode(data,delimiter)
        if data=="arena" then return {"","green","2","roster"} end
        if data=="roster" then return members end
        return {data,data=="P1" and "green" or "gold","0"}
    end
    PLAYERS_COUNT="players"
    score.arenaData="arena"; count=2; stats=0
    update()
    assert(not WorldStateScoreFrameTab1:IsShown() and WorldStateScorePlayerCount.content=="2 players")
    score.arenaData=nil
    update()
    assert(WorldStateScoreFrameTab1:IsShown())
else
    score.arenaData=true
    WorldStateScoreButton1Column1Text:SetText("arena")
    count=1
    update()
    assert(WorldStateScoreButton1Column1Text.content=="arena")
end
local before=table.getn(frames)
for i=1,25 do update() end
assert(before==table.getn(frames))
if client then
    -- Replay the actual shared menu builder and its XML OnShow callback. Geometry
    -- used for edge detection must include the new rows before ToggleDropDownMenu returns.
    UIDROPDOWNMENU_OPEN_MENU=nil
    local xml=assert(io.open(client.."/UIDropDownMenuTemplates.xml","r"))
    local _,_,script=strfind(xml:read("*a"),"<OnShow>(.-)</OnShow>")
    xml:close()
    local nativeShow=assert(loadstring(script))
    local tw=TWBGQueueMinimapMenuFrame
    for _,suffix in ipairs({"Left","Middle","Right","ButtonNormalTexture","ButtonDisabledTexture","ButtonPushedTexture","ButtonHighlightTexture","Button"}) do
        widget(tw:GetName()..suffix,tw)
    end
    GRAY_FONT_COLOR={r=.5,g=.5,b=.5}
    HIGHLIGHT_FONT_COLOR={r=1,g=1,b=1}
    NORMAL_FONT_COLOR=HIGHLIGHT_FONT_COLOR
    ARENA_QUEUE_RATED="Rated"; ARENA_QUEUE_SKIRMISH="Skirmish"
    strsub=string.sub; strlen=string.len
    function GetScreenWidth() return 1024 end
    local function setup(level)
        local key="DropDownList"..level
        local f=_G[key] or widget(key)
        f:Hide()
        f:SetID(level)
        function f:GetCenter() return 1010,10 end
        function f:GetRight() return 1010+self.width/2 end
        local show=f:GetScript("OnShow")
        function f:Show()
            if not self.hidden then return end
            self.hidden=false
            local previous=this
            this=self
            nativeShow()
            if show then show() end
            this=previous
        end
        widget(key.."Backdrop",f)
        if level~=1 then widget(key.."MenuBackdrop",f) end
        for i=1,UIDROPDOWNMENU_MAXBUTTONS do
            local id=key.."Button"..i
            local btn=_G[id] or widget(id,f)
            btn:SetID(i)
            btn:SetHeight(16)
            for _,part in ipairs({"NormalText","Icon","ExpandArrow","InvisibleButton","Check","ColorSwatch"}) do
                if not _G[id..part] then widget(id..part,btn) end
            end
            _G[id.."NormalText"]:SetWidth(120)
        end
    end
    for level=1,UIDROPDOWNMENU_MAXLEVELS do setup(level) end
    -- AddButton looks up the owner before INIT_MENU. Never supply "" for
    -- the first title, including a stale empty owner from another add-on.
    local init=widget("DFUITestChatMenu")
    local count,cap=0,UIDROPDOWNMENU_MAXBUTTONS
    for _,owner in ipairs({false,"","DFUITestChatMenu"}) do
        UIDROPDOWNMENU_OPEN_MENU=owner or nil
        UIDROPDOWNMENU_MAXBUTTONS=cap+8
        local _,err=UIDropDownMenu_Initialize(init,function()
            assert(UIDROPDOWNMENU_OPEN_MENU==(owner=="DFUITestChatMenu" and owner or nil))
            assert(UIDROPDOWNMENU_MAXBUTTONS==cap)
            UIDropDownMenu_AddButton({text="Channels",isTitle=true,notCheckable=true})
            count=count+1
        end)
        assert(not err,err)
        assert(UIDROPDOWNMENU_MAXBUTTONS==cap+8 and DropDownList1.numButtons==1)
    end
    assert(count==3 and UIDROPDOWNMENU_OPEN_MENU==init:GetName())
    UIDROPDOWNMENU_OPEN_MENU=nil
    UIDROPDOWNMENU_MAXBUTTONS=cap
    log("PASS dropdown reload: nil, empty, named owner and button cap")
    local sends=0
    function SendAddonMessage(prefix,body,channel)
        assert(prefix=="TW_BGQueue" and body=="Alterac" and channel=="GUILD")
        sends=sends+1
    end
    local anchor=widget("BGTestAnchor")
    queues[1]={"queued",wsg,0}
    queues[3]={"none","",0}
    this=anchor
    ShowTWBGQueueMenu()
    assert(list:IsShown() and list.pt=="BOTTOMRIGHT" and list.height==256)
    assert(b.disabled and b.checked and b.dfBGRow:IsVisible() and DropDownList1Button3.hasArrow)
    this=DropDownList1Button3
    ToggleDropDownMenu(2,this.value)
    assert(DropDownList2.numButtons==5 and DropDownList2Button5.arg1==0 and DropDownList2Button1.height==16)
    CloseDropDownMenus(2)
    this=DropDownList1Button7
    UIDropDownMenuButton_OnClick()
    assert(sends==1 and not list:IsShown() and b.height==16 and not b.dfBGRow:IsShown())
    local other=widget("UnrelatedMenu")
    function other.initialize()
        for j=1,5 do UIDropDownMenu_AddButton({text="Other "..j}) end
    end
    this=anchor
    ToggleDropDownMenu(1,nil,other,anchor)
    assert(list.height==110 and b.height==16 and b:GetText()=="Other 4" and DropDownList1Button4NormalText.alpha==1)
    assert(not b.dfBGRow:IsShown() and backing.alpha==1 and sends==1)
    CloseDropDownMenus()
end
log("PASS battlegrounds: officer offset, leader, dynamic columns, faction tabs, player, final result and frame reuse")
