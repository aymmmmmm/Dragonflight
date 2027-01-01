-- 在插件根目录用 Lua 5.0.3 运行：lua tests/fix_unit.lua [zhCN|enUS]
-- 覆盖光环快照与计时、目标资源条颜色、进入世界时的护盾校准。
local log=print
local file=assert(io.open("tests/ui_layout.lua"))
local source=file:read("*a") file:close()
local cut=assert(string.find(source,"-- 07:",1,true))
local run=assert(loadstring(string.sub(source,1,cut-1).."\nreturn run"))()

local now=1000
GetTime=function() return now end

local created={}
local create=CreateFrame
function CreateFrame(kind,name,parent,template)
    local f=create(kind,name,parent,template)
    table.insert(created,f)
    function f:SetTexture(path) self.texture=path end
    function f:GetTexture() return self.texture end
    return f
end

local function send(f,ev,a)
    -- 只派发已注册的事件，与客户端一致
    if not rawget(f,ev) then return end
    this,event,arg1,arg2=f,ev,a,nil
    f:GetScript("OnEvent")()
end
local function tick(f,elapsed)
    this,arg1=f,elapsed
    f:GetScript("OnUpdate")()
end
local function find(...)
    for _,f in ipairs(created) do
        local all=f:GetScript("OnEvent")
        for i=1,table.getn(arg) do if not rawget(f,arg[i]) then all=nil end end
        if all then return f end
    end
    error("event frame not found: "..arg[1])
end
-- 模块状态都是文件内局部变量，按名称从函数的 upvalue 读取
local function upvalue(fn,want)
    local i=1
    while true do
        local name,value=debug.getupvalue(fn,i)
        if not name then return nil end
        if name==want then return value end
        i=i+1
    end
end

local passed,failed=0,{}
local function check(label,fn)
    local ok,err=pcall(fn)
    if ok then passed=passed+1 else table.insert(failed,label..": "..tostring(err)) end
end

-- 单位与光环
local guid={player="P"}
local auras={}          -- [guid] = { 法术编号, ... }
local spells={}
for i=1,16 do spells[i]={"Power Word: Fortitude","Icons\\Buff"..i} end
spells[50]={"Shield Block","Icons\\Block"}
UnitExists=function(u) if guid[u] then return 1,guid[u] end end
UnitIsUnit=function(a,b) return guid[a]~=nil and guid[a]==guid[b] end
SpellInfo=function(id) return spells[id][1],"",spells[id][2] end
GetSpellRecField=function(id,field) if field=="spellIconID" then return id end end
GetSpellIconTexture=function(id) return spells[id][2] end
GetUnitField=function(g) return auras[g] or {} end
UnitBuff=function(u,i)
    local id=guid[u] and auras[guid[u]] and auras[guid[u]][i]
    return id and spells[id][2]
end
UnitDebuff=function() end
GetPlayerBuff=function() return -1 end
GetPlayerBuffTexture=function() end
GetPlayerBuffTimeLeft=function() return 0 end

-- 图标到法术编号的映射已经提供持续时间，隐藏提示框不返回文字
DFUI_Libs.libtipscan.GetScanner=function()
    return {SetUnitBuff=function() end,SetPlayerBuff=function() end,GetLine=function() end}
end

local nativeRefresh=0
RefreshBuffs=function() nativeRefresh=nativeRefresh+1 end
PetFrame=PetFrame or CreateFrame("Frame","PetFrame")
DFUI.tempDB.Auras.targetBuffs=true
DFUI.tempDB.Auras.targetShowBuffTimer=true
created={}
run("Auras")
local events=DFUI_Libs.libdebuff
local target=assert(upvalue(events.onAuraUpdate,"unitData")).target
-- Layout's child regions bypass the CreateFrame override above. Record their
-- textures too so a shown but stale icon cannot pass these event checks.
for _,b in ipairs(target.buffs) do
    function b.icon:SetTexture(path) self.texture=path end
    function b.icon:GetTexture() return self.texture end
end
local cleaner,snapshots
for _,f in ipairs(created) do
    local fn=f:GetScript("OnUpdate")
    if fn and upvalue(fn,"auraSnapshots") then cleaner,snapshots=f,upvalue(fn,"auraSnapshots") end
