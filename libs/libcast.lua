local N,U=DFUI.Tweaks,DFUI_Libs.libunitscan
local C={casts={},serial=0,listeners={},patterns={}}
DFUI_Libs.libcast=C
local spells=DFUI_Libs.spells or {}
local octo=DFUI_Libs.octoSpells
local interrupts=DFUI_Libs.interrupts or {}
local UNKNOWN_ICON="Interface\\Icons\\INV_Misc_QuestionMark"
local function texture(s)
    -- 本地法术表的 Ability_Temp 只有 DBC 名称，没有客户端贴图。保留真实法术书图标优先级。
    if s and s.icon=="Ability_Temp" then return UNKNOWN_ICON end
    if s and s.icon then return "Interface\\Icons\\"..s.icon end
end
function C:PlayerTexture(name)
    local index,book=DFUI_Libs.libspell:GetSpellIndex(name)
    if index then return GetSpellTexture(index,book) end
    if name==self.action and GetTime()<self.untilTime then return self.icon end
    local icon=DFUI_Libs.combatIcons and DFUI_Libs.combatIcons[name]
    if icon then return "Interface\\Icons\\"..icon end
    return texture(spells[name])
end
local function remember(name,icon)
    C.action,C.icon,C.untilTime=name,icon,GetTime()+.65
end

function C:Notify(key)
    for _,fn in ipairs(self.listeners) do
        local ok,err=pcall(fn,key)
        if not ok then DFUI:ReportError("libcast",err) end
    end
end
local tracker=CreateFrame("Frame")
local nextSweep
local away,fallenGuid,fallenName
local function stopSweep()
    nextSweep,C.overlapUntil=nil,nil
    tracker:SetScript("OnUpdate",nil)
end
local function sweep()
    local now=GetTime()
    if now<nextSweep then return end
    if C.overlapUntil and now>=C.overlapUntil then C.overlapUntil=nil end
    nextSweep=now+.5
    for key,v in pairs(C.casts) do if now>=v.finish then C.casts[key]=nil end end
    if not next(C.casts) then stopSweep() end
end
function C:Set(key,name,ms,icon,id,channel,estimated,target,previous,sourcePlayer)
    if away or not key or not name or type(ms)~="number" or ms<=0 then return end
    if (key==fallenGuid or key==fallenName) and (U.PendingDeath(self,"player") or UnitIsDeadOrGhost("player")) then return end
    self.serial=self.serial+1
    local start=GetTime()
    local cast={key=key,name=name,start=start,finish=start+ms/1000,icon=icon,id=id,
        channel=channel,estimated=estimated,serial=self.serial,target=target,previous=previous}
    if previous then self.overlapUntil=math.max(self.overlapUntil or 0,cast.finish) end
    -- A hide can precede the first draw. Pin the last known unique binding
    -- at log time, without consuming the target frame's independent record.
    if type(key)=="string" and string.sub(key,1,2)=="n:" then
        local mob=string.sub(key,3)
        cast.targetGeneration,cast.sourcePlayer=U.targetGeneration,sourcePlayer
        local d=U.platesByName[mob]
        if d and d.name==mob then cast.plate,cast.binding=d,d.serial end
    end
    self.casts[key]=cast
    if not nextSweep then
        nextSweep=start+.5
        tracker:SetScript("OnUpdate",sweep)
    end
    self:Notify(key)
end
function C:Clear(key,id,serial,start)
    local old=self.casts[key]
    if old and ((serial and serial~=old.serial) or (start and start~=old.start)) then return end
    if old and (not id or old.id==id or old.name==id) then
        self.casts[key]=nil
        if not next(self.casts) then stopSweep() end
        self:Notify(key)
    end
end
-- Only START messages describe the caster. Interrupt messages may be
-- sent on the interrupter's channel, and older clients omit the source.
local function matchesSource(sourcePlayer,unit)
    if sourcePlayer==nil or not unit or not UnitIsPlayer or not UnitExists(unit) then return true end
    return sourcePlayer==(not not UnitIsPlayer(unit))
end
function C:Get(guid,name,unit)
    local cast=guid and self.casts[guid]
    if not cast and name then
        local estimate=self.casts["n:"..name]
        if estimate and U:Unique(name) and matchesSource(estimate.sourcePlayer,unit) then cast=estimate end
    end
    if cast and cast.finish>GetTime() then return cast end
