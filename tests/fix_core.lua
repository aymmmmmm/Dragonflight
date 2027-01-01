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

case("startup frame scripts and font lookups",function()
    local frame,reads=CreateFrame(),{}
    frame:SetScript("OnEvent",noop)
    frame:SetScript("OnUpdate",noop)
    function frame:GetScript(key)
        reads[key]=(reads[key] or 0)+1
        if key=="OnDoubleClick" then error("unsupported script") end
        return self._scripts[key]
    end
    DFUI.env.KillFrame(frame)
    assert(not next(frame._scripts) and reads.OnDoubleClick==1 and reads.OnUpdate==1 and reads.OnEvent==1)
    local get,calls=GetLocale,0
    GetLocale=function() calls=calls+1 return get() end
    local font=DFUI.tools.GUIFont()
    GetLocale=get
    assert(font and calls==1,"expected one live locale lookup per font")
end)

case("shared panel textures and independent font lists",function()
    local a,b=DFUI.tools.FontOptions(),DFUI.tools.FontOptions()
    a[2]="custom"
    assert(table.getn(b)==12 and b[2]=="Expressway" and b[6]=="Prototype")
    local function texture(name,path)
        return {GetObjectType=function() return "Texture" end, GetName=function() return name end,
            GetTexture=function() return path end,Hide=function(self) self.hidden=true end}
    end
    local parts={texture("Border"),texture("ItemIcon"),texture("CharacterPortrait"),texture("CheckButton"),
        texture("Highlight"),texture(nil,"StatusBar"),texture(nil,"Icons"),texture(nil,"Portrait")}
    DFUI.tools.HideBlizzardTextures({GetRegions=function() return unpack(parts) end})
    for i,f in ipairs(parts) do assert((f.hidden or false)==(i==1)) end
end)
case("shared talent parser keeps nested tooltip scans independent",function()
    local tabs,talents,info=GetNumTalentTabs,GetNumTalents,GetTalentInfo
    local scan=DFUI_Libs.libtipscan.GetScanner
    local rank,scans=0,0
    GetNumTalentTabs=function() return 1 end
    GetNumTalents=function() return 1 end
    GetTalentInfo=function() return "Sample",nil,nil,nil,rank end
    function DFUI_Libs.libtipscan:GetScanner(key)
        scans=scans+1
        return {SetTalent=noop,GetLine=function(_,line)
            if line~=2 then return end
            if key=="talent_fix" then
                assert(DFUI.GetTalentBonusPercent("Sample")==6)
                return "12% / 25%"
            end
            assert(key=="dfui_talent_pct")
            return "6%"
        end}
    end
    local none=DFUI.GetTalentBonusPercent("Sample")
    rank=1
    local pct=DFUI.GetTalentBonusPercent("Sample",2,"talent_fix")
    DFUI_Libs.libtipscan.GetScanner=scan
    GetNumTalentTabs,GetNumTalents,GetTalentInfo=tabs,talents,info
    assert(none==0 and pct==25 and scans==2)
end)

case("login commands respect earlier and later owners",function()
    local N=DFUI.Tweaks
    SLASH_PROBEOLD1="/ProbeOld"
    local owners=N:CommandConflicts({"/probeold","/probefree","/probebusy"})
    N:RegisterCommand({"/probeold","/probefree"},"PROBEA",noop,true,owners)
    N:RegisterCommand("/probefree","PROBEB",noop,true,owners)
    SLASH_PROBEC1="/other"
    N:RegisterCommand("/probebusy","PROBEC",noop,true,owners)
    assert(SLASH_PROBEA1=="/probefree" and not SLASH_PROBEA2 and SlashCmdList.PROBEA==noop)
    assert(not SlashCmdList.PROBEB and not SlashCmdList.PROBEC and SLASH_PROBEC1=="/other")
    SLASH_PROBELATE1="/ProbeBusy"
    N:RegisterCommand("/probebusy","PROBED",noop,true)
    assert(not SLASH_PROBED1 and N.commandOwners["/probebusy"]=="SLASH_PROBELATE1")
    SLASH_PROBEOLD1,SLASH_PROBEA1,SLASH_PROBEC1,SLASH_PROBELATE1,SlashCmdList.PROBEA=nil,nil,nil,nil,nil
end)

