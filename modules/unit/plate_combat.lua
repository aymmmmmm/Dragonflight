-- Full nameplate combat overlays. The driver owns identity and the update loop.
local P,C,D=DFUI_Libs.libnameplate,DFUI_Libs.libcast,DFUI_Libs.libdebuff
local tapped={.5,.5,.5,.8}
local priority=DFUI_Libs.plateData

local tankMe,tankOther={.24,.87,.49},{1,.31,.25}
local controlled={.30,.72,1}
function P:AttackColor(c,state)
    if state=="controlled" then return controlled end
    local me=state=="attackMe"
    local key=me and "onMeColor" or "onOtherColor"
    local rgb,base=c[key],DFUI.PlateSettings.keys[key].default
    if rgb and (rgb[1]~=base[1] or rgb[2]~=base[2] or rgb[3]~=base[3]) then return rgb end
    return me and tankMe or tankOther
end

local function hasControl(d)
    if type(GetUnitField)=="function" then
        local ok,flags=pcall(GetUnitField,d.guid,"flags")
        if ok and type(flags)=="number" and flags>=0 and flags<=4294967295 then
            return math.mod(math.floor(flags/262144),2)==1 or math.mod(math.floor(flags/4194304),4)>0
        end
    end
    -- SuperWoW without flags: only a live, named aura on this exact GUID.
    -- The following debuff pass consumes this same scan, never a combat-log estimate.
    local rows=D:Snapshot(d.unit,d.guid)
    d.controlRows=rows
    if rows and rows.name==d.name then
        for _,row in ipairs(rows) do
            if row.texture and not row.ambiguous and priority.controlEffects[row.effect] then return true end
        end
    end
end

local function combatState(d,c,gray)
    local unit=d.unit
    if not UnitAffectingCombat("player") or not UnitAffectingCombat(unit)
        or UnitCanAssist("player",unit) then return end
    -- Nampower UNIT_FIELD_FLAGS. The victim may remain selected during CC.
    -- Never infer control from a missing victim, a slow or a root.
    if c.controlMarker and not gray and d.kind=="ENEMY_NPC" and unit==d.guid and not d.dead
        and UnitIsDead and not UnitIsDead(unit)
        and UnitCanAttack and UnitCanAttack("player",unit) and hasControl(d) then
        d.controlled=true
    end
    local casting=(c.combatBorder or c.combatBar) and c.stateCasting and C:PlateCast(d)
    if casting and not c.attackMarker then return "castingColor" end
    local victim=unit.."target"
    local exists,victimGuid=DFUI_Libs.libunitscan.UnitExists(victim)
    if exists then
        local me=UnitIsUnit(victim,"player")
        if c.attackMarker and d.guid==unit and not d.dead and (d.kind=="ENEMY_NPC" or d.kind=="ENEMY_PLAYER")
            and UnitIsDead and not UnitIsDead(unit) and not UnitIsDead(victim)
            and type(victimGuid)=="string" and victimGuid~="" and UnitCanAttack and UnitCanAttack(unit,victim) then
            d.attackState=me and "attackMe" or "attackOther"
        end
        if casting then return "castingColor" end
        if c.attackMarker and not d.attackState then return end
        if me then
            if c.stateOnMe then return "onMeColor" end
        elseif c.stateOnOther then return "onOtherColor" end
    elseif casting then return "castingColor"
    elseif c.stateNoTarget and not UnitIsPlayer(unit) then
        return "noTargetColor"
    end
end

function P:CombatColors(d,c)
    d.attackState,d.controlRows,d.controlled=nil,nil,nil
    local unit=d.unit
    if not unit or not UnitExists(unit) then return end
    local gray=UnitIsTapped and UnitIsTappedByPlayer and UnitIsTapped(unit)
        and not UnitIsTappedByPlayer(unit) and tapped or nil
    if not (c.combatBorder or c.combatBar or c.attackMarker or c.controlMarker) or not d.guid or not SUPERWOW_VERSION
        or not UnitAffectingCombat or not UnitCanAssist or not UnitIsUnit or not UnitIsPlayer then
        return nil,gray
    end
    if gray and c.attackMarker then return nil,gray end
    local key=combatState(d,c,gray)
    local rgb=key and c[key]
    if d.attackState and (key=="onMeColor" or key=="onOtherColor") then rgb=self:AttackColor(c,d.attackState) end
    local color
    if rgb then
        color=d.combatColor or {}
        d.combatColor=color
        color[1],color[2],color[3],color[4]=rgb[1],rgb[2],rgb[3],c[key.."Alpha"] or 1
    end
    return c.combatBorder and color or nil,c.combatBar and color or gray
