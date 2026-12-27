-- 基础库回归测试：治疗量日志解析与存档版本、暴击治疗、读条期间的法术等级、宠物法术书缓存、受控单位血量。
-- 用法（仓库根目录）：lua tests/fix2_libs.lua zhCN
-- 插件会替换 print，先保留原函数用于输出结果。
local log=print
function noop() end
local frames={}
local loading
function CreateFrame(_,name)
    local f={_scripts={},_name=name,source=loading}
    table.insert(frames,f)
    function f:RegisterEvent(k) self[k]=true end
    function f:SetScript(k,v) self._scripts[k]=v end
    function f:GetScript(k) return self._scripts[k] end
    function f:GetName() return self._name end
    function f:CreateTexture() return CreateFrame() end
    function f:CreateFontString() return CreateFrame() end
    if name then _G[name]=f end
    return setmetatable(f,{__index=function(t,k)
        if string.find(k,"^[A-Z]") and k~="Arrow" and k~="PWBtoggleButton" and k~="PWB_Panel" then return noop end
    end})
end
UIParent=CreateFrame()
GameFontNormal={GetFont=function() return "Fonts/FRIZQT__.TTF",12,"" end}
WorldFrame=CreateFrame()
DEFAULT_CHAT_FRAME=CreateFrame()
local locale=(arg and arg[1]) or "zhCN"
GetLocale=function() return locale end
UnitName=function(unit) return unit end
UnitClass=function() return "法师","MAGE" end
UnitFactionGroup=function() return "Alliance" end
UnitRace=function() return "人类","Human" end
GetTime=function() return 10 end
IsAddOnLoaded=noop
GetAddOnMetadata=function() return "test" end
getglobal=function(s) return _G[s] end
setglobal=function(s,v) _G[s]=v end
tinsert=table.insert
tremove=table.remove
getn=table.getn
format=string.format
strfind=string.find
strlower=string.lower
floor=math.floor
mod=math.mod
SlashCmdList={}
RAID_CLASS_COLORS={MAGE={r=1,g=1,b=1}}
StaticPopupDialogs={}
seterrorhandler=noop
geterrorhandler=function() return noop end
GetBuildInfo=function() return "1.12.1","5875" end
GetRealmName=function() return "test" end
GetCVar=function() return "1" end
UnitLevel=function() return 60 end
UnitExists=noop
UISpecialFrames={}
date=os.date
ReloadUI=noop
UIFrameFadeOut=noop
do
    local make=CreateFrame
    CreateFrame=function(a,b,c,d)
        local f=make(a,b,c,d)
        f.GetWidth=function() return 100 end
        f.GetHeight=function() return 100 end
        f.GetStringWidth=function() return 10 end
        f.GetFrameLevel=function() return 1 end
        f.NumLines=function() return 0 end
        return f
    end
end

local zh=locale=="zhCN"
local units={player="Me",raid5="Tank"}
UnitName=function(u) return units[u] end
local links={}
for i=1,18 do links[i]="item:"..i end
GetInventoryItemLink=function(_,id) return links[id] end
GetInventoryItemTexture=noop
UnitCanAssist=noop
UnitIsDeadOrGhost=noop
GetNumRaidMembers=function() return 10 end
GetNumPartyMembers=function() return 4 end
GetRealZoneText=function() return "test" end
GetNumSpellTabs=function() return 1 end
GetSpellTabInfo=function() return "tab",nil,0,1 end
BOOKTYPE_SPELL="spell"
local HEAL=zh and "治疗术" or "Heal"
local RANK=zh and "等级 1" or "Rank 1"
GetSpellName=function(i) if i==1 then return HEAL,RANK end end
GetSpellTexture=function() return "icon" end
local onCast=noop
CastSpellByName=function() onCast() end
CastSpell=noop
UseAction=noop
local targeting,targeted=false,nil
SpellIsTargeting=function() return targeting end
SpellTargetUnit=function(unit) targeted=unit targeting=false return "kept" end
local sent={}
SendAddonMessage=function(_,msg) table.insert(sent,msg) end

for line in io.lines("Dragonflight.toc") do
    if string.find(line,"%.lua$") and not string.find(line,"^#") then
        loading=string.gsub(line,"\\","/")
        dofile(loading)
    end
end
event,arg1="ADDON_LOADED","Dragonflight"
DFUI:GetScript("OnEvent")()

-- 只发给注册过该事件的框体；框体的元表对大写键名总是返回函数，所以用 rawget 判断。
local function fire(src,ev,a1,a2,a3,a4)
    for _,f in ipairs(frames) do
        if f.source==src and f._scripts.OnEvent and rawget(f,ev) then
            this,event,arg1,arg2,arg3,arg4=f,ev,a1,a2,a3,a4
            f._scripts.OnEvent()
        end
    end
