-- Lua 5.0.3: lua tests/ui_roll.lua zhCN
-- Reuse the TOC and frame-level harness from ui_layers without opening other windows.
local log=print
local f=assert(io.open("tests/ui_layers.lua"))
local source=f:read("*a")
f:close()
local prefix=string.sub(source,1,assert(string.find(source,"UIParent.x,UIParent.y=0,0",1,true))-1)
local frames,call=assert(loadstring(prefix.."\nreturn frames,call"))()
local cfg=DFUI.tempDB["GUI-Dragonflight"]
cfg.globalFont="BigNoodleTitling"
DFUI.Typography.Sync()
-- Exercise the production width probe, fit and UTF-8 truncation with simulated advances.
local makeFontString=UIParent.CreateFontString
function UIParent:CreateFontString(name,layer,template)
    local fs=makeFontString(self,name,layer,template)
    function fs:GetStringWidth()
        local w=0
        for c in string.gfind(self:GetText(),"[^\128-\191][\128-\191]*") do
            w=w+(string.len(c)>=3 and 1 or .55)
        end
        return w*(self.fontSize or 12)
    end
    return fs
end
GameTooltip=CreateFrame()
ITEM_QUALITY_COLORS={[0]={r=.6,g=.6,b=.6},[4]={r=.64,g=.21,b=.93}}
LOOT_ROLL_NEED,LOOT_ROLL_GREED,LOOT_ROLL_PASSED="%s needs %s","%s greeds %s","%s passes %s"
local remaining,sent,reads={},{},0
local title="Sword"
function GetLootRollItemInfo(id)
    reads=reads+1
    return "icon",title,id==5 and 3 or 1,4,id==1
end
function GetLootRollItemLink(id) return "|Hitem:"..id..":0:0:0|h[Sword]|h" end
function GetLootRollTimeLeft(id) return remaining[id] or 60000 end
function RollOnLoot(id,mode) table.insert(sent,id..":"..mode) end
DFUI.InitLootRoll()
local rolls=DFUI.LootRoll
local slots={DFUIRollFrame1,DFUIRollFrame2,DFUIRollFrame3,DFUIRollFrame4}
local one=slots[1]
local group=one.lastAnchor
local anchor=DFUI.rollAnchor
local clock=100
function GetTime() return clock end
-- 同一格 0.5 秒内换成新物品时会忽略点击，各次投骰之间隔开 1 秒。
local function start(id)
    clock=clock+1
    GroupLootFrame_OpenNewFrame(id,60000)
end
local function check(i,id)
    local row=slots[i]
    assert(row.rollID==id and row:IsShown()==(id~=nil))
    assert(row.lastAnchor==group and row.x==0 and row.y==100*i-50)
    if id then assert(row.round.id==id and row.round.frame==row) end
end
assert(not group:IsShown() and anchor:IsShown() and not DFUIRollFrame5)
assert(anchor.width==256 and anchor.height==100 and anchor.relativePoint=="BOTTOM" and anchor.y==45)
assert(DFUI.defaultFramePos.DFUIRollAnchor.point=="BOTTOM" and DFUI.defaultFramePos.DFUIRollAnchor.oy==45)
for i=1,7 do start(i) end
assert(group.height==400 and group:IsShown() and group.width==256)
for i=1,4 do check(i,i) end
local before=reads
start(5)
assert(reads==before)
remaining[5],remaining[6],remaining[7]=14500,0,3100
rolls:Cancel(3)
check(1,1) check(2,2) check(3,5) check(4,4)
assert(slots[3].timer.value==14500 and tostring(slots[3].quantity:GetText())=="3")
rolls:Cancel(1)
check(1,7)
assert(one.timer.value==3100)
rolls:Cancel(4)
assert(group.height==300)
rolls:Cancel(2)
assert(group.height==300)
check(2,nil) check(3,5)
start(8)
check(2,8)
rolls:Cancel(5)
check(3,nil)
assert(group.height==200)
rolls:Reset()
assert(not group:IsShown())
for i=1,6 do start(i) end
rolls:Cancel(5)
rolls:Reset()
assert(not group:IsShown() and table.getn(sent)==0)
for i=1,4 do check(i,nil) end
log("PASS: visible cap, no fifth frame, original time, stale/expired records, holes and world reset")