end
-- A log-only cast can be shown on one button for one binding lifetime.
-- Losing the button must not cancel the target frame's independent display.
function C:PlateCast(d)
    if d.invalid then return end
    local cast=d.guid and self.casts[d.guid]
    if not cast and d.name then
        local key="n:"..d.name
        cast=self.casts[key]
        if not cast then return end
        if not U:Unique(d.name) then
            -- The estimate is now ambiguous even for the target frame.
            self:Clear(key,nil,cast.serial)
            return
        end
        if not matchesSource(cast.sourcePlayer,d.unit) then return end
        if cast.plate and (cast.plate~=d or cast.binding~=d.serial) then return end
        cast.plate,cast.binding=d,d.serial
    end
    if cast and cast.finish>GetTime() then return cast end
end
-- Enhanced timing can work even when the matching client spell record
-- is unavailable. Skip invalid metadata, and try again on the next read.
function C.SpellInfo(id)
    if not id or type(SpellInfo)~="function" then return end
    local ok,name,rank,icon=pcall(SpellInfo,id)
    if not ok then return end
    if type(name)~="string" or name=="" then name=nil end
    if type(rank)=="number" then rank=tostring(rank)
    elseif type(rank)~="string" then rank=nil end
    if type(icon)~="string" or icon=="" then icon=nil end
    return name,rank,icon
end
function C:Event(guid,kind,id,ms,serial,start,target)
    if not U.GuidValue(guid) or not id then return end
    target=U.GuidValue(target)
    local current=self.casts[guid]
    if (kind=="CAST" or kind=="FAIL") and not serial and not start
        and current and current.id==id and current.target and target and current.target~=target then
        -- Same caster and spell, different known recipient. This also applies
        -- to channels and delayed timer corrections, even after a prior FAIL.
        local previous=current.previous
        if kind=="FAIL" and previous and previous.target==target then previous.consumed=true end
        return
    end
    if kind=="CAST" and type(ms)=="number" and ms>0 then
        -- A timed CAST can update a matching START. Procs must not replace
        -- the active cast, and a late combat event must not revive one.
        local old=current
        if not old or old.id~=id or old.finish<=GetTime() or (serial and old.serial~=serial)
            or (start and old.start~=start) then return end
        self:Set(guid,old.name,ms,old.icon,id,old.channel,false,old.target,old.previous)
    elseif kind=="START" or kind=="CHANNEL" then
        -- Remember one unresolved START. Never retain a chain of cast objects.
        local old,previous=current
        if kind=="START" and old and not old.channel and old.id==id and old.finish>GetTime() then
            previous={serial=old.serial,start=old.start,target=old.target}
        end
        local name,_,icon=C.SpellInfo(id)
        -- A missing START time can be estimated. An explicit zero, a channel
        -- or a timed event must retain the client's semantics.
        local estimated=false
        if kind=="START" and ms==nil and octo then
            ms=octo.castMS[id]
            estimated=ms~=nil
        end
        self:Set(guid,name or UNKNOWN or "?",ms,icon,id,kind=="CHANNEL",estimated,target,previous)
    elseif kind=="CAST" or kind=="FAIL" then
        local previous=current and current.previous
        if kind=="FAIL" and previous and not previous.consumed and current.id==id then
            -- Five-field SuperWoW FAIL has no cast number. After START A,
            -- START B, consume one ambiguous failure as A. A known B wins.
            if serial or start then
                if serial==previous.serial or (not serial and start==previous.start and start~=current.start) then
                    previous.consumed=true
                    return
                end
            elseif not (target and target~="" and target==current.target and previous.target
                and previous.target~="" and previous.target~=target) then
                previous.consumed=true
                return
            end
        end
        self:Clear(guid,id,serial,start)
    end
end

