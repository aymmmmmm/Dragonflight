-- 在插件根目录用 Lua 5.0.3 运行：lua tests/perf_equiv.lua [zhCN|enUS]
-- 检查五处性能改写：结果与完整计算相同，并且确实省掉了重复工作。
-- 名称以“省”开头的用例只有改写后才能通过，其余用例改写前后都应通过。
local log=print
SUPERWOW_VERSION="1.5"
SPELLRESISTSELFOTHER="Your %s was resisted by %s."
SPELLLOGSELFOTHER="Your %s hits %s for %d."
AURAADDEDOTHERHARMFUL="%s is afflicted by %s."
SpellInfo=function() end
local file=assert(io.open("tests/ui_layout.lua"))
local source=file:read("*a") file:close()
local cut=assert(string.find(source,"-- 07:",1,true))
local run=assert(loadstring(string.sub(source,1,cut-1).."\nreturn run"))()

local now=1000
GetTime=function() return now end
local L,C,U=DFUI_Libs.libdebuff,DFUI_Libs.libcast,DFUI_Libs.libunitscan
local created={}
local create=CreateFrame
function CreateFrame(kind,name,parent,template)
    local f=create(kind,name,parent,template)
    table.insert(created,f)
    return f
end
local function upvalue(fn,want)
    local i=1
    while true do
        local name,value=debug.getupvalue(fn,i)
        if not name then return nil end
        if name==want then return value,i end
        i=i+1
    end
end
local passed,failed=0,{}
local function check(label,fn)
    local ok,err=pcall(fn)
    if ok then passed=passed+1 else table.insert(failed,label..": "..tostring(err)) end
end
local function same(got,want,label)
    if got~=want then error((label or "").." 应为 "..tostring(want).."，实际 "..tostring(got),2) end
end

---------------------------------------------------------------------
-- 1. 减益快照
---------------------------------------------------------------------
local withGuid=true
local guid,debuffs={},{}
local names={P="Me",M="Mob",N="Other",O="Mob"}
-- 103 与 100 同名不同图标，104 与 100 同图标不同名，105 没有时长数据
local spells={
    [100]={"Corruption","Icons\\Corr"},[101]={"Immolate","Icons\\Immo"},[102]={"Moonfire","Icons\\Moon"},
    [103]={"Corruption","Icons\\Corr2"},[104]={"Siphon Life","Icons\\Corr"},[105]={"Unknown Effect","Icons\\Unknown"},
}
UnitExists=function(u)
    if guid[u] then return 1,withGuid and guid[u] or nil end
    if withGuid and names[u] then return 1,u end
end
UnitName=function(u) return names[guid[u] or u] end
UnitLevel=function() return 60 end
UnitIsUnit=function(a,b) return guid[a]~=nil and guid[a]==guid[b] end
SpellInfo=function(id) if spells[id] then return spells[id][1],"Rank 7",spells[id][2] end end
UnitDebuff=function(u,i)
    local d=debuffs[guid[u] or u] d=d and d[i]
    if d then return spells[d.id][2],d.stacks,d.dtype end
end
local scanner=assert(upvalue(L.Snapshot,"scanner"))
function scanner:SetUnitDebuff(u,i) self.row=debuffs[guid[u] or u][i] end
function scanner:GetLine() if self.row then return spells[self.row.id][1],"Rank 7" end end
local consumers=assert(upvalue(C.Listen,"consumers"))
local function send(ev,a,b)
    if not rawget(L,ev) then return end
    this,event,arg1,arg2=L,ev,a,b
    L:GetScript("OnEvent")()
end
local function cast(caster,victim,id)
    for _,fn in ipairs(consumers) do fn(caster,victim,"CAST",id,0) end
end
local function press(id)
    L:AddPending(UnitName("target"),60,spells[id][1],L:GetDuration(spells[id][1],"Rank 7"),"player",withGuid and guid.target or nil)
end
local function debuff(id,stacks) return {id=id,stacks=stacks or 1,dtype="Magic"} end
local function reset(mode)
    now=now+1000
    withGuid=mode
    guid,debuffs={player="P"},{M={},N={},O={}}
    send("PLAYER_ENTERING_WORLD")
    L.debuffs,L.targetTimerChanged,L.finisher={},nil,nil
    local _,i=upvalue(L.RevertLastAction,"lastSpell") debug.setupvalue(L.RevertLastAction,i,nil)
