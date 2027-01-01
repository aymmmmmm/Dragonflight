-- Replay real widget callbacks from both TOCs, never load a live saved file.
local log=print
DFUI_TEST_TOC=arg[2]
arg[2],arg[3]="1.0","all"
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local K=DFUI.Presets
local H=K.Hints
PlayerFrame=CreateFrame("Frame",nil,UIParent)
DFUI.profileCharacter="player"
DFUI_CUR_PROFILE.player="Default"
local current={}
DFUI_CUR_PROFILE.__presets={Default={selection=current}}
local c,now,dead,target,friendly,power,ammo,slot,book,enchants
local positive,negative,names,inventory,reads
local function denied() error("action in read-only preview") end
SetBinding,PickupAction,PlaceAction,EditMacro,SetCVar,CastSpellByName,AttackTarget=denied,denied,denied,denied,denied,denied,denied
function UnitClass() return c,c end
function UnitExists(u) return u~="target" or target end
function UnitIsDeadOrGhost(u) return dead[u] end
function UnitCanAttack() return not friendly end
function UnitCanAssist() return friendly end
function UnitHealth(u) if u=="pet" then return 43 end return target end
function UnitHealthMax() return 100 end
function UnitPowerType() return power end
function UnitMana() return 62 end
function GetComboPoints(u) assert(u=="target") return 3 end
function GetNumShapeshiftForms() return 2 end
function GetShapeshiftFormInfo(n) return "icon","stance"..n,n==2 end
function GetTime() return now end
function GetNumSpellTabs() return 1 end
function GetSpellTabInfo() return "tab","icon",1,2 end
function GetSpellTexture(n) if book then return "Interface\\Icons\\"..book end end
function GetSpellCooldown(n) assert(n==3) return 99,6,1 end
function GetInventorySlotInfo(name) assert(name=="AmmoSlot") return 0 end
function GetInventoryItemCount(u,i) assert(u=="player" and i==0) return ammo end
function GetWeaponEnchantInfo() return enchants,0,0,enchants end
function GetContainerNumSlots(bag) return bag==0 and 2 or 0 end
function GetContainerItemInfo(bag,i) return "item",i end
function GetContainerItemLink(bag,i) if i==1 then return "item:9999" end return slot end
function UnitBuff(u,i) return positive[u] and positive[u][i] end
function UnitDebuff(u,i) return negative[i] end
local tip={}
function tip:ClearLines() self.lines={} end
function tip:SetUnitBuff(u,i) self.lines={names[i]} end
function tip:SetUnitDebuff(u,i) self.lines={names[10+i]} end
function tip:SetInventoryItem(u,i) self.lines=inventory[i] end
function tip:NumLines() return table.getn(self.lines) end
function tip:GetLine(i) reads=reads+1 return self.lines[i] end
function DFUI_Libs.libtipscan:GetScanner() return tip end
local function send(e,u)
    event,arg1=e,u
    fire(H.frame,"OnEvent")
end
local function eq(i,expected)
    assert(H.values[i]==expected,c.." #"..i.." got "..tostring(H.values[i]).." expected "..tostring(expected))
    assert(H.cells[i]:GetText()~="")
end
local icons={WARRIOR="INV_Sword_48",PALADIN="Spell_Holy_RighteousFury",SHAMAN="Spell_Nature_EarthShock",MAGE="Spell_Frost_IceShock"}
local function start(class)
    c=class
    now,dead,target,friendly,power,ammo,slot,book,enchants=100,{},20,false,3,27,"item:6265:0",icons[c],true
    positive,negative,names,reads={player={},target={}},{},{},0
    inventory={[16]={"Main",K.L("毒药").." IV"},[17]={"Off","Oil"}}
    H.frame,H.repeatShot,H.slot=nil,nil,nil
    current.classHints=nil H:Start() assert(not H.frame)
    current.classHints=false H:Start() assert(not H.frame)
    current.classHints=c=="MAGE" and "ROGUE" or "MAGE" H:Start() assert(not H.frame)
    current.classHints=c H:Start() assert(H.frame and H.frame:IsShown())
    local f=H.frame
    H:Start() assert(f==H.frame and f:GetWidth()==74*table.getn(H.keys[c])+6)
    send("PLAYER_DEAD") assert(not f:IsShown() and not f:GetScript("OnUpdate"))
    send("PLAYER_ALIVE") assert(f:IsShown())
    send("PLAYER_LEAVING_WORLD") assert(not f:IsShown())
    send("PLAYER_ENTERING_WORLD") assert(f:IsShown())
end
local function clock(i)
    eq(i,"5"..K.L("秒"))
    assert(H.frame:GetScript("OnUpdate"))
    now,arg1=105,.2 fire(H.frame,"OnUpdate")
    eq(i,"0"..K.L("秒")) assert(not H.frame:GetScript("OnUpdate"))
    book=nil send("SPELLS_CHANGED") eq(i,nil)
