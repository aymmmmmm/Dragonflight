-- Lua 5.0.3. Both real TOCs, synthetic frames, inventory and clock.
local log=print
DFUI_TEST_TOC=arg[2]
arg[2],arg[3]="1.0","all"
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local now=100
function GetTime() return now end
function UnitIsDeadOrGhost() return false end
function UnitIsConnected() return true end
function UnitIsVisible() return true end
local function send(b,e,a)
    event,arg1=e,a
    fire(b,"OnEvent")
    event,arg1=nil,nil
end
local function near(x,y) assert(math.abs(x-y)<.0001,tostring(x).." vs "..tostring(y)) end
local db=DFUI.tempDB
assert(db.Ui.controlWarn and not db.Bags.poisonClick and db.Raid.ownHots)
for _,key in ipairs({"Ui.controlWarn","Bags.poisonClick","Raid.ownHots"}) do assert(S.entries[key],key) end
do
    local full,taxi=true,false
    function HasFullControl() return full end
    function UnitOnTaxi() return taxi end
    QuestTimerFrame,UIErrorsFrame=CreateFrame(),CreateFrame()
    function SetCVar() end
    function UIParent_ManageFramePositions() end
    db.Ui.lowHpWarn=false
    run("Ui")
    local f=assert(DFUI.controlWarnFrame)
    local function check(value)
        now=now+.11
        fire(f,"OnUpdate")
        for _,edge in ipairs(f.edges) do assert((edge:IsShown() and true or false)==value) end
    end
    check(false) full=false check(true) taxi=true check(false) taxi=false
    full=nil check(false) full=false check(true) full=true check(false)
    full=false
    local alive=UnitIsDeadOrGhost
    UnitIsDeadOrGhost=function() return true end
    check(false) UnitIsDeadOrGhost=alive check(true)
    HasFullControl=function() error("unsupported") end
    check(false)
    send(f,"PLAYER_LEAVING_WORLD") assert(not f:IsShown())
    send(f,"PLAYER_ENTERING_WORLD") assert(f:IsShown())
    DFUI:SetTempDB("Ui","controlWarn",false)
    assert(not f:IsShown() and not f:GetScript("OnUpdate"))
end
do
    local L=DFUI_Libs.libnameplate
    local c={onMeColor={.7,.2,.2},onOtherColor={.7,.7,.2}}
    local me,other=L:AttackColor(c,"attackMe"),L:AttackColor(c,"attackOther")
    assert(me[2]>me[1] and other[1]>other[2])
    c.onMeColor={.2,.1,.8}
    assert(L:AttackColor(c,"attackMe")==c.onMeColor)
end
do
    local I=DFUI.Inventory
    local class,link,weapon="ROGUE","item:6947:0","item:42:0"
    local targeting,blocked,locked,shield,uses,hand=false,false,false,false,0,nil
    function UnitClass() return class,class end
    function IsShiftKeyDown() return true end
    function IsAltKeyDown() return false end
    IsControlKeyDown,CursorHasItem=IsAltKeyDown,IsAltKeyDown
    function GetContainerItemLink() return link end
    function GetContainerItemInfo() return "icon",4,locked end
    function GetInventoryItemLink() return weapon end
    function GetItemInfo() return "x",nil,nil,nil,nil,nil,nil,shield and "INVTYPE_SHIELD" or "INVTYPE_WEAPON" end
    function SpellIsTargeting() return targeting end
    function UseContainerItem() uses=uses+1 targeting=not blocked end
    function PickupInventoryItem(n) assert(targeting) hand=n targeting=false end
    local w=CreateFrame("Frame","PoisonTest")
    w.buttons,w.parents={},{}
    local name=w:GetName().."Bag1Item1"
    _G[name.."IconTexture"],_G[name.."Count"]=w:CreateTexture(),w:CreateFontString()
    local b=I:Slot(w,{bag=0,slot=1},1)
    function b:IsVisible() return true end
    b.record={link=link,count=4}
    local function click(key,change)
        hand=nil
        arg1=key
        fire(b,"OnMouseDown")
        if change then change() end
        fire(b,"OnClick")
        arg1=nil
        return hand
    end
    assert(not click("LeftButton") and uses==0)
    db.Bags.poisonClick=true
    assert(click("LeftButton")==16 and click("RightButton")==17 and uses==2)
    assert(not click("LeftButton",function() weapon="item:99:0" end))
    shield=true assert(not click("RightButton")) shield=false
    locked=true assert(not click("LeftButton")) locked=false
    class="MAGE" assert(not click("LeftButton")) class="ROGUE"
    ChatFrameEditBox={IsVisible=function() return true end}
    assert(not click("LeftButton") and uses==2) ChatFrameEditBox=nil
    MerchantFrame={IsVisible=function() return true end,selectedTab=1}
    assert(not click("LeftButton") and uses==2) MerchantFrame=nil
    targeting=true assert(not click("LeftButton") and uses==2) targeting=false
    blocked=true assert(not click("RightButton") and uses==3)
    link="item:123:0" b.record.link=link
    assert(not click("RightButton") and uses==3)