end

local function formatNumber(n,short)
    if short and n>1000000 then return math.floor(n/10000+.5)/100 .."m" end
    if short and n>1000 then return math.floor(n/10+.5)/100 .."k" end
    return tostring(n)
end

function P:HPText(d,c,current,maximum)
    if not c.showHP then return "" end
    if maximum==nil then
        local _,limit=d.health:GetMinMaxValues()
        maximum=limit
    end
    if current==nil then current=d.health:GetValue() end
    if not maximum or maximum<=0 or not current then return "" end
    local mode=c.hpFormat
    local percent,absolute=nil,maximum~=100
    if not absolute then
        local unit=d.unit and UnitExists(d.unit) and d.unit
        local value,total
        if unit then value,total=UnitHealth(unit),UnitHealthMax(unit) end
        if unit and d.target and total==100 and UnitIsUnit(unit,"target")
            and type(MobHealth_GetTargetCurHP)=="function" and type(MobHealth_GetTargetMaxHP)=="function" then
            local ok1,cur=pcall(MobHealth_GetTargetCurHP)
            local ok2,max=pcall(MobHealth_GetTargetMaxHP)
            if ok1 and ok2 and type(cur)=="number" and type(max)=="number" and cur>0 and max>=cur then
                value,total=cur,max
            end
        end
        if value and total and total>0 and total~=100 then
            current,maximum,absolute=value,total,true
        elseif mode~="percent" and (unit or ((d.kind=="ENEMY_NPC" or d.kind=="NEUTRAL_NPC") and DFUI_Libs.libunitscan:Unique(d.name))) then
            total=DFUI.libhealth:PlateMaximum(unit,d.name,d.level,c)
            if total and total>0 then
                percent=math.ceil(math.max(0,math.min(100,current)))
                current,maximum,absolute=math.ceil(current*total/100),total,true
            end
        end
    end
    current=math.max(0,math.min(maximum,current))
    percent=percent or math.ceil(current*100/maximum)
    if mode=="deficit" then
        if not absolute then return "-"..(100-percent).."%" end
        return "-"..formatNumber(maximum-current,c.shortNumbers)
    end
    local pct=percent.."%"
    if not absolute or mode=="percent" then return pct end
    local cur=formatNumber(current,c.shortNumbers)
    if mode=="cur" then return cur end
    if mode=="curperc" then return cur.." | "..pct end
    local separator=(mode=="curmaxs" or mode=="curmaxpercs") and " / " or " - "
    local text=cur..separator..formatNumber(maximum,c.shortNumbers)
    if mode=="curmaxperc" or mode=="curmaxpercs" then return text.." | "..pct end
    return text
end

function P:ClassicCastText(b,v)
    local g=v.classic
    local name=b.cast.name
    local fontChanged=b.dfPath~=v.path or b.dfSize~=g.castFont
    if fontChanged then
        b.dfPath,b.dfSize=v.path,g.castFont
        b.label:SetFont(v.path,g.castFont,"OUTLINE")
        b.clock:SetFont(v.path,g.castFont,"OUTLINE")
    end
    if fontChanged or b.dfName~=name or b.dfWidth~=g.labelWidth then
        local label=DFUI.TruncateToWidth(name,g.labelWidth,b.label)
        if b.dfName~=name or b.dfLabel~=label then b.label:SetText(label) end
        b.dfName,b.dfWidth,b.dfLabel=name,g.labelWidth,label
    end
end
function P:VisibleCast(d,c)
    local cast=c.castbar and (not c.castTargetOnly or d.target) and C:PlateCast(d)
    local important=cast and c.importantCasts and not cast.channel and
        (priority.importantSpells[tonumber(cast.id)] or priority.importantSpells[cast.name])
    return cast,important or false
end
local function shown(obj,on)
    if on then
        if not obj:IsShown() then obj:Show() end
    elseif obj:IsShown() then obj:Hide() end