-- The animation is cosmetic. Synchronous disposal or confirmation wins.
local need=one.needBtn
start(12)
call(need,"OnClick")
assert(need.dice:IsShown() and need.normal.alpha==0)
for i=1,43 do
    call(one.timer,"OnUpdate",1.47/44)
    -- A frame exactly on a floating point boundary can still show the previous cell.
    assert(need.diceIndex==i or need.diceIndex==i-1)
end
call(one.timer,"OnUpdate",.01)
assert(need.diceIndex==43 and need.dice.uv[1]==181/512 and need.dice.uv[3]==381/512)
call(one.timer,"OnUpdate",.05)
assert(not need.dice:IsShown() and need.normal.alpha==1 and one:IsShown())
call(one.passBtn,"OnClick")
assert(table.getn(sent)==1)
rolls:Cancel(12)
start(13)
call(need,"OnClick")
rolls:NeedConfirm(13)
assert(not need.dice:IsShown() and rolls:IsOpen(one.round))
call(one.greedBtn,"OnClick")
assert(not need.dice:IsShown())
rolls:Cancel(13)
start(14)
call(need,"OnClick")
remaining[14]=0
call(one.timer,"OnUpdate",.02)
assert(not need.dice:IsShown() and not group:IsShown())
for i=21,25 do start(i) end
local oldVote=RollOnLoot
RollOnLoot=function(id,mode) oldVote(id,mode) rolls:Cancel(id) end
call(need,"OnClick")
check(1,25)
assert(not need.dice:IsShown() and need.normal.alpha==1 and not one.round.submitted)
RollOnLoot=oldVote
rolls:Reset()
DFUI.ShowRollPreview()
assert(DFUIRollPreview.needBtn.dice:IsShown() and not DFUIRollPreview.closeBtn)
local example=DFUI.gui.Samples.lootItems[1]
assert(DFUIRollPreview.itemName:GetText()==DFUI.L(example[2]))
assert(DFUIRollPreview.icon.path=="Interface\\Icons\\"..example[1])
local pickup=GetLocale()=="ruRU" and "При получении" or DFUI.L("拾取绑定")
assert(DFUIRollPreview.bindText:GetText()==pickup and not DFUIRollPreview.round)
start(26)
assert(not DFUIRollPreview:IsShown() and not DFUIRollPreview.needBtn.dice:IsShown())
call(one.passBtn,"OnClick")
assert(table.concat(sent," ")=="12:1 13:1 13:2 14:1 21:1 26:0")
rolls:Reset()
log("PASS: dice 44 frames, expiry, submission, cancellation, preview, no animation on reused frame")

local screenW,screenH,scale,left,bottom
function GetCVar(key)
    if key=="gxResolution" then return screenW.."x"..screenH end
    if key=="uiScale" then return tostring(scale) end
    return "1"
end
function UIParent:GetWidth() return 768*(screenW/screenH)/scale end
function UIParent:GetHeight() return 768/scale end
function UIParent:GetEffectiveScale() return screenH*scale/768 end
function anchor:GetEffectiveScale() return self:GetScale()*UIParent:GetEffectiveScale() end
function anchor:GetLeft() return left end
function anchor:GetBottom() return bottom end
local main=CreateFrame()
DFUI_MainBar=main
local barTop=82
function main:GetEffectiveScale() return UIParent:GetEffectiveScale() end
function main:GetLeft() return UIParent:GetWidth()/2-220 end
function main:GetRight() return UIParent:GetWidth()/2+220 end
function main:GetTop() return barTop end
local preview=DFUIRollPreview
local function checkPreview(dx,dy)
    assert(preview:IsShown() and not one:IsShown() and group:IsShown() and group.height==100)
    assert(preview.lastAnchor==group and preview.anchorPoint=="CENTER" and preview.relativePoint=="BOTTOM")
    assert(group.lastAnchor==anchor and group.anchorPoint=="BOTTOM" and group.relativePoint=="BOTTOM")
    assert(math.abs(group.x+preview.x-dx)<.001 and math.abs(group.y+preview.y-50-dy)<.001)
