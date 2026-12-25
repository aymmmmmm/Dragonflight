local N,U=DFUI.Tweaks,DFUI_Libs.libunitscan
local C={casts={},serial=0,listeners={},patterns={}}
DFUI_Libs.libcast=C
local spells=DFUI_Libs.spells or {}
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

function C:Notify()
    for _,fn in ipairs(self.listeners) do fn() end
end
function C:Set(key,name,ms,icon,id,channel,estimated,target,previous)
    if not key or not name or type(ms)~="number" or ms<=0 then return end
    self.serial=self.serial+1
    local start=GetTime()
    local cast={key=key,name=name,start=start,finish=start+ms/1000,icon=icon,id=id,
        channel=channel,estimated=estimated,serial=self.serial,target=target,previous=previous}
    if previous then self.overlapUntil=math.max(self.overlapUntil or 0,cast.finish) end
    -- A hide can precede the first draw. Pin the last known unique binding
    -- at log time, without consuming the target frame's independent record.
    if type(key)=="string" and string.sub(key,1,2)=="n:" then
        local mob=string.sub(key,3)
        local d=U.platesByName[mob]
        if d and d.name==mob then cast.plate,cast.binding=d,d.serial end
    end
    self.casts[key]=cast
    self:Notify()
end
function C:Clear(key,id,serial,start)
    local old=self.casts[key]
    if old and ((serial and serial~=old.serial) or (start and start~=old.start)) then return end
    if old and (not id or old.id==id or old.name==id) then
        self.casts[key]=nil
        self:Notify()
    end
end
function C:Get(guid,name)
    local cast=guid and self.casts[guid]
    if not cast and U:Unique(name) then cast=self.casts["n:"..name] end
    if cast and cast.finish>GetTime() then return cast end
end
-- A log-only cast can be shown on one button for one binding lifetime.
-- Losing the button must not cancel the target frame's independent display.
function C:PlateCast(d)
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
        if cast.plate and (cast.plate~=d or cast.binding~=d.serial) then return end
        cast.plate,cast.binding=d,d.serial
    end
    if cast and cast.finish>GetTime() then return cast end
end
function C:Event(guid,kind,id,ms,serial,start,target)
    if not guid or guid=="" or not id then return end
    if kind=="CAST" and type(ms)=="number" and ms>0 then
        -- A timed CAST can update a matching START. Procs must not replace
        -- the active cast, and a late combat event must not revive one.
        local old=self.casts[guid]
        if not old or old.id~=id or old.finish<=GetTime() or (serial and old.serial~=serial)
            or (start and old.start~=start) then return end
        self:Set(guid,old.name,ms,old.icon,id,old.channel,false,old.target,old.previous)
    elseif kind=="START" or kind=="CHANNEL" then
        -- Remember one unresolved START. Never retain a chain of cast objects.
        local old,previous=self.casts[guid]
        if kind=="START" and old and not old.channel and old.id==id and old.finish>GetTime() then
            previous={serial=old.serial,start=old.start,target=old.target}
        end
        local name,_,icon=SpellInfo(id)
        self:Set(guid,name and name~="" and name or UNKNOWN or "?",ms,icon,id,kind=="CHANNEL",false,target,previous)
    elseif kind=="CAST" or kind=="FAIL" then
        local current=self.casts[guid]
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
local enhanced, consumers=nil,{}
function C:Listen(fn)
    if not SUPERWOW_VERSION or type(SpellInfo)~="function" then return false end
    if enhanced==nil then
        local f=CreateFrame("Frame")
        local ok,result=pcall(f.RegisterEvent,f,"UNIT_CASTEVENT")
        enhanced=ok and result~=false
        if enhanced then
            f:SetScript("OnEvent",function()
                for _,listener in ipairs(consumers) do listener(arg1,arg2,arg3,arg4,arg5) end
            end)
        end
    end
    if enhanced then table.insert(consumers,fn) end
    return enhanced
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
function C:Log(msg)
    if not msg then return end
    for _,p in ipairs(self.patterns) do
        -- 多数日志不匹配，先判断再建表
        if string.find(msg,p[1]) then
            local values={string.find(msg,p[1])}
            local mob,spell=values[p[2]],values[p[3]]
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
                local data=spells[spell]
                self:Clear(key)
                if data and U:Unique(mob) then self:Set(key,spell,data.t,texture(data),nil,false,true) end
            elseif p[4]=="stop" then self:Clear(key,spell)
            elseif interrupts[spell] then self:Clear(key) end
            return
        end
    end
end

N:Login(function()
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
    if not N:Own(16) and not N:Own(14) then return end
    local f=CreateFrame("Frame")
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    C.enhanced=N:On(34) and C:Listen(function(guid,target,kind,id,ms)
        C:Event(guid,kind,id,ms,nil,nil,target)
    end)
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
    f:SetScript("OnEvent",function()
        if event=="PLAYER_ENTERING_WORLD" then C.casts={} C.overlapUntil=nil C:Notify()
        elseif not C.enhanced or (C.overlapUntil and GetTime()<C.overlapUntil) then C:Log(arg1) end
    end)
    local nextSweep=0
    f:SetScript("OnUpdate",function()
        local now=GetTime()
        if now<nextSweep then return end
        if C.overlapUntil and now>=C.overlapUntil then C.overlapUntil=nil end
        nextSweep=now+.5
        for key,v in pairs(C.casts) do if now>=v.finish then C.casts[key]=nil end end
    end)
end)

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
        spark:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
        spark:SetWidth(20) spark:SetHeight(h+8)
        spark:SetBlendMode("ADD")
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
