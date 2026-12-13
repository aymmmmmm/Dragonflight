-- ═══════════════════════════════════════════════════════════════
-- libdebuff - Debuff 时间追踪库 (DFUI 移植版)
-- 来源: Dragonflight3 / credit to shagu v1.1
-- 为 WoW 1.12 提供精确的 debuff 持续时间追踪
-- ═══════════════════════════════════════════════════════════════

-- cmatch: WoW combat log 格式字符串匹配
-- 将 %s/%d 占位符转为 (.+) 捕获组
local function cmatch(str, pattern)
    if not str or not pattern then return end
    local pat = string.gsub(pattern, "%%%d?%$?s", "(.+)")
    pat = string.gsub(pat, "%%%d?%$?d", "(.+)")
    local a1, a2, a3, a4, a5 = string.find(str, pat)
    if a1 then return a3, a4, a5 end
end

local libdebuff = CreateFrame('Frame', 'DFUI_DebuffScanner', UIParent)
local scanner = DFUI_Libs.libtipscan:GetScanner('libdebuff')
local _, playerClass = UnitClass('player')
local lastSpell

local REMOVE_PENDING = {
    SPELLIMMUNESELFOTHER, IMMUNEDAMAGECLASSSELFOTHER,
    SPELLMISSSELFOTHER, SPELLRESISTSELFOTHER, SPELLEVADEDSELFOTHER,
    SPELLDODGEDSELFOTHER, SPELLDEFLECTEDSELFOTHER, SPELLREFLECTSELFOTHER,
    SPELLPARRIEDSELFOTHER, SPELLLOGABSORBSELFOTHER, SPELLFAILCASTSELF
}

