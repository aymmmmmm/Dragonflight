-- ═══════════════════════════════════════════════════════════════
-- libdebuff - Debuff 时间追踪库 (DFUI 移植版)
-- 来源: Dragonflight3 / credit to shagu v1.1
-- 为 WoW 1.12 提供精确的 debuff 持续时间追踪
-- ═══════════════════════════════════════════════════════════════

-- Share the cast parser's escaping and localized argument order.
local function cmatch(str, pattern)
    if not str or not pattern then return end
    local fmt=DFUI_Libs.libcast:LogFormat(pattern)
    local first,_,a,b,c,d=string.find(str,fmt.pattern)
    if first then
        if fmt[1]==1 and fmt[2]==2 and (not fmt[3] or fmt[3]==3) then return a,b,c end
        local values={a,b,c,d}
        return values[fmt[1]],values[fmt[2]],values[fmt[3]]
    end
end

local libdebuff = CreateFrame('Frame', 'DFUI_DebuffScanner', UIParent)
local scanner
local function notify(fn,a,b,c,d,e,f)
    if fn then
        local ok,err=pcall(fn,a,b,c,d,e,f)
        if not ok then DFUI:ReportError("Auras",err) end
    end
end
local _, playerClass = UnitClass('player')
local lastSpell

local REMOVE_PENDING = {
    SPELLIMMUNESELFOTHER, IMMUNEDAMAGECLASSSELFOTHER,
    SPELLMISSSELFOTHER, SPELLRESISTSELFOTHER, SPELLEVADEDSELFOTHER,
    SPELLDODGEDSELFOTHER, SPELLDEFLECTEDSELFOTHER, SPELLREFLECTSELFOTHER,
    SPELLPARRIEDSELFOTHER, SPELLLOGABSORBSELFOTHER, SPELLFAILCASTSELF
}

-- 伤害被完全吸收时减益仍会命中；施法失败时法术没有放出，不能撤销之前已命中的那一次。
local KEEPS_AURA = {[SPELLLOGABSORBSELFOTHER or 1]=true, [SPELLFAILCASTSELF or 2]=true}

libdebuff.debuffs = {}
libdebuff.debuffsByGuid = {}
libdebuff.pending = {}
libdebuff.queueFrame = CreateFrame('Frame')
libdebuff.queueFrame.queue = {}
libdebuff.queueFrame.interval = 0.2
libdebuff.queueFrame:SetScript('OnUpdate', function()
    this.sinceLast = (this.sinceLast or 0) + arg1
    while this.sinceLast >= this.interval do
        local item = table.remove(this.queue, 1)
        this.sinceLast = this.sinceLast - this.interval
        if item then item() end
        if table.getn(this.queue) == 0 then
            this.sinceLast = 0
            this:Hide()
            return
        end
    end
end)
libdebuff.queueFrame:Hide()

function libdebuff:QueueFunction(func)
    table.insert(self.queueFrame.queue, func)
    self.queueFrame:Show()
end

local extraRanks={["肾击"]={[1]=0,[2]=1},["冰锥"]={[0]=8}}
local octo=DFUI_Libs.octoSpells
local function FindDebuffEntry(effect)
    if extraRanks[effect] then return extraRanks[effect] end
    if DFUI_DebuffData and DFUI_DebuffData[effect] then return DFUI_DebuffData[effect] end
    if DFUI_Libs.debuffs and DFUI_Libs.debuffs[effect] then return DFUI_Libs.debuffs[effect] end
    if (effect=="Hand of Reckoning" or effect=="清算之手") and DFUI.Tweaks:Turtle() then return {[0]=3} end
    return octo and octo.debuffs[effect]
end

local function finisher(effect)
    if playerClass~="ROGUE" or not effect then return end
    local dyn=DFUI_Libs.plateData and DFUI_Libs.plateData.dyndebuffs or DFUI_DynDebuffs
    if effect=="Rupture" or (dyn and effect==dyn.Rupture) then return 2 end
    if effect=="Kidney Shot" or (dyn and effect==dyn["Kidney Shot"]) then return 1 end
end
function libdebuff:GetDuration(effect, rank, foreign, points, spellID)
    local entry = FindDebuffEntry(effect)
    local duration=octo and spellID and octo.debuffSeconds[spellID]
    if not entry and not duration then return 0 end

    local _,_,n=string.find(tostring(rank or ""), "(%d+)")
    local rankNum=tonumber(n) or 0
    -- Public base is 12 s. OCTO patch-A Spell.dbc uses 18 s for Insect
    -- Swarm and Moonfire ranks 2-10. A measured aura still takes priority.
    if DFUI.Tweaks:Turtle() then
        if octo and spellID and octo.clientDruidSeconds[spellID] then return octo.clientDruidSeconds[spellID] end
        if effect=="Insect Swarm" or effect=="虫群" then return 18 end
        if effect=="Moonfire" or effect=="月火术" then
            if tonumber(n)==1 then return 9 end
            return 18 -- Turtle supplies the same value for rank 0 / missing rank.
        end
    end
    local official=octo and octo.debuffs[effect]
    if not duration and official then duration=official[rankNum] or official[0] end
    if not duration and entry then
        rankNum = entry[rankNum] and rankNum or self:GetMaxRank(effect)
        duration = entry[rankNum]
    end

    if not duration then return 0 end

    local dyn = DFUI_Libs.plateData and DFUI_Libs.plateData.dyndebuffs or DFUI_DynDebuffs
    if dyn and not foreign then
        local step=finisher(effect)
        if step then
            duration = duration + (points or GetComboPoints()) * step
        elseif playerClass=='WARRIOR' and effect == dyn['Demoralizing Shout'] then
            local _, _, _, _, count = GetTalentInfo(2, 1)
            if count and count > 0 then
                duration = duration + (duration / 100 * (count * 10))
            end
        elseif playerClass=='PRIEST' and effect == dyn['Shadow Word: Pain'] then
            local _, _, _, _, count = GetTalentInfo(3, 4)
            if count and count > 0 then
                duration = duration + count * 3
            end
        elseif playerClass=='MAGE' and effect == dyn['Frostbolt'] then
            local _, _, _, _, count = GetTalentInfo(3, 7)
            if count and count > 0 then
                duration = duration + count
            end
        elseif playerClass=='ROGUE' and effect == dyn['Gouge'] then
            local _, _, _, _, count = GetTalentInfo(2, 1)
            if count and count > 0 then
                duration = duration + (count * 0.5)
            end
        end
    end

    return duration
