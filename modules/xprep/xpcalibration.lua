-- Only named, solo kill receipts can calibrate the outdoor estimate.
-- The session clock and the XP bar always use UnitXP, independently of chat.
local XP=DFUI.XPTracker
local formats={}
local function escape(text)
    return string.gsub(text,"([%%%(%)%.%+%-%*%?%[%]%^%$])","%%%1")
end

-- Compile the client's localized templates, including reordered %2$d etc.
-- Reject unknown layouts rather than treating an arbitrary number as XP.
local function compile(fmt,fields)
    if type(fmt)~="string" or fmt=="" then return end
    local pattern,pos,n,slots="^",1,0,{}
    while true do
        local i,j,order,kind=string.find(fmt,"%%(%d*%$?)([sd])",pos)
        if not i then break end
        n=n+1
        local key=tonumber(string.sub(order,1,-2)) or n
        if key<1 or key>fields or slots[key] then return end
        slots[key]=n
        -- The English group suffix can end in the same "bonus)" as a solo
        -- receipt. Never let the rest-state name absorb a second XP amount.
        local capture=kind=="d" and "(%d+)" or "(.-)"
        if key==3 then capture="(%+?%d+)" end
        if key==4 then capture="([^%d%+%,%(%)]+)" end
        pattern=pattern..escape(string.sub(fmt,pos,i-1))..capture
        pos=j+1
    end
    if n==fields then
        slots.pattern=pattern..escape(string.sub(fmt,pos)).."$"
        table.insert(formats,slots)
    end
end
compile(COMBATLOG_XPGAIN_FIRSTPERSON,2)
compile(COMBATLOG_XPGAIN_EXHAUSTION1,4)
if COMBATLOG_XPGAIN_EXHAUSTION2~=COMBATLOG_XPGAIN_EXHAUSTION1 then
    compile(COMBATLOG_XPGAIN_EXHAUSTION2,4)
end

local function receipt(text)
    if type(text)~="string" then return end
    for _,slots in ipairs(formats) do
        local _,_,a,b,c,d=string.find(text,slots.pattern)
        if a then
            local values={a,b,c,d}
            local amount=tonumber(values[slots[2]])
            local extra=slots[3] and tonumber(values[slots[3]]) or 0
            if amount and amount>extra and (not slots[3] or extra>0) then
                return values[slots[1]],amount,extra
            end
        end
    end
end

function XP.ClearPair(s)
    s.pair,s.verify=nil,nil
end

function XP.ResetKills(s)
    XP.ClearPair(s)
    s.samples,s.measured=nil,nil
end

function XP.Estimate(s)
    s.kills,s.normal,s.tentative=XP.Kills(s.level,s.left,s.rest,s.modes,s.mult,s.measured)
end

-- Allow the death flag to arrive just after both XP events. Never change
-- target, and never accept a live namesake or a second copy of one receipt.
function XP.VerifyKill(s,retry)
    local pair=s.pair
    if not pair or not pair.delta or not pair.amount then return end
    local exists,guid=UnitExists("target")
    if pair.delta~=pair.amount or GetTime()-pair.time>1 or not exists
        or pair.name~=UnitName("target") or pair.guid~=guid
        or UnitLevel("target")~=s.level or UnitLevel("player")~=s.level
        or UnitClassification("target")~="normal" or UnitIsPlayer("target")
        or (UnitPlayerControlled and UnitPlayerControlled("target"))
        or (UnitIsTapped and UnitIsTapped("target") and not (UnitIsTappedByPlayer and UnitIsTappedByPlayer("target")))
        or GetNumPartyMembers()>0 or GetNumRaidMembers()>0
        or (IsInInstance and IsInInstance()) or UnitXP("player")~=s.lastValue
        or (pair.extra>0 and s.rest<pair.amount) or (pair.extra==0 and s.rest>0) then
        XP.ClearPair(s)
        return
    end
    local dead=UnitIsDead("target")
    if not dead and not retry then
        s.verify=.2
        s.schedule()
        return
    end
    XP.ClearPair(s)
    if not dead then return end
    local t=s.samples
    if t and guid and t.guid==guid then return end
    local trusted=s.measured
    if trusted and trusted.total==pair.amount and trusted.extra==pair.extra then
        trusted.guid=guid
        s.samples=trusted
        return
    end
    -- Three identical total/bonus pairs prevent an isolated partial award
    -- from replacing a good estimate. Two conflicting kills retire it.
    if not t or t.total~=pair.amount or t.extra~=pair.extra then
        t={total=pair.amount,extra=pair.extra,normal=pair.amount-pair.extra,count=0}
        s.samples=t
    end
    t.guid=guid
    t.count=math.min(3,t.count+1)
    if t.count==3 then s.measured=t
    elseif t.count==2 then s.measured=nil end
    return true
end

-- Events can arrive in either order. Keep one unmatched pair for up to 1s.
function XP.RecordKill(s,delta,text)
    if not s.visible or not s.start or s.provisional or not formats[1]
        or not XP.SameLevelAllowed(s.level,XP.modes) then return end
    local now=GetTime()
    local pair=s.pair
    if not pair or now-pair.time>1 or (delta and pair.delta) or (not delta and pair.amount) then
        XP.ClearPair(s)
        pair={time=now}
    end
    if delta then
        pair.delta=delta
    else
        local name,amount,extra=receipt(text)
        if not name or name~=UnitName("target") then XP.ClearPair(s) return end
        local _,guid=UnitExists("target")
        pair.name,pair.amount,pair.extra,pair.guid=name,amount,extra,guid
    end
    s.pair=pair
    return XP.VerifyKill(s)
end
