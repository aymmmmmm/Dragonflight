-- Rare sightings require a local unit, never a map pin or a party target.
setfenv(1,DFUI:GetEnv())
local U=DFUI_Libs.libunitscan
local R={active={},last={},spawns=DFUI_Libs.rareSpawns}
DFUI.Rares=R
DFUI:NewDefaults("WorldMap",{
    rareEnabled={true},rareNormal={true},rareElite={true},rareSound={true},rareFlash={true},
    rareAuto={true},rareRange={40},rareRepeat={600},
})
local art=DFUI:GetInfoOrCons("media").."map\\VignetteKill"
function R.Icon(elite) return art..(elite and "Elite.tga" or ".tga") end

local locale=GetLocale()
local chinese=locale=="zhCN" or locale=="zhTW"
local names={}
local function index(name,id)
    if type(name)~="string" or name=="" then return end
    local old=names[name]
    if old==nil or old==id then names[name]=id else names[name]=false end
end
local function dictionary()
    local u=type(pfDB)=="table" and pfDB.units
    if type(u)=="table" then
        if type(u[locale])=="table" then return u[locale] end
        if not chinese and type(u.loc)=="table" then return u.loc end
    end
end
function R.Name(row)
    local dict=dictionary()
    local text=dict and dict[row[1]]
    if type(text)=="string" and text~="" then return text end
    return chinese and row[5] or row[4]
end
local function deaths()
    _G.DFUI_CharacterDB=_G.DFUI_CharacterDB or {}
    local db=_G.DFUI_CharacterDB
    if type(db.rareDeaths)~="table" then db.rareDeaths={} end
    return db.rareDeaths
end
function R:Status(row,now)
    for _,r in pairs(self.active) do
        if r.id==row[1] then return DFUI.L("附近发现"),true end
    end
    local died=deaths()[row[1]]
    if type(died)~="number" or died>now then return DFUI.L("暂无记录") end
    if row[6]<=0 then return DFUI.L("确认死亡"),false,died end
    local t=died+row[6]-now
    if t<=0 then return DFUI.L("等待确认"),false,died end
    local clock=string.format("%02d:%02d:%02d",math.floor(t/3600),math.mod(math.floor(t/60),60),math.mod(t,60))
    return DFUI.L("预计刷新").."  "..clock,false,died,clock
end

local function settings() return DFUI.tempDB.WorldMap end
function R:Enabled(rank)
    local db=settings()
    return self.driver and db.enabled and db.rareEnabled and
        ((rank=="rare" and db.rareNormal) or (rank=="rareelite" and db.rareElite))
end

-- Only consider the exact observed binding. A reused slot, hidden plate or
-- same-name replacement must not become a valid click or a death record.
local function same(r,u)
    if not u or not UnitExists(u) or UnitName(u)~=r.name then return end
    if r.guid and U:Guid(u)~=r.guid then return end
    return not UnitIsPlayer(u) and (UnitClassification(u)==r.rank or (r.guid and UnitIsDead(u)))
end
local function binding(r)
    local d=r.plate
    if d and d.serial==r.serial and d.parent:IsVisible() and d.label:GetText()==r.name
        and d.parent:GetName(1)==d.token and U:Guid(d.token)==r.guid and same(r,r.guid) then
        return r.guid
    end
    if (r.guid or r.token=="target") and same(r,"target") then return "target" end
    if (r.guid or r.token=="mouseover") and same(r,"mouseover") then return "mouseover" end
end
local function live(u)
    return u and not UnitIsDead(u) and UnitCanAttack("player",u)
        and (not UnitIsVisible or UnitIsVisible(u))
end
function R:Selectable(r)
    if not r or self.active[r.key]~=r or not self:Enabled(r.rank) then return end
    local u=binding(r)
    if not live(u) or (r.plate and u==r.guid and r.plate.health:GetValue()<=0) then return end
    if UnitExists("target") and UnitIsUnit("target",u) then return u,true end
    if r.guid then return u,false end
end
local function position(u)
    local ok,x,y,z=pcall(UnitPosition,u)
    if ok and type(x)=="number" and type(y)=="number" and type(z)=="number"
        and (x~=0 or y~=0) and x-x==0 and y-y==0 and z-z==0 then return x,y,z end
end
local xpProvider,xpDistance
local function distanceSquared(u)
    if SUPERWOW_VERSION and UnitPosition then
        local x,y,z=position("player")
        local a,b,c=position(u)
        if x and a then return (x-a)^2+(y-b)^2+(z-c)^2 end
    end
    -- 原版 UnitXP 返回经验值，不能当作码数。
    if UnitXP and UnitXP~=xpProvider then
        xpProvider=UnitXP
        local ok,enabled=pcall(UnitXP,"nop","nop")
        xpDistance=ok and enabled==true
    end
    if UnitXP and xpDistance then
        local ok,d=pcall(UnitXP,"distanceBetween","player",u)
        if ok and type(d)=="number" and d>0 and d-d==0 then return d*d end
    end