end
local function compareFirst(dx,dy)
    DFUI.ShowRollPreview()
    checkPreview(dx,dy)
    local px,py=group.x+preview.x,group.y+preview.y
    start(100)
    check(1,100)
    assert(not preview:IsShown() and group:IsShown() and group.height==100)
    assert(px==group.x+one.x and py==group.y+one.y)
    rolls:Cancel(100)
    assert(not group:IsShown())
end
local titles={zhCN="阿什坎迪，兄弟会之剑",zhTW="阿什坎迪，兄弟會之劍",enUS="Ashkandi, Greatsword of the Brotherhood",
 deDE="Ashkandi, Großschwert der Bruderschaft",frFR="Ashkandi, espadon de la Confrérie",esES="Ashkandi, Espada magna de la Hermandad",
 ruRU="Ашканди, большой меч Братства",koKR="아쉬칸디 - 기사단의 대검"}
local locale=GetLocale()
local cn=locale=="zhCN" or locale=="zhTW"
local function checkText(name,bind,offset)
    local wrapped=string.find(name:GetText(),"\n",1,true)
    local top,sub=offset-name.y,offset-bind.y
    assert(name.x==60 and bind.x==60 and name.width==125 and bind.width==125)
    assert(top>=12 and top+name.height<sub and sub+bind.height<=46)
    assert(top+sub+bind.height==58) -- top and bottom padding match about y=29
    assert(name.height>=(wrapped and 2 or 1)*name.fontSize and bind.height>=bind.fontSize)
    assert(not string.find(name:GetText(),"\n.*\n") and bind:GetText()~="")
    for line in string.gfind(name:GetText(),"[^\n]+") do
        assert(DFUI.MeasureWidth(line,name)<=123)
    end
    assert(DFUI.MeasureWidth(bind:GetText(),bind)<=123)
end
do
    screenW,screenH,scale,left,bottom=1920,1080,1,30,50
    title="铁纹衬肩"
    start(1)
    checkText(one.itemName,one.bindText,0)
    assert(one.itemName.y==-13 and one.itemName.fontSize==(cn and 15 or 12))
    assert(one.itemName:GetText()==title and one.bindText.y==-32)
    rolls:Reset()
    title=string.rep("霜",30)
    start(2)
    checkText(one.itemName,one.bindText,0)
    assert(one.itemname==title and string.find(one.itemName:GetText(),"\n") and string.find(one.itemName:GetText(),"…$"))
    assert(one.bindText:GetText()==DFUI.L("装备绑定") and one.bindText.y==-36)
    rolls:Reset()
    title="Sword"
end
local sample=DFUI.gui.Samples
sample.canvas=CreateFrame("Frame",nil,UIParent)
sample.labels=CreateFrame("Frame",nil,sample.canvas)
local function checkSample()
    sample.nt,sample.nf=0,0
    sample:Loot(2)
    local keys,bars=0,0
    for i=1,sample.nt do
        local t=sample.textures[i]
        if t.path==rolls.art.buttons then
            keys=keys+1
            assert(t.previewW==32 and t.previewH==32)
            assert(t.uv[2]-t.uv[1]==32/512 and t.uv[4]-t.uv[3]==32/512)
        elseif t.path==rolls.art.bar then
            bars=bars+1
            assert(t.previewH==8)
            assert(t.color[1]==(DFUI.tempDB.Loot.roll_rarity_timer and (bars==1 and .64 or 0) or .8))
        end
    end
    assert(keys==6 and bars==2)
    checkText(sample.texts[1],sample.texts[2],0)
    checkText(sample.texts[4],sample.texts[5],-100)
    assert(sample.texts[1]:GetText()==preview.itemName:GetText() and sample.texts[1].y==preview.itemName.y)
    assert(sample.texts[2]:GetText()==preview.bindText:GetText() and sample.texts[2].y==preview.bindText.y)