end
assert(cleaner and snapshots)
send(events,"PLAYER_ENTERING_WORLD")

check("1 清理不影响在场单位的快照",function()
    guid.target,auras.T1="T1",{1}
    send(events,"PLAYER_TARGET_CHANGED")
    assert(not target.buffs[1].timerStart,"选中目标时已有的增益不应有计时")
    auras.T1={1,50}
    local original,reads=GetUnitField,0
    GetUnitField=function(g,k)
        if g=="T1" and k=="aura" then reads=reads+1 end
        return original(g,k)
    end
    send(events,"UNIT_AURA","target")
    GetUnitField=original
    assert(reads==1,"target field reads: "..reads)
    assert(target.buffs[2].timerDuration==5,"新出现的增益应有计时")
    -- 短增益过期后执行一次清理，目标仍被选中
    now=now+100
    auras.T1={1}
    tick(cleaner,.1)
    local kept=snapshots.T1
    send(events,"UNIT_AURA","target")
    assert(not target.buffs[1].timerStart,"旧增益被当成新增益并显示满时长")
    assert(kept,"在场单位的快照被删除")
    -- 离场后的单位仍要释放快照
    guid.target=nil
    send(events,"PLAYER_TARGET_CHANGED")
    now=now+100
    tick(cleaner,.1)
    assert(not snapshots.T1,"离场单位的快照没有释放")
end)

check("目标绘制中重入，旧映射不能覆盖新光环",function()
    guid.target,auras.Nested="Nested",{}
    send(events,"PLAYER_TARGET_CHANGED")
    local icon=target.buffs[1].icon
    local draw=icon.SetTexture
    function icon:SetTexture(tex)
        self.SetTexture=draw
        draw(self,tex)
        auras.Nested={1,50}
        DFUI.RefreshTargetAuras()
    end
    auras.Nested={1}
    send(events,"UNIT_AURA","target")
    assert(target.buffs[2]:IsShown() and target.buffs[2].timerSpell==50)
end)

check("2 换目标清除增益计时",function()
    guid.target,auras.A="A",{}
    send(events,"PLAYER_TARGET_CHANGED")
    for i=1,16 do auras.A[i]=i end
    send(events,"UNIT_AURA","target")
    for i=1,16 do assert(target.buffs[i].timerDuration==1800 and target.buffs[i].timer:IsShown()) end
    now=now+10
    guid.target,auras.B="B",auras.A
    send(events,"PLAYER_TARGET_CHANGED")
    for i=1,16 do
        local b=target.buffs[i]
        assert(b:IsShown() and not b.timerStart and not b.timerDuration and not b.timer:IsShown(),
            "第 "..i.." 格显示上一个目标的剩余时间")
    end
end)

check("3 原生小队增益刷新已停用",function()
    for i=1,4 do RefreshBuffs(nil,0,"party"..i) end
    assert(nativeRefresh==0,"真实全局 RefreshBuffs 仍会刷新队友")
    -- 目标的目标和队友宠物没有替代图标，仍由原生函数刷新
    RefreshBuffs(nil,0,"targettarget")
    RefreshBuffs(nil,0,"partypet1")
    assert(nativeRefresh==2,"其他单位的原生减益不再刷新")
end)