end
local function snaps() return (upvalue(L.Snapshot,"snapshots")) end
-- 把插件保存的全部计时状态写成文字。编号按首次出现排列，用来核对各处引用的是不是同一条记录。
local function dump(out,base)
    local ids,n={},0
    local function rec(r)
        if not r then return "-" end
        if ids[r] then return "#"..ids[r] end
        n=n+1 ids[r]=n
        return "#"..n..string.format("[%s %.2f %s %s %s %s %s]",tostring(r.effect),(r.start or base)-base,tostring(r.duration),
            tostring(r.caster),tostring(r.exact),tostring(r.input),tostring(r.lastBurn and r.lastBurn-base))
    end
    local S=snaps()
    for _,key in ipairs({"target","party1","mouseover","M","N","O"}) do
        local s=S[key]
        if s then
            table.insert(out,string.format("%s@%.2f %s",key,s.time-base,tostring(L.targetEffects==s.effects)))
            for _,r in ipairs(s) do
                table.insert(out,r.texture.." "..r.stacks.." "..tostring(r.dtype).." "..tostring(r.effect).." "..tostring(r.rank).." "..tostring(r.ambiguous).." "..rec(r.record))
            end
            for _,tex in ipairs({"Corr","Corr2","Immo","Moon","Unknown"}) do table.insert(out,rec(s.effects["Icons\\"..tex])) end
        end
        for _,name in ipairs({"Corruption","Immolate","Moonfire","Siphon Life","Unknown Effect"}) do
            local r=L.debuffsByGuid[key] and L.debuffsByGuid[key][name]
            if r then table.insert(out,key.."/"..name..rec(r)) end
        end
    end
    table.insert(out,tostring(L.targetTimerChanged).." "..rec(L.targetCast))
    L.targetTimerChanged=nil
    return out
end
local kinds={}
-- 按随机种子执行一段操作，每一步之后记录全部状态和各查询接口的返回值
local function play(seed,mode)
    reset(mode)
    local base=now
    math.randomseed(seed)
    local function pick(list) return list[math.random(1,table.getn(list))] end
    local ids={100,100,101,101,102,103,104,105}
    local out={}
    guid.target="M" send("PLAYER_TARGET_CHANGED")
    for step=1,60 do
        now=now+pick({0,.1,.2,.36,.36,.5,1,3,12})
        local g=pick({"M","M","M","N","O"})
        local list=debuffs[g]
        local op=math.random(1,16)
        if op<=2 then
            if table.getn(list)<16 then table.insert(list,math.random(1,table.getn(list)+1),debuff(pick(ids))) end
        elseif op==3 then if list[1] then table.remove(list,math.random(1,table.getn(list))) end
        elseif op==4 then if list[1] then local d=pick(list) d.stacks=d.stacks+1 end
        elseif op==5 then debuffs[g]={}
        elseif op==6 then guid.target=pick({"M","N","O"}) send("PLAYER_TARGET_CHANGED")
        elseif op==7 then press(pick(ids))
        elseif op==8 then send("SPELLCAST_STOP")
        elseif op==9 and mode then cast(pick({"P","P","X"}),g,pick(ids))
        elseif op==10 and mode then local id=pick(ids) L:CastEffect(g,pick({"P","X"}),id,spells[id][1],"Rank 7",18,true)
        elseif op==11 or op==12 then send("CHAT_MSG_SPELL_SELF_DAMAGE","Your "..spells[pick(ids)][1].." was resisted by "..names[g]..".")
        elseif op==13 then send("UNIT_AURA",pick({"target","party1",mode and g or "target"}))
        elseif op==14 then send("CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE",names[g].." is afflicted by "..spells[pick(ids)][1]..".")
        elseif op==15 then guid.party1=pick({"M","N","O"})
        elseif op==16 then
            -- 模拟燃烧缩短献祭：直接改记录里的时长
            local s=snaps()[mode and g or "target"]
            for _,r in ipairs(s or {}) do if r.record then r.record.duration=math.max(0,r.record.duration-3) end end
        end
        for _,u in ipairs({"target","party1"}) do
            if guid[u] then for i=1,table.getn(debuffs[guid[u]])+1 do
                local a,b,c,d,e,f,t,w=L:UnitDebuff(u,i)
                table.insert(out,string.format("%s %s %s %s %s %s %.2f %s",tostring(a),tostring(b),tostring(c),tostring(d),tostring(e),tostring(f),t or -9,tostring(w)))
            end end
        end
        if mode then L:Snapshot(g,g) end
        dump(out,base)
    end
    return out
