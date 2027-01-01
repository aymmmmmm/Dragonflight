-- 在插件根目录用 Lua 5.0.3 运行：lua tests/fix2_unit.lua [zhCN|enUS]
-- 覆盖施法被抵抗后的减益计时、触发类增益、小队换人、玩家变形、宠物上限、目标阵营和引导条。
local log=print
SUPERWOW_VERSION="1.5"
SPELLRESISTSELFOTHER="Your %s was resisted by %s."
SPELLMISSSELFOTHER="Your %s missed %s."
SPELLIMMUNESELFOTHER="Your %s failed. %s is immune."
SPELLLOGABSORBSELFOTHER="Your %s is absorbed by %s."
SPELLFAILCASTSELF="You fail to cast %s: %s."
FAILED,INTERRUPTED="Failed","Interrupted"
SpellInfo=function() end
local file=assert(io.open("tests/ui_layout.lua"))
local source=file:read("*a") file:close()
local cut=assert(string.find(source,"-- 07:",1,true))
local run,fire=assert(loadstring(string.sub(source,1,cut-1).."\nreturn run,fire"))()

local now=1000
GetTime=function() return now end
local L=DFUI_Libs.libdebuff

local created={}
local create=CreateFrame
function CreateFrame(kind,name,parent,template)
    local f=create(kind,name,parent,template)
    table.insert(created,f)
    function f:SetTexture(path) self.texture=path end
    function f:GetTexture() return self.texture end
    return f
end
-- 只派发已注册的事件，与客户端一致
local function send(f,ev,...)
    if not rawget(f,ev) then return end
    this,event=f,ev
    arg1,arg2,arg3,arg4,arg5,arg6,arg7,arg8=unpack(arg)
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

local guid={player="P"}
local names={P="Me",M="Mob",N="Other"}
local buffs,debuffs={},{}
local spells={
    [1]={"Power Word: Fortitude","Icons\\Fort"},
    [60]={"Inspiration","Icons\\Insp"},
    [100]={"Corruption","Icons\\Corr"},
    [101]={"Immolate","Icons\\Immo"},
}
UnitExists=function(u)
    if guid[u] then return 1,guid[u] end
    if names[u] then return 1,u end
end
UnitName=function(u) return names[guid[u] or u] end
UnitLevel=function() return 60 end
UnitIsUnit=function(a,b) return guid[a]~=nil and guid[a]==guid[b] end
SpellInfo=function(id) if spells[id] then return spells[id][1],"Rank 7",spells[id][2] end end
GetSpellRecField=function(id,field) if field=="spellIconID" then return id end end
GetSpellIconTexture=function(id) return spells[id] and spells[id][2] end
GetUnitField=function(g)
    local list={}
    for _,id in ipairs(buffs[g] or {}) do table.insert(list,id) end
    for _,id in ipairs(debuffs[g] or {}) do table.insert(list,id) end
    return list
end
UnitBuff=function(u,i)
    local list=buffs[guid[u] or u]
    return list and list[i] and spells[list[i]][2]
end
UnitDebuff=function(u,i)
    local list=debuffs[guid[u] or u]
    if list and list[i] then return spells[list[i]][2],1,"Magic" end
end
GetPlayerBuff=function() return -1 end
GetPlayerBuffTexture=function() end
GetPlayerBuffTimeLeft=function() return 0 end
CooldownFrame_SetTimer=function() end
DFUI_Libs.libtipscan.GetScanner=function()
    return {SetUnitBuff=function() end,SetPlayerBuff=function() end,GetLine=function() end}
end
local scanner=assert(upvalue(L.Snapshot,"scanner"))
function scanner:SetUnitDebuff(u,i) self.row=debuffs[guid[u] or u][i] end
function scanner:GetLine() if self.row then return spells[self.row][1],"Rank 7" end end

PetFrame=PetFrame or CreateFrame("Frame","PetFrame")
for key,value in pairs({targetBuffs=true,targetDebuffs=true,targetShowBuffTimer=true,targetShowDebuffTimer=true,
    partyEnhanced=true,partyBuffs=true,partyShowBuffTimer=true}) do DFUI.tempDB.Auras[key]=value end