check("同图标的两种增益不互借时长",function()
    spells[51]={"Power Word: Fortitude",spells[50][2]}
    guid.target,auras.Dual="Dual",{}
    send(events,"PLAYER_TARGET_CHANGED")
    auras.Dual={50,51}
    send(events,"UNIT_AURA","target")
    local a,b=target.buffs[1],target.buffs[2]
    assert(a:IsShown() and b:IsShown())
    assert(not a.timerStart and not b.timerStart,"ambiguous timers "..tostring(a.timerDuration).." / "..tostring(b.timerDuration))
    auras.Dual={50}
    send(events,"UNIT_AURA","target")
    assert(a.timerDuration==5 and not b:IsShown(),"remaining effect not identified")
end)
check("增益消失后同一法术重施，按重施时间计算",function()
    guid.target,auras.Recast="Recast",{}
    send(events,"PLAYER_TARGET_CHANGED")
    auras.Recast={50}
    send(events,"UNIT_AURA","target")
    local a=target.buffs[1]
    assert(a.timerStart==now and a.timerDuration==5)
    now=now+2
    auras.Recast={}
    send(events,"UNIT_AURA","target")
    assert(not a.timerStart and not a:IsShown())
    auras.Recast={50}
    send(events,"UNIT_AURA","target")
    assert(a.timerStart==now and a.timerDuration==5,"old expiry reused")
end)
check("换区后不复用相同标识的旧时长",function()
    guid.target,auras.Zone="Zone",{}
    send(events,"PLAYER_TARGET_CHANGED")
    auras.Zone={50}
    send(events,"UNIT_AURA","target")
    local a=target.buffs[1]
    assert(a.timerDuration==5)
    send(find("PLAYER_LEAVING_WORLD","PLAYER_AURAS_CHANGED"),"PLAYER_LEAVING_WORLD")
    now=now+1
    send(events,"PLAYER_ENTERING_WORLD")
    assert(a:IsShown() and not a.timerStart and not a.timer:IsShown(),"previous world timer")
end)
for i,key in ipairs({"SpellInfo","GetUnitField","GetSpellRecField","GetSpellIconTexture"}) do
    check("可选接口失效时图标仍服从原生光环 "..key,function()
        local original=_G[key]
        local id=60+i
        spells[id]={"Shield Block","Icons\\More"..i}
        guid.target="Fault"..i
        auras[guid.target]={}
        send(events,"PLAYER_TARGET_CHANGED")
        _G[key]=function() error("extension unavailable") end
        auras[guid.target]={id}
        send(events,"UNIT_AURA","target")
        local a=target.buffs[1]
        local ok=a:IsShown() and a.icon:GetTexture()==spells[id][2]
        auras[guid.target]={}
        send(events,"UNIT_AURA","target")
        _G[key]=original
        assert(ok and not a:IsShown() and not a.timerStart,"lost native addition/removal")
        send(events,"UNIT_AURA","target")
        auras[guid.target]={id}
        send(events,"UNIT_AURA","target")
        assert(a.timerDuration==5,"extension did not recover")
    end)
end
check("字段接口恢复时不为已存在的增益补满倒计时",function()
    local original=GetUnitField
    guid.target,auras.Fields="Fields",{50}
    GetUnitField=function() return nil end
    send(events,"PLAYER_TARGET_CHANGED")
    GetUnitField=original
    send(events,"UNIT_AURA","target")
    local a=target.buffs[1]
    assert(a:IsShown() and not a.timerDuration,"existing effect became brand-new")
end)
check("护盾的法术 ID 与等级接口可选",function()
    local lib=DFUI_Libs.libabsorb
    local buff,info=GetPlayerBuffID,SpellInfo
    GetPlayerBuffID=function() error("no id") end
    SpellInfo=function() error("no rank") end
    local ok,v=pcall(lib.AuraSpellID,lib,0)
    local ok2,w=pcall(lib.SpellRankNum,lib,50)
    GetPlayerBuffID=function() return 50 end
    SpellInfo=function() return "Shield","Rank 7" end
    local valid=lib:AuraSpellID(0)==50 and lib:SpellRankNum(50)==7
    GetPlayerBuffID,SpellInfo=buff,info
    assert(ok and not v and ok2 and not w and valid,"broken shield metadata")
end)