end

function libdebuff:GetMaxRank(effect)
    local entry = FindDebuffEntry(effect)
    if not entry then return 0 end
    local max = 0
    for id in pairs(entry) do
        if id > max then max = id end
    end
    return max
end

function libdebuff:UpdateDuration(unit, level, effect, duration)
    if not unit or not effect or not duration then return end
    level = level or 0

    if self.debuffs[unit] and self.debuffs[unit][level] and self.debuffs[unit][level][effect] then
        self.debuffs[unit][level][effect].duration = duration
    end
end

-- There is only one pending cast. A confirmed or canceled cast must not
-- leave a timer in front of the next cast's 200 ms fallback.
local function pendingTimeout()
    libdebuff:PersistPending(nil,true)
end

function libdebuff:AddPending(unit, level, effect, duration, caster, guid, rank, points)
    if not unit or not effect or duration <= 0 then return end
    if not FindDebuffEntry(effect) then return end
    if caster=="player" and finisher(effect) and (points or GetComboPoints())<=0 then return end
    if self.pending[3] then return end

    self.pending[1] = unit
    self.pending[2] = level or 0
    self.pending[3] = effect
    self.pending[4] = duration
    self.pending[5] = caster
    self.pending[6] = guid

    self.pendingSerial=(self.pendingSerial or 0)+1
    local serial=self.pendingSerial
    if guid and caster=="player" and finisher(effect) then
        local stars=points or GetComboPoints()
        if stars>0 then
            self.finisher={guid=guid,effect=effect,rank=rank,points=stars,duration=duration,
                serial=serial,time=GetTime()}
        end
    end
    self:QueueFunction(pendingTimeout)
end

function libdebuff:RemovePending(keepInput)
    local frame=self.queueFrame
    if self.pending[3] and frame.queue[1] then
        for i,fn in ipairs(frame.queue) do
            if fn==pendingTimeout then
                table.remove(frame.queue,i)
                if not frame.queue[1] then frame.sinceLast=0 frame:Hide() end
                break
            end
        end
    end
    if not keepInput then self.finisher=nil end
    self.pending[1] = nil
    self.pending[2] = nil
    self.pending[3] = nil
    self.pending[4] = nil
    self.pending[5] = nil
    self.pending[6] = nil
end

function libdebuff:PersistPending(effect,unconfirmed)
    if not libdebuff.pending[3] then return end

    if libdebuff.pending[3] == effect or (effect == nil and libdebuff.pending[3]) then
        -- A delayed input-hook fallback is useful for duration only. It is
        -- not evidence that our cast landed on this unit.
        local owner
        if not unconfirmed then owner=self.pending[5] end
        self:AddEffect(self.pending[1],self.pending[2],self.pending[3],self.pending[4],owner,self.pending[6])
    end

    -- The 200 ms queue timeout or SPELLCAST_STOP can precede UNIT_CASTEVENT.
    libdebuff:RemovePending(true)
end

function libdebuff:RevertLastAction()
    if not lastSpell then return end
    lastSpell.start = lastSpell.startOld
    lastSpell.startOld = nil
end

-- Only two stock tokens use a replaceable, name-only binding here. A
-- timestamp cannot order a replacement and a new log in the same frame.
local application,forgotten=0,{}
local sweep
function libdebuff:AddEffect(unit, level, effect, duration, caster, guid)
    if not unit or not effect then return end
    local now=GetTime()
    sweep(now)
    level = level or 0

    if not self.debuffs[unit] then self.debuffs[unit] = {} end
    if not self.debuffs[unit][level] then self.debuffs[unit][level] = {} end
    if not self.debuffs[unit][level][effect] then self.debuffs[unit][level][effect] = {} end

    lastSpell = self.debuffs[unit][level][effect]
    application=application+1
    lastSpell.application=application

    self.debuffs[unit][level][effect].effect = effect
    self.debuffs[unit][level][effect].startOld = self.debuffs[unit][level][effect].start
    self.debuffs[unit][level][effect].start = now
    self.debuffs[unit][level][effect].duration = duration or self:GetDuration(effect)
    self.debuffs[unit][level][effect].caster = caster
    self.debuffs[unit][level][effect].guid = guid

    if not guid and caster=="player" and unit==UnitName("target") then
        self.targetCast=lastSpell
    end
    if guid then
        if not self.debuffsByGuid[guid] then self.debuffsByGuid[guid] = {} end
        if not self.debuffsByGuid[guid][effect] then self.debuffsByGuid[guid][effect] = {} end
        -- An input hook cannot supersede an observed cast from another player.
        local recent=self.debuffsByGuid[guid][effect]
        if recent.id and recent.start+recent.duration>GetTime() then return end
        -- 按键产生的估计，属于尚未确认的这一次施法
        recent.input=true
        recent.effect,recent.start=effect,lastSpell.start
        recent.duration,recent.caster=lastSpell.duration,caster
        recent.lastBurn,recent.burnLog,recent.burnCooldown=nil,nil,nil
    end
end