end
do
    local R=DFUI.Raid
    local path="Interface\\Icons\\Spell_Holy_Renew"
    local member="Tank"
    function UnitName() return member end
    function UnitExists() return true,"target-guid" end
    function UnitBuff(u,i) if i==1 then return path end end
    function UnitDebuff() end
    function DFUI_Libs.libunitscan:Guid(u) return u=="player" and "me" or "target-guid" end
    local b=CreateFrame()
    b.unit,b.member,b.guid,b.front="raid1","Tank","target-guid",CreateFrame()
    b:SetWidth(110) b:SetHeight(40)
    R:Indicators(b.front)
    for _,k in ipairs({"buffs","mark","dispels","threat"}) do b[k]=b.front[k] end
    db.Raid.buffs=true
    R.units,R.membersByGuid,R.membersByName={raid1=b},{["target-guid"]=b},{Tank=b}
    R.active,R.hotEvents,R.preview=true,false,false
    R:HotCast("foreign",b.guid,"CAST",139)
    R:Auras(b) assert(not b.hotSlots)
    R:LocalHot("Renew","Tank")
    R:Auras(b)
    local slot=assert(b.buffs[1].hotSlot)
    assert(slot.line:IsShown())
    now=now+7 R:TickHots(now)
    assert(slot.label:IsShown() and tonumber(slot.label:GetText())==8)
    R:HotCast("me",b.guid,"CAST",139,6)
    R:HotCast("me",b.guid,"CAST",139)
    R:Auras(b) assert(tonumber(slot.label:GetText())==6)
    R:HotCast("foreign",b.guid,"CAST",139)
    R:Auras(b) assert(not slot.label:IsShown())
    path="Interface\\Icons\\Spell_Holy_PowerWordShield"
    assert(not db.Raid.ownShield)
    R:HotCast("me",b.guid,"CAST",17) R:Auras(b) assert(not b.hotSlots)
    db.Raid.ownShield,db.Raid.ownHots=true,false
    R:HotCast("foreign",b.guid,"CAST",17) R:Auras(b) assert(not b.hotSlots)
    R:HotCast("me",b.guid,"CAST",10901) R:Auras(b) assert(slot.line:IsShown())
    b:SetWidth(48) b:SetHeight(12) R:Auras(b)
    assert(not slot.line:IsShown() and not slot.label:IsShown())
    now=now+2 R:TickHots(now)
    b:SetWidth(110) b:SetHeight(40) R:Auras(b) assert(slot.line:IsShown())
    now=now+21 R:TickHots(now) assert(slot.label:IsShown() and tonumber(slot.label:GetText())==7)
    path=nil R:Auras(b) assert(not slot.label:IsShown() and not b.hotSlots)
    path="Interface\\Icons\\Spell_Holy_PowerWordShield"
    R:Auras(b) assert(not b.hotSlots)
    R:LocalHot("真言术：盾","Tank") R:Auras(b) assert(not b.hotSlots)
    R:HotCast("me",b.guid,"CAST",17) R:Auras(b) assert(slot.line:IsShown())
    b.guid="reordered" now=now+.3 R:TickHots(now) assert(not slot.line:IsShown())
    b.guid="target-guid"
    R:HotCast("me",b.guid,"CAST",17) R:Auras(b) assert(slot.line:IsShown())
    db.Raid.ownHots=true
    R:HotCast("other",b.guid,"CAST",17) R:Auras(b) assert(not b.hotSlots)
    path="Interface\\Icons\\Spell_Nature_Rejuvenation"
    R:HotCast("me",b.guid,"CAST",774) R:Auras(b) assert(slot.line:IsShown())
    path=nil R:Auras(b) assert(not slot.line:IsShown())
    path="Interface\\Icons\\Spell_Nature_ResistNature"
    R:LocalHot("愈合","Tank") R:Auras(b) assert(slot.line:IsShown())
    now=now+22 R:TickHots(now) R:Auras(b) assert(not slot.line:IsShown())
    R:LocalHot("Regrowth","Tank") R:Auras(b) assert(slot.line:IsShown())
    local first=path
    function UnitBuff(u,i)
        if i==1 then return first end
        if i==2 then return "Interface\\Icons\\Spell_Nature_Rejuvenation" end
    end
    R:HotCast("me",b.guid,"CAST",774)
    R:Auras(b)
    local second=assert(b.buffs[2].hotSlot)
    assert(slot.line:IsShown() and second.line:IsShown())
    db.Raid.ownHots=false now=now+.3 R:TickHots(now)
    assert(not slot.line:IsShown() and not second.line:IsShown())
    db.Raid.ownHots=true
    R:LocalHot("Regrowth","Tank") R:Auras(b) assert(slot.line:IsShown())
    member="Other" now=now+.3 R:TickHots(now) assert(not slot.line:IsShown())