check("只有材质与提示时，切回目标重施也使用新时长",function()
    local oldField,original=GetUnitField,DFUI_Libs.libtipscan.GetScanner
    GetUnitField=nil
    DFUI_Libs.libtipscan.GetScanner=function(self,key)
        if key=="aura_snap" or key=="aura_timer" then
            return {SetUnitBuff=function() end,GetLine=function() return "Shield Block" end}
        end
        return original(self,key)
    end
    local a=target.buffs[1]
    guid.target,auras.Only="Only",{}
    send(events,"PLAYER_TARGET_CHANGED")
    auras.Only={50}
    send(events,"UNIT_AURA","target")
    local before=a.timerStart==now and a.timerDuration==5
    guid.target,auras.Other="Other",{}
    send(events,"PLAYER_TARGET_CHANGED")
    now=now+1
    guid.target,auras.Only="Only",{}
    send(events,"PLAYER_TARGET_CHANGED")
    auras.Only={50}
    send(events,"UNIT_AURA","target")
    GetUnitField,DFUI_Libs.libtipscan.GetScanner=oldField,original
    assert(before and a.timerStart==now and a.timerDuration==5,"stale texture fallback")
end)
check("切回时已消失的增益不能为下一次重施计时",function()
    local a=target.buffs[1]
    guid.target,auras.Back="Back",{}
    send(events,"PLAYER_TARGET_CHANGED")
    auras.Back={50}
    send(events,"UNIT_AURA","target")
    assert(a.timerDuration==5 and a.timerStart==now)
    guid.target,auras.Away="Away",{}
    send(events,"PLAYER_TARGET_CHANGED")
    now=now+2
    guid.target,auras.Back="Back",{}
    send(events,"PLAYER_TARGET_CHANGED")
    assert(not a:IsShown() and not a.timerStart)
    auras.Back={50}
    send(events,"UNIT_AURA","target")
    assert(a.timerStart==now and a.timerDuration==5,"reacquired target used the previous application")
end)
check("同槽同图的另一法术不能沿用已消失的计时",function()
    local a=target.buffs[1]
    spells[52]={"Unknown spell",spells[50][2]}
    guid.target,auras.Replace="Replace",{}
    send(events,"PLAYER_TARGET_CHANGED")
    auras.Replace={50}
    send(events,"UNIT_AURA","target")
    assert(a.timerDuration==5)
    auras.Replace={52}
    send(events,"UNIT_AURA","target")
    assert(a:IsShown() and not a.timerStart and not a.timer:IsShown(),"same texture carried old time")
end)
check("精确施法先到时，旧增益消失不能抹掉下一次施法",function()
    local a=target.buffs[1]
    guid.target,auras.Early="Early",{}
    send(events,"PLAYER_TARGET_CHANGED")
    auras.Early={50}
    send(events,"UNIT_AURA","target")
    assert(a.timerDuration==5)
    now=now+1
    local start=now
    events.onExactAura("Early",50,7,"Shield Block","Other")
    auras.Early={}
    send(events,"UNIT_AURA","target")
    assert(not a:IsShown())
    now=now+.25
    auras.Early={50}
    send(events,"UNIT_AURA","target")
    assert(a.timerDuration==7 and a.timerStart==start,"new exact duration displaced")
end)

-- 目标资源条
for name in string.gfind("TargetFrame TargetFrameHealthBar TargetFrameNameBackground TargetFrameTexture TargetFrameBackground TargetFrameManaBar TargetLevelText TargetDeadText","%S+") do
    _G[name]=CreateFrame("Frame",name)
end
TargetFrame.name,TargetFrame.portrait=CreateFrame(),CreateFrame()
TargetHPText,TargetHPPercText=nil,nil
UnitClassification=function() return "normal" end
TargetFrame_CheckDead=function() end
UnitIsDead=function() end
UnitReaction=function() return 5 end
UnitIsTapped=function() end
UnitIsTappedByPlayer=function() end
local power,mana,manaMax=0,800,1000
UnitPowerType=function() return power end
UnitMana=function() return mana end
UnitManaMax=function() return manaMax end
guid.target=nil
created={}
run("Target")
local targetEvents=find("PLAYER_TARGET_CHANGED","UNIT_MAXENERGY")
local bar=assert(upvalue(targetEvents:GetScript("OnEvent"),"Setup")).manaBar

check("4 目标变形后更新资源条",function()
    local color
    function bar:SetFillColor(r,g,b) color={r,g,b} end
    local function colored(kind)
        local r,g,b=DFUI:GetEnv().GetPowerColor(kind)
        return color and color[1]==r and color[2]==g and color[3]==b
    end
    guid.target="Druid"
    send(targetEvents,"PLAYER_TARGET_CHANGED")
    assert(colored(0) and bar.max==1000)
    power,mana,manaMax=1,20,100
    send(targetEvents,"UNIT_DISPLAYPOWER","player")
    assert(colored(0),"其他单位的事件不应改变目标资源条")
    send(targetEvents,"UNIT_DISPLAYPOWER","target")
    assert(colored(1),"变为怒气后颜色没有更新")
    assert(bar.max==100,"变为怒气后上限没有更新")
    power,mana,manaMax=3,60,100
    send(targetEvents,"UNIT_DISPLAYPOWER","target")
    assert(colored(3),"变为能量后颜色没有更新")
end)