end
-- 让 Snapshot 每次都走完整重建，作为对照
local function rebuildAlways(fn)
    local old,i=upvalue(L.Snapshot,"unchanged")
    if i then debug.setupvalue(L.Snapshot,i,function() return false end) end
    local ok,err=pcall(fn)
    if i then debug.setupvalue(L.Snapshot,i,old) end
    if not ok then error(err,0) end
end
for _,mode in ipairs({true,false}) do
    local label=mode and "有 GUID" or "没有 GUID"
    check("减益快照与每次重建一致（"..label.."）",function()
        local reused,seen=0,0
        local fn,i=upvalue(L.Snapshot,"unchanged")
        for seed=1,150 do
            if i then debug.setupvalue(L.Snapshot,i,function(a,b,c,d)
                local r=fn(a,b,c,d) seen=seen+1 if r then reused=reused+1 end return r
            end) end
            local got,want=play(seed,mode)
            if i then debug.setupvalue(L.Snapshot,i,fn) end
            rebuildAlways(function() want=play(seed,mode) end)
            same(table.getn(got),table.getn(want),"种子 "..seed)
            for k=1,table.getn(got) do same(got[k],want[k],"种子 "..seed.." 第 "..k.." 行") end
            -- 供改写前后两个版本之间比对
            if PERF_TRACE then for k=1,table.getn(got) do PERF_TRACE(got[k]) end end
        end
        if i then assert(reused>200 and seen-reused>200,"两种路径都要走到："..reused.."/"..seen) end
    end)
end
local function ready(mode,list)
    reset(mode)
    debuffs.M=list guid.target="M"
    send("PLAYER_TARGET_CHANGED")
    return L:Snapshot("target",mode and "M" or nil)
end
for _,mode in ipairs({true,false}) do
    check("省：减益没变时沿用同一张表（"..(mode and "有" or "没有").." GUID）",function()
        local g=mode and "M" or nil
        local first=ready(mode,{debuff(100),debuff(101),debuff(105)})
        now=now+.4
        same(L:Snapshot("target",g),first,"第一次到期")
        same(first.time,now,"时间")
        now=now+.4
        same(L:Snapshot("target",g),first,"第二次到期")
        same(L.targetEffects,first.effects,"目标计时表")
        -- 事件触发的强制刷新和内容变化都要重建
        assert(L:Snapshot("target",g,true)~=first,"强制刷新没有重建")
        local last=snaps()[g or "target"]
        now=now+.4 debuffs.M[2].stacks=3
        assert(L:Snapshot("target",g)~=last,"层数变化没有重建")
        same(L:Snapshot("target",g)[2].stacks,3,"层数")
    end)