-- Share one optional event registration. Aura learning can run independently
-- of the target and nameplate cast bars.
local enhanced,eventFrame,consumers=nil,nil,{}
function C:Listen(fn)
    if not SUPERWOW_VERSION or type(SpellInfo)~="function" then return false end
    if enhanced==nil then
        local f=eventFrame or CreateFrame("Frame")
        eventFrame=f
        local ok,result=pcall(f.RegisterEvent,f,"UNIT_CASTEVENT")
        enhanced=ok and result~=false
        if enhanced then
            f:SetScript("OnEvent",function()
                local caster,target,kind,id,ms=U.GuidValue(arg1),U.GuidValue(arg2),arg3,arg4,arg5
                for _,listener in ipairs(consumers) do
                    local called,err=pcall(listener,caster,target,kind,id,ms)
                    if not called then DFUI:ReportError("UNIT_CASTEVENT",err) end
                end
            end)
        end
    end
    if enhanced then
        for _,listener in ipairs(consumers) do if listener==fn then return true end end
        table.insert(consumers,fn)
    end
    return enhanced
end

local function remove(list,fn)
    for i,v in ipairs(list) do
        if v==fn then table.remove(list,i) return true end
    end
end

function C:Unlisten(fn)
    if remove(consumers,fn) and not next(consumers) then
        eventFrame:UnregisterEvent("UNIT_CASTEVENT")
        enhanced=nil
    end
end

-- Compile FrameXML format strings once. Map positional conversions to semantic indices.
local formats={}
function C:LogFormat(fmt)
    if not fmt then return end
    if formats[fmt] then return formats[fmt] end
    local pattern,pos,index,slots="^",1,0,{}
    local function literal(s) return (string.gsub(s,"([%(%)%.%%%+%-%*%?%[%]%^%$])","%%%1")) end
    while true do
        local a,b,num,typ=string.find(fmt,"%%(%d*)%$?([sd])",pos)
        if not a then break end
        index=index+1
        slots[tonumber(num) or index]=index
        pattern=pattern..literal(string.sub(fmt,pos,a-1))..(typ=="d" and "(%d+)" or "(.-)")
        pos=b+1
    end
    slots.pattern=pattern..literal(string.sub(fmt,pos)).."$"
    formats[fmt]=slots
    return slots
end
function C:Compile(fmt,who,what,kind)
    local slots=self:LogFormat(fmt)
    if not slots or not slots[who] or not slots[what] then return end
    table.insert(self.patterns,{slots.pattern,slots[who]+2,slots[what]+2,kind})
end
local playerSource={
    CHAT_MSG_SPELL_FRIENDLYPLAYER_DAMAGE=true, CHAT_MSG_SPELL_FRIENDLYPLAYER_BUFF=true,
    CHAT_MSG_SPELL_HOSTILEPLAYER_DAMAGE=true, CHAT_MSG_SPELL_HOSTILEPLAYER_BUFF=true,
    CHAT_MSG_SPELL_CREATURE_VS_CREATURE_DAMAGE=false, CHAT_MSG_SPELL_CREATURE_VS_CREATURE_BUFF=false
}
-- A localized combat string sometimes includes an explicit rank. Only
-- strip a suffix if both the name and that rank occur in the OCTO table.
local function logSpell(text)
    if not octo then return text end
    local ranks=octo.casts[text]
    if ranks then return text,ranks[0] end
    if not string.find(text,"(",1,true) then return text end
    local _,_,name,rank=string.find(text,"^(.-)%s*%([^%d%(%)]+(%d+)%)$")
    ranks=name and octo.casts[name]
    if ranks and ranks[tonumber(rank)] then return name,ranks[tonumber(rank)] end
    return text
end
function C:Log(msg,source)
    if not msg then return end
    for _,p in ipairs(self.patterns) do
        -- 多数日志不匹配，先判断再建表
        if string.find(msg,p[1]) then
            local values={string.find(msg,p[1])}
            local mob=values[p[2]]
            local spell,base=logSpell(values[p[3]])
            local key="n:"..mob
            if p[4]=="interrupt" then
                -- Only resolve an overlapping cast with a unique visible identity.
                if not U:Unique(mob) then return end
                local d=U.platesByName[mob]
                local guid=d and d.name==mob and d.guid
                if UnitName("target")==mob then
                    local selected=U:Guid("target")
                    if guid and selected~=guid then return end
                    guid=selected
                end
                local cast=guid and self.casts[guid]
                if cast and cast.previous and cast.name==spell then self:Clear(guid,cast.id,cast.serial) end
            elseif p[4]=="start" then
                local player=playerSource[source]
                if player~=nil and UnitName("target")==mob and not matchesSource(player,"target") then return end
                local data=spells[spell]
                self:Clear(key)
                local ms=base or (data and data.t)
                if ms and U:Unique(mob) then self:Set(key,spell,ms,texture(data) or UNKNOWN_ICON,nil,false,true,nil,nil,player) end
            elseif p[4]=="stop" then self:Clear(key,spell)
            elseif interrupts[spell] then self:Clear(key) end
            return
        end
    end