-- 护盾：法术数值固定为 200，只检查哪些破盾会写入校准值
local lib=DFUI_Libs.libabsorb
local learned
function lib:ScanBuff() return "Test Shield",200,true end
function lib:AuraSpellID() return 1 end
function lib:GetInitial() return 200,"tip","Test Shield#200",200 end
function lib:Learn(key,value) learned=value end
local worn,left
UnitBuff=function(u,i) if u=="player" and i==1 and worn then return "Icons\\Shield" end end
GetPlayerBuff=function(i) return i==0 and worn and 0 or -1 end
GetPlayerBuffTexture=function() return "Icons\\Shield" end
GetPlayerBuffTimeLeft=function() return left end
DFUI.predictBars=DFUI.predictBars or {}
DFUI.predictBars.player=CreateFrame("Frame")
local shieldAmount
function DFUI.predictBars.player:SetAbsorb(amount) shieldAmount=amount end
created={}
local stockVersion=SUPERWOW_VERSION
SUPERWOW_VERSION="fixture"
run("Shield")
SUPERWOW_VERSION=stockVersion
local shield=find("UNIT_AURA","PLAYER_DEAD")
local poller
for _,f in ipairs(created) do
    if f:GetScript("OnUpdate") and not f:GetScript("OnEvent") then poller=f end
end
assert(poller)
local function poll() if poller:IsShown() then tick(poller,.2) end end
local function enter(on)
    worn,left,learned=on,30,nil
    send(shield,"PLAYER_ENTERING_WORLD")
end
local function shatter(amount)
    SlashCmdList.DFUISHIELD("hit "..amount)
    worn=false
    send(shield,"UNIT_AURA","player")
end
local function finish()
    now=now+5
    poll()
    assert(not poller:IsShown())
end

check("5 进入世界前已有的护盾不参与校准",function()
    enter(true)
    now=now+20 left=10
    poll()
    shatter(60)
    assert(not learned,"进入世界时扫到的护盾写入了校准值")
    finish()
end)
check("5 沉淀窗口内补扫到的护盾不参与校准",function()
    enter(false)
    now=now+1
    worn=true
    poll()
    now=now+10 left=20
    poll()
    shatter(60)
    assert(not learned,"沉淀窗口内补扫到的护盾写入了校准值")
    finish()
end)
check("5 载入卡顿后首次轮询扫到的护盾不参与校准",function()
    enter(false)
    now=now+8
    worn=true
    poll()
    shatter(60)
    assert(not learned,"首次轮询扫到的护盾写入了校准值")
    finish()
end)
check("5 沉淀窗口内剩余时间补齐不恢复校准",function()
    enter(false)
    worn,left=true,0
    poll()
    now=now+1 left=25
    poll()
    now=now+5 left=20
    poll()
    shatter(60)
    assert(not learned,"剩余时间补齐被当成重新施放")
    finish()
end)
check("5 之后新施放和重新施放的护盾照常校准",function()
    enter(false)
    now=now+5
    poll()
    worn,left=true,30
    send(shield,"UNIT_AURA","player")
    shatter(160)
    assert(learned==160,"新施放的护盾没有校准")
    finish()
    enter(true)
    now=now+10 left=20
    poll()
    now=now+1 left=30
    poll()
    shatter(170)
    assert(learned==170,"重新施放的护盾没有校准")
    finish()
end)
check("6 切换护盾设置后重扫到的护盾不参与校准",function()
    enter(false)
    now=now+5
    poll()
    worn,left=true,30
    send(shield,"UNIT_AURA","player")
    SlashCmdList.DFUISHIELD("hit 100")
    DFUI:SetTempDB("Shield","shieldTrackWards",not DFUI:GetTempDB("Shield","shieldTrackWards"))
    shatter(60)
    assert(not learned,"设置切换后重扫到的护盾写入了校准值")
    finish()
    worn,left,learned=true,30,nil
    send(shield,"UNIT_AURA","player")
    shatter(160)
    assert(learned==160,"设置切换之后新施放的护盾没有校准")
    finish()
end)