-- GUID events are independent of unit-frame visibility and do not require
-- a prior mouseover to populate libguid.guidMap.
local snapshots,nextSweep={},0
local snapshotInterval=.35
-- 战斗日志可能晚于下一次施法。两处计时共用同一条撤销记录，
-- CAST 和 AURA_CAST 的先后顺序不影响保存的旧值。
local recentCasts={}
local judgement
local function isJudgement(effect)
    return DFUI_Judgements[effect] or (DFUI_Libs.judgements and DFUI_Libs.judgements[effect])
end
function libdebuff:CastUndo(guid,name,now)
    local match
    for i=table.getn(recentCasts),1,-1 do
        local entry=recentCasts[i]
        if now-entry.time>3 then
            table.remove(recentCasts,i)
        elseif entry.guid==guid and entry.effect==name then
            if now-entry.time<1 then match=entry else table.remove(recentCasts,i) end
        end
    end
    if match then return match end
    local entry={guid=guid,effect=name,time=now,victim=UnitName(guid)}
    table.insert(recentCasts,entry)
    return entry
end

function libdebuff:CastEffect(guid,caster,id,name,rank,duration,exact)
    if not DFUI_Libs.libunitscan.GuidValue(guid) or not name or not duration or duration<=0 then return end
    -- Exact casts can be the only traffic while no plates are visible.
    local now=GetTime()
    sweep(now)
    local player=DFUI_Libs.libunitscan:Guid("player")
    local owner=player and player==caster and "player" or caster
    -- 带具体效果的施法或精确光环事件优先于通用审判的推断。
    if judgement and judgement.guid==guid and isJudgement(name) then judgement.done=true end
    local input=self.finisher
    if exact and owner=="player" and input and input.guid==guid and input.effect==name then
        self.finisher=nil
    end
    local records=self.debuffsByGuid[guid] or {}
    self.debuffsByGuid[guid]=records
    local old=records[name]
    if old and old.exact and not exact and old.start+.3>now then return end
    local record={id=id,effect=name,rank=rank,start=now,duration=duration,caster=owner,exact=exact}
    records[name]=record
    local undo,first
    if owner=="player" then
        undo=self:CastUndo(guid,name,now)
        first=not old or undo.record~=old
        if first then
            undo.old=not (old and old.input) and old or nil
            undo.shown=nil
        end
        undo.record=record
    end
    local oldSnap=snapshots[guid]
    if oldSnap then
        for _,row in ipairs(oldSnap) do
            if row.effect==name and not row.ambiguous then
                if first and row.record and not row.record.input then undo.shown=row.record end
                row.record=record
                oldSnap.effects[row.texture]=record
                if self.targetEffects==oldSnap.effects then self.targetTimerChanged=true end
            end
        end
    end
    return record
end

-- 日志没有 GUID。同名目标均可能命中时不猜测，也不能清除另一目标的待确认输入。
local function revertCast(effect,victim)
    local undo,index,now=nil,nil,GetTime()
    for i,entry in ipairs(recentCasts) do
        if entry.record and (entry.effect==effect or entry.record.judgementCast==effect) and now-entry.time<=3
            and (not victim or not entry.victim or entry.victim==victim) then
            if undo then return nil,true end
            undo,index=entry,i
        end
    end
    if not undo then return end
    table.remove(recentCasts,index)
    effect=undo.effect
    local function live(r)
        if r and r.start and r.start+(r.duration or 0)>now then return r end
    end
    local old=live(undo.old)
    local records=libdebuff.debuffsByGuid[undo.guid]
    if records and records[effect]==undo.record then records[effect]=old end
    local shown=old or live(undo.shown)
    local snap=snapshots[undo.guid]
    if snap then
        for _,row in ipairs(snap) do
            if row.record==undo.record then
                row.record=shown
                snap.effects[row.texture]=shown
                if libdebuff.targetEffects==snap.effects then libdebuff.targetTimerChanged=true end
            end
        end
    end
    notify(libdebuff.onCastReverted,undo.guid,effect,undo.aura)
    return undo.guid
end

-- 20271 只说明释放了圣印。只有同一目标短时间内唯一新增的审判才可认领。
-- 同一帧内 UNIT_AURA 和 CAST 的顺序不固定，姓名板也可能先读到新槽位。
local function matchJudgement(guid,rows,now)
    local cast=judgement
    if not cast or cast.done or cast.guid~=guid or not rows then return end
    if now-cast.time>.6 then judgement=nil return end
    local candidate
    for _,row in ipairs(rows) do
        local r=row.record
        if isJudgement(row.effect) then
            if row.ambiguous then cast.done=true return end
            if r and r.start>=cast.time then
                if candidate or r.caster or r.id then cast.done=true return end
                candidate=row
            end
        end
    end
    if not candidate then return end
    cast.done=true
    local records=libdebuff.debuffsByGuid[guid]
    if records and records[candidate.effect] then return end
    local r=libdebuff:CastEffect(guid,cast.caster,candidate.spellID,candidate.effect,
        candidate.rank,candidate.record.duration)
    if r then
        r.judgementCast=cast.name
        cast.record=r
    end
end

local function judgementCast(caster,guid,name,player)
    if not player or not caster or guid~=DFUI_Libs.libunitscan:Guid("target") then return end
    local now=GetTime()
    local prior=judgement
    if prior and prior.guid==guid and now-prior.time<=.6 and prior.caster~=caster then
        -- 两名骑士同时释放，不能从一个新增图标推断归属。
        prior.done=true
        local r=prior.record
        local records=libdebuff.debuffsByGuid[guid]
        if r and records and records[r.effect]==r then revertCast(r.effect,UnitName("target")) end
        return
    end
    judgement={time=now,guid=guid,caster=caster,name=name,done=caster~=player}
    matchJudgement(guid,snapshots[guid],now)
