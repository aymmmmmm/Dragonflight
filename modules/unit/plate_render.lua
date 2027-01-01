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
    -- 复用和原生重显都可能改变实际状态，按当前显隐判断。
    if on then
        if not obj:IsShown() then obj:Show() end
    elseif obj:IsShown() then obj:Hide() end
end
-- 只记自己创建的图层上次实际写入的颜色。每次仍按当前目标、威胁和职业求色。
local function tint(obj,set,r,g,b,a)
    if obj.plateR==r and obj.plateG==g and obj.plateB==b and obj.plateA==a then return end
    if a then set(obj,r,g,b,a) else set(obj,r,g,b) end
    obj.plateR,obj.plateG,obj.plateB,obj.plateA=r,g,b,a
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

-- The client can restore the name's alpha after OnShow and during target
-- changes. Keep GetText/GetTextColor live; suppress only the native glyphs.
local function maskName(d)
    local label=d.label
    local width=label:GetWidth()
    if d.nativeNameShown==nil then d.nativeNameShown=not not label:IsShown() end
    if label:IsShown() then label:Hide() end
    -- A native Show can precede our next update. Keep the text box subpixel.
    if width and width>=1 then
        d.nativeNameWidth=width
        label:SetWidth(.001)
    end
end
local function restoreName(d)
    local label=d.label
    if d.nativeNameWidth and label:GetWidth()<1 then label:SetWidth(d.nativeNameWidth) end
    if d.nativeNameShown and not label:IsShown() then label:Show() end
    d.nativeNameShown,d.nativeNameWidth=nil,nil
end

-- The client can restore the bar's alpha before OnShow. Suppress the
-- fill independently without changing the live status bar or its values.
local function maskArt(d,mask)
    maskName(d)
    for _,key in ipairs(originals) do muted(mask,d[key],true) end
    local hp=d.health
    local fill=hp.GetStatusBarTexture and hp:GetStatusBarTexture()
    if fill and type(fill)~="string" and fill.GetAlpha and fill.SetAlpha then
        if d.nativeFill and d.nativeFill~=fill then muted(mask,d.nativeFill,false) end
        d.nativeFill=fill
        muted(mask,fill,true)
    end
end

-- OnShow can run after the driver's update, before the client has supplied
-- the new name. Suppress native art only, never reuse an old unit's view.
local revealing={}
function P:BeginReveal(d)
    if d.mode then return end
    local mask=revealing[d]
    if not mask then
        mask=d.view or {savedAlpha={}}
        revealing[d]=mask
    end
    maskArt(d,mask)
end
-- Occlusion releases unit-specific state but does not hand the button
-- back to the client. Only restore its art on detach or ownership change.
local function releaseArt(d,mask,keepArt)
    if keepArt then
        maskArt(d,mask)
        revealing[d]=mask
        return
    end
    restoreName(d)
    for obj in pairs(mask.savedAlpha) do muted(mask,obj,false) end
    d.nativeFill, revealing[d]=nil,nil
end
function P:EndReveal(d,keepArt)
    local mask=revealing[d]
    if mask then releaseArt(d,mask,keepArt) end
end
function P:CleanReveals(plates)
    for d in pairs(revealing) do
        if not plates or plates[d.parent]~=d then self:EndReveal(d) end
    end
end
function P:NativeExposed(d)
    return d.label:IsShown() or (d.nativeFill and d.nativeFill:GetAlpha()~=0) or d.health:GetAlpha()~=0 or d.label:GetAlpha()~=0 or d.levelLabel:GetAlpha()~=0
        or d.border:GetAlpha()~=0 or (d.glow and d.glow:GetAlpha()~=0)
        or (d.levelIcon and d.levelIcon:GetAlpha()~=0)
end

-- Capture exactly one right press. WorldFrame releases mouselook itself on
-- button-up in 1.12, so poll only the captured plate in the central driver.
local captured
P.animations={}
local function trackAnimation(d,v)
    P.animations[d]=(v.zoom~=v.goal or captured==v) and true or nil
end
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
local function through(v,c)
    return c.clickThrough or (c.nameOnlyThrough and v.nameOnly)
end
local function rightLook(c)
    return c.rightLook and MouselookStart and IsMouselooking and true or false
end
local function validInput(d,v,c)
    return c and not d.dead and not through(v,c) and not targeting()
        and v.look==rightLook(c)
        and v.inputLayout==c.plateLayout and v.inputOffset==c.verticalOffset
        and v.proxy==(c.overlap or c.verticalOffset~=0)
        and d.parent:IsVisible() and d.label:GetText()==d.name
        and P:OwnsButton(d,c)
end
local function press(v)
    local d,c=v.plate,v.config
    if not validInput(d,v,c) then return end
    if captured then cancel(captured) end
    if IsMouselooking() then return end
    captured,v.started,v.pressed,v.pending=v,GetTime(),d.serial,nil
    v.dragged=nil
    if GetCursorPosition then v.startX,v.startY=GetCursorPosition() end
    trackAnimation(d,v)
    MouselookStart()