created={}
run("Auras")
local events=find("PLAYER_AURAS_CHANGED","PARTY_MEMBER_ENABLE")
assert(L.onAuraUpdate==events:GetScript("OnEvent") and not rawget(events,"UNIT_AURA"))
local target=assert(upvalue(events:GetScript("OnEvent"),"unitData")).target
local timers
for _,f in ipairs(created) do
    local fn=f:GetScript("OnUpdate")
    if fn and upvalue(fn,"timerSettings") then timers=f end
end
assert(timers)
send(L,"PLAYER_ENTERING_WORLD")
local function left(b) return b.timerStart and b.timerDuration-(now-b.timerStart) end

-- UNIT_CASTEVENT 由 libcast 统一注册并转发给各监听者
local consumers=assert(upvalue(DFUI_Libs.libcast.Listen,"consumers"))
assert(table.getn(consumers)>1)
local function cast(caster,victim,id)
    for _,fn in ipairs(consumers) do fn(caster,victim,"CAST",id,0) end
end
local exact=assert(L.onExactAura) and function(caster,victim,id,ms)
    L.onExactAura(victim,id,ms/1000,spells[id][1],caster)
    L:CastEffect(victim,caster,id,spells[id][1],"Rank 7",ms/1000,true)
end
local function combat(text) send(L,"CHAT_MSG_SPELL_SELF_DAMAGE",text) end
local function press(name) L:AddPending(UnitName("target"),60,name,L:GetDuration(name,"Rank 7"),"player",guid.target) end
local function select(g)
    guid.target=g
    send(L,"PLAYER_TARGET_CHANGED")
end
local function aura(unit) send(L,"UNIT_AURA",unit) end
local function near(got,want,label)
    if (want==nil and got~=nil) or (want and (not got or math.abs(got-want)>.01)) then
        error(label..": 应为 "..tostring(want).."，实际 "..tostring(got),2)
    end
end
-- 目标框图标、libdebuff 按单位和按 GUID（姓名板）三处的剩余时间
local function shown(want,label,slot)
    slot=slot or 1
    timers.elapsed=1 tick(timers,.1)
    near(left(target.debuffs[slot]),want,label.."（目标框）")
    assert((target.debuffs[slot].timer:IsShown() and true or false)==(want~=nil),label.."（目标框数字显隐）")
    for from,row in pairs({["按单位"]={L:UnitDebuff("target",slot)},["姓名板"]={L:UnitDebuffByGuid(guid.target,slot)}}) do
        local tl=row[7]
        if tl==-1 then tl=nil end
        near(tl,want,label.."（"..from.."）")
    end
end
-- 目标 M 身上已有自己 16 秒前施放的腐蚀术，总时长 18 秒
local function begin()
    now=now+100
    debuffs.M,debuffs.N={},{}
    select("M")
    press("Corruption") cast("P","M",100) send(L,"SPELLCAST_STOP")
    debuffs.M={100} aura("target")
    shown(18,"首次命中")
    now=now+16
    shown(2,"16 秒后")
end

check("目标减益悬停、原地换槽、提示框归属及独立缩放",function()
    begin()
    local b=target.debuffs[1]
    local layer=b.parent
    assert(layer.parent==TargetFrame and layer.mouse==false and b.mouse)
    assert(layer:GetFrameLevel()>TargetFrame:GetFrameLevel())
    local tip,scale,set=GameTooltip.SetUnitDebuff,TargetFrame.GetEffectiveScale,layer.SetScale
    local seen
    function GameTooltip:SetUnitDebuff(unit,i)
        assert(unit=="target" and i==1 and self:IsOwned(b))
        seen=debuffs[guid[unit]][i]
        self:Show()
    end
    fire(b,"OnEnter")
    assert(seen==100)
    debuffs.M={101} aura("target")
    assert(seen==101)
    GameTooltip:SetOwner(UIParent)
    fire(b,"OnLeave")
    assert(GameTooltip:IsShown() and GameTooltip:IsOwned(UIParent))
    fire(b,"OnEnter") fire(b,"OnHide")
    assert(not GameTooltip:IsShown())
    GameTooltip.owner=nil
    function layer:SetScale(value) self.scale=value end
    for _,s in ipairs({.7,1.3,1}) do
        function TargetFrame:GetEffectiveScale() return UIParent:GetEffectiveScale()*s end
        timers.elapsed=1 tick(timers,.1)
        near(layer:GetEffectiveScale(),UIParent:GetEffectiveScale(),"目标减益独立缩放")
    end
    GameTooltip.SetUnitDebuff,TargetFrame.GetEffectiveScale,layer.SetScale=tip,scale,set
end)