end
local function castBar(d,c)
    local v,b=d.view,d.combatCast
    local cast,important=P:VisibleCast(d,c)
    if not cast then
        if b and DFUI.Motion then DFUI.Motion.important(b,nil,false) end
        if b and b.cast then b:Bind(nil) end
        return 0
    end
    local h,w=important and math.max(12,c.castHeight) or c.castHeight,v.width
    if not b then
        b=C:Bar(v,w,h,false,true)
        d.combatCast=b
        b.icon:ClearAllPoints()
        b.clock=DFUI.Typography.New(b, nil,"OVERLAY", "GameFontNormalSmall")
        b.clock:SetPoint("RIGHT",b,"LEFT",-4,0)
        b.clock:SetTextColor(1, 1, 1)
    end
    if DFUI.Motion then DFUI.Motion.important(b,cast,important and d.target) end
    if v.classic then
        if not b.classic or b.texture~=c.healthTexture then
            b.classic,b.texture=true,c.healthTexture
            b:SetStatusBarTexture(DFUI.PlateSettings:BarPath(c.healthTexture))
            v.classic.rowsValid=nil
        end
        if b.cast~=cast then b:Bind(cast) b.dfName=nil end
        P:ClassicCastText(b,v)
        shown(b.label,important or c.castSpellName and d.target)
        return v.classic.castH+v.classic.castGap
    elseif b.classic then
        b.classic,b.w,b.font,b.dfName,b.dfPath=nil,nil,nil,nil,nil
        b.clock:ClearAllPoints()
        b.clock:SetPoint("RIGHT",b,"LEFT",-4,0)
        b.label:SetText(cast.name)
    end
    local spacing=3*v.edge
    local gap=math.max(v.bottomGap,spacing)
    local iconSize=v.health:GetHeight()+gap+h
    if b.w~=w or b.h~=h or b.gap~=gap or b.spacing~=spacing or b.iconSize~=iconSize
        or b.font~=v.path or b.fs~=v.fontSize or b.texture~=c.healthTexture then
        b.w,b.h,b.gap,b.spacing,b.iconSize=w,h,gap,spacing,iconSize
        if b.font~=v.path or b.fs~=v.fontSize then
            b.font,b.fs=v.path,v.fontSize
            b.clock:SetFont(v.path,v.fontSize,"OUTLINE")
            b.label:SetFont(v.path,v.fontSize,"OUTLINE")
        end
        b.texture=c.healthTexture
        b:ClearAllPoints()
        b:SetPoint("TOP",v.health,"BOTTOM",0,-gap)
        b:SetWidth(w) b:SetHeight(h)
        b:SetStatusBarTexture(DFUI.PlateSettings:BarPath(c.healthTexture))
        b.icon:ClearAllPoints()
        b.icon:SetPoint("BOTTOMLEFT",b,"BOTTOMRIGHT",spacing,0)
        b.icon:SetWidth(iconSize) b.icon:SetHeight(iconSize)
        b.label:SetHeight(math.max(h,v.fontSize+2))
        b.label:SetWidth(math.max(1,w-2))
    end
    shown(b.label,important or c.castSpellName)
    if b.cast~=cast then b:Bind(cast) end
    return h+gap-v.bottomGap
end

local lists={}
local function allowed(c,row)
    if not row.effect or row.effect=="" then return false end
    if c.ownDebuffs and (row.ambiguous or not row.record or row.record.caster~="player") then return false end
    local mode=c.debuffFilter
    if mode~="blacklist" and mode~="whitelist" then return true end
    local raw=(mode=="blacklist" and c.debuffBlacklist or c.debuffWhitelist) or ""
    local list=lists[mode]
    if not list or list.raw~=raw then
        list={raw=raw,entries={}}
        for value in string.gfind(raw,"[^#]+") do
            local trimmed=string.gsub(value,"^%s*(.-)%s*$","%1")
            list.entries[string.lower(trimmed)]=true
        end
        lists[mode]=list
    end
    return (mode=="whitelist")== (list.entries[string.lower(row.effect)]==true)
end