end
local function poll(d,v)
    local c=v.config
    if not c.rightLook or v.pressed~=d.serial or not validInput(d,v,c) then cancel(v) return end
    if GetCursorPosition and v.startX then
        local x,y=GetCursorPosition()
        if x and ((x-v.startX)^2+(y-v.startY)^2)>16 then v.dragged=true end
    end
    if IsMouselooking() then return end
    captured=nil
    if v.dragged then return end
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
    local enabled=not through(v,c) and not targeting()
    if v.inputCompact~=v.nameOnly then
        cancel(v)
        v.downSerial,v.inputCompact=nil,v.nameOnly
    end
    local look=enabled and rightLook(c) or false
    if d.dead or not look or proxy~=v.proxy or v.inputOffset~=c.verticalOffset or v.inputLayout~=c.plateLayout then
        cancel(v)
    end
    if d.dead or not enabled or proxy~=v.proxy or v.inputOffset~=c.verticalOffset
        or v.inputLayout~=c.plateLayout or look~=v.look then v.downSerial=nil end
    v.inputOffset,v.inputLayout=c.verticalOffset,c.plateLayout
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
        if valid and validInput(d,v,c) and UnitName("target")==d.name and UnitIsUnit("target",d.unit)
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
        if this==v then
            v.downSerial=nil
            if (arg1=="LeftButton" or (arg1=="RightButton" and not v.look)) and v.proxy
                and validInput(d,v,v.config) then
                v.downSerial,v.downButton=d.serial,arg1
            end
        end
        if arg1=="RightButton" and v.look then press(v)
        elseif this==d.parent and v.previous then v.previous() end
    end
    v:SetScript("OnMouseDown",v.mouseDown)
    v:RegisterForClicks("LeftButtonUp","RightButtonUp")
    v:SetScript("OnClick",function()
        local pressed=v.downSerial
        v.downSerial=nil
        if pressed~=d.serial or arg1~=v.downButton or not v.proxy or not v:IsMouseEnabled()
            or not validInput(d,v,v.config) then return end
        if arg1=="LeftButton" or (arg1=="RightButton" and not v.look) then d.parent:Click(arg1) end
    end)
    v.glow=v:CreateTexture(nil,"BACKGROUND")
    v.glow:SetTexture(settings.media.."dot")
    v.health=CreateFrame("StatusBar",nil,v)
    v.background=v.health:CreateTexture(nil,"BACKGROUND")
    v.background:SetAllPoints(v.health)
    v.background:SetTexture(white)
    v.outline=CreateFrame("Frame",nil,v.health)
    v.hp=DFUI.Typography.New(v.health, nil,"OVERLAY", "GameFontNormal")
    v.hp:SetTextColor(1, 1, 1)
    v.name=DFUI.Typography.New(v, nil,"OVERLAY", "GameFontNormal")
    v.guild=DFUI.Typography.New(v, nil,"OVERLAY", "GameFontNormal")
    v.level=DFUI.Typography.New(v, nil,"OVERLAY", "GameFontNormal")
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
function P:FriendlyNameOnly(d,c,hp,maximum)
    return c.friendlyNameOnly and d.kind=="FRIENDLY_PLAYER" and not d.target and hp and maximum
        and maximum>0 and hp>=maximum or false
end
function P:HealthVisible(d,v,c,hp,maximum)
    if v.totemIcon then return false end
    if c.friendlyNameOnly and d.kind=="FRIENDLY_PLAYER" then
        if d.target or (hp and maximum and hp>0 and hp<maximum) then return true end
        if self:FriendlyNameOnly(d,c,hp,maximum) then return false end
    end
    if (c.keepTarget and d.target) or (c.keepInjured and hp and maximum and hp<maximum) then return true end
    if c.hideCritter and v.critter or c.hideTotem and v.totemName then return false end
    return not c[filters[d.kind]]
end
local function initial(word)
    local b=string.byte(word)
    return string.sub(word,1,b>=240 and 4 or b>=224 and 3 or b>=192 and 2 or 1)..". "
end
function P:PlateName(s,font,c,width)
    if c.shortNames then
        local original=s
        if DFUI.MeasureWidth(s,font)>width then s=string.gsub(s,"^(%S+)%s+",initial) end
        if DFUI.MeasureWidth(s,font)>width then s=string.gsub(original,"(%S+)%s+",initial) end
    end
    if c.shortNames or c.plateLayout=="dragonflight" then return DFUI.TruncateToWidth(s,width,font) end
    return s
