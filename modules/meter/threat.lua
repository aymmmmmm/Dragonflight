-- Octo/TWThreat UDTS v4. The server echoes neither a target nor a request ID.
-- Keep only one query outstanding, including across target changes.
local M=DFUI.Meter
local INTERVAL,TIMEOUT,TTL=.5,1,2
-- A response can arrive near its timeout, then live through a sample TTL
-- and a switch TTL. Include both ends of the interval and a boundary reply.
local MAX_RECENT=math.ceil((TIMEOUT+2*TTL)/INTERVAL)+2

-- Several retries can time out while the same target is selected. Remember
-- each timeout separately, for a bounded interval only. Repeated switches
-- never extend the lifetime of an already abandoned query.
local function expire(self,now)
    if self.recent then
        for i=table.getn(self.recent),1,-1 do
            if now>=self.recent[i].untilTime then table.remove(self.recent,i) end
        end
    end
    local list=self.timeouts
    if list then
        for i=table.getn(list),1,-1 do
            if now>=list[i].expires then table.remove(list,i) end
        end
    end
    if self.pending and now>=self.pending then
        local untilTime=self.pending+TTL
        if now<untilTime then
            self.timeouts=list or {}
            table.insert(self.timeouts,{expires=untilTime,old=self.abandoned})
        end
        self.pending,self.abandoned=nil,nil
    end
    if self.passiveUntil and now>=self.passiveUntil then self.passiveUntil=nil end
end

local function remember(self,body,now,active)
    -- Bounded history also catches A -> B -> A and duplicates from a prior poll.
    local recent=self.recent or {}
    self.recent=recent
    -- Display age and duplicate detection have different clocks. A quick
    -- answer can be copied until the last eligible query's delivery deadline.
    local untilTime=now+TTL
    if not self.passive then
        local last=self.timeouts and self.timeouts[table.getn(self.timeouts)]
        if self.pending then untilTime=math.max(untilTime,self.pending+TTL)
        elseif last then untilTime=math.max(untilTime,last.expires) end
    end
    -- Equal values refresh their position as well as their deadline.
    for i,r in ipairs(recent) do
        if r.body==body then
            r.untilTime,r.active=math.max(r.untilTime,untilTime),active
            if i<table.getn(recent) then
                table.remove(recent,i)
                table.insert(recent,r)
            end
            return
        end
    end
    if table.getn(recent)>=MAX_RECENT then table.remove(recent,1) end
    table.insert(recent,{body=body,untilTime=untilTime,active=active})
end

function M:ClearThreat(changed)
    -- A passive sender can keep querying while the window is closed or
    -- while several target changes occur between two updates.
    if self.target or changed then
        local now=GetTime()
        if self.recent then
            for _,r in ipairs(self.recent) do
                if r.active and now<r.untilTime then r.active,r.untilTime=nil,math.max(r.untilTime,now+TTL) end
            end
        end
        expire(self,now)
        if self.timeouts then
            for _,query in ipairs(self.timeouts) do
                if not query.old then query.expires,query.old=math.max(query.expires,now+TTL),true end
            end
        end
        self.switchedUntil=now+TTL
        if self.passive then self.passiveUntil=self.switchedUntil end
        if self.pending then self.abandoned=true end
    end
    self.threat,self.target,self.targetGUID,self.received={},nil,nil,nil
    self.threatDirty,self.firstQueryAt=nil,nil
    self.dirty=true
end

function M:DrawThreat()
    self.threatDirty=nil
    local visible
    for _,w in ipairs(self.windows) do
        if w.cfg.mode=="threat" then
            self:Draw(w)
            if not w.cfg.mini and self.editing~=w and w.frame:IsVisible() then visible=true end
        end
    end
    return visible
end

local function needTarget()
    if M.leavingWorld then return end
    for _,w in ipairs(M.windows) do
        if w.cfg.mode=="threat" and w.frame:IsVisible() and not w.cfg.mini and M.editing~=w then
            if GetNumRaidMembers()==0 and GetNumPartyMembers()==0 then return end
            local exists,guid=DFUI_Libs.libunitscan.UnitExists("target")
            if not exists or not UnitCanAttack("player","target")
                or UnitIsDeadOrGhost("target") or not UnitAffectingCombat("target") then return end
            return UnitName("target"),guid
        end
    end
end

function M:CheckThreatTarget()
    if not self.target then return end
    local target,guid=needTarget()
    if self.target~=target or self.targetGUID~=guid then
        self:ClearThreat(true)
        self.threatDirty=self:DrawThreat()
    end
end