end

-- A bar may drop and reacquire the last subscription many times before
-- reload. Keep the selected source, but recheck event support on acquisition.
local castTracking
N:Login(function()
    castTracking=not not N:On(34)
    if DFUI.tempDB.Cast and DFUI.tempDB.Cast.enabled then
        local scan=DFUI_Libs.libtipscan:GetScanner("casticon")
        N:Before(_G,"UseAction",function(slot)
            if not slot or not HasAction(slot) then return end
            scan:SetAction(slot)
            remember(scan:GetLine(1),GetActionTexture(slot))
        end)
        N:Before(_G,"ContainerFrameItemButton_OnClick",function(button)
            if button~="RightButton" or not this or not this:GetParent() then return end
            local bag,slot=this:GetParent():GetID(),this:GetID()
            local link=GetContainerItemLink(bag,slot)
            local _,_,name=string.find(link or "","%[(.-)%]")
            remember(name,GetContainerItemInfo(bag,slot))
        end)
    end
end)

local function observe(guid,target,kind,id,ms)
    C:Event(guid,kind,id,ms,nil,nil,target)
end
local function reset(leaving)
    away,fallenGuid,fallenName,C.deathHP=leaving,nil,nil,nil
    C.casts={}
    stopSweep()
    C:Notify()
end
tracker:SetScript("OnEvent",function()
    if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEAVING_WORLD" then
        reset(event=="PLAYER_LEAVING_WORLD")
    elseif away then return
    elseif event=="PLAYER_DEAD" then
        -- The player can be the target or become it after resurrection.
        -- Only retire the player's own cast, never a spell targeting them.
        U.PlayerLife(C,event)
        fallenGuid=U:Guid("player")
        local name=UnitName("player")
        fallenName=name and U:Unique(name) and "n:"..name or nil
        if fallenGuid then C:Clear(fallenGuid) end
        if fallenName then C:Clear(fallenName) end
    elseif event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then
        fallenGuid,fallenName,C.deathHP=nil,nil,nil
    elseif not C.enhanced or (C.overlapUntil and GetTime()<C.overlapUntil) then C:Log(arg1,event) end
end)

-- The target bar and plate renderer share one tracker. Aura and shield
-- consumers of UNIT_CASTEVENT have a separate lifetime.
function C:Track(fn,on)
    if not on then
        if not remove(self.listeners,fn) or next(self.listeners) then return end
        tracker:UnregisterAllEvents()
        self:Unlisten(observe)
        self.enhanced=nil
        reset()
        return
    end
    for _,v in ipairs(self.listeners) do if v==fn then return end end
    table.insert(self.listeners,fn)
    if self.listeners[2] then return end
    self.patterns={}
    local f=tracker
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("PLAYER_LEAVING_WORLD")
    f:RegisterEvent("PLAYER_DEAD")
    f:RegisterEvent("PLAYER_ALIVE")
    f:RegisterEvent("PLAYER_UNGHOST")
    if castTracking==nil then castTracking=not not N:On(34) end
    C.enhanced=castTracking and N:Own(34) and C:Listen(observe)
    if C.enhanced then
        C:Compile(SPELLINTERRUPTSELFOTHER,1,2,"interrupt")
        C:Compile(SPELLINTERRUPTOTHEROTHER,2,3,"interrupt")
        for _,e in ipairs({"SELF_DAMAGE","PARTY_DAMAGE","FRIENDLYPLAYER_DAMAGE","HOSTILEPLAYER_DAMAGE","CREATURE_VS_CREATURE_DAMAGE"}) do
            f:RegisterEvent("CHAT_MSG_SPELL_"..e)
        end
    else
        C:Compile(SPELLCASTOTHERSTART,1,2,"start")
        C:Compile(SPELLPERFORMOTHERSTART,1,2,"start")
        C:Compile(SPELLINTERRUPTSELFOTHER,1,2,"stop")
        C:Compile(SPELLINTERRUPTOTHEROTHER,2,3,"stop")
        C:Compile(AURAADDEDOTHERHELPFUL,1,2)
        C:Compile(AURAADDEDOTHERHARMFUL,1,2)
        C:Compile(SPELLLOGSELFOTHER,2,1)
        C:Compile(SPELLLOGCRITSELFOTHER,2,1)
        C:Compile(SPELLLOGOTHEROTHER,3,2)
        C:Compile(SPELLLOGCRITOTHEROTHER,3,2)
        for _,e in ipairs({"SELF_DAMAGE",
            "HOSTILEPLAYER_DAMAGE",
            "HOSTILEPLAYER_BUFF",
            "FRIENDLYPLAYER_DAMAGE",
            "FRIENDLYPLAYER_BUFF",
            "PERIODIC_HOSTILEPLAYER_BUFFS",
            "PERIODIC_FRIENDLYPLAYER_BUFFS",
            "PERIODIC_HOSTILEPLAYER_DAMAGE",
            "PERIODIC_FRIENDLYPLAYER_DAMAGE",
            "PERIODIC_SELF_DAMAGE",
            "PARTY_DAMAGE",
            "PARTY_BUFF",
            "PERIODIC_PARTY_DAMAGE",
            "PERIODIC_PARTY_BUFFS",
            "PERIODIC_CREATURE_DAMAGE",
            "PERIODIC_CREATURE_BUFFS",
            "CREATURE_VS_CREATURE_DAMAGE",
            "CREATURE_VS_CREATURE_BUFF"}) do f:RegisterEvent("CHAT_MSG_SPELL_"..e) end
    end
