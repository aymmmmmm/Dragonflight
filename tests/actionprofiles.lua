-- Lua 5.0, isolated FrameXML simulator. No access to client saved variables.
local now, combat, cursor, fail, writes = 0, false, nil, nil, 0
local action, book, ranks = {}, {}, {36,15,0}
local watch, messages = {}, {}
local options = {"启用第1天赋。  (36/15/0)","gossip","保存第1天赋。","gossip","启用第2天赋。  (10/5/36)","gossip"}
function GetGossipOptions() return unpack(options) end
function watch:RegisterEvent(e) self[e]=true end
function watch:UnregisterEvent(e) self[e]=nil end
function watch:UnregisterAllEvents() self.PLAYER_LOGIN=nil end
function watch:SetScript(k,fn) self[k]=fn end
function watch:Show() self.visible=true end
function watch:Hide() self.visible=false end
function CreateFrame() return watch end
function GetTime() return now end
function GetNumTalentTabs() return 3 end
function GetTalentTabInfo(i) return "tree",nil,ranks[i] end
function GetNumTalents() return 1 end
function GetTalentInfo(i) return "t",nil,1,1,ranks[i] end
function UnitAffectingCombat() return combat end
function SpellIsTargeting() end
function CursorHasSpell() return cursor and cursor.s end
function CursorHasItem() return cursor and cursor.i end
function CursorHasMoney() end
function GetNumSpellTabs() return 1 end
function GetSpellTabInfo() return "t",nil,0,table.getn(book) end
function GetSpellName(i) return book[i],"等级 4" end
function HasAction(i) assert(i>=1 and i<=120,"invalid read "..i) return action[i] end
function GetActionText(i) return action[i].m end
function GetMacroIndexByName(n) if n=="M" then return 1 end return 0 end
function PickupMacro(i) assert(i==1) cursor={m="M"} end
function PickupSpell(i) assert(book[i]) cursor={s=book[i]} end
function ClearCursor() cursor=nil end
function PickupAction(i) cursor=action[i] action[i]=nil writes=writes+1 end
function PlaceAction(i)
    assert(cursor and not combat)
    if fail==i then fail=nil return end
    action[i],cursor=cursor,action[i] writes=writes+1
end
function GetContainerNumSlots() return 1 end
function GetContainerItemInfo() return "icon" end
function PickupContainerItem() cursor={i="药水"} end
NUM_BAG_SLOTS=0
DEFAULT_CHAT_FRAME={AddMessage=function(_,s) table.insert(messages,s) end}
local tip={}
function tip:SetAction(i) self.item=action[i] end
function tip:SetInventoryItem() end
function tip:SetBagItem() self.item={i="药水"} end
function tip:GetLine()
    return self.item.s or self.item.i,self.item.s and "等级 4" or nil
end
DFUI_Libs={libtipscan={GetScanner=function() return tip end}}
DFUI={Tweaks={},GetInfoOrCons=function() return "media/tex/" end} SlashCmdList={}
function DFUI:NewDefaults() end
function DFUI:RunLogin(fn) fn() end
function GetLocale() return "zhCN" end
dofile("core/tweaks.lua")
function UnitName() return "fixture" end
local realm="test"
function GetCVar() return realm end
dofile("modules/bars/profiles.lua")
assert(watch.PLAYER_LOGIN and not SlashCmdList.DFUIACTIONPROFILES)
watch.OnEvent()
assert(not watch.PLAYER_LOGIN and SlashCmdList.DFUIACTIONPROFILES==DFUI.ActionProfiles.Command)
dofile("modules/bars/talentswitch.lua")
DFUI.tempDB={Bars={enabled=false}}
DFUI.ActionProfiles.WatchTalents()
assert(not watch.GOSSIP_SHOW and not watch.OnUpdate)
DFUI.tempDB.Bars.enabled=true
DFUI.ActionProfiles.WatchTalents()
DFUI.ActionProfiles.WatchTalents()
assert(watch.GOSSIP_SHOW)
local function emit(e)
    if watch[e] then event=e watch.OnEvent() end
end
local function tick(t)
    now=now+t
    if watch.visible then watch.OnUpdate() end
end
local function wait()
    tick(.01) tick(.09) tick(.1) tick(.1)
end
local function begin()
    emit("GOSSIP_SHOW")
end
local function finish()
    emit("GOSSIP_CLOSED") emit("GOSSIP_CLOSED") wait()
end
local function arms()
    ranks={36,15,0}
    book={"横扫攻击","致死打击","英勇打击"}
    action={[65]={s=book[1]},[73]={s=book[2]},[120]={s=book[3]},[2]={m="M"}}
end
local function tank()
    ranks={10,5,36}
    book={"盾牌猛击","破釜沉舟","英勇打击"}
    action[65]=nil action[73]=nil
    for i=1,18 do emit("SPELLS_CHANGED") end
    for i=1,9 do emit("LEARNED_SPELL_IN_TAB") end
    for i=1,3 do emit("ACTIONBAR_SLOT_CHANGED") end