end
local function text(d,v,c)
    local path,fs,style,levelSize,guildSize=settings:TextStyle(c)
    if v.path~=path or v.fontSize~=fs or v.style~=style then
        v.path,v.fontSize,v.style=path,fs,style
        v.name.plateR,v.level.plateR,v.guild.plateR=nil,nil,nil
        v.name:SetFont(path,fs,v.style)
        v.level:SetFont(path,levelSize,v.style)
        v.guild:SetFont(path,guildSize,v.style)
        v.guildSize=guildSize
        v.hp:SetFont(path,settings:HealthTextSize(fs),"OUTLINE")
        v.fullName,v.guildText=nil,nil
    end
    if v.fullName~=d.name or v.short~=c.shortNames or v.baseWidth~=c.width or v.textLayout~=c.plateLayout then
        v.short,v.fullName,v.baseWidth=c.shortNames,d.name,c.width
        v.textLayout=c.plateLayout
        v.name:SetText(P:PlateName(d.name or "",v.name,c,c.width))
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
    shown(v.skull,skull and not v.totemIcon and not v.nameOnly)
    local level=d.level and d.level>0 and d.level or "??"
    local levelText=level..(suffix[d.elite] or (skull and "B" or ""))
    if v.levelText~=levelText then
        v.levelText=levelText
        v.level:SetText(levelText)
    end
    if d.levelLabel then
        tint(v.level,v.level.SetTextColor,settings:LevelColor(d.levelLabel:GetTextColor()))
    end
    shown(v.name,not v.totemIcon)
    shown(v.level,not v.totemIcon and not v.nameOnly)
    local guild=c.guildName and not v.totemIcon and not v.nameOnly and d.guild and d.guild~="" and d.guild
    shown(v.guild,guild)
    if guild then
        if v.guildText~=guild or v.guildWidth~=c.width then
            v.guild:SetText(DFUI.TruncateToWidth(guild,c.width,v.guild))
            v.guildText,v.guildWidth=guild,c.width
        end
        tint(v.guild,v.guild.SetTextColor,settings:GuildColor(GetGuildInfo("player")==guild))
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
        shown(icon,false)
        return
    end
    if v.nameOnly or c.plateLayout=="dragonflight" and not v.totemIcon then
        v.raidRelative,v.raidSize=nil,nil
        shown(icon,true)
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
    shown(icon,true)
end
local function combo(d,v,c)
    local n=d.target and c.comboPoints and not v.totemIcon and GetComboPoints("target") or 0
    local previous=v.comboCount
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
            shown(t,true)
        elseif t then shown(t,false) end
    end
    if DFUI.Motion and (v.comboCount>0 or previous and previous>0 or d.target) then
        DFUI.Motion.plateCombo(d,v,previous)
    end
end
local resolution,pixelBase
function P:PlatePixel(scale)
    local res=GetCVar("gxResolution") or ""
    if resolution~=res then
        resolution=res
        local _,_,height=string.find(res,"[xX](%d+)")
        pixelBase=768/math.max(1,tonumber(height) or 768)
    end
    return pixelBase/math.max(.01,scale)
end
function P:EdgeWidth(v,c,pixel)
    local n=c.borderSize==-1 and 3 or c.borderSize
    if n==0 then return n end
    if c.plateLayout=="dragonflight" then
        if not c.pixelPerfect then return n end
        return n*(pixel or v.platePixel or self:PlatePixel(v:GetEffectiveScale()))
    end
    if not c.pixelPerfect then return n end
    local pixel=math.min(1,self:PlatePixel(v:GetEffectiveScale()))
    if pixel<.5 and c.hiDPI then pixel=pixel*2 end
    return n*pixel
end
-- The legacy texture extends beyond the configured edge. Current-style
-- previews and the live outline must use the same inset and material.
function P:BarOutline(f,health,edge,blizzard)
    local offset=blizzard and math.max(edge,3) or edge
    f:SetBackdrop({edgeFile=blizzard and settings.media.."border_blizz" or white,edgeSize=blizzard and 6 or edge})
    anchor(f,"TOPLEFT",health,"TOPLEFT",-offset,offset)
    f:SetPoint("BOTTOMRIGHT",health,"BOTTOMRIGHT",offset,-offset)
    return offset
end
local function styleBar(v,c)
    local edge=P:EdgeWidth(v,c)
    if v.edge~=edge or v.blizzard~=c.blizzardBorder then
        v.edge,v.blizzard=edge,c.blizzardBorder
        local f=v.outline
        f.plateR=nil
        shown(f,edge>0)
        if edge>0 then P:BarOutline(f,v.health,edge,c.blizzardBorder) end
    end
    if v.material~=c.healthTexture then
        v.health.plateR=nil
        v.material=c.healthTexture
        v.health:SetStatusBarTexture(settings:BarPath(v.material))
    end
    if v.vertical~=c.verticalHealth then
        v.vertical=c.verticalHealth
        v.health:SetOrientation(v.vertical and "VERTICAL" or "HORIZONTAL")
    end
    local bg=c.backgroundColor
    tint(v.background,v.background.SetVertexColor,bg[1],bg[2],bg[3],c.backgroundColorAlpha)
    local glow=c.glowColor
    tint(v.glow,v.glow.SetVertexColor,glow[1],glow[2],glow[3],c.glowColorAlpha)
end
-- The isolated sample uses the same reaction palette without querying a real unit.
function P:PlateColors(kind,target,c,edge)
    local base=colors[kind]
    local alpha
    if target and c.targetHighlight then
        edge,alpha=c.highlightColor,c.highlightColorAlpha
    elseif not edge then
        if base and c[borders[kind]] then edge=base
        else edge,alpha=c.borderColor or base,c.borderColorAlpha end
    end
    return base,edge,alpha or edge[4] or 1