end
check("减益刷新、到期和同名减益",function()
    ready(true,{debuff(100)})
    cast("P","M",100)
    now=now+.4 local s=L:Snapshot("target","M")
    local r=s[1].record
    same(r and r.start,now-.4,"首次施放")
    now=now+5 cast("P","M",100) now=now+.4
    s=L:Snapshot("target","M") same(s[1].record.start,now-.4,"补施法")
    now=now+18 s=L:Snapshot("target","M")
    same(s[1].record,nil,"到期") same(s.effects["Icons\\Corr"],nil,"到期")
    cast("P","M",100) debuffs.M[2]=debuff(103) now=now+.4
    s=L:Snapshot("target","M")
    assert(s[1].ambiguous and s[2].ambiguous and not s[1].record,"同名减益")
    -- 同名期间又有施法，记录同样要清掉
    cast("X","M",100) now=now+.4 L:Snapshot("target","M")
    same(L.debuffsByGuid.M.Corruption,nil,"同名期间的记录")
end)
check("两个减益同一图标时，目标计时取靠后的一格",function()
    ready(true,{debuff(100),debuff(104)})
    L:CastEffect("M","P",104,"Siphon Life","Rank 7",30,true)
    now=now+.4 L:Snapshot("target","M")
    -- 施法会直接改计时表，下一次刷新要改回靠后那一格的记录
    L:CastEffect("M","P",100,"Corruption","Rank 7",18,true)
    now=now+.4
    local s=L:Snapshot("target","M")
    same(L.targetEffects["Icons\\Corr"],s[2].record,"目标计时")
    same(s[2].record.effect,"Siphon Life","靠后一格")
end)
check("撤销后沿用的快照保留已恢复的计时",function()
    ready(true,{debuff(100)})
    cast("P","M",100)
    local start=now
    now=now+10 L:Snapshot("target","M")
    now=now+.4 local kept=L:Snapshot("target","M")
    cast("P","M",100)
    now=now+.4 same(L:Snapshot("target","M")[1].record.start,now-.4,"补施法")
    send("CHAT_MSG_SPELL_SELF_DAMAGE","Your Corruption was resisted by Mob.")
    for i=1,3 do
        same(L:Snapshot("target","M")[1].record.start,start,"撤销后第 "..i.." 次")
        same(L.targetEffects["Icons\\Corr"].start,start,"目标计时 "..i)
        now=now+.4
    end
    assert(kept)
end)
check("没有旧记录时撤销，恢复快照里原来的估计",function()
    ready(true,{})
    debuffs.M={debuff(100)} now=now+.4
    local shown=L:Snapshot("target","M")[1].record
    assert(shown and not L.debuffsByGuid.M,"应只有快照里的估计")
    now=now+2 cast("P","M",100) now=now+.4 L:Snapshot("target","M")
    send("CHAT_MSG_SPELL_SELF_DAMAGE","Your Corruption was resisted by Mob.")
    for i=1,3 do now=now+.4 same(L:Snapshot("target","M")[1].record,shown,"撤销后第 "..i.." 次") end
end)
check("没有 GUID 时认领待确认的施法",function()
    ready(false,{debuff(101)})
    press(101) L:PersistPending() local start=now
    debuffs.M={debuff(101)} now=now+.4
    -- 先前的献祭计时未知，补施法后仍是同一格
    L:Snapshot("target")
    debuffs.M={} now=now+.4 L:Snapshot("target")
    press(101) L:PersistPending() start=now
    debuffs.M={debuff(101)} now=now+.4
    local r=L:Snapshot("target")[1].record
    assert(r and r.caster=="player" and r.start==start and not L.targetCast,"首次认领")
    now=now+5 L:Snapshot("target")
    press(101) L:PersistPending() start=now now=now+.4
    r=L:Snapshot("target")[1].record
    assert(r.start==start and not L.targetCast,"同一格补施法")
end)

---------------------------------------------------------------------
-- 2. 战斗日志
---------------------------------------------------------------------
local unique=U.Unique
U.Unique=function() return true end
local spellTable=assert(upvalue(C.Log,"spells"))
local stops=assert(upvalue(C.Log,"interrupts"))
local someSpell=assert(next(spellTable))
local someStop=assert(next(stops))
local function patterns()
    C.patterns={}
    C:Compile("%s begins to cast %s.",1,2,"start")
    C:Compile("%s begins to perform %s.",1,2,"start")
    C:Compile("%s 打断了 %s 的 %s。",2,3,"stop")
    C:Compile("%s is afflicted by %s.",1,2)
    C:Compile("%s's %s hits %s for %d.",3,2)
    -- 本地化文本会调换参数顺序
    C:Compile("%2$s受到了%1$s的伤害",2,1)
end
check("匹配的战斗日志处理结果不变",function()
    local calls={}
    local set,clear=C.Set,C.Clear
    C.Set=function(_,key,name) table.insert(calls,"set "..key.." "..name) end
    C.Clear=function(_,key,a) table.insert(calls,"clear "..key.." "..tostring(a)) end
    patterns()
    local ok,err=pcall(function()
        for _,line in ipairs({
            {"Mob begins to cast "..someSpell..".","clear n:Mob nil;set n:Mob "..someSpell},
            {"Mob begins to cast Nothing Known.","clear n:Mob nil"},
            {"甲 打断了 Mob 的 火球术。","clear n:Mob 火球术"},
            {"Mob is afflicted by "..someStop..".","clear n:Mob nil"},
            {"Mob is afflicted by Nothing Known.",""},
            {"Ann's "..someStop.." hits Mob for 12.","clear n:Mob nil"},
            {"Mob受到了"..someStop.."的伤害","clear n:Mob nil"},
            {"Mob gains nothing",""},{"",""},
        }) do
            calls={} C:Log(line[1])
            same(table.concat(calls,";"),line[2],line[1])
        end
        calls={} C:Log(nil) same(table.getn(calls),0,"空消息")
    end)
    C.Set,C.Clear=set,clear
    if not ok then error(err,0) end
end)
check("省：不匹配的战斗日志不新建表",function()
    patterns()
    collectgarbage() local limit=2000000 collectgarbage(limit)
    local before=gcinfo()
    for i=1,2000 do C:Log("Ann hits Someone for 100 points.") end
    local used=gcinfo()-before
    collectgarbage()
    assert(used<20,"2000 条日志产生了 "..used.." KB")
end)
U.Unique=unique