end
local A=DFUI.ActionProfiles
DFUI_ActionLayouts={["fixture of test"]={old={spells={[4]={name="test"}}}}}
DFUI_TalentBars={links={[2]="old"},backup={macros={[1]="old"}}}
assert(A.Profiles().old.spells[4].name=="test")
assert(A.DB().links[2]=="old" and A.DB().backup.macros[1]=="old")
realm="another" assert(not next(A.Profiles())) realm="test"
local db=A.DB()
arms()
action[134]={} action[138]={} action[139]={} action[142]={} action[143]={}
assert(A.Save("武器"))
local original=A.Profiles()["武器"]
assert(original.spells[120] and not original.items[134])
assert(not A.Restore({items={[121]="bad"}},"broken") and writes==0)
action[96]={}
assert(not A.Save("武器") and A.Profiles()["武器"]==original)
action[96]=nil
tank() action[1]={s=book[1]} action[32]={i="药水"} action[120]=nil action[2]=nil
assert(A.Save("防护"))
assert(writes==0)
db.links={"武器","防护"}
local shown
function A.OnProfileLoaded(name) shown=name end
arms() begin() tank() finish() assert(writes==0)
assert(not shown and not db.lastLoaded)
db.enabled=true
arms() begin() tank() finish()
assert(shown=="防护" and db.lastLoaded=="防护")
assert(action[1].s=="盾牌猛击" and action[32].i=="药水" and not action[120] and not action[2])
assert(db.backup.spells[73].name=="致死打击" and not cursor and not watch.visible)
begin() ranks={36,15,0} book={"横扫攻击","致死打击","英勇打击"} action[1]=nil finish()
assert(shown=="武器" and db.lastLoaded=="武器")
assert(action[65].s==book[1] and action[73].s==book[2] and action[120].s==book[3] and action[2].m=="M")
local old = db.backup
assert(old.spells[1].name=="盾牌猛击")
assert(not A.Restore(old,"backup") and db.backup==old)
local copy=A.Capture()
action[65]=nil db.backup=copy
SlashCmdList.DFUIACTIONPROFILES("恢复备份")
assert(action[65].s=="横扫攻击" and not db.backup.spells[65])
assert(not A.Restore({spells={}},"empty",copy))
assert(not A.Restore({items={[148]="bad"}},"broken"))
local count=writes
begin() emit("PLAYER_LEAVING_WORLD") tank() finish() assert(writes==count)
arms()
begin() finish() tick(6) assert(writes==count and not watch.visible)
begin() combat=true emit("PLAYER_REGEN_DISABLED") tank() finish() combat=false assert(writes==count)
arms() begin() tank() cursor={i="drag"} finish() assert(cursor and writes==count) cursor=nil
arms() begin() tank() db.links[2]=nil finish() db.links[2]="防护" assert(writes==count)
assert(shown=="武器" and db.lastLoaded=="武器")
arms() begin() tank() book={"英勇打击"} finish() assert(writes==count)
book={"盾牌猛击","破釜沉舟","英勇打击"} emit("SPELLS_CHANGED") tick(.3) wait()
assert(action[1].s=="盾牌猛击" and not watch.visible)
count=writes
local keep=db.backup
arms() begin() tank() book={"英勇打击"} finish() tick(5.1)
assert(writes==count and not watch.visible and db.backup==keep)
arms() options[5]="启用第3天赋。 (10/5/36)" options[6]="gossip" begin() tank() finish() assert(writes==count)
options={"Activate 1st Specialization (36/15/0)","gossip","Activate 2nd Specialization (10/5/36)","gossip"}
shown=nil
arms() begin() tank() fail=32 finish() assert(not action[1] and action[2].m=="M" and not cursor and not shown)
arms() begin() tank() finish() assert(action[1].s==book[1])
local saved=A.Profiles()["防护"]
saved.spells[1].rank="等级 1"
action[1]=nil
assert(A.Load("防护") and action[1].s=="盾牌猛击" and saved.spells[1].rank=="等级 1")
book[4]="盾牌猛击"
assert(not A.Load("防护"))
book[4]=nil
saved.spells[1].rank="等级 4"
saved.items[48]="缺失物品" action[48]={m="M"}
assert(A.Load("防护") and action[48].m=="M")
saved.macros[3]="missing"
assert(not A.Load("防护"))
A.Remove("防护") assert(not db.links[2] and db.links[1]=="武器")
assert(not db.lastLoaded)
local list=A.Profiles()
list.none={items={[48]="已用完"}}
list.empty={spells={}}
arms()
keep=db.backup count=writes shown=nil
assert(not A.Load("none") and not A.Load("empty"))
assert(not A.Load("none",nil,true) and not A.Load("empty",keep,true))
assert(writes==count and db.backup==keep and not db.lastLoaded and not shown)
db.links[2]="none" begin() tank() finish()
assert(action[2].m=="M" and action[120].s==book[3] and writes==count and db.backup==keep)
assert(not db.lastLoaded and not shown)
arms()
assert(A.Load("武器") and writes==count and db.backup==keep)
A.Command("加载 empty")
assert(writes==count and db.lastLoaded=="武器")
A.Command("确认清空 empty")
assert(writes==count+4 and not next(action) and db.backup.spells[120])
A.Command("恢复备份")
assert(action[65] and action[120] and A.Empty(db.backup))
A.Command("恢复备份")
assert(action[65] and action[120])
A.Command("确认清空备份")
assert(not next(action) and db.backup.spells[120])
arms()
action[48]={i="已用完"}
assert(not A.Load("none") and action[65] and action[120])
list.partial={macros={[2]="M"},items={[48]="已用完"}}
assert(A.Load("partial") and action[2].m=="M" and action[48].i=="已用完" and not action[65])
keep=db.backup count=writes
action[48]=nil
assert(A.Load("partial") and db.backup==keep and writes==count)
assert(A.Restore(keep,"backup") and action[65] and action[120] and action[2])
print("PASS capture, replay 18/9/3/2, reverse, cancel, disabled, combat, drag, unbound, incomplete book, ambiguous, rollback, macros/items, slot 120, unlink")