function M:Poll(now)
    self.firstQueryAt=nil
    local target,guid=needTarget()
    local passive=target and IsAddOnLoaded("TWThreat") and true or false
    if self.target~=target or self.targetGUID~=guid or self.target and self.passive~=passive then
        self:ClearThreat()
        self.target,self.targetGUID,self.passive=target,guid,passive
        if target then
            if self.switchedUntil and passive then self.passiveUntil=self.switchedUntil end
            self.switchedUntil=nil
        end
    end
    expire(self,now)
    if not target then return end
    if self.received and now-self.received>TTL then
        self.threat,self.received,self.dirty={},nil,true
    end
    -- A fast B reply can otherwise consume the old A slot, allowing A's
    -- late reply to look like the result of a second B query. Never mix
    -- active queries for two targets within the late-reply window.
    local oldest=self.timeouts and self.timeouts[1]
    if passive or self.passiveUntil or self.pending or oldest and oldest.old or not SendAddonMessage then return end
    if now<(self.nextQuery or 0) then
        -- Only the send interval is left. A timeout still needs a regular
        -- poll so rapid switches do not start another uncertain request early.
        if not self.received then self.firstQueryAt=self.nextQuery end
        return
    end
    self.nextQuery,self.pending=now+INTERVAL,now+TIMEOUT
    -- A third-party wrapper may fail even after forwarding the request.
    -- Keep the deadline, allow the rest of the meter to draw and report once.
    local ok,err=pcall(SendAddonMessage,"TWT_UDTSv4","limit=40",GetNumRaidMembers()>0 and "RAID" or "PARTY")
    if ok then self.sendFailed=nil
    elseif not self.sendFailed then
        self.sendFailed=true
        DFUI:ReportError("Meter/TWThreat",err)
    end
end

function M:Reply(msg)
    if type(msg)~="string" then return end
    local first,last=string.find(msg,"TWTv4=",1,true)
    if not first or (first>1 and string.find(string.sub(msg,first-1,first-1),"[%w_]"))
        or string.find(msg,"TWTv4=",last+1,true) then return end
    local body=string.sub(msg,last+1,(string.find(msg,"#",last+1,true) or string.len(msg)+1)-1)
    local now=GetTime()
    local target,guid=needTarget()
    if self.target and (self.target~=target or self.targetGUID~=guid) then
        self:ClearThreat()
        self:DrawThreat()
    end
    expire(self,now)
    -- Another addon's requests cannot be counted. A quick B reply can arrive
    -- before A, so never end this window upon seeing the first packet.
    if self.passiveUntil then return end
    local oldest=self.timeouts and self.timeouts[1]
    -- TWThreat may start sending before Poll sees the handoff. Its answers
    -- cannot retire any local request, even after the passive switch window.
    if (self.pending or oldest) and (self.passive or IsAddOnLoaded("TWThreat")) then return end
    local drain=oldest and oldest.old
    if not self.abandoned and not drain and (not self.target or not self.passive and not self.pending and not oldest) then return end
    if self.rosterDirty then self:Roster() self.rosterDirty=nil end
    local rows={}
    for row in string.gfind(body,"[^;]+") do
        local _,_,name,tank,value,percent,melee=string.find(row,"^([^:]+):([01]):(%d+%.?%d*):(%-?%d+%.?%d*):([01])$")
        if not name or string.len(value)>15 or string.len(percent)>6 or rows[name] then return end
        if self.members[name] then
            rows[name]={name=name,value=tonumber(value),percent=tonumber(percent),tank=tank=="1",melee=melee=="1"}
        end
    end
    if not next(rows) and body~="" then return end
    -- A previously seen answer cannot be used to account for another
    -- unanswered request. Keep the original deadline for equal samples.
    local late=not self.passive and not self.pending and oldest
    local repeated
    if self.recent then
        for _,r in ipairs(self.recent) do
            if r.body==body then
                if not r.active or late then return end
                repeated=true
                break
            end
        end
    end
    if self.abandoned or drain then
        -- The first answer could be for the earliest query. Never shorten
        -- the grace period of a later request by retiring that request first.
        remember(self,body,now)
        if drain then table.remove(self.timeouts,1)
        else
            self.pending,self.abandoned=nil,nil
            -- The outstanding request answered before timing out. Recheck
            -- the new target on the first permitted frame, without a full tick.
            if self.target then self.firstQueryAt=self.nextQuery or now end
        end
        return
    end
    remember(self,body,now,true)
    if not self.passive then
        if late then
            table.remove(self.timeouts,1)
            return -- retire a second answer without repainting
        elseif repeated then
            -- A stable value and a duplicate cannot be distinguished. Keep
            -- polling this target normally, but guard a switch for the rest
            -- of this request's lifetime, even for an empty reply.
            self.timeouts=self.timeouts or {}
            table.insert(self.timeouts,{expires=self.pending+TTL})
        elseif oldest then
            -- A distinct answer can belong to the oldest ambiguous request,
            -- even when it followed an equal sample. Keep the newest deadline.
            table.remove(self.timeouts,1)
            oldest.expires=self.pending+TTL
            table.insert(self.timeouts,oldest)
        end
    end
    self.pending=nil
    self.threat,self.received,self.dirty,self.threatDirty=rows,now,true,true
end
