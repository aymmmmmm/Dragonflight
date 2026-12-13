-- Owned overlay. Native colors, visibility, button alpha and region parents remain
-- usable by the scanner even when the visual regions themselves are transparent.
local P=DFUI_Libs.libnameplate
local settings=DFUI.PlateSettings
local colors={
    ENEMY_NPC={.9,.2,.3,.8}, ENEMY_PLAYER={.9,.2,.3,.8}, NEUTRAL_NPC={1,1,.3,.8},
    FRIENDLY_NPC={.6,1,0,.8}, FRIENDLY_PLAYER={.2,.6,1,.8},
}
local borders={ENEMY_NPC="borderEnemy",ENEMY_PLAYER="borderEnemy",NEUTRAL_NPC="borderNeutral",
    FRIENDLY_NPC="borderFriendlyNPC",FRIENDLY_PLAYER="borderFriendly"}
local filters={ENEMY_NPC="hideEnemyNPC",ENEMY_PLAYER="hideEnemyPlayer",NEUTRAL_NPC="hideNeutral",
    FRIENDLY_NPC="hideFriendlyNPC",FRIENDLY_PLAYER="hideFriendlyPlayer"}
local suffix={elite="+",rareelite="R+",rare="R",boss="B",worldboss="B"}
local originals={"health","border","glow","label","levelLabel","levelIcon"}
local white="Interface\\Buttons\\WHITE8X8"
local function shown(obj,on)
    if on then obj:Show() else obj:Hide() end
end
local function anchor(obj,point,relative,where,x,y)
    obj:ClearAllPoints()
    obj:SetPoint(point,relative,where,x or 0,y or 0)
end
local function size(obj,w,h)
    obj:SetWidth(w)
    obj:SetHeight(h)
end
local function muted(v,obj,mute)
    if not obj then return end
    local old=v.savedAlpha[obj]
    if mute then
        local a=obj:GetAlpha()
        if old==nil or a~=0 then v.savedAlpha[obj]=a end
        if a~=0 then obj:SetAlpha(0) end
    elseif old~=nil then
        if obj:GetAlpha()==0 then obj:SetAlpha(old) end
        v.savedAlpha[obj]=nil
    end
end

-- Capture exactly one right press. WorldFrame releases mouselook itself on
-- button-up in 1.12, so poll only the captured plate in the central driver.
local captured
local function cancel(v)
    if captured==v then
        captured=nil
        if MouselookStop and IsMouselooking() then MouselookStop() end
    end
    v.pending=nil
end
local function targeting()
    return SpellIsTargeting and SpellIsTargeting()
end
local function press(v)
    local d,c=v.plate,v.config
    if not c or c.clickThrough or targeting() or not d.parent:IsVisible() then return end
    if captured then cancel(captured) end
    if IsMouselooking() then return end
    captured,v.started,v.pressed,v.pending=v,GetTime(),d.serial,nil
    d.animating=true
    if P.animations then P.animations[d]=true end
    MouselookStart()
end
local function poll(d,v)
    local c=v.config
    if not c.rightLook or c.clickThrough or targeting() or not d.parent:IsVisible()
        or v.pressed~=d.serial or d.label:GetText()~=d.name then cancel(v) return end
    if IsMouselooking() then return end
    captured=nil
    local focus=GetMouseFocus and GetMouseFocus()
    if focus and focus~=v and focus~=d.parent and focus~=WorldFrame then return end
    if MouseIsOver and not MouseIsOver(v.proxy and v or d.parent) then return end
    local dt=GetTime()-v.started
    if dt<0 or dt>c.rightThreshold then return end
    if c.rightAttack then v.pending=v.pressed end
    d.parent:Click("LeftButton")