end
local function closeEnough(u)
    local range=math.min(40,math.max(20,settings().rareRange))
    local distance=distanceSquared(u)
    if distance then return distance<=range*range end
    -- Never turn an unknown distance into zero.
    return range>=30 and CheckInteractDistance and CheckInteractDistance(u,4)
end
local function busy()
    return R.combat or UnitAffectingCombat("player") or UnitExists("target")
        or R.casting or R.channel or UnitIsDeadOrGhost("player")
        or (SpellIsTargeting and SpellIsTargeting())
        or (CastingBarFrame and (CastingBarFrame.casting or CastingBarFrame.channeling))
end
function R:Choose(r,auto)
    if auto and (not r.auto or not settings().rareAuto or busy()) then r.auto=nil return end
    local u,already=self:Selectable(r)
    if not u or already or not TargetUnit or UnitIsDeadOrGhost("player") then return end
    if auto and not closeEnough(u) then return end
    -- Recheck after optional range APIs. A stale request must never be retried.
    r.auto=nil
    if auto and (busy() or self:Selectable(r)~=u) then return end
    TargetUnit(u)
end
local function unmark(r)
    local d=r.plate
    if d and d.rareRecord==r then
        if d.rareIcon then d.rareIcon:Hide() end
        d.rareRecord=nil
    end
    r.plate=nil
end
-- 100 码仅判定回程。首次目击不受距离限制，活体和尸体共用重复间隔。
local function zoneName()
    return GetRealZoneText and GetRealZoneText() or ""
end
local function remember(key,dead,now)
    local h={at=now,dead=dead,zone=zoneName(),sample=now+1}
    R.last[key]=h
    return h
end
local function returned(h,u,now,periodic)
    h.sample=now+1
    -- 仅跳过冷却期内无待处理回程的定时测距，离散的目标事件仍可记录越界。
    if periodic and not (h.back or h.lost or h.far) and now+1<h.at+settings().rareRepeat then return false end
    local distance=distanceSquared(u)
    if distance and distance>10000 then
        h.far=true
        return false
    end
    -- 距离未知时仅接受跨区或失去绑定后重新发现，不把缺失值当作零码。
    if not (h.back or h.lost or (h.far and distance)) then return false end
    h.back,h.lost,h.far=nil,nil,nil
    if now-h.at<settings().rareRepeat then return false end
    h.at,h.zone,h.out=now,zoneName(),nil
    return true
end
local corpseTokens={}
local function detached(h)
    if h and not h.plate and corpseTokens.target~=h and corpseTokens.mouseover~=h then h.lost=true end
end
local function changeZone()
    local zone,now=zoneName(),GetTime()
    for key,h in pairs(R.last) do
        if h.lost and now-h.at>=3600 and not R.active[key] then R.last[key]=nil
        elseif h.zone~=zone then h.out=true
        elseif h.out then h.back,h.out,h.sample=true,nil,0 end
    end
end
local function confirmDeath(r)
    if r.dead then return end
    r.dead=true
    local h=remember(r.key,true,GetTime())
    if (r.guid or r.token=="target") and same(r,"target") then corpseTokens.target=h end
    if (r.guid or r.token=="mouseover") and same(r,"mouseover") then corpseTokens.mouseover=h end
    detached(h)
    if r.id then deaths()[r.id]=time() end
end
local function expired(r)
    if r.dead then return true end
    local u=binding(r)
    -- 姓名板已被复用时，只接受原 GUID 仍能独立核实的死亡。
    if (u and UnitIsDead(u)) or (not u and r.guid and same(r,r.guid) and UnitIsDead(r.guid)) then
        confirmDeath(r)
        return true
    end
    if not R:Enabled(r.rank) or not live(u) then
        R.last[r.key].lost=true
        return true
    end
    -- 复用活体核验，不另起扫描。重复提醒不重新授权自动选中。
    local h,now=R.last[r.key],GetTime()
    if now>=h.sample and returned(h,u,now,true) and R.Alert then R:Alert(r) end
end
local function check()
    for key,r in pairs(R.active) do
        if expired(r) then
            R.active[key]=nil
            unmark(r)
        elseif r.auto then R:Choose(r,true) end
    end
    if R.UpdateAlert then R:UpdateAlert() end
    -- 未读提醒可以常驻，只有活体需要继续核验。
    if not next(R.active) then
        R.driver:UnregisterEvent("UNIT_HEALTH")
        R.driver:SetScript("OnUpdate",nil)
    end
end
local function tick()
    local now=GetTime()
    if now<R.nextTick then return end
    R.nextTick=now+.15
    check()