---------------------------------------------------------------------
-- 3. 单位解析
---------------------------------------------------------------------
do
    local resolve=assert(DFUI.ResolveToTrueUnit)
    local env=DFUI:GetEnv()
    -- 每个单位指向一个对象；player 表示是玩家，visible 表示在视野内
    local tokens={player="me",pet="mypet",party1="ann",party2="far",partypet1="annpet",raid1="me",raid2="ann",raid3="far",raid4="charmed",
        raid7="cat",raidpet2="annpet"}
    local objects={me={1,1},mypet={nil,1},ann={1,1},far={1,nil},annpet={nil,1},charmed={1,1},cat={1,1},
        boss={nil,1},enemy={1,1},enemypet={nil,1},stranger={1,1},farboss={nil,nil}}
    local compared,raid=0,40
    local saved={UnitExists,UnitIsUnit,UnitIsPlayer,UnitIsVisible,GetNumRaidMembers,UnitHealth,UnitHealthMax}
    UnitExists=function(u) return tokens[u] and 1 end
    UnitIsUnit=function(a,b) compared=compared+1 return tokens[a] and tokens[a]==tokens[b] and 1 or nil end
    -- 视野外的队友按最不利的情况处理：客户端答不出是不是玩家
    UnitIsPlayer=function(u) local o=objects[tokens[u]] return o and o[2] and o[1] end
    UnitIsVisible=function(u) local o=objects[tokens[u]] return o and o[2] end
    GetNumRaidMembers=function() return raid end
    UnitHealth=function(u) return (u=="target" or u=="mouseover") and 60 or 3000 end
    UnitHealthMax=function(u) return (u=="target" or u=="mouseover") and 100 or 4000 end
    -- 逐个比对全部单位的完整算法
    local function full(u)
        if not UnitExists(u) then return nil end
        if UnitIsUnit(u,"player") then return "player" end
        if UnitIsUnit(u,"pet") then return "pet" end
        for i=1,4 do if UnitExists("party"..i) and UnitIsUnit(u,"party"..i) then return "party"..i end end
        if GetNumRaidMembers()>0 then
            for i=1,40 do if UnitExists("raid"..i) and UnitIsUnit(u,"raid"..i) then return "raid"..i end end
        end
    end
    check("单位解析与逐个比对一致",function()
        local wanted={me="player",mypet="pet",ann="party1",far="party2",charmed="raid4",cat="raid7"}
        for _,n in ipairs({40,0}) do
            raid=n
            for who in pairs(objects) do
                tokens.target=who
                local want=full("target")
                same(resolve("target"),want,who.." 团队 "..n)
                if n>0 then same(want,wanted[who],who) end
                local cur,max,status=env.GetUnitRealHealth("target")
                if want then same(cur,3000,who) same(max,4000,who) same(status,"real",who)
                else same(max==100 and cur==60 and status=="percent",true,who) end
            end
            for _,u in ipairs({"partypet1","raidpet2","raid7","party2","pet"}) do same(resolve(u),full(u),u) end
        end
        raid=40 tokens.target=nil
        same(resolve("target"),nil,"没有目标")
    end)
    check("省：非玩家目标不再逐个比对",function()
        raid=40
        for _,who in ipairs({"boss","enemypet","annpet"}) do
            tokens.target=who compared=0
            same(resolve("target"),nil,who)
            same(compared,2,who.." 的比对次数")
        end
    end)
    UnitExists,UnitIsUnit,UnitIsPlayer,UnitIsVisible,GetNumRaidMembers,UnitHealth,UnitHealthMax=unpack(saved,1,7)
end