end

local function onCast(caster,guid,kind,id)
    if kind~="CAST" or not id or not guid or guid=="" then return end
    local name,rank=DFUI_Libs.libcast.SpellInfo(id)
    if not name then return end
    local player=DFUI_Libs.libunitscan:Guid("player")
    if playerClass=="PALADIN" and id==20271 then
        judgementCast(caster,guid,name,player)
        return
    end
    -- 光明/智慧审判的同名治疗、回蓝触发不是新的减益。
    if isJudgement(name) and caster==guid then return end
    local duration
    if player and player==caster and finisher(name) then
        local input=libdebuff.finisher
        -- No matching pre-spend snapshot: wait for the exact aura.
        if not input or input.guid~=guid or input.effect~=name or input.serial~=libdebuff.pendingSerial
            or GetTime()-input.time>1.5 then return end
        local _,_,a=string.find(tostring(input.rank or ""), "(%d+)")
        local _,_,b=string.find(tostring(rank or ""), "(%d+)")
        if a and b and a~=b then return end
        libdebuff.finisher=nil
        duration=input.duration
    else
        duration=libdebuff:GetDuration(name,rank,not player or player~=caster,nil,id)
    end
    libdebuff:CastEffect(guid,caster,id,name,rank,duration)
end

local function onExactAura()
    local id,caster,guid,ms=arg1,arg2,arg3,arg8
    if not guid or guid=="" then guid=caster end
    if not id or not DFUI_Libs.libunitscan.GuidValue(guid) or type(ms)~="number" or ms<=0 or ms>=86400000 then return end
    local name,rank=DFUI_Libs.libcast.SpellInfo(id)
    notify(libdebuff.onExactAura,guid,id,ms/1000,name,caster)
    if DFUI.Raid then notify(DFUI.Raid.HotCast,DFUI.Raid,caster,guid,"CAST",id,ms/1000) end
    libdebuff:CastEffect(guid,caster,id,name,rank,ms/1000,true)
end

sweep=function(now)
    if now<nextSweep then return end
    nextSweep=now+10
    for key,snap in pairs(snapshots) do
        if snap.time+10<now then snapshots[key]=nil end
    end
    for guid,records in pairs(libdebuff.debuffsByGuid) do
        for name,r in pairs(records) do
            if not r.start or r.start+(r.duration or 0)<=now then records[name]=nil end
        end
        if not next(records) then libdebuff.debuffsByGuid[guid]=nil end
    end
    -- Combat log entries for units never inspected by UnitDebuff would
    -- otherwise keep a name, a level table and each effect indefinitely.
    for name,levels in pairs(libdebuff.debuffs) do
        for level,records in pairs(levels) do
            for effect,r in pairs(records) do
                if not r.start or r.start+(r.duration or 0)<=now then records[effect]=nil end
            end
            if not next(records) then levels[level]=nil end
        end
        if not next(levels) then libdebuff.debuffs[name]=nil end
    end
end

function libdebuff:ForgetUnit(unit,guid)
    if unit=="pet" or unit=="target" then forgotten[unit]=application end
    if guid and (self.pending[6]==guid or (self.finisher and self.finisher.guid==guid)) then self:RemovePending() end
    if guid then self.debuffsByGuid[guid]=nil end
    if guid or unit then snapshots[guid or unit]=nil end
    if unit=="target" or (judgement and judgement.guid==guid) then judgement=nil end
    if unit=="target" then self.targetEffects,self.targetCast,self.targetTimerChanged=nil,nil,nil end
end

-- 重建快照的结果是否会与上次完全相同。拿不准时返回 false，由 Snapshot 照常重建。
local function unchanged(unit,previous,records,now)
    local effects=previous.effects
    for i=1,16 do
        local texture,stacks,dtype=UnitDebuff(unit,i)
        local row=previous[i]
        if not texture then return row==nil end
        if not row or row.texture~=texture or row.stacks~=stacks or row.dtype~=dtype
            or not row.effect or row.effect=="" or effects[texture]~=row.record then return false end
        local record=records and records[row.effect]
        if row.ambiguous then
            -- 同名减益分不清施法者，重建时会清掉按名称存的记录
            if record then return false end
        else
            record=record or row.record
            if record and not (record.start and record.start+(record.duration or 0)>now) then record=nil end
            if record~=row.record then return false end
        end
    end
    return true
end