end
local function input(d,v,c)
    local p=d.parent
    local proxy=c.overlap or c.verticalOffset~=0
    local enabled=not c.clickThrough and not targeting()
    local look=enabled and c.rightLook and MouselookStart and IsMouselooking and true or false
    if not look or proxy~=v.proxy then cancel(v) end
    v.proxy,v.look=proxy,look
    if v.savedMouse==nil then v.savedMouse=p:IsMouseEnabled() and true or false end
    v.nativeMouse=enabled and not proxy
    if (p:IsMouseEnabled() and true or false)~=v.nativeMouse then p:EnableMouse(v.nativeMouse) end
    if (v:IsMouseEnabled() and true or false)~=(enabled and proxy) then v:EnableMouse(enabled and proxy) end
    if look and not proxy then
        if not v.hooked then
            v.previous=p:GetScript("OnMouseDown")
            p:SetScript("OnMouseDown",v.mouseDown)
            v.hooked=true
        end
    elseif v.hooked then
        if p:GetScript("OnMouseDown")==v.mouseDown then p:SetScript("OnMouseDown",v.previous) end
        v.hooked=nil
    end
    -- Never infer a unit from the click itself. Wait for the driver's next
    -- identity check, then consume the request exactly once.
    if v.pending then
        local valid=v.pending==d.serial and c.rightAttack and d.target and d.unit
        v.pending=nil
        if valid and UnitName("target")==d.name and UnitIsUnit("target",d.unit)
            and DFUI.Assist and DFUI.Assist.EnsureAttack then DFUI.Assist.EnsureAttack() end
    end
end
local function create(d)
    -- A child of the original plate would inherit Blizzard's target dimming.
    local v=CreateFrame("Button",nil,WorldFrame)
    v:Hide()
    v:SetFrameStrata("BACKGROUND")
    d.view,v.plate,v.savedAlpha,v.zoom=v,d,{},0
    v.mouseDown=function()
        if arg1=="RightButton" and v.look then press(v)
        elseif this==d.parent and v.previous then v.previous() end
    end
    v:SetScript("OnMouseDown",v.mouseDown)
    v:RegisterForClicks("LeftButtonUp","RightButtonUp")
    v:SetScript("OnClick",function()
        if not v.config or not v.proxy or v.config.clickThrough or targeting() or not d.parent:IsVisible() then return end
        if arg1=="LeftButton" or (arg1=="RightButton" and not v.look) then d.parent:Click(arg1) end
    end)
    v.glow=v:CreateTexture(nil,"BACKGROUND")
    v.glow:SetTexture(settings.media.."dot")
    v.health=CreateFrame("StatusBar",nil,v)
    v.background=v.health:CreateTexture(nil,"BACKGROUND")
    v.background:SetAllPoints(v.health)
    v.background:SetTexture(white)
    v.outline=CreateFrame("Frame",nil,v.health)
    v.hp=v.health:CreateFontString(nil,"OVERLAY","GameFontNormal")
    v.hp:SetTextColor(1,1,1)
    v.name=v:CreateFontString(nil,"OVERLAY","GameFontNormal")
    v.guild=v:CreateFontString(nil,"OVERLAY","GameFontNormal")
    v.level=v:CreateFontString(nil,"OVERLAY","GameFontNormal")
    v.skull=v:CreateTexture(nil,"OVERLAY")
    v.totem=v:CreateTexture(nil,"ARTWORK")
    v.totem:SetPoint("CENTER",v,"CENTER",0,0)
    v.totem:SetTexCoord(.07,.93,.07,.93)
    v.markers=CreateFrame("Frame",nil,v)
    v.markers:SetAllPoints(v)
    v.raid=v.markers:CreateTexture(nil,"OVERLAY")
    v.points={}
    return v
end

local critters={}
local function identify(d,v)
    if v.lastName==d.name and v.lastKind==d.kind then return end
    v.lastName,v.lastKind=d.name,d.kind
    v.critter,v.totemName=nil,nil
    if not d.name or not colors[d.kind] or d.kind=="FRIENDLY_PLAYER" or d.kind=="ENEMY_PLAYER" then return end
    local data=DFUI_Libs.plateData
    if d.kind=="NEUTRAL_NPC" then
        if not next(critters) then
            for name in pairs(data.critters) do critters[string.lower(name)]=true end
        end
        v.critter=critters[string.lower(d.name)]
    end
    for pattern,icon in pairs(data.totems) do
        if string.find(d.name,pattern,1,true) then v.totemName=icon break end
    end
end
function P:HealthVisible(d,v,c,hp,maximum)
    if v.totemIcon then return false end
    if (c.keepTarget and d.target) or (c.keepInjured and hp and maximum and hp<maximum) then return true end
    if c.hideCritter and v.critter or c.hideTotem and v.totemName then return false end
    return not c[filters[d.kind]]
