-- Octo/TWThreat UDTS v4. Replies describe a live target, never a combat segment.
local M=DFUI.Meter
function M:ClearThreat()
    self.threat,self.target,self.received,self.nextQuery={},nil,nil,nil
    self.dirty=true
end

local function needTarget()
    for _,w in ipairs(M.windows) do
        if w.cfg.mode=="threat" and w.frame:IsShown() and not w.cfg.mini and M.editing~=w then
            if GetNumRaidMembers()==0 and GetNumPartyMembers()==0 then return end
            if not UnitExists("target") or not UnitCanAttack("player","target")
                or UnitIsDeadOrGhost("target") or not UnitAffectingCombat("target") then return end
            return UnitName("target")
        end
    end
end

function M:Poll(now)
    local target=needTarget()
    if self.target~=target then self:ClearThreat() self.target=target end
    if not target then return end
    if self.received and now-self.received>2 then
        self.threat,self.received,self.dirty={},nil,true
    end
    if now<(self.nextQuery or 0) then return end
    self.nextQuery=now+.5
    if SendAddonMessage and not IsAddOnLoaded("TWThreat") then
        SendAddonMessage("TWT_UDTSv4","limit=40",GetNumRaidMembers()>0 and "RAID" or "PARTY")
    end
end

function M:Reply(msg)
    if not self.target or type(msg)~="string" then return end
    local _,_,body=string.find(msg,"TWTv4=([^#]*)")
    if not body or self.target~=needTarget() then return end
    local rows={}
    for row in string.gfind(body,"[^;]+") do
        local _,_,name,tank,value,percent,melee=string.find(row,"^([^:]+):([01]):(%d+%.?%d*):(%-?%d+%.?%d*):([01])$")
        if name and self.members[name] and string.len(value)<=15 and string.len(percent)<=6 then
            rows[name]={name=name,value=tonumber(value),percent=tonumber(percent),tank=tank=="1",melee=melee=="1"}
        end
    end
    if not next(rows) and body~="" then return end
    self.threat,self.received,self.dirty=rows,GetTime(),true
end