end
start("WARRIOR")
eq(1,62) eq(2,"stance2") eq(3,"≤20%")
target=21 send("UNIT_HEALTH","target") eq(3,nil)
target=12 send("UNIT_HEALTH","target") eq(3,"≤20%")
dead.target=true send("UNIT_FLAGS","target") eq(3,nil)
dead.target=false send("UNIT_HEALTH","target") eq(3,"≤20%")
book=nil send("SPELLS_CHANGED") eq(3,nil)
start("PALADIN")
positive.player={"a","b"} negative={"c"}
names={[1]=K.L("祝福"),[2]=K.L("圣印"),[11]=K.L("审判")}
do
    local old,reads=UnitBuff,0
    UnitBuff=function(u,i) reads=reads+1 return old(u,i) end
    send("PLAYER_AURAS_CHANGED")
    UnitBuff=old
    assert(reads==3,"paladin buff reads: "..reads)
end
send("UNIT_AURA","target") eq(1,1) eq(2,1) eq(4,1)
names[2]=nil send("UNIT_AURA","player") eq(2,nil)
clock(3)
start("HUNTER")
eq(1,"43%") eq(2,27) eq(3,nil)
negative={"Ability_Hunter_SniperShot"} send("UNIT_AURA","target") eq(4,1)
send("START_AUTOREPEAT_SPELL") eq(3,true) send("STOP_AUTOREPEAT_SPELL") eq(3,false)
ammo=0 send("BAG_UPDATE") eq(2,0)
ammo=nil send("UNIT_INVENTORY_CHANGED","player") eq(2,nil)
dead.pet=true send("UNIT_HEALTH","pet") eq(1,nil)
target=nil send("PLAYER_TARGET_CHANGED") eq(4,nil)
start("ROGUE")
eq(1,62) eq(2,3) eq(3,1)
negative={"Ability_Rogue_KidneyShot","Ability_Gouge"}
names[12]="Rend" send("UNIT_AURA","target") eq(4,1)
names[12]=DFUI_Libs.plateData.dyndebuffs.Gouge send("UNIT_AURA","target") eq(4,2)
inventory[17]={} send("UNIT_INVENTORY_CHANGED","player") eq(3,nil)
enchants=false send("PLAYER_AURAS_CHANGED") eq(3,0)
target=nil send("PLAYER_TARGET_CHANGED") eq(2,nil) eq(4,nil)
start("PRIEST")
positive.target={DFUI_Libs.raidBuffs.PRIEST[1],"Spell_Holy_PowerWordShield","Spell_Holy_Renew"}
friendly=true send("UNIT_FACTION","target") eq(1,1) eq(2,1) eq(3,1)
do
    local buff,reads=UnitBuff,0
    UnitBuff=function(u,i) reads=reads+1 return buff(u,i) end
    send("UNIT_AURA","target")
    UnitBuff=buff
    eq(1,1) eq(2,1) eq(3,1)
    assert(reads==4,"priest buff reads: "..reads)
end
dead.target=true send("UNIT_HEALTH","target") eq(2,0)
start("SHAMAN")
local _,totem=next(DFUI_Libs.plateData.totems)
positive.player={totem} send("PLAYER_AURAS_CHANGED") eq(1,1) eq(2,2)
clock(3)
start("MAGE")
positive.player={DFUI_Libs.raidBuffs.MAGE[1]}
negative={"Spell_Nature_Polymorph"}
send("PLAYER_AURAS_CHANGED") send("PLAYER_TARGET_CHANGED") eq(1,62) eq(2,1) eq(3,1)
clock(4)
start("WARLOCK")
eq(1,"43%") eq(2,2)
negative={"Spell_Shadow_AbominationExplosion","Spell_Shadow_CurseOfSargeras"}
names[11]="other" names[12]=K.L("诅咒")
send("PLAYER_TARGET_CHANGED") eq(3,2) eq(4,1)
local n=reads send("UNIT_HEALTH","target") assert(n==reads)
slot=nil send("BAG_UPDATE") eq(2,nil)
friendly=true send("UNIT_FACTION","target") eq(3,nil) eq(4,nil)
start("DRUID")
eq(1,"stance2") eq(2,62) eq(3,3)
power=0 send("UNIT_DISPLAYPOWER","player") eq(2,nil)
positive.player={"Spell_Nature_Rejuvenation","Spell_Nature_ResistNature"}
send("PLAYER_AURAS_CHANGED") eq(4,2)
target=nil send("PLAYER_TARGET_CHANGED") eq(3,nil)
log("PASS class events",GetLocale(),DFUI_TEST_TOC,table.getn(K.classes))