for label,text in pairs({["抵抗"]="Your Corruption was resisted by Mob.",["未命中"]="Your Corruption missed Mob.",
    ["免疫"]="Your Corruption failed. Mob is immune."}) do
    check("6 补施法"..label.."后恢复剩余时间",function()
        begin()
        press("Corruption") cast("P","M",100) send(L,"SPELLCAST_STOP")
        shown(18,"消息到达前")
        combat(text)
        shown(2,"撤销后")
        now=now+.5 aura("target")
        shown(1.5,"下一次光环事件后")
    end)
end
check("6 抵抗消息早于 SPELLCAST_STOP",function()
    begin()
    press("Corruption") cast("P","M",100)
    combat("Your Corruption was resisted by Mob.")
    send(L,"SPELLCAST_STOP")
    shown(2,"撤销后")
end)
check("到期流光只用确切时长，刷新后立即清理",function()
    begin()
    local b=target.debuffs[1]
    assert(not b.dfEffects or not b.dfEffects.expiry or not b.dfEffects.expiry.draw)
    exact("P","M",100,18000) aura("target")
    now=now+16 shown(2,"精确施加")
    assert(b.dfEffects and b.dfEffects.expiry and b.dfEffects.expiry.draw)
    exact("P","M",100,18000) aura("target")
    shown(18,"刷新")
    assert(not b.dfEffects.expiry.draw)
end)
check("6 同一次施法有 CAST 和 AURA_CAST 两个事件",function()
    begin()
    press("Corruption") cast("P","M",100) exact("P","M",100,18000) send(L,"SPELLCAST_STOP")
    shown(18,"消息到达前")
    combat("Your Corruption was resisted by Mob.")
    shown(2,"撤销后")
end)
check("6 别的目标、别的法术、吸收和施法失败不撤销",function()
    begin()
    press("Corruption") cast("P","M",100) send(L,"SPELLCAST_STOP")
    combat("Your Corruption was resisted by Other.") shown(18,"别的目标")
    combat("Your Immolate was resisted by Mob.") shown(18,"别的法术")
    -- 施法失败和伤害吸收不代表减益没有命中，按 GUID 的记录要保留
    combat("Your Corruption is absorbed by Mob.") shown(18,"伤害被吸收")
    send(L,"CHAT_MSG_SPELL_FAILED_LOCALPLAYER","You fail to cast Corruption: Not ready.") shown(18,"再次按键失败")
end)
check("6 只撤销最近一次施法的目标",function()
    begin()
    select("N")
    press("Corruption") cast("P","N",100) send(L,"SPELLCAST_STOP")
    debuffs.N={100} aura("target") shown(18,"N 命中")
    now=now+1.5
    press("Corruption") cast("P","N",100) send(L,"SPELLCAST_STOP")
    combat("Your Corruption was resisted by Other.")
    shown(16.5,"N 恢复")
    now=now-1.5
    near(L.debuffsByGuid.M.Corruption.start+18-now,2,"M 不受影响")
end)
check("6 首次施放未命中时不留下计时",function()
    now=now+100
    -- 目标身上是别人的腐蚀术，选中时已存在，剩余时间未知
    debuffs.M={100} select("M")
    shown(nil,"施法前")
    press("Corruption") cast("P","M",100) send(L,"SPELLCAST_STOP")
    shown(18,"消息到达前")
    combat("Your Corruption was resisted by Mob.")
    shown(nil,"撤销后")
end)
check("6 其他人的施法不被撤销",function()
    begin()
    press("Corruption") cast("P","M",100) send(L,"SPELLCAST_STOP")
    now=now+.2
    cast("X","M",100)
    combat("Your Corruption was resisted by Mob.")
    shown(18,"他人的新记录")
end)