---------------------------------------------------------------------
-- 4. 光环计时
---------------------------------------------------------------------
do
    local scans,current=0,nil
    local buffs={
        {tex="Icons\\Timed",name="Power Word: Fortitude",left=100},
        {tex="Icons\\Aura",name="Devotion Aura",left=0},
        {tex="Icons\\None",name="No Data"},
        {tex="Icons\\Long",name="Long",left=90000},
        {tex="Icons\\Named",name="Devotion Aura",left=50},
    }
    GetPlayerBuff=function(i) return buffs[i+1] and i or -1 end
    GetPlayerBuffTexture=function(i) return buffs[i+1].tex end
    GetPlayerBuffTimeLeft=function(i) return buffs[i+1].left end
    CooldownFrame_SetTimer=function() end
    DFUI_Libs.libtipscan.GetScanner=function()
        return {SetUnitBuff=function() end,SetPlayerBuff=function(_,i) scans=scans+1 current=buffs[i+1] end,
            GetLine=function() return current and current.name end}
    end
    guid={player="P"} debuffs={}
    PetFrame=PetFrame or CreateFrame("Frame","PetFrame")
    created={}
    run("Auras")
    local refresh
    for _,f in ipairs(created) do
        local fn=f:GetScript("OnUpdate")
        refresh=refresh or fn and upvalue(fn,"RefreshTimers")
    end
    assert(refresh)
    local durations=assert(upvalue(upvalue(refresh,"IsPermanentPlayerBuff"),"buffDurations"))
    durations["Devotion Aura"]=0
    local function button(tex)
        local text=create("Frame")
        return {icon={GetTexture=function() return tex end},timer=text,IsShown=function() return 1 end,
            GetWidth=function() return 20 end}
    end
    local function show(i) local b=button(buffs[i].tex) scans=0 refresh({b},1,"player",false) return b,scans end
    check("光环计时结果不变",function()
        local b=show(1) same(b.timerStart,now,"有时长") same(b.timerDuration,100,"有时长")
        for i,label in pairs({[2]="无时长",[3]="没有剩余时间",[4]="超过一天",[5]="数据标为永久"}) do
            b=show(i) same(b.timerStart,nil,label) same(b.timerDuration,nil,label)
        end
        b=button("Icons\\Missing") refresh({b},1,"player",false) same(b.timerStart,nil,"图标对不上")
    end)
    check("省：无时长的光环不扫描提示框",function()
        local _,n=show(2) same(n,0,"无时长")
        _,n=show(3) same(n,0,"没有剩余时间")
        _,n=show(4) same(n,0,"超过一天")
        _,n=show(5) same(n,1,"有剩余时间仍要核对名称")
    end)
end