end

function C:BarColor(channel,full)
    if channel then return .07,.58,.59 end
    if full then return .9,.8,0 end
    return .83,.48,.09
end
function C:Bar(parent,w,h,showSpark,full)
    local b=CreateFrame("StatusBar",nil,parent)
    b:SetWidth(w) b:SetHeight(h)
    b:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
    b:SetMinMaxValues(0,1)
    local bg=b:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(b) bg:SetTexture(0,0,0,.85)
    local icon=b:CreateTexture(nil,"ARTWORK")
    icon:SetWidth(h) icon:SetHeight(h) icon:SetPoint("RIGHT",b,"LEFT",-1,0)
    local text=DFUI.Typography.New(b, nil,"OVERLAY", "GameFontNormalSmall")
    text:SetPoint("CENTER",b,"CENTER",0,0)
    text:SetWidth(w-2) text:SetHeight(h)
    text:SetTextColor(1, 1, 1)
    b.label,b.icon=text,icon
    if showSpark then
        local spark=b:CreateTexture(nil,"OVERLAY")
        if DFUI.Motion and DFUI.Motion.bindPip then
            DFUI.Motion.bindPip(spark)
        else
            spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
            spark:SetBlendMode("ADD")
            spark:SetTexCoord(.25,.75,0,1)
            spark:SetWidth(3)
        end
        spark:SetHeight(h*1.25)
        b.spark=spark
    end
    local function draw()
        local c=b.cast
        local now=GetTime()
        if not c or now>=c.finish or C.casts[c.key]~=c then b:Bind(nil) return end
        if b.clock then
            local tenths=math.floor((c.channel and c.finish-now or now-c.start)*10+.5)
            if b.tenths~=tenths then
                b.clock:SetText((c.estimated and "~" or "")..string.format("%.1f",tenths/10))
                b.tenths=tenths
            end
        end
        local progress=(now-c.start)/(c.finish-c.start)
        local value=c.channel and 1-progress or progress
        b:SetValue(value)
        if DFUI.Motion then DFUI.Motion.tip(b,value) end
        if b.spark then
            b.spark:SetPoint("CENTER",b,"LEFT",value*b:GetWidth(),0)
        end
    end
    function b:Bind(c)
        if self.cast==c then return end
        self.cast,self.tenths=c,nil
        if not c then self:Hide() return end
        self:SetStatusBarColor(C:BarColor(c.channel,full))
        icon:SetTexture(c.icon or UNKNOWN_ICON)
        DFUI.ItemArt.Icon(icon)
        text:SetText((not self.clock and c.estimated and "~" or "")..c.name)
        self:Show()
        draw()
    end
    b:SetScript("OnUpdate",draw)
    b:Hide()
    return b
end