end
local function attackMarker(d,v,c)
    local state=d.attackState or d.controlled and "controlled"
    v.hasMarker=nil
    if not state or v.totemIcon or v.nameOnly then
        v.compactMarker=nil
        if v.attackStripe then shown(v.attackStripe,false) end
        if v.attacker then shown(v.attacker,false) shown(v.attackShape,false) end
        return
    end
    v.hasMarker=true
    if not v.attacker then
        v.attacker=DFUI.Typography.Apply(v.markers:CreateFontString(nil,"OVERLAY"),"alert")
        v.attackShape=v.markers:CreateTexture(nil,"OVERLAY")
        anchor(v.attackShape,"RIGHT",v.attacker,"LEFT",-2,0)
    end
    local me=state=="attackMe"
    local label=v.attacker
    local ref=v.classic and (v.skull:IsShown() and v.skull or v.level) or v.name
    if v.raid:IsShown() and string.find(c.raidAnchor,"RIGHT") then ref=v.raid end
    if v.attackRef~=ref then
        anchor(label,"LEFT",ref,"RIGHT",12,0)
        v.attackRef=ref
    end
    if v.attackPath~=v.path or v.attackSize~=v.fontSize then
        v.attackPath,v.attackSize=v.path,v.fontSize
        label:SetFont(v.path,math.min(DFUI.Typography.style.alert.size,v.fontSize),"OUTLINE")
        v.attackKey=nil
    end
    local color=P:AttackColor(c,state)
    if v.attackKey~=state or v.attackControlled~=d.controlled or v.attackR~=color[1] or v.attackG~=color[2] or v.attackB~=color[3] then
        v.attackR,v.attackG,v.attackB=color[1],color[2],color[3]
        v.attackKey,v.attackControlled=state,d.controlled
        label:SetText(settings:Text(GetLocale(),state))
        v.markerWidth=label:GetStringWidth()
        label:SetTextColor(color[1],color[2],color[3])
        local shape=d.controlled and P:AttackColor(c,"controlled") or color
        v.attackShape:SetTexture(shape[1],shape[2],shape[3],1)
        if d.controlled then size(v.attackShape,6,6)
        else size(v.attackShape,me and 4 or 8,me and 8 or 4) end
    end
    if not v.compactMarker then shown(label,true) shown(v.attackShape,true) end
end

-- Measure only once per visible plate, after all names, zoom and raid icons
-- have been laid out. Never change the native hit rectangles to make room.
local neighbors={}
local function extend(v,obj)
    if not obj or not obj:IsShown() then return end
    local l,r,b,t=obj:GetLeft(),obj:GetRight(),obj:GetBottom(),obj:GetTop()
    if l and r and b and t then
        v.ml,v.mr=math.min(v.ml,l*v.ms),math.max(v.mr,r*v.ms)
        v.mb,v.mt=math.min(v.mb,b*v.ms),math.max(v.mt,t*v.ms)
    end
end
local function fitMarker(v,count,sw)
    local x,y,s=v.markerX,v.markerY,v.ms
    local room=sw
    if x then
        for j=1,count do
            local other=neighbors[j]
            if other~=v then
                if other.mt>y-v.markerHalf and other.mb<y+v.markerHalf and other.mr>x then
                    room=math.min(room,other.ml-1)
                end
                -- Two plates can end at exactly the same pixel. Never let
                -- the draw order decide which unit owns the shared marker.
                if other.markerX and math.abs(other.markerY-y)<v.markerHalf+other.markerHalf then
                    local dx=other.markerX-x
                    if math.abs(dx)<11*math.max(s,other.ms) then
                        if not v.target or other.target then room=x break end
                    elseif dx>0 then room=math.min(room,other.markerX) end
                end
            end
        end
        room=(room-x)/s
    end
    local compact=room<14+v.markerWidth
    local shape=room>=11
    v.compactMarker=compact
    shown(v.attacker,not compact)
    shown(v.attackShape,shape)
    -- In compact mode keep the victim color beneath the blue CC square.
    local stripe=shape and compact and v.attackControlled and v.attackKey~="controlled"
    if stripe then
        if not v.attackStripe then
            v.attackStripe=v.markers:CreateTexture(nil,"OVERLAY")
            size(v.attackStripe,6,2)
            anchor(v.attackStripe,"TOP",v.attackShape,"BOTTOM",0,-1)
        end
        if v.sr~=v.attackR or v.sg~=v.attackG or v.sb~=v.attackB then
            v.sr,v.sg,v.sb=v.attackR,v.attackG,v.attackB
            v.attackStripe:SetTexture(v.sr,v.sg,v.sb,1)
        end
    end
    if v.attackStripe then shown(v.attackStripe,stripe) end