local function newIcon(v)
    local f=CreateFrame("Frame",nil,v)
    f.ring=f:CreateTexture(nil,"BACKGROUND")
    f.ring:SetPoint("TOPLEFT",f,"TOPLEFT",-1,1)
    f.ring:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",1,-1)
    f.ring:SetTexture(1,.78,.18,1)
    f.icon=f:CreateTexture(nil,"ARTWORK")
    f.icon:SetAllPoints(f)
    f.icon:SetTexCoord(.07,.93,.07,.93)
    -- Vanilla ShaguPlates intentionally suppresses the rotating sweep.
    -- Our shared timer can draw directly, so no Model or global cooldown hook.
    f.timer=DFUI.Typography.New(f, nil,"OVERLAY", "GameFontNormalSmall")
    f.timer:SetPoint("CENTER",f,"CENTER",0,0)
    f.stack=DFUI.Typography.New(f, nil,"OVERLAY", "GameFontNormalSmall")
    f.stack:SetPoint("TOPRIGHT",f,"TOPRIGHT",0,0)
    f.stack:SetTextColor(DFUI.Typography.Color("stack"))
    return f
end

local function hideUnused(d,count)
    local icons=d.combatIcons
    for i=count+1,d.visibleDebuffs or 0 do
        local f=icons[i]
        if f.stackText~="" then f.stack:SetText("") end
        if f.timerText~="" then f.timer:SetText("") end
        f.stackText,f.timerText,f.timerR,f.texturePath="","",nil,nil
        f.icon:SetTexture(nil)
        shown(f.ring,false)
        f:Hide()
    end
    d.visibleDebuffs=count
end

local function display(f,c,row,size,v,highlight,now)
    if f.size~=size then
        f.size=size
        f:SetWidth(size) f:SetHeight(size)
    end
    local fs=v.fontSize or 12
    local stacks=c.debuffStacks and (row.stacks or 0)>1 and row.stacks
    local record=row.record
    local left=record and record.start and record.duration and record.start+record.duration-now
    local timed=c.debuffTimers and left and left>0 and not row.ambiguous
    local both=stacks and timed or false
    local _,countSize=DFUI.DebuffSizes(size,c.timerSize,fs,both)
    if both~=f.split then
        f.split=both
        f.timer:ClearAllPoints()
        local point=both and "BOTTOM" or "CENTER"
        f.timer:SetPoint(point,f,point,0,0)
    end
    local stackText=""
    if stacks then
        stackText,countSize=DFUI.FitDebuffText(f.stack,tostring(stacks),size,v.path,countSize,v.style)
    end
    if f.font~=v.path or f.fontSize~=countSize or f.style~=v.style then
        f.font,f.fontSize,f.style=v.path,countSize,v.style
        f.stack:SetFont(v.path,math.max(5,countSize),v.style)
    end
    -- 只缓存控件的绘制结果。相同图标仍要重新判断层数、计时和优先级。
    if f.texturePath~=row.texture then
        -- 老客户端有时不返回成功标记。无法确认时下轮重试，避免永久空图。
        local ok=f.icon:SetTexture(row.texture)
        if ok==nil and f.icon.GetTexture then ok=f.icon:GetTexture()==row.texture end
        f.texturePath=ok and ok~=0 and row.texture or nil
    end
    shown(f.ring,highlight)
    if f.stackText~=stackText then
        f.stack:SetText(stackText)
        f.stackText=stackText
    end
    if timed then
        P:Timer(f.timer,left,c,size,nil,both and fs or 0,nil,f)
    elseif f.timerText~="" then
        f.timer:SetText("")
        f.timerText=""
    end
    shown(f,true)
end

local function prepareDebuffs(d,c)
    local scanned=d.controlRows
    d.controlRows=nil
    if not c.showDebuffs then d.combatRows=nil return end
    if d.unit then
        d.combatRows=scanned or D:Snapshot(d.unit,d.guid or DFUI_Libs.libunitscan:Guid(d.unit))
    elseif not c.estimateDebuffs or not DFUI_Libs.libunitscan:Unique(d.name) then
        d.combatRows=nil
    end
end

local function rank(row,timed,now)
    if row.ambiguous then return 4 end
    local r=row.record
    local id=r and tonumber(r.id)
    if priority.controlEffects[id] or priority.controlEffects[row.effect] then return 1 end
    if timed and r.caster=="player" and (priority.keyEffects[id] or priority.keyEffects[row.effect]) then
        return r.start+r.duration-now<=3 and 2 or 3
    end
    return 4
end

