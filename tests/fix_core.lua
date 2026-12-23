-- 核心与基础库回归测试：欢迎页主题按钮、回调名解析、护盾校准存档、治疗预读目标、血量学习。
-- 用法（仓库根目录）：lua tests/fix_core.lua zhCN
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
CastSpellByName=noop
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

local function fire(src,ev,a1,a2,a3,a4)
    for _,f in ipairs(frames) do
        if f.source==src and f._scripts.OnEvent and f[ev] then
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

-- 欢迎页按钮只切换主题键，不改动其他设置。
case("welcome theme",function()
    local db=DFUI.tempDB
    db.Raid.width=100
    db.Assist.autoSell=not DFUI.defaults.Assist.autoSell[1]
    db.Chat.chatColor={.2,.3,.4}
    local before={}
    for mod,data in pairs(db) do
        before[mod]={}
        for key,value in pairs(data) do before[mod][key]=value end
    end
    local first=table.getn(frames)
    loading="core/first.lua"
    fire("core/first.lua","VARIABLES_LOADED")
    local clicks={}
    for i=first+1,table.getn(frames) do
        if frames[i]._scripts.OnClick then table.insert(clicks,frames[i]._scripts.OnClick) end
    end
    same(table.getn(clicks),4,"welcome buttons")

    -- 浅色按钮先于深色按钮创建；这里只记录回调，不驱动真实界面。
    local old,seen=DFUI.callbacks,nil
    DFUI.callbacks={}
    DFUI:NewCallbacks("Bars",{barsDarkMode=function(value) seen=value end})
    local theme={
        Bags="bagDarkMode",Bars="barsDarkMode",Cast="castDarkMode",Chat="chatDarkMode",
        Collector="collectDarkMode",Micro="microDarkMode",Mini="miniDarkMode",
        PVPIcon="pvpDark",Player="playerDarkMode",Target="targetDarkMode",Xprep="xprepDarkMode",
    }
    local function check(profile)
        db=DFUI.tempDB
        for mod,key in pairs(theme) do same(db[mod][key],profile[mod][key],mod.."."..key) end
        for _,key in ipairs({"mapDarkMode","alphaShadow"}) do same(db.Map[key],profile.Map[key],"Map."..key) end
        for mod,data in pairs(before) do
            for key,value in pairs(data) do
                if theme[mod]~=key and not (mod=="Map" and (key=="mapDarkMode" or key=="alphaShadow")) then
                    same(db[mod] and db[mod][key],value,mod.."."..key)
                end
            end
        end
        for mod,data in pairs(db) do
            for key in pairs(data) do
                if before[mod]==nil or before[mod][key]==nil then error("unexpected key "..mod.."."..key) end
            end
        end
        same(seen,profile.Bars.barsDarkMode,"theme callback")
    end
    local ok,err=pcall(function()
        clicks[4]() check(DFUI.profiles.darkMode)
        clicks[3]() check(DFUI.profiles.lightMode)
    end)
    DFUI.callbacks=old
    if not ok then error(err,0) end
end)

-- 键名带下划线时，回调仍应收到自己的设置值。
case("callback names",function()
    local old,seen=DFUI.callbacks,{}
    DFUI.callbacks={}
    local function record(key) return function(value) seen[key]=value end end
    local keys={"quality_border","quality_glow","glow_threshold"}
    local callbacks={}
    for _,key in ipairs(keys) do callbacks[key]=record(key) end
    DFUI:NewCallbacks("Loot",callbacks)
    DFUI:NewCallbacks("Chat",{chatDarkMode=record("plain")})
    DFUI.tempDB.Runtime={flag="runtime"}
    DFUI:NewCallbacks("Runtime",{flag=record("runtime")})
    seen={}
    local ok,err=pcall(DFUI.TriggerAllCallbacks,DFUI)
    DFUI.callbacks=old
    DFUI.tempDB.Runtime=nil
    if not ok then error(err,0) end
    for _,key in ipairs(keys) do
        assert(DFUI.tempDB.Loot[key]~=nil,"missing default Loot."..key)
        same(seen[key],DFUI.tempDB.Loot[key],"Loot."..key)
    end
    same(seen.plain,DFUI.tempDB.Chat.chatDarkMode,"plain key")
    same(seen.runtime,"runtime","undeclared module")
end)