end
function P:FitAttackMarkers(plates)
    local sw=UIParent:GetWidth()
    if not sw or sw<=0 then return end
    local count=0
    local needed
    for _,d in pairs(plates) do
        if d.view and d.view.hasMarker then needed=true break end
    end
    if not needed then return end
    for _,d in pairs(plates) do
        local v=d.view
        if v and v.config and v:IsShown() then
            local l,b,r,t=DFUI.HUDBounds(v)
            if l then
                v.ml,v.mb,v.mr,v.mt=l,b,r,t
                v.ms=v:GetEffectiveScale()/UIParent:GetEffectiveScale()
                extend(v,v.name) extend(v,v.level) extend(v,v.skull) extend(v,v.raid)
                extend(v,v.health) extend(v,d.combatCast)
                v.markerX=nil
                if v.hasMarker then
                    local ref=v.attackRef
                    local right,top,bottom=ref:GetRight(),ref:GetTop(),ref:GetBottom()
                    if right and top and bottom then
                        v.markerX,v.markerY=right*v.ms,(top+bottom)*v.ms/2
                        v.markerHalf=math.max(v.fontSize,10)*v.ms/2+1
                    end
                end
                count=count+1
                neighbors[count]=v
            end
        end
    end
    for i=1,count do
        local v=neighbors[i]
        if v.hasMarker then fitMarker(v,count,sw) end
    end
    for i=1,count do neighbors[i]=nil end
end
local function paint(d,v,c)
    local combatEdge,fill=P:CombatColors(d,c)
    local base,edge,alpha=P:PlateColors(d.kind,d.target,c,combatEdge)
    tint(v.outline,v.outline.SetBackdropBorderColor,edge[1],edge[2],edge[3],alpha)
    local class=c.classColor and DFUI:GetClassColor(d.class)
    if fill then
        tint(v.health,v.health.SetStatusBarColor,unpack(fill))
    elseif class and ((c.enemyClassColor and d.kind=="ENEMY_PLAYER") or
                      (c.friendlyClassColor and d.kind=="FRIENDLY_PLAYER")) then
        tint(v.health,v.health.SetStatusBarColor,class.r,class.g,class.b,1)
    elseif base then tint(v.health,v.health.SetStatusBarColor,unpack(base))
    else tint(v.health,v.health.SetStatusBarColor,d.health:GetStatusBarColor()) end
    local r,g,b=d.label:GetTextColor()
    if d.target and c.plateLayout=="dragonflight" then tint(v.name,v.name.SetTextColor,1, 1, 1)
    elseif c.combatName and r>.9 and g<.2 and b<.2 then tint(v.name,v.name.SetTextColor,unpack(DFUI.Typography.red))
    elseif class and c.friendlyNameClass and d.kind=="FRIENDLY_PLAYER" then
        tint(v.name,v.name.SetTextColor,class.r,class.g,class.b)
    elseif c.combatName then tint(v.name,v.name.SetTextColor,r,g,b)
    else tint(v.name,v.name.SetTextColor,1, 1, 1) end
end