check("他人施放的护盾不参与校准，随后自施或宠物施放不能误用旧归属",function()
    local receiver=find("UNIT_CASTEVENT")
    local oldShield,oldPet,initial=DFUI_ShieldSpells,guid.pet,lib.GetInitial
    guid.pet="Companion"
    DFUI_ShieldSpells={["Test Shield"]={}}
    spells[999]={"Test Shield","Icons\\Shield"}
    local other
    function lib:GetInitial(name,index,tip,id,foreign)
        other=foreign
        return initial(self,name,index,tip,id,foreign)
    end
    local function cast(from,to)
        this,event,arg1,arg2,arg3,arg4,arg5=receiver,"UNIT_CASTEVENT",from,to,"CAST",999,0
        receiver:GetScript("OnEvent")()
        arg3,arg4,arg5=nil,nil,nil
    end
    local function apply(first,last,target)
        enter(false)
        finish()
        other=nil
        cast(first,target or guid.player)
        if last then now=now+.1 cast(last,guid.player) end
        worn,left=true,30
        send(shield,"UNIT_AURA","player")
        shatter(160)
        finish()
        return other and not learned and "other" or not other and learned==160 and "mine" or "inconsistent"
    end
    local team=apply("Priest")
    local unrelated=apply("Priest",nil,"SomeoneElse")
    local mine=apply("Priest",guid.player)
    local pet=apply("Priest",guid.pet)
    local empty=apply("0x00000000")
    DFUI_ShieldSpells,guid.pet,spells[999],lib.GetInitial=oldShield,oldPet,nil,initial
    assert(team=="other" and unrelated=="mine","actual owner="..team.." unrelated="..unrelated)
    assert(mine=="mine" and pet=="mine","new owner="..mine.." pet="..pet)
    assert(empty=="mine","null caster marked foreign")
end)

check("只收到目标或团队标识时自己的护盾立即出现和清除",function()
    enter(false)
    finish()
    local before,raid=guid.target,guid.raid2
    guid.target,guid.raid2=guid.player,guid.player
    worn,left=true,30
    send(shield,"UNIT_AURA","target")
    local amount=shieldAmount
    worn=false
    send(shield,"UNIT_AURA","raid2")
    local removed=shieldAmount
    guid.target,guid.raid2=before,raid
    finish()
    assert(amount==200 and removed==0,"护盾没有跟随玩家的另一标识")
end)