end
do
    local speed,ammo,off=2,50,1.6
    function UnitAttackSpeed() return speed,off end
    function UnitRangedDamage() return speed end
    function GetInventorySlotInfo(s) return s end
    function GetInventoryItemLink(u,s) if s~="SecondaryHandSlot" or off then return s end end
    function GetInventoryItemCount() return ammo end
    db.Assist.enabled,db.Assist.masterOn,db.Assist.uiAttackBar=true,true,true
    local listener
    function DFUI_Libs.libcast:Listen(fn) listener=fn return true end
    DFUI.Assist.CreateAttackBar()
    local f,s=DFUI.Assist.AttackBarFrame,DFUI.Assist.AttackBarState
    send(f,"CHAT_MSG_COMBAT_SELF_HITS")
    now=now+1 speed=1 send(f,"UNIT_ATTACK_SPEED","player")
    near(s.mhLandsAt-now,.5) near(now-s.mhStart,.5)
    off=nil send(f,"UNIT_INVENTORY_CHANGED","player") assert(not s.isDualWield)
    speed=3 send(f,"START_AUTOREPEAT_SPELL") send(f,"ITEM_LOCK_CHANGED")
    assert(not s.isRangedAttacking)
    ammo=49 send(f,"BAG_UPDATE") assert(not s.isRangedAttacking)
    now=now+.2 send(f,"CHAT_MSG_SPELL_SELF_DAMAGE","Your Auto Shot hits")
    near(s.rangedLandsAt-now,2.8)
    now=now+.8 send(f,"CHAT_MSG_SPELL_SELF_MISSES","Your Auto Shot misses")
    near(s.rangedLandsAt-now,2)
    speed=1.5 send(f,"UNIT_RANGEDDAMAGE","player")
    near(s.rangedLandsAt-now,1) near(now-s.rangedStart,.5)
    send(f,"STOP_AUTOREPEAT_SPELL")
    now=now+2 send(f,"CHAT_MSG_SPELL_SELF_DAMAGE","Your Auto Shot hits")
    assert(not s.isRangedAttacking)
    send(f,"START_AUTOREPEAT_SPELL")
    listener("other","target-guid","CAST",75)
    assert(not s.isRangedAttacking)
    listener("me","target-guid","CAST",75)
    assert(s.isRangedAttacking)
    now=now+.7 send(f,"CHAT_MSG_SPELL_SELF_DAMAGE","Your Auto Shot hits")
    near(s.rangedLandsAt-now,.8)
end
log("PASS five combat additions",arg[1],DFUI_TEST_TOC)