-- Dragonflight 10.1 CompactUnitFrame. Coordinates are relative to the top
-- centre of health. Snap shared edges, not sums of independently rounded sizes.
local function snap(n,pixel) return math.floor(n/pixel+.5)*pixel end
function P:ClassicGeometry(g,c,pixel,zoom,fs,bar,guild,raid,points,skull,important)
    local factor=1+zoom*c.zoomBonus
    local w,h=c.width*factor,c.healthHeight*factor
    if g.w==w and g.h==h and g.pixel==pixel and g.fs==fs and g.bar==bar and g.guild==guild
        and g.raid==raid and g.points==points and g.skull==skull and g.offset==c.healthOffset
        and g.raidAnchor==c.raidAnchor and g.raidX==c.raidX and g.raidY==c.raidY and g.raidSize==c.raidSize
        and g.important==important and g.castHeight==c.castHeight and g.showHP==c.showHP and g.hpAlign==c.hpAlign
        and g.debuffSpacing==c.debuffSpacing
        and g.debuffSize==c.debuffSize and g.debuffOffset==c.debuffOffset and g.debuffPosition==c.debuffPosition then
        return false
    end
    g.w,g.h,g.pixel,g.fs,g.bar,g.guild,g.raid,g.points,g.skull=w,h,pixel,fs,bar,guild,raid,points,skull
    g.offset,g.raidAnchor,g.raidX,g.raidY,g.raidSize=c.healthOffset,c.raidAnchor,c.raidX,c.raidY,c.raidSize
    g.castHeight,g.showHP,g.hpAlign=c.castHeight,c.showHP,c.hpAlign
    g.debuffSpacing=c.debuffSpacing
    g.debuffSize,g.debuffOffset,g.debuffPosition=c.debuffSize,c.debuffOffset,c.debuffPosition
    g.important=important
    -- Grow downwards so the health and hit edges do not jump on cast changes.
    local castTop=6+c.castHeight
    local bottom=castTop-(important and math.max(12,c.castHeight) or c.castHeight)
    local healthBase=castTop+2
    local top=healthBase+(bar and h or 0)
    g.width=math.max(pixel,snap(w,pixel))
    g.baseW,g.baseH=snap(w+24,pixel),snap(45,pixel)
    g.height=bar and math.max(pixel,snap(top,pixel)-snap(healthBase,pixel)) or 0
    g.castH=math.max(pixel,snap(castTop,pixel)-snap(bottom,pixel))
    g.castGap=snap(healthBase,pixel)-snap(castTop,pixel)
    g.icon=snap(important and 14 or 10,pixel)
    g.castIconGap=math.max(pixel,snap(2,pixel))
    g.castFont=math.min(10,fs)
    g.labelWidth=math.max(1,g.width-g.icon-4)
    g.nameBottom=bar and snap(-c.healthOffset,pixel) or 0
    g.nameTop=g.nameBottom+snap(fs+2,pixel)
    g.hitTop=math.max(g.nameTop,0)+pixel
    g.hitBottom=math.min(-g.height,g.nameBottom)-pixel
    g.hitH=g.hitTop-g.hitBottom
    g.hitW=g.width+2*pixel
    g.levelY=math.max(-g.height/2,-g.height-g.castGap-g.castH/2+(fs+g.castFont)/2+2)
    g.sideX=g.width/2+snap(4,pixel)
    g.upper=math.max(g.nameTop,g.levelY+(fs+2)/2)
    g.mark=snap(c.raidSize,pixel)
    local side=c.raidAnchor
    local right=string.find(side,"RIGHT")
    local left=string.find(side,"LEFT")
    g.raidCX=snap(c.raidX,pixel)
    g.raidCY=snap(c.raidY,pixel)-g.height/2
    if left or right then
        -- Leave room for the full spell icon between the left marker and the cast bar.
        local reserve=right and (fs*4+(skull and fs+3 or 0)) or g.icon+2*g.castIconGap
        g.raidCX=g.raidCX+(right and 1 or -1)*(g.width/2+reserve+g.mark/2)
        if string.find(side,"TOP") then g.raidCY=g.raidCY+g.height/2
        elseif string.find(side,"BOTTOM") then g.raidCY=g.raidCY-g.height/2 end
    else
        g.raidCY=g.upper+g.mark/2+2+snap(c.raidY,pixel)
    end
    if raid then g.upper=math.max(g.upper,g.raidCY+g.mark/2) end
    g.comboY=g.upper+snap(2,pixel)
    if points>0 then g.upper=g.comboY+5 end
    g.auraSize=math.max(pixel,snap(c.debuffSize,pixel))
    g.pitch=g.auraSize+math.max(pixel,snap(1,pixel))
    local spacing=c.debuffSpacing or 1
    g.pitchX=g.auraSize+(spacing==0 and 0 or math.max(pixel,snap(spacing,pixel)))
    g.columns=math.max(1,math.floor((g.width+g.pitchX-g.auraSize)/g.pitchX+.0001))
    return true
end

-- These depend on filtered effects and on an actual cast. Neither adds a
-- mouse surface. No aura scan is needed for a zoom animation.
function P:ClassicRows(g,casting,count)
    local lower=g.height
    if casting then lower=lower+g.castGap+math.max(g.castH,g.icon,g.castFont+2) end
    g.hpTop=-lower-2
    if g.showHP and g.bar then lower=lower+settings:HealthTextSize(g.fs)+4 end
    g.guildTop=-lower-2
    if g.guild then lower=lower+g.guild+4 end
    g.lower=lower
    g.above=g.debuffPosition=="TOP"
    g.firstY=g.above and g.upper+g.debuffOffset or -lower-g.debuffOffset
    g.highest=g.upper
    if count>0 and g.above then
        g.highest=math.max(g.upper,g.firstY+math.floor((count-1)/g.columns)*g.pitch+g.auraSize)
    end
end
function P:ClassicAura(g,index,count)
    local line=math.floor((index-1)/g.columns)
    local n=math.min(g.columns,count-line*g.columns)
    local x=(math.mod(index-1,g.columns)-(n-1)/2)*g.pitchX
    return x,g.firstY+(g.above and 1 or -1)*line*g.pitch
end
local function hitSize(d,v,c,w,h)
    local p=d.parent
    -- Convert only the native hit rectangle. Scaling the button would also
    -- move the projected origin in WorldFrame coordinates.
    local pw,ph=c.overlap and 1 or w*v.hitScale,c.overlap and 1 or h*v.hitScale
    if v.pw~=pw or v.ph~=ph or p:GetWidth()~=v.actualW or p:GetHeight()~=v.actualH then
        size(p,pw,ph)
        v.pw,v.ph,v.actualW,v.actualH=pw,ph,p:GetWidth(),p:GetHeight()
    end