end

-- 逐条运行并汇总，某一条失败时其余各条仍会执行。
local failed=0
local function case(name,func)
    local ok,err=pcall(func)
    if not ok then failed=failed+1 log("FAIL: "..name..": "..tostring(err)) end
end
local function same(got,want,label)
    if got~=want then error(label..": expected "..tostring(want)..", got "..tostring(got),2) end
end

local P,S="libs/libpredict.lua","libs/libspell.lua"
local L=DFUI_Libs.libpredict
local R4=zh and "等级 4" or "Rank 4"
local LOW,HIGH=HEAL..RANK,HEAL..R4
local books={
    spell={{HEAL,RANK},{HEAL,R4},{"Smite",RANK}},
    pet={{"Claw",RANK},{"Bite",RANK},{"Growl",RANK}},
}
GetSpellTabInfo=function() return "tab",nil,0,3 end
GetSpellName=function(id,book)
    local row=books[book or "spell"][id]
    if row then return row[1],row[2] end
end
fire(S,"SPELLS_CHANGED")

-- 中文暴击文本是构造的，只用来检查“普通格式也能匹配暴击文本”的情况。
if zh then
    HEALEDSELFOTHER="你的%s治疗了%s%d点生命值。"
    HEALEDSELFSELF="你的%s为你恢复了%d点生命值。"
    HEALEDCRITSELFOTHER="你的%s暴击治疗了%s%d点生命值。"
    HEALEDCRITSELFSELF="你的%s暴击为你恢复了%d点生命值。"
else
    HEALEDSELFOTHER="Your %s heals %s for %d."
    HEALEDSELFSELF="Your %s heals you for %d."
    HEALEDCRITSELFOTHER="Your %s critically heals %s for %d."
    HEALEDCRITSELFSELF="Your %s critically heals you for %d."
end
local function heals() return DFUI_PredictDB.test.Me.heals end
local function amount(key) return heals()[key] and heals()[key][1] end
local function reset() for key in pairs(heals()) do heals()[key]=nil end end
local function cast(rank) CastSpellByName(HEAL.."("..rank..")") end
local function healed(value,fmt)
    fire(P,"CHAT_MSG_SPELL_SELF_BUFF",string.format(fmt or HEALEDSELFOTHER,HEAL,"Tank",value))
end
local function healedSelf(value,fmt)
    fire(P,"CHAT_MSG_SPELL_SELF_BUFF",string.format(fmt or HEALEDSELFSELF,HEAL,value))
end
fire(P,"PLAYER_ENTERING_WORLD")

-- 学到的治疗量是日志里的完整数字，下一次施法按它预读并广播。
case("heal amount",function()
    reset()
    cast(R4)
    healed(1234)
    same(amount(HIGH),1234,"learned from other")
    cast(R4)
    fire(P,"SPELLCAST_START",HEAL,2500)
    same(L:UnitGetIncomingHeals("player"),1234,"prediction")
    same(sent[table.getn(sent)],"Heal/Me/1234/2500/","broadcast")
    fire(P,"SPELLCAST_STOP")
    reset()
    healedSelf(987)
    same(amount(HIGH),987,"learned from self")
end)

-- 目标名写在法术名之前的格式按参数编号取值。
case("positional format",function()
    local old=HEALEDSELFOTHER
    HEALEDSELFOTHER="%2$s(+) <- %1$s: %3$d."
    reset()
    cast(R4)
    fire(P,"CHAT_MSG_SPELL_SELF_BUFF","Tank(+) <- "..HEAL..": 1234.")
    HEALEDSELFOTHER=old
    same(amount(HIGH),1234,"learned")
end)

-- 旧存档里的治疗量清空一次，其他角色和其他字段不动；新存档跨登录保留。
case("saved amounts",function()
    local me,other={heals={[HIGH]={4}},note="keep"},{heals={[HIGH]={4}}}
    DFUI_PredictDB={test={Me=me,Other=other},realm2={Me=other}}
    fire(P,"PLAYER_ENTERING_WORLD")
    same(amount(HIGH),nil,"old amount")
    same(DFUI_PredictDB.test.Me.note,"keep","other field")
    same(DFUI_PredictDB.test.Other.heals[HIGH][1],4,"other character")
    cast(R4)
    healed(1234)
    fire(P,"PLAYER_ENTERING_WORLD")
    same(amount(HIGH),1234,"new amount after login")
end)