case("command hook can take the next alias",function()
    local N,commands=DFUI.Tweaks,SlashCmdList
    SlashCmdList=setmetatable({},{__newindex=function(t,k,v)
        rawset(t,k,v)
        if k=="PROBEFIRST" then SLASH_HOOK1="/probesecond" end
    end})
    local owners=N:CommandConflicts({"/probefirst","/probesecond"})
    N:RegisterCommand("/probefirst","PROBEFIRST",noop,true,owners)
    N:RegisterCommand("/probesecond","PROBESECOND",noop,true,owners)
    assert(SlashCmdList.PROBEFIRST==noop and not SlashCmdList.PROBESECOND and not SLASH_PROBESECOND1)
    SlashCmdList,SLASH_PROBEFIRST1,SLASH_HOOK1=commands,nil,nil
end)

-- A theme is now a preview. No live callbacks, writes or action changes.
case("welcome theme",function()
    local K=DFUI.Presets
    local db=DFUI.tempDB
    db.Raid.width=100
    db.Assist.autoSell=true
    db.Chat.chatColor={.2,.3,.4}
    local original=DFUI:ProfileSnapshot()
    local theme={Bags="bagDarkMode",Bars="barsDarkMode",Cast="castDarkMode",Chat="chatDarkMode",
        Collector="collectDarkMode",Micro="microDarkMode",Mini="miniDarkMode",PVPIcon="pvpDark",
        Player="playerDarkMode",Target="targetDarkMode",Xprep="xprepDarkMode"}
    local o=K:Options(false)
    o.skip={class=true,role=true,scene=true}
    for _,group in ipairs(K.scopes) do o.scopes[group]=group~="meter" end
    local old,seen=DFUI.callbacks,0
    DFUI.callbacks={Bars_barsDarkMode_changed={function() seen=seen+1 end}}
    for _,key in ipairs({"dark","light"}) do
        o.theme=key
        local plan=assert(K:Preview(o))
        local profile=DFUI.profiles[key.."Mode"]
        local result=plan.after.profile
        for m,k in pairs(theme) do same(result[m][k],profile[m][k],m.."."..k) end
        for _,k in ipairs({"mapDarkMode","alphaShadow"}) do same(result.Map[k],profile.Map[k],k) end
        for _,row in ipairs(plan.rows) do
            assert(theme[row.m]==row.k or row.m=="Map" and (row.k=="mapDarkMode" or row.k=="alphaShadow") or row.m=="Plan",row.m.."."..row.k)
        end
        assert(result.Assist.autoSell and result.Raid.width==100 and result.Chat.chatColor[2]==.3)
        assert(DFUI.gui.Workspace.SameSnapshot(original,DFUI:ProfileSnapshot()))
    end
    DFUI.callbacks=old
    same(seen,0,"theme callbacks during preview")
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
        A:Start()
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
    saved=record(gear())
    saved.learned.bad="invalid"
    saved.learned.empty={-20}
    login(saved)
    same(A:GetLearned("bad"),nil,"invalid calibration")
    same(A:GetLearned("empty"),nil,"negative calibration")
    same(A:GetLearned(key),1180,"unrelated valid calibration")
    fire(src,"CHARACTER_POINTS_CHANGED")
    login("broken")
    A:Learn(key,900)
    same(A:GetLearned(key),900,"calibration recovers")
    DFUI_ShieldDB=false
    fire(src,"PLAYER_ENTERING_WORLD")
    same(A:GetLearned(key),nil,"invalid root")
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
    DFUI.libhealth:Start("Target")
    for _,key in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_COMBAT"}) do
        assert(rawget(DFUI_LibHealthFrame,key),"missing health listener "..key)
    end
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
    DFUI_HealthDB._ver="broken"
    DFUI_HealthDB["Broken:60"]="invalid"
    DFUI_HealthDB._plates={version=1,["Broken:60"]={variant={drop="bad"}}}
    units.target,health="Broken",100
    fire(src,"PLAYER_ENTERING_WORLD")
    local L=DFUI.libhealth
    local cur,max,known=L:GetUnitHealth("target")
    assert(cur==100 and max==100 and not known)
    same(L:PlateMaximum(nil,"Broken",60,{estimateHP=true}),nil,"invalid plate record")
    fight("Broken",nil)
    same(DFUI_HealthDB["Broken:60"][1],1000,"relearn broken estimate")
    same(DFUI_HealthDB["Wolf:60"][1],1000,"keep other estimate")
end)