check("6 换目标后收到上一个目标的抵抗",function()
    begin()
    press("Corruption") cast("P","M",100) send(L,"SPELLCAST_STOP")
    now=now+1.5
    select("N")
    press("Corruption") cast("P","N",100) send(L,"SPELLCAST_STOP")
    debuffs.N={100} aura("target")
    combat("Your Corruption was resisted by Mob.")
    shown(18,"新目标不受影响")
    select("M") shown(.5,"恢复旧目标")
end)
check("6 同名不同 GUID 的抵抗无法归属时不撤销新目标",function()
    begin()
    names.N="Mob"
    debuffs.N={100}
    select("N")
    press("Corruption") cast("P","N",100) send(L,"SPELLCAST_STOP")
    now=now+1.5
    select("M")
    press("Corruption") cast("P","M",100) send(L,"SPELLCAST_STOP")
    combat("Your Corruption was resisted by Mob.")
    names.N="Other"
    shown(18,"不能凭名字回滚当前目标")
end)
check("6 旧目标的抵抗不取消新目标的待确认施法",function()
    begin()
    press("Corruption") cast("P","M",100) send(L,"SPELLCAST_STOP")
    now=now+1.5
    select("N") press("Corruption")
    combat("Your Corruption was resisted by Mob.")
    local pending=L.pending[6]
    send(L,"SPELLCAST_STOP")
    assert(pending=="N","新目标待确认施法被误删")
end)

check("11 触发类增益过期后再次触发",function()
    now=now+100
    debuffs.M={} buffs.M={} select("M")
    buffs.M={60} aura("target")
    near(left(target.buffs[1]),15,"第一次触发")
    now=now+15 buffs.M={} aura("target")
    now=now+5 buffs.M={60} aura("target")
    near(left(target.buffs[1]),15,"第二次触发")
    assert(target.buffs[1].timer:IsShown())
end)
check("11 只有图标可用时触发类增益再次触发",function()
    local field,scan=GetUnitField,DFUI_Libs.libtipscan.GetScanner
    GetUnitField=nil
    DFUI_Libs.libtipscan.GetScanner=function()
        return {SetUnitBuff=function() end,SetPlayerBuff=function() end,GetLine=function() return "Inspiration" end}
    end
    local ok,err=pcall(function()
        now=now+100
        buffs.M={} select("M")
        buffs.M={60} aura("target") near(left(target.buffs[1]),15,"第一次触发")
        now=now+15 buffs.M={} aura("target")
        now=now+5 buffs.M={60} aura("target") near(left(target.buffs[1]),15,"第二次触发")
    end)
    GetUnitField,DFUI_Libs.libtipscan.GetScanner=field,scan
    if not ok then error(err,0) end
end)
check("11 减益过期后再次出现",function()
    -- 去掉按法术编号的路径，单独检查按图标的记录
    local field=GetUnitField
    GetUnitField=nil
    local ok,err=pcall(function()
    now=now+100
    names.Q="Fresh"
    buffs.Q={} debuffs.Q={} select("Q")
    local records=upvalue(L.onExactAura,"TrackDuration")
    records=upvalue(records,"auraDurations")
    debuffs.Q={100} aura("target")
    near(left(target.debuffs[1]),18,"第一次出现")
    now=now+18 debuffs.Q={} aura("target")
    now=now+5 debuffs.Q={100} aura("target")
    local r=records.Q["tex:icons\\corr"]
    near(r.start+r.duration-now,18,"第二次出现")
    end)
    GetUnitField=field
    if not ok then error(err,0) end
end)

check("20 队友补位不沿用离队者的计时",function()
    DFUI.raidHidesParty,DFUI.editorHidesParty=nil,nil
    local party=assert(upvalue(upvalue(DFUI.RefreshPartyAuras,"PaintPartyAuras"),"partyData"))
    guid.party1,guid.party2="A","B" names.A,names.B="Ann","Bob"
    buffs.A,buffs.B={},{1}
    send(events,"PARTY_MEMBERS_CHANGED")
    buffs.A={1} aura("party1")
    local b=party[1].buffs[1]
    near(left(b),1800,"A 的增益")
    now=now+10
    -- 队伍成员没变时保留计时
    send(events,"PARTY_MEMBERS_CHANGED")
    near(left(b),1790,"成员未变")
    now=now+590 guid.party1,guid.party2="B",nil
    send(events,"PARTY_MEMBERS_CHANGED")
    assert(b:IsShown() and not b.timer:IsShown(),"B 显示了 A 的剩余时间")
    near(left(b),nil,"B 的增益")
    guid.party1=nil
end)