-- 护盾校准值跨登录保留，只在装备确实变化时失效。
case("absorb calibration",function()
    local src,A,key="libs/libabsorb.lua",DFUI_Libs.libabsorb,"shield#942"
    local function gear()
        local s=""
        for i=1,18 do s=s..(links[i] or "") end
        return s
    end
    -- 每次登录都重新加载库文件，文件内局部变量随之清空，只有存档保留。
    local function login(saved)
        DFUI_ShieldDB={test={Me=saved}}
        for _,f in ipairs(frames) do if f.source==src then f._scripts={} end end
        loading=src
        dofile(src)
        A=DFUI_Libs.libabsorb
        fire(src,"PLAYER_ENTERING_WORLD")
        return saved
    end
    local function record(g) return {keyver=2,gear=g,learned={[key]={1180}}} end

    local saved=login(record(nil))
    same(A:GetLearned(key),1180,"old save")
    same(saved.gear,gear(),"gear recorded")
    login(saved)
    same(A:GetLearned(key),1180,"same gear after login")

    -- 登录时装备链接尚未加载：全空、部分为空都不比较也不覆盖存档。
    local full,all=gear(),links
    links={}
    login(saved)
    same(A:GetLearned(key),1180,"links not loaded")
    same(saved.gear,full,"stored gear kept")
    fire(src,"UNIT_INVENTORY_CHANGED","player")
    same(A:GetLearned(key),1180,"empty event while loading")
    same(saved.gear,full,"loading event keeps stored gear")
    links={}
    for i=1,9 do links[i]=all[i] end
    GetInventoryItemTexture=function(_,id) return all[id] and "icon" end
    login(saved)
    same(A:GetLearned(key),1180,"links partly loaded")
    same(saved.gear,full,"stored gear kept when partly loaded")
    links=all
    fire(src,"UNIT_INVENTORY_CHANGED","player")
    same(A:GetLearned(key),1180,"links loaded later")
    GetInventoryItemTexture=noop

    links={}
    fire(src,"UNIT_INVENTORY_CHANGED","party1")
    same(A:GetLearned(key),1180,"ignore other unit")
    fire(src,"UNIT_INVENTORY_CHANGED","player")
    same(A:GetLearned(key),nil,"last item removed")
    same(saved.gear,"","record empty gear")
    A:Learn(key,900)
    fire(src,"UNIT_INVENTORY_CHANGED","player")
    same(A:GetLearned(key),900,"no change while unequipped")
    links=all
    fire(src,"UNIT_INVENTORY_CHANGED","player")
    same(A:GetLearned(key),nil,"re-equipped after empty gear")
    A:Learn(key,1180)

    links[16]="item:99"
    fire(src,"UNIT_INVENTORY_CHANGED","player")
    same(A:GetLearned(key),nil,"gear changed in session")
    A:Learn(key,1300)
    links[16]="item:100"
    login(saved)
    same(A:GetLearned(key),nil,"gear changed between logins")
    A:Learn(key,1300)
    fire(src,"CHARACTER_POINTS_CHANGED")
    same(A:GetLearned(key),nil,"talents changed")
end)

-- 先施法、后点单位框体时，预读记在被点的单位上。
case("heal prediction target",function()
    local src,L="libs/libpredict.lua",DFUI_Libs.libpredict
    fire(src,"PLAYER_ENTERING_WORLD")
    DFUI_PredictDB.test.Me.heals[HEAL..RANK]={500}
    CastSpellByName(HEAL)
    targeting=true
    same(SpellTargetUnit("raid5"),"kept","return value")
    same(targeted,"raid5","argument")
    fire(src,"SPELLCAST_START",HEAL,2500)
    same(L:UnitGetIncomingHeals("raid5"),500,"clicked unit")
    same(L:UnitGetIncomingHeals("player"),0,"caster")
    same(sent[table.getn(sent)],"Heal/Tank/500/2500/","broadcast")
    fire(src,"SPELLCAST_STOP")

    -- 没有等待选目标的法术时，调用 SpellTargetUnit 不改变预读目标。
    CastSpellByName(HEAL)
    SpellTargetUnit("raid5")
    fire(src,"SPELLCAST_START",HEAL,2500)
    same(L:UnitGetIncomingHeals("raid5"),0,"no pending spell")
    same(L:UnitGetIncomingHeals("player"),500,"default target")
    fire(src,"SPELLCAST_STOP")
end)

-- 敌方玩家的宠物不进血量库，野生怪物照常学习。
case("pet health",function()
    local src="libs/libhealth.lua"
    local controlled,health
    UnitExists=function() return true end
    UnitCanAttack=function() return true end
    UnitIsDead=noop
    UnitIsFriend=noop
    UnitIsPlayer=noop
    UnitCreatureType=function() return zh and "野兽" or "Beast" end
    UnitClassification=function() return "normal" end
    UnitPlayerControlled=function() return controlled end
    UnitHealthMax=function() return 100 end
    UnitHealth=function() return health end
    UnitLevel=function() return 60 end
    DFUI_HealthDB=nil
    fire(src,"PLAYER_ENTERING_WORLD")
    local function fight(name,pet)
        units.target,controlled,health=name,pet,100
        fire(src,"PLAYER_TARGET_CHANGED")
        fire(src,"UNIT_COMBAT","target","WOUND","",500)
        health=50
        fire(src,"UNIT_HEALTH","target")
        fire(src,"PLAYER_TARGET_CHANGED")
    end
    fight("Pet",true)
    same(DFUI_HealthDB["Pet:60"],nil,"player pet")
    fight("Wolf",nil)
    same(DFUI_HealthDB["Wolf:60"] and DFUI_HealthDB["Wolf:60"][1],1000,"wild beast")
end)

if failed>0 then error(failed.." core case(s) failed",0) end
log("PASS: core fixes ("..locale.."): theme buttons, callback names, shield calibration, heal target, pet health")
