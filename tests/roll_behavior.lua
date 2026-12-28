-- Lua 5.0.3, from an isolated addon copy. Exercise the real dispatch and roll
-- callbacks using the same TOC and game stubs as fix2_misc.lua.
local log=print
local file=assert(io.open("tests/fix_modules.lua","r"))
local src=file:read("*a")
file:close()
local cut=assert(string.find(src,"-- 动作条、经验声望条、血球",1,true))
local run,call,fire,advance=assert(loadstring(string.sub(src,1,cut-1)..
    "\nreturn run,call,fire,function(dt) now=now+dt end"))()
local rolls=DFUI.LootRoll
local config=DFUI.tempDB.Assist
local sent,quality,remaining,missing,links={},{},{},{},{}
local errorLog={}
function DFUI:ReportError(where,why) table.insert(errorLog,tostring(where).." "..tostring(why)) end
ITEM_QUALITY_COLORS={}
for i=0,6 do ITEM_QUALITY_COLORS[i]={r=i/10,g=.2,b=.7} end
LOOT_ROLL_NEED,LOOT_ROLL_GREED,LOOT_ROLL_PASSED="%s needs %s","%s greeds %s","%s passes %s"
YOU,LOOT_ROLL_ALL_PASSED="You","Everyone passes %s"
local function key(id) return "item:"..id..":0:0:0" end
local function link(id) return "|cff1eff00|H"..key(id).."|h[Ring]|h|r" end
function GetLootRollItemInfo(id)
    if quality[id]==-1 then return nil,nil,nil,nil,nil end
    return "icon","Ring",1,quality[id] or 3,false
end
function GetLootRollItemLink(id)
    if missing[id] then return nil end
    return links[id] or link(id)
end
function GetItemInfo() return "Ring" end
function GetLootRollTimeLeft(id)
    if remaining[id]==false then return nil end
    return remaining[id] or 30000
end
local function send(id,mode) table.insert(sent,id..":"..mode) end
RollOnLoot=send
local function start(id) GroupLootFrame_OpenNewFrame(id,60000) end
local function click(b) call(b,"OnClick","LeftButton") end
local function checkSent(value)
    assert(table.concat(sent," ")==value,"sent "..table.concat(sent," ").." expected "..value)
    sent={}
end
local function setting(k,value)
    local old=config[k]
    config[k]=value
    DFUI.Assist:OnSettingChanged(k,old,value)
end
run("Assist")
local dispatch=DFUIAssistDispatch
local function notify(id)
    assert(dispatch.events.START_LOOT_ROLL)
    event="START_LOOT_ROLL"
    call(dispatch,"OnEvent",id,60000)
end
local function update(elapsed)
    advance(elapsed)
    if dispatch:GetScript("OnUpdate") then call(dispatch,"OnUpdate",elapsed) end
end
-- A disabled module may still receive events from the shared dispatcher.
assert(not config.autoRoll and not DFUI.Assist:IsEnabled("autoRoll"))
if dispatch.events.START_LOOT_ROLL then notify(98) end
update(.31)
checkSent("")
setting("masterOn",true)
setting("autoRoll",true)
setting("rollBlue",2)
notify(99)
update(.31)
checkSent("99:2")
fire("CANCEL_LOOT_ROLL",99)
assert(not DFUI.rollAnchor)
DFUI.InitLootRoll()
local row=DFUIRollFrame1
DFUI.InitLootRoll()
assert(row==DFUIRollFrame1)
log("PASS auto without visible panel, default off, initialization once")

-- 手动按下时就停止自动队列，抬起即使晚于自动截止时间也只发手动选择。
advance(2)
start(2000) fire("CANCEL_LOOT_ROLL",2000)
for id=2001,2002 do
    advance(.1) start(id) notify(id) update(.2)
    local b=id==2001 and row.passBtn or row.needBtn
    call(b,"OnMouseDown","LeftButton")
    update(.12) checkSent("")
    click(b) click(b) update(.31)
    checkSent(id==2001 and "2001:0" or "2002:1")
    fire("CANCEL_LOOT_ROLL",id)
end
log("PASS manual choice before auto dispatch, including replacement rolls")

-- All quality thresholds and four policies. Exercise both event orders.
local buckets={"rollGray","rollGray","rollGreen","rollBlue","rollEpic","rollEpic","rollEpic"}
for q=0,6 do
    for mode=0,3 do
        for order=1,2 do
            local id=100+q*10+mode
            quality[id]=q
            for _,k in ipairs({"rollGray","rollGreen","rollBlue","rollEpic"}) do
                setting(k,k==buckets[q+1] and mode or math.mod(mode+1,4))
            end
            if order==1 then notify(id) start(id) else start(id) notify(id) end
            update(.2)
            notify(id) start(id)
            checkSent("")
            update(.11)
            checkSent(mode==3 and "" or id..":"..mode)
            update(1)
            checkSent("")
            assert(row.rollID==id)
            fire("CANCEL_LOOT_ROLL",id)
            assert(not row:IsShown())
        end
    end