end
local function initial(word)
    local b=string.byte(word)
    return string.sub(word,1,b>=240 and 4 or b>=224 and 3 or b>=192 and 2 or 1)..". "
end
local function text(d,v,c)
    local path,fs,style,levelSize,guildSize=settings:TextStyle(c)
    if v.path~=path or v.fontSize~=fs or v.style~=style then
        v.path,v.fontSize,v.style=path,fs,style
        v.name:SetFont(path,fs,v.style)
        v.level:SetFont(path,levelSize,v.style)
        v.guild:SetFont(path,guildSize,v.style)
        v.guildSize=guildSize
        v.hp:SetFont(path,settings:HealthTextSize(fs),"OUTLINE")
        v.fullName=nil
    end
    if v.fullName~=d.name or v.short~=c.shortNames or v.baseWidth~=c.width then
        v.short,v.fullName,v.baseWidth=c.shortNames,d.name,c.width
        local s=d.name or ""
        if c.shortNames then
            if DFUI.MeasureWidth(s,v.name)>c.width then s=string.gsub(s,"^(%S+)%s+",initial) end
            if DFUI.MeasureWidth(s,v.name)>c.width then s=string.gsub(d.name,"(%S+)%s+",initial) end
            s=DFUI.TruncateToWidth(s,c.width,v.name)
        end
        v.name:SetText(s)
    end
    local skull=d.levelIcon and d.levelIcon:IsShown() and d.levelIcon:GetTexture()
    if skull then
        v.skull:SetTexture(skull)
        if d.levelIcon.GetTexCoord then v.skull:SetTexCoord(d.levelIcon:GetTexCoord()) end
        if v.skullSize~=fs then
            size(v.skull,fs+2,fs+2)
            v.skullSize=fs
        end
    end
    shown(v.skull,skull and not v.totemIcon)
    local level=d.level and d.level>0 and d.level or "??"
    local levelText=level..(suffix[d.elite] or (skull and "B" or ""))
    if v.levelText~=levelText then
        v.levelText=levelText
        v.level:SetText(levelText)
    end
    if d.levelLabel then
        v.level:SetTextColor(settings:LevelColor(d.levelLabel:GetTextColor()))
    end
    shown(v.name,not v.totemIcon)
    shown(v.level,not v.totemIcon)
    local guild=c.guildName and not v.totemIcon and d.guild and d.guild~="" and d.guild
    shown(v.guild,guild)
    if guild then
        v.guild:SetText(DFUI.TruncateToWidth(guild,c.width,v.guild))
        v.guild:SetTextColor(settings:GuildColor(GetGuildInfo("player")==guild))
    end
end

local function marker(d,v,c)
    local icon=v.raid
    local native=d.raidIcon
    local index=d.unit and GetRaidTargetIndex and GetRaidTargetIndex(d.unit)
    -- Some 1.12 clients cannot read atlas UVs. Keep the native mark if
    -- neither its crop nor a trusted unit's raid index can be obtained.
    muted(v,native,native and (native.GetTexCoord or (index and index>=1 and index<=8)))
    if native and native.GetTexCoord and native:IsShown() and native:GetTexture() then
        icon:SetTexture(settings.media.."raidicons")
        icon:SetTexCoord(native:GetTexCoord())
    elseif index and index>=1 and index<=8 then
        local left,top=math.mod(index-1,4)/4,math.floor((index-1)/4)/4
        icon:SetTexture(settings.media.."raidicons")
        icon:SetTexCoord(left,left+.25,top,top+.25)
    else
        icon:Hide()
        return
    end
    local relative=v.totemIcon and v.totem or v.health
    if v.raidSize~=c.raidSize then
        v.raidSize=c.raidSize
        size(icon,c.raidSize,c.raidSize)
    end
    if v.raidRelative~=relative or v.raidAnchor~=c.raidAnchor or v.raidX~=c.raidX or v.raidY~=c.raidY then
        v.raidRelative,v.raidAnchor,v.raidX,v.raidY=relative,c.raidAnchor,c.raidX,c.raidY
        anchor(icon,c.raidAnchor,relative,c.raidAnchor,c.raidX,c.raidY)
    end
    icon:Show()