---------------------------------------------------------------------
-- 5. 高频钩子的参数兼容与冷却来源
---------------------------------------------------------------------
do
    local env=DFUI:GetEnv()
    local hook,report=env.hooksecurefunc,DFUI.ReportError
    local trace
    local function note(tag,...)
        local s=tag..":"
        for i=1,arg.n do s=s..tostring(arg[i]).."," end
        table.insert(trace,s)
    end
    -- 依次安装原函数、其他插件的旧钩子、DFUI 的两个钩子和其他插件之后的钩子。
    local function sequence()
        trace={}
        local obj={}
        DFUI.ReportError=function(_,name,err) note("报错",name,(string.gsub(tostring(err),"^.-:%d+: ",""))) end
        function obj.F(a,b,c,d,e)
            note("原函数",this,a,b,c,d,e)
            if a=="error" then error("原函数出错",0) end
            if a=="none" then return end
            return a,nil,c,false,e
        end
        local native=obj.F
        obj.F=function(a,b,c,d,e) note("旧钩子",a,b,c,d,e) return native(a,b,c,d,e) end
        local function after(a,b,c,d,e) note("后",this,a,b,c,d,e) if b=="bad" then error("观察函数出错",0) end end
        local function before(a,b,c,d,e) note("前",this,a,b,c,d,e) if b=="bad" then error("观察函数出错",0) end end
        hook("F",after,true,obj)
        local once=obj.F
        hook("F",after,true,obj)
        same(obj.F,once,"重复安装")
        same(DFUI.hooks[once].func,after,"安装记录")
        hook("F",before,false,obj)
        local mine=obj.F
        hook("F",after,true,obj)
        same(obj.F,mine,"隔层重复安装")
        obj.F=function(a,b,c,d,e) note("后来的钩子",a,b,c,d,e) return mine(a,b,c,d,e) end
        local oldThis=this
        for i,t in ipairs({{},{1},{nil,2},{1,nil,3,nil,5},{"none"},{"x","bad",false},{"error",1},{button=1,"ACTIONBUTTON"},{100,30,1,1}}) do
            this="按钮"..i
            note("返回",pcall(obj.F,t[1],t[2],t[3],t[4],t[5]))
        end
        this=oldThis
        return table.concat(trace,"\n")
    end
    check("钩子的次数、顺序、参数、返回值和错误隔离不变",function()
        local want=sequence()
        assert(string.find(want,"报错:F,观察函数出错",1,true) and string.find(want,"返回:false,原函数出错",1,true),want)
        assert(string.find(want,"后来的钩子",1,true)<string.find(want,"前:",1,true))
        assert(string.find(want,"前:",1,true)<string.find(want,"旧钩子:",1,true))
        assert(string.find(want,"原函数:",1,true)<string.find(want,"后:",1,true))
    end)
    DFUI.ReportError=report

    -- 预热后调用 n 次，返回平均每次分配的字节数。
    local function bytes(n,fn)
        fn()
        collectgarbage()
        local top=gcinfo()
        collectgarbage(top+200000)
        local from=gcinfo()
        for i=1,n do fn() end
        local used=(gcinfo()-from)*1024/n
        collectgarbage(0)
        return used
    end
    local function capture(...) return arg end
    check("前置和后置钩子保留参数、返回值和末尾 nil",function()
        for _,append in ipairs({true,false}) do
            local seen
            local obj={F=function(...) return unpack(arg) end}
            hook("F",function(...) seen=arg end,append,obj)
            local ret=capture(obj.F(1,nil,3,false,nil,6,nil))
            for _,values in ipairs({seen,ret}) do
                same(values.n,7) same(values[2],nil) same(values[4],false) same(values[6],6) same(values[7],nil)
            end
        end
    end)

    local calls,received=0
    CooldownFrame_SetTimer=function(...) calls=calls+1 received=arg.n return calls,nil,"尾值",false,nil,arg[6],nil end
    run("Cooldowns")
    local set=CooldownFrame_SetTimer
    local parents,cds={ActionButton1="blizzard",DFUI_TestButton="dfui",OtherAddonButton="foreign"},{}
    for key in pairs(parents) do
        local name=key -- Lua 5.0 的循环变量由各次循环的闭包共用。
        local parent=CreateFrame("Button",name.."Perf")
        parent.GetName=function(self) self.asked=(self.asked or 0)+1 return name end
        parent.GetFrameLevel=function() return 1 end
        local cd=CreateFrame("Model",nil,parent)
        cd.GetParent=function() return parent end
        cds[name]=cd
    end
    local db=DFUI.tempDB.Cooldowns
    db.showText=true
    check("冷却来源判断结果不变",function()
        for name,kind in pairs(parents) do
            local before=calls
            for i=1,3 do
                local a,b,c=set(cds[name],now,30,1)
                same(received,4)
                same(a,before+i,"原函数次数") same(b,nil) same(c,"尾值")
                same(cds[name].cdText.kind,kind,name)
                same(cds[name].cdText.start,now,"开始时间") same(cds[name].cdText.duration,30,"时长")
            end
        end
        -- 显式指定的来源可以随时改变，并始终优先。
        local cd=cds.OtherAddonButton
        local ret=capture(set(cd,now,30,1,nil,"扩展"))
        same(received,6) same(ret.n,7) same(ret[6],"扩展")
        cd.dfuiSource="blizzard" set(cd,now,30,1) same(cd.cdText.kind,"blizzard")
        cd.dfuiSource=nil set(cd,now,30,1) same(cd.cdText.kind,"foreign")
    end)
    check("省：冷却来源每个框体只判断一次",function()
        for name in pairs(parents) do same(cds[name]:GetParent().asked,1,name) end
    end)
    check("没有数字的冷却更新不额外分配来源表",function()
        local cd=cds.ActionButton1
        local used=bytes(4000,function() set(cd,0,0,0) end)
        local obj={F=function(...) return 1,nil,"尾值",false,nil,arg[6],nil end}
        hook("F",function() end,false,obj)
        local baseline=bytes(4000,function() obj.F(cd,0,0,0) end)
        assert(used<=baseline+2,"每次额外分配 "..(used-baseline).." 字节")
    end)
end

if table.getn(failed)>0 then
    for _,s in ipairs(failed) do log("FAIL: "..s) end
    error(table.getn(failed).." 项失败，"..passed.." 项通过",0)
end
log("PASS: snapshot reuse, combat log, unit resolving, aura timers and hook compatibility ("..passed..")",arg and arg[1] or "")