-- Tiny stable insertion sort on per-plate scratch space. Shared snapshot slots
-- and records must stay in client order for target timers and other consumers.
function P:SelectDebuffs(d,c,now)
    local rows,ranks=d.sortedRows or {},d.ranks or {}
    d.sortedRows,d.ranks=rows,ranks
    local count=0
    for _,row in ipairs(d.combatRows) do
        local r=row.record
        local timed=r and r.start and r.duration and r.start+r.duration>now
        if (d.unit or (timed and not row.ambiguous)) and (not c.ownDebuffs or timed) and allowed(c,row) then
            local weight=c.prioritizeDebuffs and rank(row,timed,now) or 4
            count=count+1
            local j=count
            while j>1 and ranks[j-1]>weight do
                rows[j],ranks[j]=rows[j-1],ranks[j-1]
                j=j-1
            end
            rows[j],ranks[j]=row,weight
        end
    end
    for i=count+1,table.getn(rows) do rows[i],ranks[i]=nil,nil end
    return count
end

function P:LayoutDebuffs(d,c,castHeight)
    if not d.combatRows then
        d.sortedRows,d.ranks,d.auraColumns=nil,nil,nil
        hideUnused(d,0)
        return
    end
    local v,size=d.view,c.debuffSize
    if v.classic then size=v.classic.auraSize end
    local top=c.debuffPosition=="TOP"
    local gap=c.debuffOffset+(top and (v.topGap or 0) or (v.bottomGap or 0)+castHeight)
    local spacing=c.debuffSpacing or 1
    local columns=v.classic and v.classic.columns or math.max(1,math.floor((v.width+spacing)/(size+spacing)))
    d.auraColumns=columns
    local icons=d.combatIcons or {}
    d.combatIcons=icons
    local now=GetTime()
    local count=math.min(16,self:SelectDebuffs(d,c,now))
    if c.prioritizeDebuffs then count=math.min(count,columns*(d.target and 2 or 1)) end
    for i=1,count do
        if not icons[i] then icons[i]=newIcon(v) end
        local f=icons[i]
        local x=math.mod(i-1,columns)*(size+spacing)
        local y=gap+math.floor((i-1)/columns)*(size+1)
        if not v.classic and (f.x~=x or f.y~=y or f.top~=top) then
            f.x,f.y,f.top=x,y,top
            f:ClearAllPoints()
            f:SetPoint(top and "BOTTOMLEFT" or "TOPLEFT",v.health,top and "TOPLEFT" or "BOTTOMLEFT",x,top and y or -y)
        end
        display(f,c,d.sortedRows[i],size,v,d.ranks[i]<=2,now)
    end
    hideUnused(d,count)
end

function P:ClearCombat(d)
    d.sortedRows,d.ranks,d.castSpace,d.auraColumns=nil,nil,nil,nil
    if d.combatCast and DFUI.Motion then DFUI.Motion.important(d.combatCast,nil,false) end
    if d.combatCast and d.combatCast.cast then d.combatCast:Bind(nil) end
    hideUnused(d,0)
    d.combatRows,d.combatSerial,d.combatGuid,d.combatName=nil,nil,nil,nil
    if d.view and d.view.classic then self:ClassicDecorations(d,false,0) end
end

function P:ClearDead(d)
    -- A native bar can briefly report zero during a repaint. Hide this
    -- button immediately but preserve other consumers' live unit data.
    local unit=d.unit
    if unit and UnitExists(unit) and not (UnitIsDead and UnitIsDead(unit))
        and not (UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit))
        and UnitHealth and (UnitHealth(unit) or 0)>0 then
        self:ClearCombat(d)
        return
    end
    local cast=C:PlateCast(d)
    if cast then C:Clear(cast.key,cast.id,cast.serial,cast.start) end
    D:ForgetUnit(d.unit,d.guid)
    self:ClearCombat(d)
end

function P:UpdateCombat(d,c)
    if not d.view or d.view.totemIcon then self:ClearCombat(d) return end
    if d.dead or (d.unit and UnitIsDead and UnitIsDead(d.unit)) or d.health:GetValue()==0 then
        self:ClearDead(d)
        return
    end
    if d.view.nameOnly then self:ClearCombat(d) return end
    if d.combatSerial~=d.serial or d.combatName~=d.name or (d.guid and d.guid~=d.combatGuid) then
        self:ClearCombat(d)
        d.combatSerial,d.combatName,d.combatGuid=d.serial,d.name,d.guid
    end
    d.castSpace=castBar(d,c)
    prepareDebuffs(d,c)
    self:LayoutDebuffs(d,c,d.castSpace)
    if d.view.classic then self:ClassicDecorations(d,d.castSpace>0,d.visibleDebuffs) end
end