-- UNIT_AURA invalidates on change. A low-rate fallback covers GUIDs that
-- receive no unit-token events. The target frame and plates read the same rows.
-- 仅复用未对外发布的索引。扫描期间摘下备用表，避免嵌套扫描互相覆盖。
local spareOld,spareSeen
function libdebuff:Snapshot(unit,guid,force,fresh)
    local now=GetTime()
    sweep(now)
    local key=guid or unit
    local previous=snapshots[key]
    local name=UnitName(unit)
    if previous and previous.name~=name then previous=nil end
    if previous and not force and now-previous.time<snapshotInterval then
        if unit=="target" then self.targetEffects=previous.effects end
        return previous
    end
    if fresh and not guid then previous=nil end
    local records=guid and self.debuffsByGuid[guid]
    -- 减益和计时都没变时沿用上次的表，避免每个姓名板反复新建。
    -- 没有 GUID 时，目标上待确认的施法要在重建中认领，不能跳过。
    if previous and not force and (guid or unit~="target" or not self.targetCast)
        and unchanged(unit,previous,records,now) then
        previous.time=now
        if unit=="target" then self.targetEffects=previous.effects end
        return previous
    end
    local rows={time=now,name=name}
    local old,seen=spareOld or {},spareSeen or {}
    spareOld,spareSeen=nil,nil
    if previous then
        for _,row in ipairs(previous) do
            if row.effect then old[row.effect]=row end
        end
    end
    local effects={}
    for i=1,16 do
        local texture,stacks,dtype,spellID=UnitDebuff(unit,i)
        if not texture then break end
        local last=previous and previous[i]
        local effect,rank
        if not force and last and last.texture==texture and last.effect and last.effect~="" then
            effect,rank=last.effect,last.rank
        else
            -- Unit frames may paint a snapshot before subscribing to combat events.
            scanner=scanner or DFUI_Libs.libtipscan:GetScanner("libdebuff")
            scanner:SetUnitDebuff(unit,i)
            effect,rank=scanner:GetLine(1)
        end
        local row={texture=texture,stacks=stacks,dtype=dtype,effect=effect,rank=rank}
        if playerClass=="PALADIN" and type(spellID)=="number" and isJudgement(effect) then row.spellID=spellID end
        rows[i]=row
        if effect and effect~="" then
            local prior=old[effect]
            local record=records and records[effect] or prior and prior.record
            -- A confirmed reapplication can keep the same visible slot.
            local refreshed=prior and prior.record and prior.record.caster=="player"
                and (effect=="Immolate" or effect=="献祭")
            if not guid and unit=="target" and previous and (not prior or refreshed) and self.targetCast
                and self.targetCast.effect==effect and self.targetCast.start
                and self.targetCast.start>=previous.time and now-self.targetCast.start<1 then
                record={effect=effect,start=self.targetCast.start,duration=self.targetCast.duration,caster="player"}
                self.targetCast=nil
            end
            if not record and previous and not prior then
                local duration=self:GetDuration(effect,rank,true)
                if duration>0 then record={effect=effect,start=now,duration=duration} end
            end
            if record and record.start and record.start+(record.duration or 0)>now then
                row.record=record
                effects[texture]=record
            end
            -- Duplicate spell names cannot identify a particular caster.
            if seen[effect] then
                local other=seen[effect]
                row.ambiguous,other.ambiguous=true,true
                row.record,other.record=nil,nil
                effects[texture],effects[other.texture]=nil,nil
                if records then records[effect]=nil end
            end
            seen[effect]=row
        end
    end
    if records then
        for effect in pairs(old) do
            if not seen[effect] then records[effect]=nil end
        end
    end
    rows.effects=effects
    if unit=="target" or (previous and self.targetEffects==previous.effects) then self.targetEffects=effects end
    snapshots[key]=rows
    if judgement then matchJudgement(guid,rows,now) end
    for k in pairs(old) do old[k]=nil end
    for k in pairs(seen) do seen[k]=nil end
    spareOld,spareSeen=old,seen
    return rows
end

-- rows 只属于本次绘制，跨事件或切换目标时重新取快照。
function libdebuff:Slot(unit,i,rows)
    if not rows then rows=self:Snapshot(unit,DFUI_Libs.libunitscan:Guid(unit)) end
    local row=rows[i]
    if row then return row.texture,row.stacks,row.dtype,row.effect,row.record,row.rank,row.ambiguous end
end

-- The client appends localized mitigation text after the hit sentence.
-- Keep the parser anchored and only remove known trailing clauses.
local trailers={"ABSORB_TRAILER","RESIST_TRAILER","BLOCK_TRAILER","VULNERABLE_TRAILER",
    "CRUSHING_TRAILER","GLANCING_TRAILER"}
local function hitText(text)
    if not text or not (string.find(text,"%)%s*$") or string.find(text,"）%s*$")) then return text end
    local prior
    repeat
        prior=text
        for _,key in ipairs(trailers) do
            local fmt=_G[key]
            if fmt and fmt~="" then
                local pattern=DFUI_Libs.libcast:LogFormat(fmt).pattern
                text=string.gsub(text,"%s*"..string.sub(pattern,2,-2).."%s*$","")
            end
        end
    until prior==text
    return text
end

-- A self-hit line has no GUID and UNIT_COMBAT has no attacker. For duplicate
-- names require both observations on the same target, in either event order.
local pendingHit,wound
local function refreshJudgement(victim,amount,confirmed)
    if not victim or victim~=UnitName("target") or (tonumber(amount) or 0)<=0 then return end
    local exists,guid=DFUI_Libs.libunitscan.UnitExists("target")
    if not exists then return end
    if not confirmed and not DFUI_Libs.libunitscan:Unique(victim) then
        amount=tonumber(amount)
        if not guid then return end
        if not wound or wound.guid~=guid or wound.amount~=amount or GetTime()-wound.time>.1 then
            pendingHit={guid=guid,amount=amount,time=GetTime(),name=victim}
            return
        end
    end
    pendingHit,wound=nil,nil
    local rows=libdebuff:Snapshot("target",guid)
    local byName=libdebuff.debuffs[victim]
    local level=UnitLevel("target") or 0
    local now=GetTime()
    for _,row in ipairs(rows) do
        local r=row.record
        if isJudgement(row.effect) and not row.ambiguous and r and r.caster=="player"
            and r.start+r.duration>now and (not guid or (libdebuff.debuffsByGuid[guid]
            and libdebuff.debuffsByGuid[guid][row.effect]==r)) then
            if r.start~=now then
                r.start=now
                libdebuff.targetTimerChanged=true
            end
            local named=byName and ((byName[level] and byName[level][row.effect])
                or (byName[0] and byName[0][row.effect]))
            if named and named.caster=="player" and named.guid==guid then
                named.start,named.duration=now,r.duration
            end
        end
    end
end

local function burnCooldown(spell,now)
    local book=DFUI_Libs.libspell
    if not book or not book.GetSpellIndex or not GetSpellCooldown then return end
    local slot,kind=book:GetSpellIndex(spell)
    if not slot then return end
    local start,duration,enabled=GetSpellCooldown(slot,kind)
    -- Ignore the global cooldown and expired or unavailable spell data.
    if enabled~=0 and start and start>0 and duration and duration>1.5
        and start<=now and start+duration>now then return start end