end
local function combo(d,v,c)
    local n=d.target and c.comboPoints and not v.totemIcon and GetComboPoints("target") or 0
    v.comboCount=math.min(5,math.max(0,n))
    for i=1,5 do
        local t=v.points[i]
        if i<=v.comboCount then
            if not t then
                t=v.markers:CreateTexture(nil,"OVERLAY")
                v.points[i]=t
                t:SetTexture(white)
                t:SetVertexColor(i<4 and 1 or .3,i>2 and 1 or .3,.3,.75)
                size(t,5,5)
            end
            t:Show()
        elseif t then t:Hide() end
    end
end
local resolution,pixelBase
function P:EdgeWidth(v,c)
    local n=c.borderSize==-1 and 3 or c.borderSize
    if not c.pixelPerfect or n==0 then return n end
    local res=GetCVar("gxResolution") or ""
    if resolution~=res then
        resolution=res
        local _,_,height=string.find(res,"[xX](%d+)")
        pixelBase=768/math.max(1,tonumber(height) or 768)
    end
    local pixel=math.min(1,pixelBase/v:GetEffectiveScale())
    if pixel<.5 and c.hiDPI then pixel=pixel*2 end
    return n*pixel
end
local function styleBar(v,c)
    local edge=P:EdgeWidth(v,c)
    if v.edge~=edge or v.blizzard~=c.blizzardBorder then
        v.edge,v.blizzard=edge,c.blizzardBorder
        local f=v.outline
        shown(f,edge>0)
        if edge>0 then
            local width=c.blizzardBorder and 6 or edge
            local offset=c.blizzardBorder and math.max(edge,3) or edge
            f:SetBackdrop({edgeFile=c.blizzardBorder and settings.media.."border_blizz" or white,edgeSize=width})
            anchor(f,"TOPLEFT",v.health,"TOPLEFT",-offset,offset)
            f:SetPoint("BOTTOMRIGHT",v.health,"BOTTOMRIGHT",offset,-offset)
        end
    end
    if v.material~=c.healthTexture then
        v.material=c.healthTexture
        v.health:SetStatusBarTexture(settings:BarPath(v.material))
    end
    if v.vertical~=c.verticalHealth then
        v.vertical=c.verticalHealth
        v.health:SetOrientation(v.vertical and "VERTICAL" or "HORIZONTAL")
    end
    local bg=c.backgroundColor
    v.background:SetVertexColor(bg[1],bg[2],bg[3],c.backgroundColorAlpha)
    local glow=c.glowColor
    v.glow:SetVertexColor(glow[1],glow[2],glow[3],c.glowColorAlpha)
end
-- The isolated sample uses the same reaction palette without querying a real unit.
function P:PlateColors(kind,target,c,edge)
    local base=colors[kind]
    local alpha
    if not edge then
        if target and c.targetHighlight then edge,alpha=c.highlightColor,c.highlightColorAlpha
        elseif base and c[borders[kind]] then edge=base
        else edge,alpha=c.borderColor,c.borderColorAlpha end
    end
    return base,edge,alpha or edge[4] or 1
end
local function paint(d,v,c)
    local combatEdge,fill=P:CombatColors(d,c)
    local base,edge,alpha=P:PlateColors(d.kind,d.target,c,combatEdge)
    v.outline:SetBackdropBorderColor(edge[1],edge[2],edge[3],alpha)
    local class=c.classColor and DFUI:GetClassColor(d.class)
    if fill then
        v.health:SetStatusBarColor(unpack(fill))
    elseif class and ((c.enemyClassColor and d.kind=="ENEMY_PLAYER") or
                      (c.friendlyClassColor and d.kind=="FRIENDLY_PLAYER")) then
        v.health:SetStatusBarColor(class.r,class.g,class.b,1)
    elseif base then v.health:SetStatusBarColor(unpack(base))
    else v.health:SetStatusBarColor(d.health:GetStatusBarColor()) end
    local r,g,b=d.label:GetTextColor()
    if c.combatName and r>.9 and g<.2 and b<.2 then v.name:SetTextColor(1,.4,.2)
    elseif class and c.friendlyNameClass and d.kind=="FRIENDLY_PLAYER" then
        v.name:SetTextColor(class.r,class.g,class.b)
    elseif c.combatName then v.name:SetTextColor(r,g,b)
    else v.name:SetTextColor(1,1,1) end
