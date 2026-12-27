-- Combat data lives for the UI session. Windows share read-only ranking views.
DFUI:NewDefaults("Meter",{enabled={true}})
local M={windows={},members={},units={},classes={},history={}}
DFUI.Meter=M
local function L(c,e) if GetLocale()=="enUS" then return e end return DFUI.L(c) end
M.L=L
M.labels={
    damage=L("伤害量","Damage Done"), dps="DPS", taken=L("承受伤害","Damage Taken"),
    avoid=L("可避免伤害","Avoidable Damage Taken"), enemy=L("敌方承受伤害","Enemy Damage Taken"),
    healing=L("治疗量","Healing Done"), hps="HPS", raw=L("总治疗量","Raw Healing"),
    over=L("过量治疗","Overhealing"), absorbed=L("受到吸收保护","Absorbs Received"),
    interrupts=L("打断","Interrupts"), dispels=L("驱散","Dispels"), deaths=L("死亡","Deaths"),
    threat=L("实时仇恨","Live Threat")
}
M.groups={
    {L("伤害","Damage"),"damage","dps","taken","avoid","enemy"},
    {L("治疗","Healing"),"healing","hps","raw","over","absorbed"},
    {L("行动","Actions"),"interrupts","dispels","deaths"}
}
M.hints={
    threat=L("切换目标后可能短暂留空。服务器回包不含目标，延迟可能影响排名。",
        "Switching targets may briefly clear the list. Replies omit the target, so delays can affect rankings."),
    avoid=L("只计环境伤害和已标记的技能","Environment and listed abilities only"),
    absorbed=L("按受益者统计已知吸收量","Known amounts by recipient"),
    healing=L("按损失生命值估算，不含吸收","Estimated from missing health, excludes shields"),
    dispels=L("移除日志未提供驱散者","Removal messages omit the caster"),
    enemy=L("按敌人名称合并","Enemies grouped by name")
}
M.hints.hps=M.hints.healing
M.hints.over=M.hints.healing
M.auto=L("普通攻击","Melee")
M.unknown=L("来源未知","Unknown source")
M.avoidable={["Rain of Fire"]=true,["火焰之雨"]=true,["Void Zone"]=true,["虚空领域"]=true,
    ["Shadow Fissure"]=true,["暗影裂隙"]=true}
-- A long session can accumulate unique NPC, pet and death-message strings.
-- Keep existing rows exact. Fold only new overflow keys into visible totals.
local otherEnemy=L("<其他敌人>","<Other enemies>")
local otherActor=L("<其他成员>","<Other members>")
local otherDetail=L("<其他明细>","<Other details>")
local function segment() return {elapsed=0,stats={},counts={},detailCount=0} end
function M:Reset()
    self.current,self.overall,self.history=segment(),segment(),{}
    self.active,self.last,self.dead,self.lastHit,self.outSince=nil,nil,{},{},nil
    self.serial=0
    for _,w in ipairs(self.windows) do
        if type(w.scope)=="table" then w.scope="current" end
        w.selected,w.offset,w.scroll=nil,0,0
    end
    self:ClearThreat()
    self.dirty=true
end

-- A name can represent multiple pets. Only merge a pet when its owner is unambiguous.
function M:Roster()
    local units,members,actors,pets={},{},{},{}
    self.classes={}
    local function member(u,pet)
        local name=UnitName(u)
        if not name or name==UNKNOWN or not UnitExists(u) then return end
        local _,class=UnitClass(u)
        self.classes[name]=class
        units[name],members[name]=u,name
        table.insert(actors,u)
        if UnitExists(pet) then
            table.insert(actors,pet)
            local p=UnitName(pet)
            if p and p~=UNKNOWN then
                if pets[p] and pets[p]~=name then pets[p]=false
                elseif pets[p]==nil then pets[p],units[p]=name,pet end
            end
        end
    end
    self.player=UnitName("player")
    member("player","pet")
    local raid=GetNumRaidMembers()
    if raid>0 then
        for i=1,raid do member("raid"..i,"raidpet"..i) end
    else
        for i=1,GetNumPartyMembers() do member("party"..i,"partypet"..i) end
    end
    for p,owner in pairs(pets) do
        if not members[p] then
            members[p]=owner
            if not owner then units[p]=nil end
        end
    end
    self.units,self.members,self.actors=units,members,actors
    if self.dead then
        for name in pairs(self.dead) do if members[name]~=name then self.dead[name]=nil end end
        for name in pairs(self.lastHit) do if members[name]~=name then self.lastHit[name]=nil end end
    end
    if self.threat then
        for name in pairs(self.threat) do
            if not members[name] then self.threat[name]=nil end
        end
    end
    self.dirty=true
end
function M:Owner(name)
    if not name then return end
    if self.members[name] then return self.members[name] end
    local _,_,owner=string.find(name,"%(([^()]+)%)$")
    if owner and self.members[owner]==owner then return owner end
end

function M:Begin(now)
    if self.active then return end
    if self.current.id then
        table.insert(self.history,1,self.current)
        if table.getn(self.history)>10 then
            local expired=table.remove(self.history)
            for _,w in ipairs(self.windows) do
                if w.scope==expired then w.scope="current" w.selected=nil end
            end
        end
        self.current=segment()
        for _,w in ipairs(self.windows) do
            if w.scope=="current" then w.selected,w.offset=nil,0 end
        end
    end
    self.serial=self.serial+1
    self.current.id=self.serial
    self.active,self.last,self.outSince=now,now,nil
    self.lastHit,self.dead={},{}
    self.dirty=true