-- 玩家主框体
for name in string.gfind("PlayerFrameBackground PlayerStatusTexture PlayerAttackGlow PlayerAttackIcon PlayerRestGlow PlayerRestIcon PlayerLevelText PlayerFrameHealthBar PlayerFrameHealthBarText PlayerFrameManaBar PlayerFrameManaBarText PlayerFrameTexture","%S+") do
    _G[name]=_G[name] or CreateFrame("Frame",name)
end
PlayerFrame.name,PlayerFrame.portrait=CreateFrame("Frame"),CreateFrame("Frame")
UnitAffectingCombat=function() end
IsResting=function() end
local kind,mana,manaMax=0,4000,4000
UnitPowerType=function() return kind end
UnitMana=function() return mana end
UnitManaMax=function() return manaMax end
created={}
run("Player")
local playerEvents=find("UNIT_HEALTH","UNIT_MAXHEALTH","PLAYER_REGEN_ENABLED")
send(playerEvents,"PLAYER_ENTERING_WORLD","player")
check("16 玩家变形后立即更新资源条",function()
    local bar=upvalue(playerEvents:GetScript("OnEvent"),"Setup").manaBar
    local color
    function bar:SetFillColor(r,g,b) color={r,g,b} end
    local function colored(k)
        local r,g,b=DFUI:GetEnv().GetPowerColor(k)
        return color and color[1]==r and color[2]==g and color[3]==b
    end
    send(playerEvents,"UNIT_MANA","player")
    assert(colored(0) and bar.max==4000)
    kind,mana,manaMax=3,0,100
    send(playerEvents,"UNIT_DISPLAYPOWER","target")
    assert(colored(0),"其他单位的事件改变了玩家资源条")
    send(playerEvents,"UNIT_DISPLAYPOWER","player")
    assert(colored(3) and bar.max==100,"变形后颜色或上限没有更新")
    kind,mana,manaMax=0,4000,4000
    send(playerEvents,"UNIT_DISPLAYPOWER","player")
    assert(colored(0) and bar.max==4000,"取消变形后颜色或上限没有更新")
end)

-- 目标框
for name in string.gfind("TargetFrame TargetFrameHealthBar TargetFrameNameBackground TargetFrameTexture TargetFrameBackground TargetFrameManaBar TargetLevelText TargetDeadText","%S+") do
    _G[name]=CreateFrame("Frame",name)
end
TargetFrame.name,TargetFrame.portrait=CreateFrame(),CreateFrame()
TargetHPText,TargetHPPercText=nil,nil
UnitClassification=function() return "normal" end
TargetFrame_CheckDead=function() end
UnitIsDead=function() end
UnitIsPlayer=function() end
UnitIsTapped=function() end
UnitIsTappedByPlayer=function() end
local reaction=5
UnitReaction=function() return reaction end
DFUI.tempDB.Target.colorReaction=true
created={}
run("Target")
local targetEvents=find("PLAYER_TARGET_CHANGED","UNIT_MAXENERGY")
check("目标资源条沿头像下弧填满，文字保持原位",function()
    local setup=upvalue(targetEvents:GetScript("OnEvent"),"Setup")
    local hp,mp=setup.healthBar,setup.manaBar
    assert(hp.w==126 and hp.point[4]==-227 and hp.point[5]==-29)
    assert(mp.w==134 and mp.h==10 and mp.point[4]==-227 and mp.point[5]==-54)
    assert(setup.texts.manaTextFrame.w==129 and setup.texts.manaTextFrame.point[4]==-100)
    local old,coord=mp.val_,mp.fill.SetTexCoord
    function mp.fill:SetTexCoord(...) self.uv=arg end
    for _,pct in ipairs({.01,.5,.99,1}) do
        mp.val_=mp.max*pct
        mp:Update()
        local uv=mp.fill.uv
        assert(math.abs(mp.fill.w-134*pct)<.001 and mp.fill.h==10)
        assert(uv[1]==61/256 and math.abs(uv[2]-(61+mp.fill.w)/256)<.00001)
        assert(uv[3]==3/16 and uv[4]==13/16)
    end
    mp.fill.SetTexCoord=coord
    mp.val_=old
    mp:Update()
end)
check("23 目标变为敌对后更新血条颜色",function()
    local bar=upvalue(targetEvents:GetScript("OnEvent"),"Setup").healthBar
    local color
    function bar:SetFillColor(r,g,b) color=r..","..g..","..b end
    guid.target="M"
    send(targetEvents,"PLAYER_TARGET_CHANGED")
    assert(color=="0,1,0",color)
    reaction=2
    send(targetEvents,"UNIT_FACTION","party1")
    assert(color=="0,1,0","其他单位的事件改变了目标颜色")
    send(targetEvents,"UNIT_FACTION","target")
    assert(color=="1,0,0","目标阵营变化后颜色没有更新："..color)
    reaction=4
    send(targetEvents,"UNIT_FACTION","player")
    assert(color=="1,1,0","玩家阵营变化后颜色没有更新："..color)
end)