end

-- Derive all dimensions from the profile and a bounded interpolation fraction.
-- The original frame owns the hit rectangle unless overlap or offset requires a proxy.
local function layout(d,v,c)
    local fs=v.fontSize
    local factor=1+v.zoom*c.zoomBonus
    local w,h=c.width*factor,c.healthHeight*factor*(1-.1*v.zoom)
    local p=d.parent
    local guild,raid=v.guild:IsShown(),v.raid:IsShown()
    local last=v.layout
    -- Profiles are edited in place. Compare the geometry inputs themselves,
    -- including visibility changes and any client-side reset of the hit area.
    if last and last.baseW==c.width and last.baseH==c.healthHeight and v.width==w and last.height==h and last.fs==fs and last.edge==v.edge
        and last.bar==v.showHealth and last.offset==c.healthOffset and last.align==c.hpAlign
        and last.guild==guild and last.totem==v.totemIcon and last.combo==v.comboCount
        and last.raid==raid and last.anchor==c.raidAnchor and last.size==c.raidSize and last.y==c.raidY
        and last.overlap==c.overlap and last.hitScale==v.hitScale
        and v.actualW==p:GetWidth() and v.actualH==p:GetHeight() then return end
    last=last or {}
    v.layout=last
    last.baseW,last.baseH=c.width,c.healthHeight
    last.height,last.fs,last.edge,last.bar,last.offset,last.align=h,fs,v.edge,v.showHealth,c.healthOffset,c.hpAlign
    last.guild,last.totem,last.combo,last.overlap=guild,v.totemIcon,v.comboCount,c.overlap
    last.hitScale=v.hitScale
    last.raid,last.anchor,last.size,last.y=raid,c.raidAnchor,c.raidSize,c.raidY
    local hitH=v.showHealth and (fs+h+5) or fs+4
    local hitW=w
    if v.totemIcon then
        hitW,hitH=32,32
        size(v.totem,hitW,hitH)
    end
    v.width=w
    size(v,hitW,hitH)
    -- The engine projects the native button in WorldFrame coordinates. Convert
    -- only its hit rectangle; scaling the button also moves its projected origin.
    local pw,ph=c.overlap and 1 or hitW*v.hitScale,c.overlap and 1 or hitH*v.hitScale
    if v.pw~=pw or v.ph~=ph or p:GetWidth()~=v.actualW or p:GetHeight()~=v.actualH then
        size(p,pw,ph)
        v.pw,v.ph,v.actualW,v.actualH=pw,ph,p:GetWidth(),p:GetHeight()
    end
    size(v.health,w,h)
    anchor(v.name,"TOP",v,"TOP",0,0)
    if v.showHealth then
        anchor(v.health,"TOP",v.name,"BOTTOM",0,c.healthOffset)
    else
        -- Keep combat overlays aligned with name-only plates.
        anchor(v.health,"CENTER",v.name,"CENTER",0,0)
    end
    local bar=v.showHealth and v.health or v.name
    anchor(v.level,"RIGHT",bar,"LEFT",v.showHealth and -5 or -3,0)
    anchor(v.skull,"RIGHT",v.level,"LEFT",-1,0)
    anchor(v.guild,"BOTTOM",bar,"BOTTOM",v.showHealth and 0 or -2,-v.guildSize-(v.showHealth and 4 or 2))
    anchor(v.glow,"CENTER",bar,"CENTER",0,not v.showHealth and guild and -v.guildSize/2-2 or 0)
    -- The diffuse halo keeps its original dimensions while the target bar zooms.
    size(v.glow,c.width+60,c.healthHeight+30)
    anchor(v.hp,c.hpAlign,v.health,c.hpAlign,0,0)
    local upper=math.max(v.edge,v.showHealth and fs-c.healthOffset or (fs-h)/2)
    local lower=math.max(v.edge,v.showHealth and 0 or (fs-h)/2)
    if guild then lower=lower+v.guildSize+4 end
    if raid then
        local delta=c.raidSize-h
        local shift=string.find(c.raidAnchor,"TOP") and -delta/2 or string.find(c.raidAnchor,"BOTTOM") and delta/2 or 0
        upper=math.max(upper,c.raidY+shift+delta/2)
        lower=math.max(lower,-c.raidY-shift+delta/2)
    end
    if v.comboCount>0 then
        for i=1,v.comboCount do
            anchor(v.points[i],"TOPRIGHT",v.health,"BOTTOMRIGHT",-(i-1)*(5+3*v.edge),-3*v.edge)
        end
        lower=math.max(lower,5+3*v.edge)
    end
    v.topGap,v.bottomGap=upper,lower