end
-- Only a confirmed self hit can consume time from the player's visible
-- Immolate. Recheck the slots even if the last snapshot predates this hit
-- by only one frame: a second caster may have applied the same effect.
local function shortenImmolate(victim,spell,message)
    if not victim or victim~=UnitName("target") or not DFUI_Libs.libunitscan:Unique(victim) then return end
    local exists,guid=DFUI_Libs.libunitscan.UnitExists("target")
    if not exists then return end
    local now=GetTime()
    local rows=libdebuff:Snapshot("target",guid,true)
    for _,row in ipairs(rows) do
        local r=row.record
        if (row.effect=="Immolate" or row.effect=="献祭") and not row.ambiguous
            and r and r.caster=="player" and r.start+r.duration>now
            and (not guid or (libdebuff.debuffsByGuid[guid] and libdebuff.debuffsByGuid[guid][row.effect]==r)) then
            -- Scope duplicate protection to this application. A new spell
            -- cooldown proves a second use even if the damage text is identical.
            local cooldown=burnCooldown(spell,now)
            if r.lastBurn then
                if now-r.lastBurn<snapshotInterval or (cooldown and cooldown==r.burnCooldown) then return end
                -- Cooldown data may become available a frame after the hit.
                if message==r.burnLog and (not cooldown or cooldown-r.lastBurn<snapshotInterval) then return end
            end
            r.lastBurn,r.burnLog,r.burnCooldown=now,message,cooldown
            r.duration=math.max(0,r.duration-3)
            libdebuff.targetTimerChanged=true
            local levels=libdebuff.debuffs[victim]
            local named=levels and levels[UnitLevel("target") or 0]
            local prior=named and named[row.effect]
            if prior and prior.caster=="player" and prior.guid==guid and prior.start==r.start then
                prior.duration=r.duration
            end
            return
        end
    end
end

libdebuff:SetScript('OnEvent', function()
    if event=="UNIT_COMBAT" then
        if arg1~="target" or arg2~="WOUND" or not arg4 or arg4<=0 then return end
        local guid=DFUI_Libs.libunitscan:Guid("target")
        if not guid then return end
        if pendingHit and pendingHit.guid==guid and pendingHit.amount==arg4 and GetTime()-pendingHit.time<=.1 then
            refreshJudgement(pendingHit.name,arg4,true)
        elseif not DFUI_Libs.libunitscan:Unique(UnitName("target")) then
            wound={guid=guid,amount=arg4,time=GetTime()}
        end
    elseif event == 'CHAT_MSG_COMBAT_SELF_HITS' then
        local text=hitText(arg1)
        local victim,amount=cmatch(text,COMBATHITSELFOTHER)
        if not victim then victim,amount=cmatch(text,COMBATHITCRITSELFOTHER) end
        if not victim then victim,amount=cmatch(text,COMBATHITSCHOOLSELFOTHER) end
        if not victim then victim,amount=cmatch(text,COMBATHITCRITSCHOOLSELFOTHER) end
        refreshJudgement(victim,amount)

    elseif event == 'CHAT_MSG_SPELL_PERIODIC_HOSTILEPLAYER_DAMAGE' or event == 'CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE' then
        local unit, effect = cmatch(arg1, AURAADDEDOTHERHARMFUL)
        if unit and effect then
            local level = UnitName('target') == unit and UnitLevel('target') or 0
            -- The next application may precede the ten-second cache sweep.
            -- A duplicate log must not overwrite an active caster or timer.
            local levels=libdebuff.debuffs[unit]
            local record=levels and levels[level] and levels[level][effect]
            -- Zero means unknown. Keep that lookup cached until the sweep.
            if not record or not record.start or
                ((record.duration or 0)>0 and record.start+record.duration<=GetTime()) then
                libdebuff:AddEffect(unit, level, effect)
            end
        end

    elseif event=="PLAYER_ENTERING_WORLD" then
        pendingHit,wound,lastSpell=nil,nil,nil
        snapshots,recentCasts,judgement={},{},nil
        libdebuff.debuffs,libdebuff.debuffsByGuid={},{}
        libdebuff.targetEffects,libdebuff.targetCast,libdebuff.targetTimerChanged=nil,nil,nil
        libdebuff:RemovePending()
        notify(libdebuff.onAuraUpdate)
    elseif event=="UPDATE_MOUSEOVER_UNIT" then
        snapshots.mouseover=nil
    elseif event=="PLAYER_TARGET_CHANGED" or (event=="UNIT_AURA" and arg1) then
        local fresh=event=="PLAYER_TARGET_CHANGED"
        local unit=fresh and "target" or arg1
        if fresh then
            pendingHit,wound=nil,nil
            libdebuff:ForgetUnit("target")
            libdebuff:RemovePending()
        end
        local exists,guid=DFUI_Libs.libunitscan.UnitExists(unit)
        if exists and (unit=="target" or unit=="pet" or string.find(unit,"^party")
            or snapshots[guid or unit]) then
            libdebuff:Snapshot(unit,guid,true,fresh)
        elseif not exists then
            snapshots[unit]=nil
        end
        -- A second event frame can run before us and draw the previous
        -- snapshot after a dispel or same-name switch. Publish synchronously.
        notify(libdebuff.onAuraUpdate)

    elseif event == 'CHAT_MSG_SPELL_FAILED_LOCALPLAYER' or event == 'CHAT_MSG_SPELL_SELF_DAMAGE' then
        if event=="CHAT_MSG_SPELL_SELF_DAMAGE" and arg1 and (playerClass=="PALADIN" or DFUI.Tweaks:Turtle()) then
            local text=playerClass=="PALADIN" and hitText(arg1) or arg1
            local spell,victim,amount=cmatch(text,SPELLLOGSELFOTHER)
            if not spell then spell,victim,amount=cmatch(text,SPELLLOGCRITSELFOTHER) end
            if playerClass=="PALADIN" and not spell then
                spell,victim,amount=cmatch(text,SPELLLOGSCHOOLSELFOTHER)
                if not spell then spell,victim,amount=cmatch(text,SPELLLOGCRITSCHOOLSELFOTHER) end
            end
            if spell=="Holy Strike" or spell=="神圣打击" then refreshJudgement(victim,amount)
            elseif arg2 and (spell=="Conflagrate" or spell=="燃烧") then shortenImmolate(victim,spell,arg1) end
        end
        for _, msg in pairs(REMOVE_PENDING) do
            local effect, victim = cmatch(arg1, msg)
            local reverted,ambiguous
            if effect and not KEEPS_AURA[msg] then
                if judgement and (effect==judgement.name or isJudgement(effect))
                    and (not victim or victim==UnitName("target")) then judgement.done=true end
                reverted,ambiguous=revertCast(effect,victim)
                if ambiguous then return end
            end
            local pending=libdebuff.pending
            if effect and libdebuff.finisher and libdebuff.finisher.effect==effect
                and (not reverted or libdebuff.finisher.guid==reverted) then
                libdebuff.finisher=nil
            end
            if effect and pending[3]==effect and (not reverted or pending[6]==reverted)
                and (KEEPS_AURA[msg] or not victim or pending[1]==victim) then
                libdebuff:RemovePending()
                return
            elseif effect and lastSpell and lastSpell.effect==effect
                and (not reverted or lastSpell.guid==reverted) and lastSpell.startOld then
                libdebuff:RevertLastAction()
                return
            elseif reverted and lastSpell and lastSpell.effect==effect and lastSpell.guid==reverted then
                -- 首次施放就没有命中，按名字存的记录没有旧值可恢复
                lastSpell.start=nil
                return
            end
        end

    elseif event == 'SPELLCAST_STOP' then
        libdebuff:PersistPending()
    end
end)