end
log("PASS 56 automatic choices, delay, duplicate notifications, both event orders")
setting("rollBlue",2)
setting("rollGreen",1)
-- 同一格 0.5 秒内换成新物品时会忽略点击，先让时间过去。
advance(1)
start(200) notify(200)
update(.1)
click(row.needBtn)
click(row.passBtn)
update(.5)
checkSent("200:1")
fire("CANCEL_LOOT_ROLL",200)
for i,reason in ipairs({"cancel","profile","masterOn","enabled","autoRoll","policy","quality","missing","unknown","expiry","world"}) do
    local id=210+i
    if reason=="unknown" then quality[id]=-1 end
    start(id) notify(id)
    if reason=="cancel" then fire("CANCEL_LOOT_ROLL",id)
    elseif reason=="profile" then DFUI.Assist:OnProfileChanged()
    elseif reason=="policy" then setting("rollBlue",0) setting("rollBlue",2)
    elseif reason=="quality" then quality[id]=2
    elseif reason=="missing" then remaining[id]=false
    elseif reason=="expiry" then remaining[id]=0
    elseif reason=="world" then fire("PLAYER_LEAVING_WORLD")
    elseif reason~="unknown" then setting(reason,false) setting(reason,true) end
    update(.4)
    checkSent("")
    if reason=="world" or reason=="expiry" then assert(not row:IsShown()) end
    rolls:Reset()
end
quality[231]=2
start(230) notify(230) start(231) notify(231)
setting("rollBlue",3)
update(.5)
checkSent("231:1")
rolls:Reset()
log("PASS manual priority, policy, profile, disabled settings, lost time, world and quality changes")

local previewed,inserted={},{}
local ctrl,shift=false,false
function IsControlKeyDown() return ctrl end
function IsShiftKeyDown() return shift end
function DressUpItemLink(l) table.insert(previewed,tostring(l)) end
ChatFrameEditBox=CreateFrame("EditBox")
function ChatFrameEditBox:Insert(l) table.insert(inserted,tostring(l)) end
local tip=GameTooltip
function tip:SetOwner(owner,side) self.owner,self.side,self.notes=owner,side,{} end
function tip:IsOwned(b) return self.owner==b end
function tip:SetLootRollItem(id) self.item=id self:Show() end
function tip:AddLine(line) table.insert(self.notes,line) end
local function hover(b)
    call(b,"OnEnter")
    assert(tip:IsShown() and tip.owner==b and tip.side=="ANCHOR_RIGHT")
end
start(300)
hover(row.iconBtn)
assert(tip.item==300)
call(row.iconBtn,"OnLeave")
assert(not tip:IsShown())
click(row.iconBtn)
shift=true
ChatFrameEditBox:Hide()
click(row.iconBtn)
ChatFrameEditBox:Show()
click(row.iconBtn)
ctrl=true
click(row.iconBtn)
shift=false
click(row.iconBtn)
assert(table.getn(previewed)==2 and previewed[2]==link(300))
assert(table.getn(inserted)==1 and inserted[1]==link(300))
hover(row.iconBtn)
rolls:Cancel(300)
assert(not tip:IsShown())
DFUI.ShowRollPreview()
click(DFUIRollPreview.iconBtn)
click(DFUIRollPreview.needBtn)
assert(table.getn(previewed)==2)
start(301)
hover(row.iconBtn)
assert(tip.item==301)
click(row.iconBtn)
ctrl,shift=false,true
click(row.iconBtn)
assert(previewed[3]==link(301) and inserted[2]==link(301))
rolls:Cancel(301)
checkSent("")
log("PASS item tooltip, Ctrl, Shift, hidden chat, modifier priority and slot reuse")

local function chat(message) fire("CHAT_MSG_LOOT",message) end
local records={}
function DEFAULT_CHAT_FRAME:AddMessage(text) table.insert(records,text) end
local function history()
    records={}
    SlashCmdList.DFROLLS()
    return records
end
local function count(button,n) assert(tostring(button.count:GetText())==tostring(n)) end
for i=401,406 do start(i) end
chat("You passes "..link(405))
chat("Everyone passes "..link(405))
chat("Grace needs "..link(405))
chat("Grace needs "..link(405))
chat("Alan greeds "..link(405))
chat("Ada passes "..link(405))
chat("Bea needs "..link(401))
count(row.needBtn,1)
hover(row.needBtn)
assert(tip.notes[2]=="Bea" and not tip.notes[3])
rolls:Cancel(401)
assert(not tip:IsShown() and row.rollID==405)
for _,entry in ipairs({{row.needBtn,"Grace"},{row.greedBtn,"Alan"},{row.passBtn,"Ada"}}) do
    local b=entry[1]
    count(b,1)
    hover(b)
    assert(string.find(tip.notes[1],"/dfrolls",1,true) and tip.notes[2]==entry[2] and not tip.notes[3])
    call(b,"OnLeave")
    assert(not tip:IsShown())