end
function M:Finish(now)
    if not self.active then return end
    self.current.elapsed=math.max(1,now-self.active)
    self.overall.elapsed=self.overall.elapsed+self.current.elapsed
    self.active=nil
    self.dirty=true
end
function M:Duration(s,now)
    local active=self.active and (s==self.current or s==self.overall)
    return math.max(1,s.elapsed+(active and (now-self.active) or 0))
end
function M:Combat(now)
    local fighting=false
    for _,u in ipairs(self.actors) do
        if UnitAffectingCombat(u) then fighting=true break end
    end
    if self.fighting~=fighting then self.fighting=fighting self.dirty=true end
    if fighting then
        self.outSince=nil
    elseif self.active then
        self.outSince=self.outSince or now
        -- Allow trailing deaths and one-shot kills without charging idle time.
        if now-math.max(self.outSince,self.last)>=1 then
            self:Finish(math.max(self.outSince,self.last))
            self.outSince=nil
        end
    end
end

local function add(s,key,name,spell,n)
    local stats=s.stats
    local list=stats[key]
    if not list then list={} stats[key]=list end
    local row=list[name]
    if not row then
        local count=s.counts[key] or 0
        if count>=(key=="enemy" and 1024 or 512) and name~=M.player then
            name=key=="enemy" and otherEnemy or otherActor
            row=list[name]
        end
        if not row then
            row={name=name,value=0,details={},count=0,class=M.classes[name]}
            list[name]=row
            s.counts[key]=count+1
        end
    end
    row.value=row.value+n
    if not row.details[spell] then
        if row.count>=256 or s.detailCount>=8192 then
            spell=otherDetail
        else
            row.count=row.count+1
            s.detailCount=s.detailCount+1
        end
    end
    row.details[spell]=(row.details[spell] or 0)+n
end
function M:Credit(key,name,spell,n)
    if n<=0 then return end
    add(self.current,key,name,spell,n)
    add(self.overall,key,name,spell,n)
    self.dirty=true
end

function M:Record(kind,source,target,spell,n,absorb,environment)
    local src,dst=self:Owner(source),self:Owner(target)
    if not src and not dst then return end
    if (kind=="heal" or kind=="interrupt") and not src then return end
    if (kind=="heal" or kind=="dispel") and not self.active and not self.fighting then
        -- Buff removal and overhealing in town cannot start a combat segment.
        self:Combat(GetTime())
        if not self.fighting then return end
    end
    if kind=="death" and (not dst or dst~=target) then return end
    if kind=="dispel" and not dst and target~=UnitName("target") then return end
    if kind=="damage" and not target then return end
    if (kind=="damage" or kind=="heal") and not n then return end
    local now=GetTime()
    if kind=="death" and self.dead[target] and now-self.dead[target]<2 then return end
    self:Begin(now)
    self.last=now
    spell=spell or self.auto
    local action=spell
    if src and source~=src then action=spell.." ("..source..")" end
    if kind=="damage" then
        if src and not dst then
            self:Credit("damage",src,action,n)
            self:Credit("enemy",target,src,n)
            if not self.current.enemy then self.current.enemy=target end
        end
        if dst then
            if not self.current.enemy and source and not src then self.current.enemy=source end
            self:Credit("taken",dst,spell,n)
            if environment or self.avoidable[spell] then self:Credit("avoid",dst,spell,n) end
            if absorb then self:Credit("absorbed",dst,spell,absorb) end
            if n>0 and dst==target then self.lastHit[target]={spell=spell,source=source,time=now,n=n} end
        end
    elseif kind=="heal" then
        self:Credit("raw",src,action,n)
        local unit=self.units[target]
        if unit and UnitName(unit)==target then
            local max,hp=UnitHealthMax(unit),UnitHealth(unit)
            if max and max>0 and hp then
                local effective=math.min(n,math.max(0,max-hp))
                self:Credit("healing",src,action,effective)
                self:Credit("over",src,action,n-effective)
            end
        end
    elseif kind=="interrupt" then
        self:Credit("interrupts",src,action,1)
    elseif kind=="dispel" then
        self:Credit("dispels",src or self.unknown,spell.." ("..target..")",1)
    elseif kind=="death" then
        local hit=self.lastHit[target]
        self.dead[target]=now
        local cause=self.unknown
        if hit and now-hit.time<=5 then
            cause=(hit.source or "").." "..hit.spell.." ("..hit.n..")"
        end
        self:Credit("deaths",dst,cause,1)
    end
end

local function rank(a,b)
    if a.value==b.value then return a.name<b.name end
    return a.value>b.value
end
function M:Rows(s,mode,selected)
    local key=mode=="hps" and "healing" or mode=="dps" and "damage" or mode
    local list=key=="threat" and self.threat or s.stats[key] or {}
    local rows,total={},0
    if selected then
        local entry=list[selected]
        if entry then
            for name,v in pairs(entry.details) do
                local actor=key=="enemy" and s.stats.damage and s.stats.damage[name] or entry
                table.insert(rows,{name=name,value=v,class=actor.class})
                total=total+v
            end
        end
    else
        for _,entry in pairs(list) do
            table.insert(rows,entry)
            total=total+entry.value
        end
    end
    table.sort(rows,rank)
    return rows,total
end