-- Hook CastSpell / CastSpellByName / UseAction
-- 不使用 DFUI 环境中的 hooksecurefunc，直接在全局环境做 hook
-- A spell can run another wrapper or switch targets before the observer
-- reads its name. Keep the input binding on the existing vararg table.
local function aimed(unit)
    return not unit or unit==0 or unit=="target" or type(unit)=="string" and UnitIsUnit(unit,"target")
end
local function captureInput(args,unit)
    local U=DFUI_Libs.libunitscan
    local generation,session=U.targetGeneration,libdebuff.debuffsByGuid
    if not aimed(unit) then return end
    local victim=UnitName("target")
    if not victim then return end
    local guid=U:Guid("target")
    if playerClass=="ROGUE" then args.points=GetComboPoints() end
    args.generation,args.victim,args.guid=generation,victim,guid
    args.session=session
end
local function rememberInput(args,effect,rank)
    local duration=libdebuff:GetDuration(effect,rank,nil,args.points)
    if duration<=0 then return end
    local U=DFUI_Libs.libunitscan
    local name,level=UnitName("target"),UnitLevel("target")
    local guid=U:Guid("target")
    if args.victim~=name or args.guid~=guid or args.generation~=U.targetGeneration
        or args.session~=libdebuff.debuffsByGuid then return end
    libdebuff:AddPending(name,level,effect,duration,"player",guid,rank,args.points)
end
-- Read combo points before spending them. An observer failure must neither
-- suppress the actual action nor change its argument list or return values.
local hooks={}
local function observe(name,record)
    local original=_G[name]
    if hooks[name] or type(original)~="function" then return end
    local named=name=="CastSpellByName"
    local function finish(input,args,...)
        if not libdebuff.started or not input.victim then return unpack(arg) end
        local ok,err=pcall(record,input,unpack(args))
        if not ok then DFUI:ReportError("libdebuff/"..name,err) end
        return unpack(arg)
    end
    _G[name]=function(...)
        if not libdebuff.started then return original(unpack(arg)) end
        local bound=named and DFUI.Raid and DFUI.Raid.boundCast
        if bound and bound.unit==arg[2] and bound.spell==arg[1] then
            return finish(bound,arg,original(unpack(arg)))
        end
        local ok,err=pcall(captureInput,arg,named and arg[2])
        if not ok then
            DFUI:ReportError("libdebuff/"..name,err)
            return original(unpack(arg))
        end
        return finish(arg,arg,original(unpack(arg)))
    end
    hooks[name]={original=original,wrapper=_G[name]}
end