check("22 宠物上限变化后更新血条",function()
    local path=assert(io.open("modules/unit/mini.lua"))
    local text=path:read("*a") path:close()
    -- 只取宠物框的事件部分运行，其余小框体需要的原生控件与本用例无关
    local first=assert(string.find(text,"        local petEventFrame = CreateFrame('Frame')",1,true))
    local last=assert(string.find(text,"        -- pet.blp 的内孔中心",first,true))
    local function bar() return {SetValue=function(self,v) self.value=v end,Show=function() end,Hide=function() end,
        SetFillColor=function() end} end
    local Setup={petHealthBar=bar(),petManaBar=bar(),UpdatePetTexts=function() end}
    created={}
    assert(loadstring("return function(Setup,GetPowerColor)\n"..string.sub(text,first,last-1).."\nend"))()(Setup,DFUI:GetEnv().GetPowerColor)
    local f=find("UNIT_HEALTH","UNIT_FOCUS")
    local hp,hpMax=500,1000
    UnitHealth=function() return hp end
    UnitHealthMax=function() return hpMax end
    guid.pet="PET" mana,manaMax=50,100
    send(f,"UNIT_HEALTH","pet")
    assert(Setup.petHealthBar.max==1000 and Setup.petManaBar.max==100)
    hpMax=2000 send(f,"UNIT_MAXHEALTH","pet")
    assert(Setup.petHealthBar.max==2000 and Setup.petHealthBar.value==500,"血量上限没有更新")
    manaMax=200 send(f,"UNIT_MAXMANA","pet")
    assert(Setup.petManaBar.max==200,"法力上限没有更新")
    manaMax=120 send(f,"UNIT_MAXFOCUS","pet")
    assert(Setup.petManaBar.max==120,"集中值上限没有更新")
    guid.pet=nil
end)