end
local function classicLayout(d,v,c)
    local g=v.classic or {}
    v.classic=g
    local changed=P:ClassicGeometry(g,c,v.platePixel,v.zoom,v.fontSize,
        v.showHealth,v.guild:IsShown() and v.guildSize or false,v.raid:IsShown(),v.comboCount,v.skull:IsShown(),v.important)
    hitSize(d,v,c,g.hitW,g.hitH)
    if not changed then return end
    v.width=g.width
    size(v,g.hitW,g.hitH)
    size(v.health,g.width,math.max(g.pixel,g.height))
    anchor(v.health,"TOP",v,"TOP",0,-g.hitTop)
    anchor(v.name,"CENTER",v,"TOP",0,(g.nameBottom+g.nameTop)/2-g.hitTop)
    anchor(v.level,"LEFT",v,"TOP",g.sideX,g.levelY-g.hitTop)
    anchor(v.skull,"LEFT",v.level,"RIGHT",2,0)
    anchor(v.glow,"CENTER",v,"TOP",0,-g.hitTop-g.height/2)
    size(v.glow,g.width+60,g.height+30)
    if g.raid then
        size(v.raid,g.mark,g.mark)
        anchor(v.raid,"CENTER",v,"TOP",g.raidCX,g.raidCY-g.hitTop)
    end
    for i=1,g.points do
        anchor(v.points[i],"BOTTOM",v,"TOP",(i-(g.points+1)/2)*8,g.comboY-g.hitTop)
    end
    g.rowsValid=nil
    P:ClassicDecorations(d,d.combatCast and d.combatCast.cast~=nil or false,d.visibleDebuffs or 0)
end
function P:ClassicDecorations(d,casting,count)
    local v=d.view
    local g=v.classic
    local reflow=not g.rowsValid or g.casting~=casting
    if not reflow and g.count==count then return end
    g.rowsValid,g.casting,g.count=true,casting,count
    self:ClassicRows(g,casting,count)
    v.arrowRise=g.highest-g.hitTop
    v.topGap,v.bottomGap=g.upper,g.lower-g.height
    -- 光环数量变化只移动图标和目标箭头，不改变血量、施法条和公会行的位置。
    if reflow then
        local align=g.hpAlign
        local x=align=="LEFT" and -g.width/2 or align=="RIGHT" and g.width/2 or 0
        anchor(v.hp,align,v,"TOP",x,g.hpTop-g.hitTop-(settings:HealthTextSize(g.fs)+2)/2)
        anchor(v.guild,"TOP",v,"TOP",0,g.guildTop-g.hitTop)
    end
    if reflow and casting and d.combatCast then
        local b=d.combatCast
        size(b,g.width,g.castH)
        anchor(b,"TOP",v,"TOP",0,-g.hitTop-g.height-g.castGap)
        anchor(b.icon,"RIGHT",b,"LEFT",-g.castIconGap,0)
        size(b.icon,g.icon,g.icon)
        anchor(b.clock,"LEFT",b,"RIGHT",g.sideX-g.width/2,0)
        size(b.label,g.labelWidth,g.castFont+2)
    end
    for i=1,count do
        local f=d.combatIcons[i]
        local ax,ay=self:ClassicAura(g,i,count)
        anchor(f,g.above and "BOTTOM" or "TOP",v,"TOP",ax,ay-g.hitTop)
        f.x,f.y=nil,nil
    end
end