check("死亡与离开世界不能重新读入未消失的旧护盾",function()
    local oldDead=UnitIsDeadOrGhost
    local died
    UnitIsDeadOrGhost=function(unit) return unit=="player" and died end
    enter(true)
    assert(shieldAmount==200)
    died=true
    send(shield,"PLAYER_DEAD")
    send(shield,"UNIT_AURA","player")
    now=now+.2 poll()
    local cleared=shieldAmount==0 and not poller:IsShown()
    died,worn=nil,false
    send(shield,"PLAYER_ALIVE")
    worn=true
    send(shield,"PLAYER_AURAS_CHANGED")
    local revived=shieldAmount==200
    send(shield,"PLAYER_LEAVING_WORLD")
    now=now+.2 poll()
    local transit=shieldAmount==0 and not poller:IsShown()
    UnitIsDeadOrGhost=oldDead
    enter(false)
    finish()
    assert(cleared and revived and transit and not learned,"dead="..tostring(cleared).." revive="..tostring(revived).." transit="..tostring(transit))
end)
check("复活事件缺失或早于死亡标志恢复时护盾不能永久停用",function()
    local oldDead,oldHealth,oldRaid=UnitIsDeadOrGhost,UnitHealth,guid.raid3
    local died,hp,stale,restored=nil,650,0,0
    UnitIsDeadOrGhost=function(u) return u=="player" and died end
    UnitHealth=function() return hp end
    guid.raid3=guid.player
    for _,case in ipairs({"health","alias","aura","early"}) do
        enter(true)
        send(shield,"PLAYER_DEAD")
        assert(rawget(shield,"UNIT_HEALTH") and rawget(shield,"UNIT_FLAGS"),"missing recovery events")
        send(shield,"UNIT_AURA","player")
        send(shield,"UNIT_HEALTH","raid3")
        if shieldAmount~=0 or poller:IsShown() then stale=stale+1 end
        died,hp=true,0
        send(shield,"UNIT_HEALTH","player")
        if case=="early" then send(shield,"PLAYER_ALIVE") end
        send(shield,"PLAYER_AURAS_CHANGED")
        if shieldAmount~=0 or poller:IsShown() then stale=stale+1 end
        died,hp=nil,650
        if case=="aura" then send(shield,"PLAYER_AURAS_CHANGED")
        elseif case=="early" then send(shield,"UNIT_FLAGS","player")
        else send(shield,"UNIT_HEALTH",case=="alias" and "raid3" or "player") end
        if shieldAmount==200 then restored=restored+1 end
        assert(not rawget(shield,"UNIT_HEALTH") and not rawget(shield,"UNIT_FLAGS"),"idle recovery events")
        send(shield,"PLAYER_DEAD")
        send(shield,"PLAYER_LEAVING_WORLD")
        send(shield,"PLAYER_DEAD")
        send(shield,"UNIT_HEALTH","player")
        send(shield,"PLAYER_AURAS_CHANGED")
        assert(not rawget(shield,"UNIT_HEALTH") and not rawget(shield,"UNIT_FLAGS"),"recovery while zoning")
        if shieldAmount~=0 or poller:IsShown() then stale=stale+1 end
    end
    UnitIsDeadOrGhost,UnitHealth,guid.raid3=oldDead,oldHealth,oldRaid
    enter(false)
    finish()
    assert(stale==0 and restored==4,"stale="..stale.." restored="..restored)
end)
check("共享图标的非护盾不能继承吸收值或校准记录",function()
    enter(false)
    finish()
    local scan,initial=lib.ScanBuff,lib.GetInitial
    worn=true
    send(shield,"UNIT_AURA","player")
    SlashCmdList.DFUISHIELD("hit 60")
    function lib:ScanBuff() return "Unrelated effect",nil,false end
    function lib:GetInitial() return nil end
    send(shield,"UNIT_AURA","player")
    local removed=shieldAmount==0 and not learned
    lib.ScanBuff,lib.GetInitial=scan,initial
    enter(false)
    finish()
    assert(removed)
end)
check("只有玩家光环事件时可及时新增和驱散护盾",function()
    enter(false)
    finish()
    worn=true
    send(shield,"PLAYER_AURAS_CHANGED")
    local applied=shieldAmount==200
    worn=false
    send(shield,"PLAYER_AURAS_CHANGED")
    assert(applied and shieldAmount==0 and not learned)
    finish()
end)
do
    local buffs,cancelled,scans={},nil,0
    local scanner=DFUI_Libs.libtipscan.GetScanner
    local saved={GetPlayerBuff,GetPlayerBuffTexture,GetPlayerBuffTimeLeft,GetPlayerBuffApplications,CancelPlayerBuff,GameTooltip.IsOwned}
    GetPlayerBuff=function(i,filter)
        if filter~="HARMFUL" and buffs[i+1] then return i,0 end
        return -1,0
    end
    GetPlayerBuffTexture=function(i) return buffs[i+1] and buffs[i+1].icon end
    GetPlayerBuffTimeLeft=function(i) return buffs[i+1] and buffs[i+1].ends and buffs[i+1].ends-now or 0 end
    GetPlayerBuffApplications=function() return 1 end
    CancelPlayerBuff=function(i) cancelled=buffs[i+1] and buffs[i+1].name end
    GameTooltip.IsOwned=function() end
    local tip
    DFUI_Libs.libtipscan.GetScanner=function()
        return {SetPlayerBuff=function(_,i) scans=scans+1 tip=buffs[i+1] and buffs[i+1].name end,GetLine=function() return tip end}
    end
    local bar=assert(DFUI_BuffBar_Buffs)
    local function buff(name,left,icon) return {name=name,icon=icon or "Icons\\"..name,ends=left and now+left} end
    local function redraw() now=now+.11 tick(bar,.11) end
    local function press(i,script)
        this,arg1=bar.buttons[i],"RightButton"
        local fn=this:GetScript(script)
        if fn then fn() end
    end
    local function click(i)
        cancelled=nil
        press(i,"OnMouseDown") press(i,"OnClick")
        return cancelled
    end
    local function set(...) buffs=arg redraw() end

    check("增益栏右键取消画面上的增益",function()
        set(buff("A",9),buff("B",600),buff("C"))
        for i,name in ipairs({"A","B","C"}) do assert(click(i)==name,"第 "..i.." 格取消了 "..tostring(cancelled)) end
        now=now+.09
        assert(click(2)=="B","正常倒计时不能挡住取消")
        local timer=bar.buttons[1].duration
        local write,writes=timer.SetText,0
        timer.SetText=function(self,text) writes=writes+1 write(self,text) end
        local before=scans
        for i=1,50 do redraw() end
        timer.SetText=write
        assert(writes>0 and writes<=7,"countdown writes: "..writes)
        assert(scans==before,"倒计时期间不应重复读取提示")
        assert(click(2)=="B")
    end)
    check("增益栏重画前列表移动，不取消另一个增益",function()
        set(buff("A",9),buff("B",600),buff("C"))
        table.remove(buffs,1)
        assert(not click(2),"取消了 "..tostring(cancelled))
        assert(not click(3))
        redraw()
        assert(click(1)=="B" and click(2)=="C")
    end)
    check("按下和松开之间格子换了内容，不取消",function()
        set(buff("A",9),buff("B",600),buff("C"))
        press(2,"OnMouseDown")
        table.remove(buffs,1) redraw()
        cancelled=nil press(2,"OnClick")
        assert(not cancelled,"取消了 "..tostring(cancelled))
        assert(click(2)=="C")
        DFUI.tempDB.Auras.buffBarSortOrder="Duration ascending"
        set(buff("B",600),buff("C",3600))
        press(1,"OnMouseDown")
        table.insert(buffs,buff("Proc",10)) redraw()
        cancelled=nil press(1,"OnClick")
        DFUI.tempDB.Auras.buffBarSortOrder="Default"
        assert(not cancelled,"取消了 "..tostring(cancelled))
    end)
    check("同图标的增益靠到期时刻和名称区分",function()
        -- 限时，名称相同
        set(buff("Renew",5,"Icons\\Same"),buff("Renew",15,"Icons\\Same"))
        table.remove(buffs,1)
        assert(not click(1),"取消了到期时刻不同的增益")
        redraw() assert(click(1)=="Renew")
        -- 都没有剩余时间，只有名称不同
        set(buff("X",nil,"Icons\\Same"),buff("Y",nil,"Icons\\Same"))
        table.remove(buffs,1)
        assert(not click(1),"取消了 "..tostring(cancelled))
        redraw() assert(click(1)=="Y","重画后再点应能取消")
    end)
    check("增益名称缺失时拒绝取消，恢复后能重新选择",function()
        local good=DFUI_Libs.libtipscan.GetScanner
        for _,missing in ipairs({false,""}) do
            DFUI_Libs.libtipscan.GetScanner=function()
                return {SetPlayerBuff=function() end,GetLine=function() return missing or nil end}
            end
            set(buff("X",nil,"Icons\\Missing"),buff("Y",nil,"Icons\\Missing"))
            cancelled=nil
            press(1,"OnMouseDown")
            table.remove(buffs,1)
            press(1,"OnClick")
            DFUI_Libs.libtipscan.GetScanner=good
            assert(not cancelled)
            redraw() assert(click(1)=="Y")
        end
    end)
    check("武器临时附魔的取消不受影响",function()
        local old,slot=CancelItemTempEnchantment
        CancelItemTempEnchantment=function(id) slot=id end
        local b=assert(DFUI_BuffBar_Weapons).buttons[2]
        b.GetID=function() return 2 end -- 模拟框体不保存编号
        this,arg1=b,"RightButton"
        b:GetScript("OnClick")()
        CancelItemTempEnchantment=old
        assert(slot==2,"得到 "..tostring(slot))
    end)
    DFUI_Libs.libtipscan.GetScanner=scanner
    GetPlayerBuff,GetPlayerBuffTexture,GetPlayerBuffTimeLeft,GetPlayerBuffApplications,CancelPlayerBuff,GameTooltip.IsOwned=unpack(saved,1,6)
end

if table.getn(failed)>0 then
    for _,s in ipairs(failed) do log("FAIL: "..s) end
    error(table.getn(failed).." 项失败，"..passed.." 项通过",0)
end
log("PASS: aura snapshots, target buff timers, native party buffs, target power color and shield calibration ("..passed..")")