check("头像生命和预读在目标切换、死亡、离线和复活当次恢复",function()
    local player=upvalue(playerEvents:GetScript("OnEvent"),"Setup").healthBar
    local target=upvalue(targetEvents:GetScript("OnEvent"),"Setup").healthBar
    local life,dead,online=800,false,true
    local hp,max,died,ghost,connected,players=UnitHealth,UnitHealthMax,UnitIsDead,UnitIsDeadOrGhost,UnitIsConnected,UnitIsPlayer
    UnitHealth=function() return life end
    UnitHealthMax=function() return 1000 end
    UnitIsDead=function() return dead end
    UnitIsDeadOrGhost=UnitIsDead
    UnitIsConnected=function() return online end
    UnitIsPlayer=function() return true end
    guid.party1,guid.target="A","A"
    target:EnablePrediction()
    target:SetPrediction(400)
    send(targetEvents,"PLAYER_TARGET_CHANGED")
    assert(target.val_==800 and target.predictAmount==0,"same-health target inherited a prediction")
    now=now+1
    target:SetPrediction(210)
    dead,life=true,0
    send(targetEvents,"UNIT_HEALTH","target")
    assert(target.val_==0 and target.predictAmount==0)
    dead,life=false,650
    send(targetEvents,"UNIT_HEALTH","target")
    assert(target.val_==650 and target:IsShown())
    online=false
    send(targetEvents,"UNIT_HEALTH","target")
    assert(not target:IsShown(),"offline health shown")
    online,life=true,800
    send(targetEvents,"UNIT_HEALTH","target")
    assert(target:IsShown() and target.val_==800)
    guid.target=nil
    send(targetEvents,"PLAYER_TARGET_CHANGED")
    assert(not target:IsShown())
    for _,n in ipairs({800,150,650}) do
        life=n
        send(playerEvents,"UNIT_HEALTH","player")
        assert(player.val==n)
    end
    player:EnablePrediction()
    player:SetPrediction(200)
    dead,life=true,0
    send(playerEvents,"PLAYER_DEAD")
    assert(player.val_==0 and player.predictAmount==0)
    dead,life=false,650
    send(playerEvents,"PLAYER_ALIVE")
    assert(player.val_==650)
    guid.party1=nil
    UnitHealth,UnitHealthMax,UnitIsDead,UnitIsDeadOrGhost,UnitIsConnected,UnitIsPlayer=hp,max,died,ghost,connected,players
end)
check("玩家战外隐藏开关重复修改不重复建框",function()
    DFUI:SetTempDB("Player","frameHide",true)
    local n=table.getn(created)
    for i=1,100 do
        DFUI:SetTempDB("Player","frameHide",false)
        DFUI:SetTempDB("Player","frameHide",true)
    end
    DFUI:SetTempDB("Player","frameHide",false)
    assert(table.getn(created)==n,"leaked frames "..(table.getn(created)-n))
end)

-- 施法条
CastingBarFrame=CreateFrame("Frame")
run("Cast")
local bar=DFUI.castbar
local update=bar:GetScript("OnUpdate")
check("引导忽略无关失败，打断即时显示，确认仍在引导时恢复",function()
    assert(update)
    local setup=assert(upvalue(bar:GetScript("OnEvent"),"self") or upvalue(bar:GetScript("OnEvent"),"Setup"))
    local tint
    function setup.barTexture:SetVertexColor(r,g,b) tint=r..","..g..","..b end
    local fill
    local visual=setup.UpdateBarVisual
    function setup:UpdateBarVisual(p,mode) fill=p visual(self,p,mode) end
    -- 模拟框体默认不保存透明度，淡出需要它
    local alpha=1
    function bar:SetAlpha(v) alpha=v end
    function bar:GetAlpha() return alpha end
    fire(bar,"OnEvent",10000,"Drain","SPELLCAST_CHANNEL_START")
    now=now+1 fire(bar,"OnUpdate",1)
    fire(bar,"OnEvent",nil,nil,"SPELLCAST_INTERRUPTED")
    assert(tint=="1,0,0" and setup.label==INTERRUPTED,"明确打断未立即显示")
    fire(bar,"OnEvent",nil,nil,"SPELLCAST_CHANNEL_STOP")
    assert(tint=="1,0,0" and setup.label==INTERRUPTED,"尾随停止把打断显示成成功")
    for _,ev in ipairs({"SPELLCAST_FAILED","SPELLCAST_INTERRUPTED"}) do
        fire(bar,"OnEvent",10000,"Drain","SPELLCAST_CHANNEL_START")
        local color=tint
        now=now+5 fire(bar,"OnUpdate",5)
        fire(bar,"OnEvent",nil,nil,ev)
        if ev=="SPELLCAST_FAILED" then assert(tint==color and setup.label=="Drain")
        else assert(tint=="1,0,0" and setup.label==INTERRUPTED) end
        fire(bar,"OnEvent",4000,nil,"SPELLCAST_CHANNEL_UPDATE")
        now=now+1 fire(bar,"OnUpdate",1)
        assert(math.abs(fill-.3)<.01,ev.." 之后引导条不再更新："..fill)
        assert(tint==color and setup.label=="Drain","确认仍在引导后应恢复法术")
        -- 正常结束显示成功
        fire(bar,"OnEvent",nil,nil,"SPELLCAST_CHANNEL_STOP")
        assert(fill==1 and tint=="0,1,0")
        for i=1,100 do now=now+.1 fire(bar,"OnUpdate",.1) end
        assert(not bar:IsShown(),"引导结束后施法条没有隐藏")
        -- 普通施法仍显示失败
        fire(bar,"OnEvent","Bolt",3000,"SPELLCAST_START")
        fire(bar,"OnEvent",nil,nil,ev)
        local want=ev=="SPELLCAST_FAILED" and FAILED or INTERRUPTED
        assert(tint=="1,0,0" and setup.label==want,"普通施法失败的显示："..tostring(tint).." "..tostring(setup.label))
    end
end)