-- Derive all dimensions from the profile and a bounded interpolation fraction.
-- The original frame owns the hit rectangle unless overlap or offset requires a proxy.
local function layout(d,v,c)
    if v.nameOnly then
        v.classic,v.layout,v.arrowRise=nil,nil,nil
        local pixel=v.platePixel or 1
        local w=math.max(pixel,snap(v.name:GetStringWidth() or 0,pixel))+2*pixel
        local h=snap(v.fontSize+2,pixel)+2*pixel
        hitSize(d,v,c,w,h)
        local last=v.compactLayout
        local raid=v.raid:IsShown()
        if last and last.w==w and last.h==h and last.raid==raid and last.anchor==c.raidAnchor
            and last.size==c.raidSize and last.x==c.raidX and last.y==c.raidY then return end
        last=last or {}
        v.compactLayout=last
        last.w,last.h,last.raid,last.anchor,last.size,last.x,last.y=w,h,raid,c.raidAnchor,c.raidSize,c.raidX,c.raidY
        v.width=w
        size(v,w,h)
        anchor(v.name,"CENTER",v,"CENTER")
        if raid then
            local right=string.find(c.raidAnchor,"RIGHT")
            size(v.raid,c.raidSize,c.raidSize)
            anchor(v.raid,right and "LEFT" or "RIGHT",v,right and "RIGHT" or "LEFT",c.raidX+(right and 2 or -2),c.raidY)
        end
        return
    end
    v.compactLayout=nil
    if c.plateLayout=="dragonflight" and not v.totemIcon then
        v.layout=nil
        return classicLayout(d,v,c)
    end
    v.classic,v.arrowRise=nil,nil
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
    hitSize(d,v,c,hitW,hitH)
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
function P:Render(d,c,basePixel)
    local v=d.view or create(d)
    -- Transfer ownership without briefly restoring native art between frames.
    if revealing[d] then
        v.savedAlpha=revealing[d].savedAlpha
        revealing[d]=nil
    end
    local p=d.parent
    -- Only reuse the visual zoom for the current selection, never unit data.
    if d.target and c.targetZoom then
        local key=d.guid or d.name
        if not v.config and self.zoomedTarget==key then v.zoom=1 end
        self.zoomedTarget=key
    end
    v.config=c
    maskArt(d,v)
    v.hitScale=c.matchScale and UIParent:GetScale() or 1
    local scale=p:GetScale()*v.hitScale
    if v.scale~=scale then
        v:SetScale(scale)
        v.scale=scale
    end
    v.platePixel=c.plateLayout=="dragonflight" and
        (basePixel or self:PlatePixel(1))/math.max(.01,v:GetEffectiveScale()) or nil
    local offset=v.platePixel and snap(c.verticalOffset,v.platePixel) or c.verticalOffset
    if v.offset~=offset then
        v.offset=offset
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
    local alpha=(d.target or not UnitExists("target")) and 1 or c.inactiveAlpha
    if v:GetAlpha()~=alpha then v:SetAlpha(alpha) end
    local min,max=d.health:GetMinMaxValues()
    local hp=d.health:GetValue()
    identify(d,v)
    -- 天怒图腾在此客户端缺图，沿用普通姓名板。保留 totemName 供隐藏图腾选项判断。
    v.totemIcon=c.totemIcons and v.totemName~="spell_fire_totemofwrath" and v.totemName or nil
    if v.totemIcon and v.totemIcon~=v.drawnTotem then
        v.totem:SetTexture("Interface\\Icons\\"..v.totemIcon)
        v.drawnTotem=v.totemIcon
    end
    shown(v.totem,v.totemIcon)
    v.nameOnly=not v.totemIcon and self:FriendlyNameOnly(d,c,hp,max)
    muted(v,d.cast,c.castbar or v.nameOnly)
    v.important=false
    if c.importantCasts and v.platePixel and not v.nameOnly and not d.dead and self.VisibleCast then
        local _,important=self:VisibleCast(d,c)
        v.important=important
    end
    v.showHealth=self:HealthVisible(d,v,c,hp,max)
    shown(v.health,v.showHealth)
    shown(v.glow,d.target and c.targetGlow and not v.totemIcon)
    text(d,v,c)
    styleBar(v,c)
    paint(d,v,c)
    if v.showHealth then
        local hpText=c.showHP and P:HPText(d,c,hp,max) or ""
        if not (min and max and max>min and hp) then min,max,hp=0,1,0 end
        if v.hpMin~=min or v.hpMax~=max then
            v.health:SetMinMaxValues(min,max)
            v.hpMin,v.hpMax,v.hpValue=min,max,nil
        end
        if v.hpValue~=hp then
            v.health:SetValue(hp)
            v.hpValue=hp
        end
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
    attackMarker(d,v,c)
    input(d,v,c)
    trackAnimation(d,v)
    shown(v,true)
end
function P:Animate(d,elapsed)
    local v=d.view
    if not v or not v.config then self.animations[d]=nil return end
    if v.zoom~=v.goal then
        local step=math.max(0,elapsed)/.15
        if v.goal==1 then v.zoom=math.min(1,v.zoom+step)
        else v.zoom=math.max(0,v.zoom-step) end
        layout(d,v,v.config)
        if v.config.prioritizeDebuffs and d.combatRows and d.castSpace and
            (not v.classic or d.auraColumns~=v.classic.columns) then
            self:LayoutDebuffs(d,v.config,d.castSpace)
            if v.classic then self:ClassicDecorations(d,d.castSpace>0,d.visibleDebuffs) end
        end
        if v.classic and self.ClassicCastText and d.combatCast and d.combatCast.cast then
            self:ClassicCastText(d.combatCast,v)
        end
    end
    if captured==v then poll(d,v) end
    trackAnimation(d,v)
end
function P:Release(d,keepArt)
    local v,p=d.view,d.parent
    if not v or not v.config then return end
    cancel(v)
    self.animations[d]=nil
    v.hpMin,v.hpMax,v.hpValue=nil,nil,nil
    v:EnableMouse(false)
    v:Hide()
    if p:GetScript("OnMouseDown")==v.mouseDown then p:SetScript("OnMouseDown",v.previous) end
    if (p:IsMouseEnabled() and true or false)==v.nativeMouse then p:EnableMouse(v.savedMouse) end
    releaseArt(d,v,keepArt)
    if p:GetWidth()==v.actualW then p:SetWidth(d.w) end
    if p:GetHeight()==v.actualH then p:SetHeight(d.h) end
    v.name.plateR,v.level.plateR,v.health.plateR,v.guild.plateR=nil,nil,nil,nil
    v.background.plateR,v.glow.plateR,v.outline.plateR=nil,nil,nil
    v.config,v.savedMouse,v.previous,v.hooked,v.look=nil,nil,nil,nil,nil
    v.pw,v.ph,v.scale,v.zoom,v.width=nil,nil,nil,0,nil
    v.classic,v.arrowRise,v.downSerial,v.compactLayout=nil,nil,nil,nil
    d.attackState,d.controlled,d.controlRows=nil,nil,nil
    v.hasMarker,v.compactMarker=nil,nil
    if v.attackStripe then v.attackStripe:Hide() end
    if v.attacker then v.attacker:Hide() v.attackShape:Hide() end
end
