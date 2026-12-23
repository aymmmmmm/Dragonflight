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
local events=find("UNIT_AURA","PLAYER_TARGET_CHANGED","PARTY_MEMBER_ENABLE")
local target=assert(upvalue(events:GetScript("OnEvent"),"unitData")).target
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
    send(events,"UNIT_AURA","target")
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
created={}
run("Shield")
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

if table.getn(failed)>0 then
    for _,s in ipairs(failed) do log("FAIL: "..s) end
    error(table.getn(failed).." 项失败，"..passed.." 项通过",0)
end
log("PASS: aura snapshots, target buff timers, native party buffs, target power color and shield calibration ("..passed..")")