end
function R:Observe(u,d,rank)
    if not u or not UnitExists(u) then return end
    rank=rank or UnitClassification(u)
    if not self:Enabled(rank) or UnitIsPlayer(u) or (UnitIsVisible and not UnitIsVisible(u)) then return end
    local dead=UnitIsDead(u)
    if not dead and not UnitCanAttack("player",u) then return end
    local name=UnitName(u)
    if not name or name=="" or name==UNKNOWNOBJECT then return end
    local guid=U:Guid(u)
    if d and (not guid or guid~=d.guid or d.invalid or (d.dead and not dead)) then return end
    local key=guid or (rank..":"..name)
    local r,h,now=self.active[key],self.last[key],GetTime()
    if dead then
        -- 初见尸体无法确定死亡时刻，不加入活体跟踪，也不修改刷新估计。
        if r then return end
        local fresh=not h or not h.dead
        if fresh then h=remember(key,true,now) end
        if d then d.rareCorpse,h.plate=h,d end
        if not fresh and not returned(h,u,now,d) then return nil,h end
        if self.Alert then
            self:Alert({key=key,name=name,rank=rank,elite=rank=="rareelite",id=names[name],
                level=UnitLevel(u),corpse=true})
        end
        return nil,h
    end
    if d then d.rareCorpse=nil end
    local created=not r
    if r and (name~=r.name or rank~=r.rank) then return end
    if r and not d and returned(h,u,now) then r.notify=true end
    if not r then
        local fresh=not h or h.dead
        if fresh then remember(key,false,now) else fresh=returned(h,u,now) end
        r={key=key,token=u,guid=guid,name=name,rank=rank,elite=rank=="rareelite",id=names[name],
            level=UnitLevel(u),auto=fresh and guid and settings().rareAuto and not busy()}
        self.active[key]=r
        if r.id then deaths()[r.id]=nil end
        if fresh then r.notify=true end
        if not self.driver:GetScript("OnUpdate") then
            self.driver:RegisterEvent("UNIT_HEALTH")
            self.driver:SetScript("OnUpdate",tick)
        end
    end
    if d then
        if r.plate~=d then unmark(r) end
        r.plate,r.serial,d.rareRecord=d,d.serial,r
        if self.Mark then self:Mark(d,r) end
    elseif not guid then
        -- A transient mouseover must not displace a still-bound stock target.
        if u=="target" or r.token~="target" or not same(r,"target") then r.token=u end
    end
    if r.notify then
        r.notify=nil
        if self.Alert then self:Alert(r) end
    elseif created and self.RebindAlert then
        self:RebindAlert(r)
    end
    return r
end
function R:Release(d)
    local h=d.rareCorpse
    if h then
        d.rareCorpse=nil
        if h.plate==d then h.plate=nil detached(h) end
    end
    local r=d.rareRecord
    if not r then return end
    if r.guid and same(r,r.guid) and UnitIsDead(r.guid) then
        confirmDeath(r)
    end
    unmark(r)
end
function R:Reset(keepNotices)
    for _,r in pairs(self.active) do
        r.auto=nil
        unmark(r)
    end
    self.active={}
    corpseTokens={}
    if keepNotices then
        for _,h in pairs(self.last) do h.back,h.sample=true,0 end
        if self.current then
            self.notice:StopFlash()
            self:UpdateAlert()
        end
    else
        self.current=nil
        self.notices={}
        self.last={}
        if self.notice then self.notice:Hide() end
    end
    if self.driver then
        self.driver:UnregisterEvent("UNIT_HEALTH")
        self.driver:SetScript("OnUpdate",nil)
    end
end
function R:Start()
    if self.driver then return end
    -- Build the small alias index at login, outside the combat path.
    local dict=dictionary()
    for _,zone in pairs(self.spawns) do
        for _,row in ipairs(zone) do
            index(row[4],row[1])
            index(row[5],row[1])
            if dict then index(dict[row[1]],row[1]) end
        end
    end
    local f=CreateFrame("Frame")
    self.driver,self.nextTick=f,0
    for _,key in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
        "PLAYER_TARGET_CHANGED","UPDATE_MOUSEOVER_UNIT","ZONE_CHANGED_NEW_AREA","SPELLCAST_START","SPELLCAST_STOP",
        "SPELLCAST_FAILED","SPELLCAST_INTERRUPTED","SPELLCAST_CHANNEL_START","SPELLCAST_CHANNEL_STOP"}) do
        f:RegisterEvent(key)
    end
    f:SetScript("OnEvent",function()
        if event=="PLAYER_TARGET_CHANGED" or event=="UPDATE_MOUSEOVER_UNIT" then
            local u=event=="PLAYER_TARGET_CHANGED" and "target" or "mouseover"
            if settings().rareEnabled and UnitClassification then
                local old=corpseTokens[u]
                local _,h=R:Observe(u)
                corpseTokens[u]=h
                if old~=h then detached(old) end
            end
            if next(R.active) then check() end
        elseif event=="ZONE_CHANGED_NEW_AREA" then
            changeZone()
        elseif event=="UNIT_HEALTH" then
            if next(R.active) and (arg1=="target" or arg1=="mouseover" or R.active[arg1])
                and UnitIsDead(arg1) then check() end
        elseif event=="PLAYER_REGEN_DISABLED" then
            R.combat=true
            for _,r in pairs(R.active) do r.auto=nil end
        elseif event=="PLAYER_REGEN_ENABLED" then R.combat=nil
        elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD" then
            R:Reset(true)
            R.casting,R.channel,R.combat=nil,nil,nil
        elseif event=="SPELLCAST_CHANNEL_START" then R.channel=true
        elseif event=="SPELLCAST_CHANNEL_STOP" then R.channel=nil
        else R.casting=event=="SPELLCAST_START" end
    end)
end