libdebuff.debuffs = {}
libdebuff.debuffsByGuid = {}
libdebuff.pending = {}
libdebuff.queueFrame = CreateFrame('Frame')
libdebuff.queueFrame.queue = {}
libdebuff.queueFrame.interval = 0.2
libdebuff.queueFrame:SetScript('OnUpdate', function()
    this.sinceLast = (this.sinceLast or 0) + arg1
    while this.sinceLast > this.interval do
        local item = table.remove(this.queue, 1)
        if item then item() end
        this.sinceLast = this.sinceLast - this.interval
        if table.getn(this.queue) == 0 then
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
local function FindDebuffEntry(effect)
    if extraRanks[effect] then return extraRanks[effect] end
    if DFUI_DebuffData and DFUI_DebuffData[effect] then return DFUI_DebuffData[effect] end
    if DFUI_Libs.debuffs and DFUI_Libs.debuffs[effect] then return DFUI_Libs.debuffs[effect] end
    if (effect=="Hand of Reckoning" or effect=="清算之手") and DFUI.Tweaks:Turtle() then return {[0]=3} end
end

function libdebuff:GetDuration(effect, rank, foreign)
    local entry = FindDebuffEntry(effect)
    if not entry then return 0 end

    local _,_,n=string.find(tostring(rank or ""), "(%d+)")
    local rankNum=tonumber(n) or 0
    if DFUI.Tweaks:Turtle() then
        if effect=="Insect Swarm" or effect=="虫群" then return 18 end
        if effect=="Moonfire" or effect=="月火术" then
            if tonumber(n)==1 then return 9 end
            return 18 -- Turtle supplies the same value for rank 0 / missing rank.
        end
    end
    rankNum = entry[rankNum] and rankNum or self:GetMaxRank(effect)
    local duration = entry[rankNum]

    if not duration then return 0 end

    local dyn = DFUI_Libs.plateData and DFUI_Libs.plateData.dyndebuffs or DFUI_DynDebuffs
    if dyn and not foreign then
        if playerClass=='ROGUE' and effect == dyn['Rupture'] then
            duration = duration + GetComboPoints() * 2
        elseif playerClass=='ROGUE' and effect == dyn['Kidney Shot'] then
            duration = duration + GetComboPoints() * 1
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

function libdebuff:AddPending(unit, level, effect, duration, caster, guid)
    if not unit or not effect or duration <= 0 then return end
    if not FindDebuffEntry(effect) then return end
    if self.pending[3] then return end

    self.pending[1] = unit
    self.pending[2] = level or 0
    self.pending[3] = effect
    self.pending[4] = duration
    self.pending[5] = caster
    self.pending[6] = guid

    self.pendingSerial=(self.pendingSerial or 0)+1
    local serial=self.pendingSerial
    self:QueueFunction(function()
        if serial==libdebuff.pendingSerial then libdebuff:PersistPending(nil,true) end
    end)
end

function libdebuff:RemovePending()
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

    libdebuff:RemovePending()
end

function libdebuff:RevertLastAction()
    if not lastSpell then return end
    lastSpell.start = lastSpell.startOld
    lastSpell.startOld = nil
end

function libdebuff:AddEffect(unit, level, effect, duration, caster, guid)
    if not unit or not effect then return end
    level = level or 0

    if not self.debuffs[unit] then self.debuffs[unit] = {} end
    if not self.debuffs[unit][level] then self.debuffs[unit][level] = {} end
    if not self.debuffs[unit][level][effect] then self.debuffs[unit][level][effect] = {} end

    lastSpell = self.debuffs[unit][level][effect]

    self.debuffs[unit][level][effect].effect = effect
    self.debuffs[unit][level][effect].startOld = self.debuffs[unit][level][effect].start
    self.debuffs[unit][level][effect].start = GetTime()
    self.debuffs[unit][level][effect].duration = duration or self:GetDuration(effect)
    self.debuffs[unit][level][effect].caster = caster

    if not guid and caster=="player" and unit==UnitName("target") then
        self.targetCast=lastSpell
    end
    if guid then
        if not self.debuffsByGuid[guid] then self.debuffsByGuid[guid] = {} end
        if not self.debuffsByGuid[guid][effect] then self.debuffsByGuid[guid][effect] = {} end
        -- An input hook cannot supersede an observed cast from another player.
        local recent=self.debuffsByGuid[guid][effect]
        if recent.id and recent.start+recent.duration>GetTime() then return end
        self.debuffsByGuid[guid][effect].effect = effect
        self.debuffsByGuid[guid][effect].start = GetTime()
        self.debuffsByGuid[guid][effect].duration = duration or self:GetDuration(effect)
        self.debuffsByGuid[guid][effect].caster = caster
    end
end

-- GUID events are independent of unit-frame visibility and do not require
-- a prior mouseover to populate libguid.guidMap.
local snapshots,nextSweep={},0
function libdebuff:CastEffect(guid,caster,id,name,rank,duration,exact)
    if not guid or guid=="" or not name or not duration or duration<=0 then return end
    local _,player=UnitExists("player")
    local owner=player and player==caster and "player" or caster
    local records=self.debuffsByGuid[guid] or {}
    self.debuffsByGuid[guid]=records
    local old=records[name]
    if old and old.exact and not exact and old.start+.3>GetTime() then return end
    local record={id=id,effect=name,rank=rank,start=GetTime(),duration=duration,caster=owner,exact=exact}
    records[name]=record
    local oldSnap=snapshots[guid]
    if oldSnap then
        for _,row in ipairs(oldSnap) do
            if row.effect==name and not row.ambiguous then row.record=record end
        end
    end
end

DFUI_Libs.libcast:Listen(function(caster,guid,kind,id)
    if kind~="CAST" or not id or not guid or guid=="" then return end
    local name,rank=SpellInfo(id)
    if not name then return end
    local _,player=UnitExists("player")
    local duration=libdebuff:GetDuration(name,rank,not player or player~=caster)
    libdebuff:CastEffect(guid,caster,id,name,rank,duration)
end)

pcall(function()
    local f=CreateFrame("Frame")
    f:RegisterEvent("AURA_CAST_ON_SELF")
    f:RegisterEvent("AURA_CAST_ON_OTHER")
    f:SetScript("OnEvent",function()
        local id,caster,guid,ms=arg1,arg2,arg3,arg8
        if not guid or guid=="" then guid=caster end
        if not id or not guid or type(ms)~="number" or ms<=0 or ms>=86400000 then return end
        local name,rank
        if type(SpellInfo)=="function" then name,rank=SpellInfo(id) end
        if libdebuff.onExactAura then libdebuff.onExactAura(guid,id,ms/1000,name) end
        libdebuff:CastEffect(guid,caster,id,name,rank,ms/1000,true)
    end)
end)

local function sweep(now)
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
end

function libdebuff:ForgetUnit(unit,guid)
    if guid then self.debuffsByGuid[guid]=nil end
    if guid or unit then snapshots[guid or unit]=nil end
    if unit=="target" then self.targetEffects,self.targetCast=nil,nil end
end

-- UNIT_AURA invalidates on change. A low-rate fallback covers GUIDs that
-- receive no unit-token events. The target frame and plates read the same rows.
function libdebuff:Snapshot(unit,guid,force,fresh)
    local now=GetTime()
    sweep(now)
    local key=guid or unit
    local previous=snapshots[key]
    local name=UnitName(unit)
    if previous and previous.name~=name then previous=nil end
    if previous and not force and now-previous.time<.35 then return previous end
    if fresh and not guid then previous=nil end
    local rows={time=now,name=name}
    local records=guid and self.debuffsByGuid[guid]
    local old,seen={},{}
    if previous then
        for _,row in ipairs(previous) do
            if row.effect then old[row.effect]=row end
        end
    end
    local effects={}
    for i=1,16 do
        local texture,stacks,dtype=UnitDebuff(unit,i)
        if not texture then break end
        local last=previous and previous[i]
        local effect,rank
        if not force and last and last.texture==texture and last.effect and last.effect~="" then
            effect,rank=last.effect,last.rank
        else
            scanner:SetUnitDebuff(unit,i)
            effect,rank=scanner:GetLine(1)
        end
        local row={texture=texture,stacks=stacks,dtype=dtype,effect=effect,rank=rank}
        rows[i]=row
        if effect and effect~="" then
            local prior=old[effect]
            local record=records and records[effect] or prior and prior.record
            if not guid and unit=="target" and previous and not prior and self.targetCast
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
    if unit=="target" then self.targetEffects=effects end
    snapshots[key]=rows
    return rows
end

function libdebuff:Slot(unit,i)
    local _,guid=UnitExists(unit)
    local row=self:Snapshot(unit,guid)[i]
    if row then return row.texture,row.stacks,row.dtype,row.effect,row.record,row.rank end
end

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
end

libdebuff:SetScript('OnEvent', function()
    if event == 'CHAT_MSG_COMBAT_SELF_HITS' then
        local hit = cmatch(arg1, COMBATHITSELFOTHER)
        local crit = cmatch(arg1, COMBATHITCRITSELFOTHER)
        if hit or crit then
            for seal in pairs(DFUI_Libs.judgements or DFUI_Judgements or {}) do
                local name = UnitName('target')
                local level = UnitLevel('target')
                if name and libdebuff.debuffs[name] then
                    if level and libdebuff.debuffs[name][level] and libdebuff.debuffs[name][level][seal] then
                        libdebuff:AddEffect(name, level, seal)
                    elseif libdebuff.debuffs[name][0] and libdebuff.debuffs[name][0][seal] then
                        libdebuff:AddEffect(name, 0, seal)
                    end
                end
            end
        end

    elseif event == 'CHAT_MSG_SPELL_PERIODIC_HOSTILEPLAYER_DAMAGE' or event == 'CHAT_MSG_SPELL_PERIODIC_CREATURE_DAMAGE' then
        local unit, effect = cmatch(arg1, AURAADDEDOTHERHARMFUL)
        if unit and effect then
            local level = UnitName('target') == unit and UnitLevel('target') or 0
            if not libdebuff.debuffs[unit] or not libdebuff.debuffs[unit][level] or not libdebuff.debuffs[unit][level][effect] then
                libdebuff:AddEffect(unit, level, effect)
            end
        end

    elseif event=="PLAYER_ENTERING_WORLD" then
        snapshots={}
        libdebuff.targetEffects,libdebuff.targetCast,libdebuff.debuffsByGuid=nil,nil,{}
        libdebuff:RemovePending()
    elseif event=="UPDATE_MOUSEOVER_UNIT" then
        snapshots.mouseover=nil
    elseif event=="PLAYER_TARGET_CHANGED" or (event=="UNIT_AURA" and arg1) then
        local fresh=event=="PLAYER_TARGET_CHANGED"
        local unit=fresh and "target" or arg1
        if fresh then
            libdebuff:ForgetUnit("target")
            libdebuff:RemovePending()
        end
        local exists,guid=UnitExists(unit)
        if exists and (unit=="target" or unit=="pet" or string.find(unit,"^party")
            or snapshots[guid or unit]) then
            libdebuff:Snapshot(unit,guid,true,fresh)
        end

    elseif event == 'CHAT_MSG_SPELL_FAILED_LOCALPLAYER' or event == 'CHAT_MSG_SPELL_SELF_DAMAGE' then
        if event=="CHAT_MSG_SPELL_SELF_DAMAGE" and DFUI.Tweaks:Turtle() and arg1 and arg2 then
            local unit,level=UnitName("target"),UnitLevel("target") or 0
            local _,guid=UnitExists("target")
            local holy=string.find(arg1,"Holy Strike",1,true) or string.find(arg1,"神圣打击",1,true)
            local fire=string.find(arg1,"Conflagrate",1,true) or string.find(arg1,"你的燃烧对",1,true)
            if unit and (holy or fire) and string.find(arg1,unit,1,true) then
                local records=libdebuff.debuffs[unit]
                local function adjust(list,fallback)
                    if not list then return end
                    for _,v in pairs(list) do
                        local name=v.effect
                        if not (fallback and records[level] and records[level][name])
                            and v.start and v.duration and v.start+v.duration>GetTime() then
                            if holy and (DFUI_Libs.judgements or {})[name] then v.start=GetTime()
                            elseif fire and (name=="Immolate" or name=="献祭") then v.duration=math.max(0,v.duration-3) end
                        end
                    end
                end
                if records then
                    adjust(records[level])
                    -- Unknown-level judgements are keyed by effect, not by unit alone.
                    if holy and level~=0 then adjust(records[0],true) end
                end
                if guid then adjust(libdebuff.debuffsByGuid[guid])
                else adjust(libdebuff.targetEffects) end
            end
        end
        for _, msg in pairs(REMOVE_PENDING) do
            local effect = cmatch(arg1, msg)
            if effect and libdebuff.pending[3] == effect then
                libdebuff:RemovePending()
                return
            elseif effect and lastSpell and lastSpell.startOld and lastSpell.effect == effect then
                libdebuff:RevertLastAction()
                return
            end
        end

    elseif event == 'SPELLCAST_STOP' then
        libdebuff:PersistPending()
    end
end)

-- Hook CastSpell / CastSpellByName / UseAction
-- 不使用 DFUI 环境中的 hooksecurefunc，直接在全局环境做 hook
local origCastSpell = CastSpell
CastSpell = function(id, bookType)
    origCastSpell(id, bookType)
    local effect, rank = DFUI_Libs.libspell:GetSpellInfo(id, bookType)
    local duration = libdebuff:GetDuration(effect, rank)
    local _, guid = UnitExists('target')
    libdebuff:AddPending(UnitName('target'), UnitLevel('target'), effect, duration, 'player', guid)
end

local origCastSpellByName = CastSpellByName
CastSpellByName = function(spellName, target)
    origCastSpellByName(spellName, target)
    local effect, rank = DFUI_Libs.libspell:GetSpellInfo(spellName)
    local duration = libdebuff:GetDuration(effect, rank)
    local _, guid = UnitExists('target')
    libdebuff:AddPending(UnitName('target'), UnitLevel('target'), effect, duration, 'player', guid)
end

local origUseAction = UseAction
UseAction = function(slot, target, button)
    origUseAction(slot, target, button)
    if GetActionText(slot) or not IsCurrentAction(slot) then return end
    scanner:SetAction(slot)
    local effect, rank = scanner:GetLine(1)
    local duration = libdebuff:GetDuration(effect, rank)
    local _, guid = UnitExists('target')
    libdebuff:AddPending(UnitName('target'), UnitLevel('target'), effect, duration, 'player', guid)
end

function libdebuff:TargetTimer(texture)
    if not self.targetEffects or not DFUI_Libs.libunitscan:Unique(UnitName("target")) then return end
    local record=self.targetEffects[texture]
    if not record or not record.start or not record.duration then return end
    local left=record.start+record.duration-GetTime()
    if left>0 then return record.duration,left end
end

function libdebuff:UnitDebuff(unit, id)
    local unitName = UnitName(unit)
    local unitLevel = UnitLevel(unit)
    local texture,stacks,dtype,effect,record,rank=self:Slot(unit,id)
    local duration,timeleft,caster=nil,-1,nil
    if record and record.start and record.start+record.duration>GetTime() then
        return effect,record.rank,texture,stacks,dtype,record.duration,record.start+record.duration-GetTime(),record.caster
    end

    local data = self.debuffs[unitName] and self.debuffs[unitName][unitLevel]
    data = data or self.debuffs[unitName] and self.debuffs[unitName][0]

    if data and data[effect] then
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
    for i = 1, 16 do
        local effect, rank, texture, stacks, dtype, duration, timeleft, caster = self:UnitDebuff(unit, i)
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