end
function P:Render(d,c)
    local v=d.view or create(d)
    local p=d.parent
    v.config=c
    for _,key in ipairs(originals) do muted(v,d[key],true) end
    muted(v,d.cast,c.castbar)
    v.hitScale=c.matchScale and UIParent:GetScale() or 1
    local scale=p:GetScale()*v.hitScale
    if v.scale~=scale then
        v:SetScale(scale)
        v.scale=scale
    end
    if v.offset~=c.verticalOffset then
        v.offset=c.verticalOffset
        anchor(v,"TOP",p,"TOP",0,v.offset)
    end
    if v.target~=d.target then
        v.target=d.target
        local level=d.target and 30 or 3
        v:SetFrameLevel(level)
        v.health:SetFrameLevel(level+1)
        v.outline:SetFrameLevel(level+2)
        v.markers:SetFrameLevel(level+3)
    end
    v:SetAlpha((d.target or not UnitExists("target")) and 1 or c.inactiveAlpha)
    local min,max=d.health:GetMinMaxValues()
    local hp=d.health:GetValue()
    identify(d,v)
    v.totemIcon=c.totemIcons and v.totemName or nil
    if v.totemIcon then v.totem:SetTexture("Interface\\Icons\\"..v.totemIcon) end
    shown(v.totem,v.totemIcon)
    v.showHealth=self:HealthVisible(d,v,c,hp,max)
    shown(v.health,v.showHealth)
    shown(v.glow,d.target and c.targetGlow and not v.totemIcon)
    text(d,v,c)
    styleBar(v,c)
    paint(d,v,c)
    if v.showHealth then
        if min and max and max>min and hp then
            v.health:SetMinMaxValues(min,max)
            v.health:SetValue(hp)
        else
            v.health:SetMinMaxValues(0,1)
            v.health:SetValue(0)
        end
        local hpText=c.showHP and P:HPText(d,c) or ""
        if v.hpText~=hpText then
            v.hpText=hpText
            v.hp:SetText(hpText)
        end
    end
    marker(d,v,c)
    combo(d,v,c)
    v.zoom=c.targetZoom and v.zoom or 0
    v.goal=c.targetZoom and d.target and 1 or 0
    layout(d,v,c)
    input(d,v,c)
    d.animating=v.zoom~=v.goal or captured==v
    v:Show()
end
function P:Animate(d,elapsed)
    local v=d.view
    if not v or not v.config then return end
    if v.zoom~=v.goal then
        local step=math.max(0,elapsed)/.15
        if v.goal==1 then v.zoom=math.min(1,v.zoom+step)
        else v.zoom=math.max(0,v.zoom-step) end
        layout(d,v,v.config)
    end
    if captured==v then poll(d,v) end
    d.animating=v.zoom~=v.goal or captured==v
end
function P:Release(d)
    local v,p=d.view,d.parent
    if not v or not v.config then return end
    cancel(v)
    d.animating=nil
    v:EnableMouse(false)
    v:Hide()
    if p:GetScript("OnMouseDown")==v.mouseDown then p:SetScript("OnMouseDown",v.previous) end
    if (p:IsMouseEnabled() and true or false)==v.nativeMouse then p:EnableMouse(v.savedMouse) end
    for obj in pairs(v.savedAlpha) do muted(v,obj,false) end
    if p:GetWidth()==v.actualW then p:SetWidth(d.w) end
    if p:GetHeight()==v.actualH then p:SetHeight(d.h) end
    v.config,v.savedMouse,v.previous,v.hooked,v.look=nil,nil,nil,nil,nil
    v.pw,v.ph,v.scale,v.zoom,v.width=nil,nil,nil,0,nil
end