-- UnitHealth can switch between percent and absolute units during a
-- pull. A recycled target token can also change before its change event.
-- Do not combine those samples in either estimator.
for _,mode in ipairs({"absolute","small","guid","name","level","controlled","unknown","stable",
        "rename","levelUp","maxOnly","missing","badHit","provider"}) do
    case("health samples "..mode,function()
        local src="libs/libhealth.lua"
        local hp,max,level,id,controlled=100,100,60,"0x1234"
        if mode=="name" or mode=="level" or mode=="stable" then id=nil end
        UnitExists=function() return true,id end
        UnitGUID=nil
        if mode=="provider" then
            id=nil
            UnitGUID=function() error("optional provider unavailable") end
        end
        UnitCanAttack=function() return true end
        UnitIsDead,UnitIsFriend,UnitIsPlayer=noop,noop,noop
        UnitPlayerControlled=function() return controlled end
        UnitHealth=function() return hp end
        UnitHealthMax=function() return max end
        UnitLevel=function() return level end
        units.target="Hound"
        DFUI_HealthDB=nil
        local plates=DFUI_Libs.libnameplate
        plates.loadedMode="full"
        DFUI.Plates.active={config={enabled=true,renderMode="full",estimateHP=true}}
        fire(src,"PLAYER_ENTERING_WORLD")
        local function hit(dmg,current)
            fire(src,"UNIT_COMBAT","target","WOUND","",dmg)
            hp=current
            fire(src,"UNIT_HEALTH","target")
        end
        hit(200,80)
        if mode=="absolute" then
            hp,max=800,1000
            fire(src,"UNIT_HEALTH","target")
        elseif mode=="small" then max=90
        elseif mode=="guid" then id="0x5678"
        elseif mode=="name" or mode=="rename" then units.target="Bear"
        elseif mode=="level" or mode=="levelUp" then level=61
        elseif mode=="controlled" then controlled=true
        elseif mode=="maxOnly" then
            max=1000
            fire(src,"UNIT_MAXHEALTH","target")
            max=100
            fire(src,"UNIT_MAXHEALTH","target")
        elseif mode=="missing" then
            hp=nil
            fire(src,"UNIT_HEALTH","target")
        elseif mode=="badHit" then
            fire(src,"UNIT_COMBAT","target","WOUND","","bad")
        elseif mode=="unknown" then max=0 end
        local stable=mode=="stable" or mode=="badHit" or mode=="provider"
        hit(stable and 300 or 900,mode=="absolute" and 730 or 50)
        hp,max,id,units.target=100,100,nil,nil
        fire(src,"PLAYER_TARGET_CHANGED")
        local db=DFUI_HealthDB
        same(db["Hound:60"] and db["Hound:60"][1],1000,"valid damage prefix")
        same(db["Hound:60"][2],stable and 50 or 20,"accepted percent")
        local bucket=db._plates["Hound:60"]
        local _,row=next(bucket)
        same(row.maximum,1000,"plate maximum")
        same(row.drop,stable and 30 or 20,"plate drop")
    end)
end

if failed>0 then error(failed.." core case(s) failed",0) end
log("PASS: core fixes ("..locale.."): theme previews, callback names, shield calibration, heal target, pet health")
log("PASS: 14 health sample transitions, confirmed damage, estimator and plate maximum")