-- 暴击按三分之二折算成普通治疗量，之后的普通治疗覆盖折算值，已有普通值时暴击不改写。
case("critical heal",function()
    reset()
    cast(R4)
    healed(1500,HEALEDCRITSELFOTHER)
    same(amount(HIGH),1000,"critical on other")
    healed(1050)
    same(amount(HIGH),1050,"normal replaces estimate")
    healed(1800,HEALEDCRITSELFOTHER)
    same(amount(HIGH),1050,"critical keeps normal")
    reset()
    healedSelf(1200,HEALEDCRITSELFSELF)
    same(amount(HIGH),800,"critical on self")
end)

-- 读条 4 级时再按 1 级被客户端拒绝，治疗量仍记在 4 级名下。
case("rank during cast",function()
    local function run(rejected,logFirst)
        reset()
        heals()[LOW],heals()[HIGH]={300},{1200}
        cast(R4)
        fire(P,"SPELLCAST_START",HEAL,2500)
        same(L:UnitGetIncomingHeals("player"),1200,"prediction")
        local before=table.getn(sent)
        rejected()
        same(L:UnitGetIncomingHeals("player"),1200,"prediction after rejected input")
        same(table.getn(sent),before,"no premature Healstop")
        if logFirst then healedSelf(1300) end
        fire(P,"SPELLCAST_STOP")
        if not logFirst then healedSelf(1300) end
        same(amount(LOW),300,"rank 1")
        same(amount(HIGH),1300,"rank 4")
    end
    run(function() cast(RANK) end)
    run(function() cast(RANK) end,true)
    run(function() CastSpell(1,"spell") end)
    run(function() CastSpellByName("Smite") end)
    -- 客户端拒绝调用时如果同步触发失败事件，当前读条的记录仍然保留。
    run(function()
        onCast=function() fire(P,"SPELLCAST_FAILED") end
        cast(RANK)
        onCast=noop
    end)
    -- 读完 4 级立刻按 1 级，4 级的日志此后才到。
    reset()
    heals()[LOW],heals()[HIGH]={300},{1200}
    cast(R4)
    fire(P,"SPELLCAST_START",HEAL,2500)
    fire(P,"SPELLCAST_STOP")
    cast(RANK)
    healedSelf(1300)
    same(amount(LOW),300,"late log rank 1")
    same(amount(HIGH),1300,"late log rank 4")
    fire(P,"SPELLCAST_START",HEAL,1500)
    fire(P,"SPELLCAST_STOP")
    healedSelf(350)
    same(amount(LOW),350,"next cast")
end)

-- 上一次读条的记录不影响随后的瞬发治疗（例如自然迅捷），无论上一次读条完成、被打断还是失败。
case("instant after cast",function()
    for _,ending in ipairs({"SPELLCAST_STOP","SPELLCAST_INTERRUPTED","SPELLCAST_FAILED"}) do
        reset()
        heals()[LOW],heals()[HIGH]={300},{1200}
        cast(RANK)
        fire(P,"SPELLCAST_START",HEAL,1500)
        fire(P,ending)
        cast(R4)
        fire(P,"SPELLCAST_STOP")
        healedSelf(1300)
        same(amount(LOW),300,ending.." rank 1")
        same(amount(HIGH),1300,ending.." rank 4")
    end
end)

-- 查过玩家法术书的同一格之后，宠物法术书仍返回宠物的法术。
case("pet spell book",function()
    local lib=DFUI_Libs.libspell
    fire(S,"SPELLS_CHANGED")
    same(lib:GetSpellInfo(3,"spell"),"Smite","player slot")
    same(lib:GetSpellInfo(3,"pet"),"Growl","pet slot")
    same(lib:GetSpellInfo(3,"spell"),"Smite","player slot again")
    same(lib:GetSpellInfo(3),"Smite","default book")
end)

-- 敌方玩家的宠物与学过的野怪同名同级时显示百分比，野怪仍显示估算血量。
case("controlled unit health",function()
    local controlled
    UnitExists=function(u) return u=="target" end
    UnitCanAttack=noop
    UnitIsUnit=noop
    UnitHealth=function() return 50 end
    UnitHealthMax=function() return 100 end
    UnitPlayerControlled=function() return controlled end
    DFUI_HealthDB=nil
    fire("libs/libhealth.lua","PLAYER_ENTERING_WORLD")
    DFUI_HealthDB["Wolf:60"]={3000,200,3}
    units.target="Wolf"
    local read=DFUI:GetEnv().GetUnitRealHealth
    local function check(cur,max,status,label)
        local a,b,c=read("target")
        same(a,cur,label.." current") same(b,max,label.." maximum") same(c,status,label.." status")
    end
    check(1500,3000,"real","wild beast")
    controlled=true
    check(50,100,"percent","player pet")
end)

if failed>0 then error(failed.." library case(s) failed",0) end
log("PASS: library fixes ("..locale.."): heal amounts, saved version, critical heals, cast rank, pet book, controlled units")