end
local list=history()
assert(string.find(list[3],"#405 ",1,true) and string.find(list[3],"Ada",1,true))
rolls:Reset()
links[408]=link(407)
start(407) start(408)
count(row.needBtn,"")
chat("Grace needs "..link(407))
for _,b in ipairs({row.needBtn,row.greedBtn,row.passBtn,DFUIRollFrame2.needBtn}) do count(b,"?") end
hover(row.needBtn)
assert(string.find(tip.notes[2],DFUI.L("同物品多轮投骰，无法区分选择人数。"),1,true) and not tip.notes[3])
assert(string.find(history()[2],DFUI.L("同物品多轮投骰，无法区分"),1,true))
rolls:Reset()
for id=411,422 do start(id) start(id) rolls:Cancel(id) end
list=history()
assert(table.getn(list)==11)
for i=2,11 do assert(string.find(list[i],"#"..(424-i).." ",1,true)) end
log("PASS per-link counts, blacklist, deduplication, queued names, ambiguity and ten most recent rolls")

missing[302]=true
start(302)
ctrl,shift=true,false
click(row.iconBtn)
ctrl,shift=false,true
click(row.iconBtn)
missing[302]=nil
links[302]=""
click(row.iconBtn)
ctrl,shift=true,false
click(row.iconBtn)
ctrl,shift=false,true
links[302]=nil
local getter=GetLootRollItemLink
GetLootRollItemLink=nil
click(row.iconBtn)
GetLootRollItemLink=getter
assert(table.getn(previewed)==3 and table.getn(inserted)==2,
    "missing item link forwarded to dress/chat: "..tostring(previewed[4]).." "..tostring(inserted[3]))
click(row.iconBtn)
ctrl,shift=true,false
click(row.iconBtn)
assert(inserted[3]==link(302) and previewed[4]==link(302))
missing[302]=true
click(row.iconBtn)
ctrl,shift=false,true
click(row.iconBtn)
assert(table.getn(previewed)==4 and table.getn(inserted)==3)
assert(string.find(history()[2],link(302),1,true))
rolls:Reset()
log("PASS unavailable link ignored, later valid link works")

missing[431]=true
start(431) start(432)
missing[431]=nil
chat("Grace needs "..link(432))
assert(tostring(row.needBtn.count:GetText())=="" and tostring(DFUIRollFrame2.needBtn.count:GetText())=="1",
    "resolved links for equal names: expected empty/1, got "..tostring(row.needBtn.count:GetText()).."/"..tostring(DFUIRollFrame2.needBtn.count:GetText()))
assert(string.find(history()[3],link(431),1,true))
rolls:Reset()
log("PASS delayed item link, equal names with different item keys")

function row.timer:SetStatusBarColor(r,g,b,a) self.tint={r,g,b,a} end
function row.timer:SetValue(v) self.value=v end
for _,rarity in ipairs({true,false}) do
    DFUI.tempDB.Loot.roll_rarity_timer=rarity
    remaining[501]=45000
    start(501)
    local c=row.timer.tint
    assert(row.timer.value==45000 and c[4]==.8)
    if rarity then assert(c[1]==.3 and c[2]==.2 and c[3]==.7)
    else assert(c[1]==.8 and c[2]==.8 and c[3]==.8) end
    remaining[501]=12345
    call(row.timer,"OnUpdate",.01)
    GroupLootFrame_OpenNewFrame(501,100000)
    assert(row.timer.value==12345 and row.rollTime==60000)
    remaining[501]=0
    call(row.timer,"OnUpdate",.01)
    assert(not row:IsShown())
end
log("PASS live countdown, quality and gray timer colors, duplicate starts and expiry")

-- A hidden roll awaiting confirmation can be chosen manually when a slot opens.
setting("rollBlue",1)
for i=511,515 do start(i) end
notify(515)
update(.31)
checkSent("515:1")
fire("CONFIRM_LOOT_ROLL",515)
notify(515)
rolls:Cancel(511)
assert(row.rollID==515 and not row.needBtn.diceTime)
update(.4)
checkSent("")
assert(not rolls:Submit(row.round,3))
-- 同一格 0.5 秒内换成新物品时会忽略点击，上面只过了 0.4 秒。
advance(.2)
click(row.greedBtn)
checkSent("515:2")
rolls:Reset()
assert(table.getn(errorLog)==0,table.concat(errorLog," "))
log("PASS hidden auto request, confirmation, no automatic retry, manual re-selection")