check("每帧引导进度与剩余时间一致，延长或缩短都在下一帧生效",function()
    local setup=upvalue(bar:GetScript("OnEvent"),"self") or upvalue(bar:GetScript("OnEvent"),"Setup")
    fire(bar,"OnEvent",3000,"Drain","SPELLCAST_CHANNEL_START")
    for i=1,150 do now=now+.01 fire(bar,"OnUpdate",.01) end
    local halfway=setup.state.currentProgress
    fire(bar,"OnEvent",300,nil,"SPELLCAST_CHANNEL_UPDATE")
    now=now+.005 fire(bar,"OnUpdate",.005)
    local shortened=setup.state.currentProgress
    fire(bar,"OnEvent",2100,nil,"SPELLCAST_CHANNEL_UPDATE")
    now=now+.005 fire(bar,"OnUpdate",.005)
    local longer=setup.state.currentProgress
    log("METRIC: channel progress at 1.5, .295, 2.095 seconds remaining",halfway,shortened,longer)
    assert(math.abs(halfway-.5)<.001 and math.abs(shortened-.295/3)<.001 and math.abs(longer-2.095/3)<.001)
end)
check("短读条、退条、失败后倒计时和换区",function()
    local setup=upvalue(bar:GetScript("OnEvent"),"self") or upvalue(bar:GetScript("OnEvent"),"Setup")
    fire(bar,"OnEvent","Bolt",250,"SPELLCAST_START")
    now=now+.125 fire(bar,"OnUpdate",.125)
    local short=setup.state.currentProgress
    fire(bar,"OnEvent","Bolt",2000,"SPELLCAST_START")
    now=now+1 fire(bar,"OnUpdate",1)
    fire(bar,"OnEvent",500,nil,"SPELLCAST_DELAYED")
    now=now+.005 fire(bar,"OnUpdate",.005)
    local pushed=setup.state.currentProgress
    log("METRIC: short cast and pushback",short,pushed)
    assert(math.abs(short-.5)<.001 and math.abs(pushed-.505/2)<.001)
    for _,eventName in ipairs({"SPELLCAST_INTERRUPTED","SPELLCAST_STOP","PLAYER_DEAD","PLAYER_LEAVING_WORLD"}) do
        fire(bar,"OnEvent","Bolt",2500,"SPELLCAST_START")
        fire(bar,"OnUpdate",.005)
        assert(setup._lastTimeStr=="2.5")
        fire(bar,"OnEvent",nil,nil,eventName)
        assert(not setup.state.casting and not setup._lastTimeStr,eventName.." retained the timer")
        if eventName=="PLAYER_DEAD" or eventName=="PLAYER_LEAVING_WORLD" then
            assert(not bar:IsShown() and not DFUI.activeScripts.CastbarScript)
            fire(bar,"OnEvent","Bolt",2500,"SPELLCAST_START")
            fire(bar,"OnEvent",2500,"Drain","SPELLCAST_CHANNEL_START")
            local stale=bar:IsShown() or setup.state.casting or setup.state.channeling
            fire(bar,"OnEvent",nil,nil,eventName=="PLAYER_DEAD" and "PLAYER_ALIVE" or "PLAYER_ENTERING_WORLD")
            assert(not stale,eventName.." allowed a late start")
            fire(bar,"OnEvent","Bolt",2500,"SPELLCAST_START")
            assert(bar:IsShown() and setup.state.casting,"fresh cast blocked after "..eventName)
            fire(bar,"OnEvent",nil,nil,"SPELLCAST_STOP")
        end
    end
end)

if table.getn(failed)>0 then
    for _,s in ipairs(failed) do log("FAIL: "..s) end
    error(table.getn(failed).." 项失败，"..passed.." 项通过",0)
end
log("PASS: resisted recasts, procs, party slots, shapeshift, pet caps, target faction and channel bar ("..passed..")")