-- Focus only reads the static duration table. Live combat tracking belongs
-- to Auras and Nameplates, and must start at most once between the two.
local owners,exact={}
function libdebuff:Start(owner)
    owners[owner or true]=true
    if self.started then return end
    scanner=scanner or DFUI_Libs.libtipscan:GetScanner("libdebuff")
    DFUI_Libs.libunitscan:Start("libdebuff")
    self.started=true
    self.prepareUnitCast=function(cast) captureInput(cast,cast.unit) end
    DFUI_Libs.libcast:Listen(onCast)
    exact=exact or CreateFrame("Frame")
    exact:SetScript("OnEvent",onExactAura)
    pcall(exact.RegisterEvent,exact,"AURA_CAST_ON_SELF")
    pcall(exact.RegisterEvent,exact,"AURA_CAST_ON_OTHER")
    libdebuff:RegisterEvent("PLAYER_ENTERING_WORLD")
    libdebuff:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
    libdebuff:RegisterEvent('CHAT_MSG_SPELL_PERIODIC_HOSTILEPLAYER_DAMAGE')
    libdebuff:RegisterEvent('CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE')
    libdebuff:RegisterEvent('CHAT_MSG_SPELL_FAILED_LOCALPLAYER')
    libdebuff:RegisterEvent('CHAT_MSG_SPELL_SELF_DAMAGE')
    libdebuff:RegisterEvent('PLAYER_TARGET_CHANGED')
    libdebuff:RegisterEvent('SPELLCAST_STOP')
    libdebuff:RegisterEvent('UNIT_AURA')

    if playerClass == 'PALADIN' then
        libdebuff:RegisterEvent('CHAT_MSG_COMBAT_SELF_HITS')
        libdebuff:RegisterEvent('UNIT_COMBAT')
    end

    observe("CastSpell",function(args,id,bookType)
        rememberInput(args,DFUI_Libs.libspell:GetSpellInfo(id,bookType))
    end)
    observe("CastSpellByName",function(args,spellName,unit)
        if not aimed(unit) then return end
        if args.spell then rememberInput(args,args.name,args.rank)
        else rememberInput(args,DFUI_Libs.libspell:GetSpellInfo(spellName)) end
    end)
    observe("UseAction",function(args,slot,target,selfcast)
        if selfcast or GetActionText(slot) or not IsCurrentAction(slot) then return end
        scanner:SetAction(slot)
        rememberInput(args,scanner:GetLine(1))
    end)
end

function libdebuff:Stop(owner)
    if not owners[owner] then return end
    owners[owner]=nil
    if next(owners) then return end
    self.started,self.prepareUnitCast=nil,nil
    self:UnregisterAllEvents()
    if exact then exact:UnregisterAllEvents() end
    DFUI_Libs.libcast:Unlisten(onCast)
    DFUI_Libs.libunitscan:Stop("libdebuff")
    self:RemovePending()
    self.targetEffects,self.targetCast,self.targetTimerChanged=nil,nil,nil
    self.debuffs,self.debuffsByGuid={},{}
    pendingHit,wound,lastSpell=nil,nil,nil
    snapshots,recentCasts,judgement={},{},nil
    -- Never unwind through a wrapper installed later by a different addon.
    -- A retained observer only forwards the call while no consumer is active.
    for name,hook in pairs(hooks) do
        if _G[name]==hook.wrapper then
            _G[name]=hook.original
            hooks[name]=nil
        end
    end
end

function libdebuff:TargetTimer(texture,observed)
    if not self.targetEffects then return end
    local record=observed or self.targetEffects[texture]
    if not record or not record.start or not record.duration then return end
    if not DFUI_Libs.libunitscan:Unique(UnitName("target")) then
        local guid=DFUI_Libs.libunitscan:Guid("target")
        local records=guid and self.debuffsByGuid[guid]
        if record.caster~="player" or not isJudgement(record.effect)
            or not records or records[record.effect]~=record then return end
    end
    local left=record.start+record.duration-GetTime()
    if left>0 then return record.duration,left end
end

function libdebuff:UnitDebuff(unit, id,rows)
    local texture,stacks,dtype,effect,record,rank,ambiguous=self:Slot(unit,id,rows)
    local duration,timeleft,caster=nil,-1,nil
    if record and record.start and record.start+record.duration>GetTime() then
        return effect,record.rank,texture,stacks,dtype,record.duration,record.start+record.duration-GetTime(),record.caster
    end

    if not effect or ambiguous then return effect,rank,texture,stacks,dtype,duration,timeleft,caster end
    local unitName = UnitName(unit)
    local unitLevel = UnitLevel(unit)
    local data = self.debuffs[unitName] and self.debuffs[unitName][unitLevel]
    data = data or self.debuffs[unitName] and self.debuffs[unitName][0]

    if data and data[effect]
        and (not forgotten[unit] or (data[effect].application or 0)>forgotten[unit])
        and DFUI_Libs.libunitscan:Unique(unitName)
        and data[effect].guid==DFUI_Libs.libunitscan:Guid(unit) then
        if data[effect].duration and data[effect].duration > 0 and data[effect].start then
            if data[effect].duration + data[effect].start > GetTime() then
                duration = data[effect].duration
                timeleft = duration + data[effect].start - GetTime()
                caster = data[effect].caster
            else
                data[effect] = nil  -- 过期，清除
            end
        elseif data[effect].duration == 0 or not data[effect].duration then
            -- duration 未知，清除脏数据以允许下次 UNIT_AURA 重新探测
            data[effect] = nil
        end
    end

    return effect, rank, texture, stacks, dtype, duration, timeleft, caster
end

function libdebuff:UnitDebuffByGuid(guid, id)
    local row=self:Snapshot(guid,guid)[id]
    if not row then return end
    local record=row.record
    if record and record.start and record.start+record.duration>GetTime() then
        return row.effect,record.rank or row.rank,row.texture,row.stacks,row.dtype,record.duration,
            record.start+record.duration-GetTime(),record.caster
    end
    return row.effect,row.rank,row.texture,row.stacks,row.dtype,nil,-1
end

local cache = {}
function libdebuff:UnitOwnDebuff(unit, id)
    for k in pairs(cache) do cache[k] = nil end

    local count = 1
    local rows=self:Snapshot(unit,DFUI_Libs.libunitscan:Guid(unit))
    for i = 1, 16 do
        local effect, rank, texture, stacks, dtype, duration, timeleft, caster = self:UnitDebuff(unit, i,rows)
        if not texture then break end
        if effect and not cache[effect] and caster and caster == 'player' then
            cache[effect] = true

            if count == id then
                return effect, rank, texture, stacks, dtype, duration, timeleft, caster
            else
                count = count + 1
            end
        end
    end
end

DFUI_Libs = DFUI_Libs or {}
DFUI_Libs.libdebuff = libdebuff