end
local total=0
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    screenW,screenH=size[1],size[2]
    for step=7,15 do
        cfg.guiFontScale=step/10
        for _,factor in ipairs({.8,1}) do
            scale=factor
            left,bottom=UIParent:GetWidth()/2-128,45
            compareFirst(0,37)
            barTop=140
            compareFirst(0,95)
            main:Hide()
            compareFirst(0,0)
            main:Show()
            barTop=82
            left,bottom=0,UIParent:GetHeight()-100
            compareFirst(15,0)
            left=UIParent:GetWidth()-256
            compareFirst(-15,0)
            left,bottom=30,50
            compareFirst(0,0)
            left,bottom=UIParent:GetWidth()/2-128,45
            DFUI.tempDB.Loot.roll_rarity_timer=(factor==1)
            checkSample()
            title=titles[locale]
            for i=1,4 do start(i) check(i,i) end
            assert(group.x==0 and group.y==37 and group.height==400)
            checkText(one.itemName,one.bindText,0)
            assert(one.itemname==title and one.itemName.fontSize>=11)
            if locale=="zhCN" then
                assert(one.itemName.fontPath=="Fonts\\ARKai_T.ttf" and one.quantity.fontPath=="Fonts\\ARKai_C.ttf")
            end
            for i,frame in ipairs(slots) do
                assert(frame.width==277 and frame.height==67 and frame.y==(i-.5)*100)
                assert(frame.needBtn.x==201 and frame.needBtn.y==-6 and frame.needBtn.width==32)
                assert(frame.greedBtn.x==201 and frame.greedBtn.y==-33 and frame.passBtn.x==239 and frame.passBtn.y==-4)
                assert(frame.timer.width==190 and frame.timer.height==8)
            end
            left,bottom=UIParent:GetWidth()-256,UIParent:GetHeight()-100
            rolls:Cancel(2)
            assert(group.x==-15 and group.y==-300 and group.height==400)
            rolls:Reset()
            left,bottom=30,50
            title="Sword"
            start(1)
            assert(group.x==0 and group.y==0 and one.bindText.y==-32 and one.bindText.height==13)
            assert(one.itemName.fontSize==(cn and 15 or 12) and one.itemName:GetText()==title)
            rolls:Reset()
            total=total+1
        end
    end
end
assert(total==72)
log("PASS: roll geometry 72 cases",locale)

-- Drag the same sample without reopening it. Bar visibility, undo and local
-- handle scale can all change while the editor stays open.
screenW,screenH,scale=1920,1080,.8
local center=UIParent:GetWidth()/2-128
left,bottom=center,45
DFUI.ShowRollPreview()
checkPreview(0,37)
local function tick(dx,dy)
    call(preview,"OnUpdate",.016)
    checkPreview(dx,dy)
end
barTop=140
tick(0,95)
main:Hide()
tick(0,0)
main:Show()
left,bottom=30,50
tick(0,0)
left,bottom=UIParent:GetWidth()-256,UIParent:GetHeight()-80
tick(-15,-20)
left,bottom=0,-8
tick(15,8)
left,bottom=center,45
tick(0,95)
anchor:SetScale(1.25)
left,bottom=(center+128)/1.25-128,45/1.25
tick(0,95/1.25)
assert(group:GetParent()==anchor and preview:GetParent()==anchor and one:GetParent()==anchor)
left,bottom=UIParent:GetWidth()/1.25-256,45/1.25
tick(-15,0)
anchor:SetScale(.5)
left,bottom=0,0
tick(15,0)
DFUI.HideRollPreview()
assert(not group:IsShown() and not preview:IsShown() and not preview.needBtn.dice:IsShown())
assert(anchor:GetScale()==.5 and anchor:GetLeft()==0 and anchor:GetBottom()==0)
log("PASS: preview matches first live roll, bar changes, drag and local scale",locale)

-- Four 2x rolls fit on the shortest screen. Shrinking the stack restores the normal spacing.
screenW,screenH,scale=1366,768,1
anchor:SetScale(2)
left,bottom=100,40
for id=401,404 do start(id) end
assert(group.height==384 and group.y==-40 and slots[4].y==336)
assert((group.y+bottom+slots[4].y+38)*2<=UIParent:GetHeight())
rolls:Cancel(404)
assert(group.height==300 and slots[1].y==50 and slots[3].y==250)
rolls:Reset()
log("PASS: 200% roll stack keeps all four actions visible and restores spacing",locale)
