local N,P,U,C=DFUI.Tweaks,DFUI_Libs.libnameplate,DFUI_Libs.libunitscan,DFUI_Libs.libcast

local function restore(d)
    if d.tint then
        local r,g,b=d.health:GetStatusBarColor()
        if r==d.tint[1] and g==d.tint[2] and b==d.tint[3] then d.health:SetStatusBarColor(unpack(d.original)) end
        d.tint=nil
    end
end
local function basic(p,d,name,guid)
    -- Scaling the button itself keeps its hit rectangle and decorations together.
    -- Never reparent a game-owned region, and never multiply an already scaled size.
    local scale=N:On(6) and UIParent:GetScale() or 1
    if d.scaled~=scale then p:SetScale(d.scale*scale) d.scaled=scale end
    local color
    if N:On(13) then
        if guid then
            if UnitIsPlayer(guid) then
                local _,class=UnitClass(guid)
                color=DFUI:GetClassColor(class)
            end
        else color=U:Color(name) end
    end
    if color then
        local r,g,b=d.health:GetStatusBarColor()
        if not d.tint or r~=d.tint[1] or g~=d.tint[2] or b~=d.tint[3] then d.original={r,g,b} end
        if r~=color.r or g~=color.g or b~=color.b then
            d.health:SetStatusBarColor(color.r,color.g,color.b)
            d.tint={d.health:GetStatusBarColor()}
        end
    else restore(d) end
    local cast=not d.dead and N:On(14) and C:PlateCast(d) or nil
    if cast and not d.bar then
        d.bar=C:Bar(p,math.max(70,d.w-22),12,true)
        d.bar:SetPoint("TOP",p,"BOTTOM",6,0)
    end
    if d.bar then d.bar:Bind(cast) end
end

local function reset(d,keepArt)
    if d.mode=="full" then
        P:ClearCombat(d)
        P:Release(d,keepArt)
    end
    restore(d)
    if d.bar then d.bar:Bind(nil) end
    if d.scaled then d.parent:SetScale(d.scale) end
    d.scaled,d.dead=nil,nil
    if d.arrowAnchor and d.arrowAnchor.Arrow then d.arrowAnchor.Arrow:Hide() end
    d.serial=d.serial+1
    d.mode,d.name,d.guid,d.level,d.unit,d.target,d.class,d.guild,d.elite=nil,nil,nil,nil,nil,nil,nil,nil,nil
end

local function matches(unit,name,level)
    if not UnitExists(unit) or UnitName(unit)~=name then return false end
    local actual=UnitLevel(unit)
    return not actual or actual<1 or level<1 or actual==level
end
-- Bind unit-specific values only when the visible name and level match.
-- On stock clients a recycled or ambiguous button carries no unit token.
local function identify(p,d,name,guid,level)
    local unit=guid
    local target=false
    if guid then
        target=UnitExists("target") and UnitIsUnit(guid,"target") or false
    elseif U:Unique(name) then
        target=p:GetAlpha()==1 and matches("target",name,level)
        if target then unit="target"
        elseif d.mode=="full" then
            -- With overlap/offset, the overlay receives mouse events. Stock
            -- clients may expose only the original plate's highlight.
            local focus=GetMouseFocus and GetMouseFocus()
            local hover=focus==p or (d.view and d.view.proxy and focus==d.view)
                or (d.glow and d.glow:IsShown())
            if hover and matches("mouseover",name,level) then unit="mouseover" end
        end
    end
    d.dead=d.health:GetValue()==0 or (unit and UnitIsDead and UnitIsDead(unit))
    d.unit,d.target=unit,target and not d.dead
    if not d.target and d.arrowAnchor and d.arrowAnchor.Arrow then d.arrowAnchor.Arrow:Hide() end
end
local function full(p,d,name,guid,level)
    local unit=d.unit
    local r,g,b=d.health:GetStatusBarColor()
    local friend=r<.2 and (b>.9 or g>.9)
    local neutral=r>.9 and g>.9 and b<.2
    local player=friend and b>.9
    d.class,d.guild,d.elite=nil,nil,nil
    if unit then
        player=UnitIsPlayer(unit)
        if player then
            local _,class=UnitClass(unit)
            d.class=class
            d.guild=GetGuildInfo and GetGuildInfo(unit)
        end
        d.elite=UnitClassification and UnitClassification(unit)
    elseif U:Unique(name) then
        local info=U.facts[name]
        if info and GetTime()-info.time<600 and info.level==level then
            player,d.guild,d.elite=info.player,info.guild,info.elite
        end
        local member=U.players[name]
        if member and GetTime()-member.time<600 and not U.npcs[name] then
            d.class,player=member.class,true
        end
    end
    if friend then d.kind=player and "FRIENDLY_PLAYER" or "FRIENDLY_NPC"
    elseif neutral then d.kind="NEUTRAL_NPC"
    else d.kind=player and "ENEMY_PLAYER" or "ENEMY_NPC" end
    local c=DFUI.Plates.active.config
    c.matchScale=DFUI.tempDB.Nameplates.matchScale
    c.classColor=DFUI.tempDB.Nameplates.classColor
    P:Render(d,c)
    P:UpdateCombat(d,c)
end
local function buttonGuid(p,name,level)
    if SUPERWOW_VERSION then
        local token=p:GetName(1)
        if token then
            local id=U:Guid(token)
            if id and matches(id,name,level) then return id end
            return nil,true
        end
    end
end
-- The independent target marker also runs when nameplate rendering is off.
-- Return the name even for dimmed twins so the caller can reject ambiguity.
function P:ArrowTarget(p,d,name)
    if not p:IsVisible() or not name or d.label:GetText()~=name then return end
    if d.health:GetValue()<=0 or (d.mode and not d.target) then return false end
    local level=tonumber(d.levelLabel:GetText()) or -1
    local guid,invalid=buttonGuid(p,name,level)
    if invalid or (d.mode and d.guid~=guid) then return false end
    if guid then return UnitIsUnit(guid,"target"),true end
    return p:GetAlpha()==1 and U:Unique(name) and matches("target",name,level)
end
-- Mouse-up may precede the next scan. Validate this button only, including
-- changes of owner and a same-name GUID replacement since mouse-down.
function P:OwnsButton(d,c)
    local p=d.parent
    if self.plates[p]~=d or d.mode~="full" or self:Mode()~="full"
        or not DFUI.Plates.active or DFUI.Plates.active.config~=c then return false end
    local level=tonumber(d.levelLabel:GetText()) or -1
    if level~=d.level or d.health:GetValue()==0 then return false end
    local guid,invalid=buttonGuid(p,d.name,level)
    return not invalid and guid==d.guid and not (guid and UnitIsDead and UnitIsDead(guid))
end
local function bind(p,d,mode,name)
    local level=tonumber(d.levelLabel:GetText()) or -1
    local guid=buttonGuid(p,name,level)
    if not d.reset then d.reset=function(keepArt) if d.mode then reset(d,keepArt) end end end
    if mode~=d.mode or name~=d.name or guid~=d.guid or level~=d.level then
        d.reset(mode=="full")
        d.name,d.guid,d.level,d.mode,d.serial=name,guid,level,mode,d.serial+1
        d.scale,d.w,d.h=p:GetScale(),p:GetWidth(),p:GetHeight()
    end
    identify(p,d,name,guid,level)
    if mode=="full" then full(p,d,name,guid,level)
    else
        if d.dead then P:ClearDead(d) end
        basic(p,d,name,guid)
    end
end

function P:Refresh()
    local mode=self:Mode()
    if mode=="full" and not DFUI.Plates.active then mode="off" end
    self:Visibility()
    if mode~="full" then self:CleanReveals() end
    if mode=="external" or mode=="off" then
        if self.active then
            for _,d in pairs(self.plates) do if d.reset then d.reset() end end
            U.names,U.platesByName={},{}
            self.active=nil
        end
        return
    end
    self.active=mode
    local plates=self:Scan()
    if mode=="full" then self:CleanReveals(plates) end
    for name in pairs(U.names) do U.names[name],U.platesByName[name]=nil,nil end
    for p,d in pairs(plates) do
        local name=p:IsVisible() and d.label:GetText()
        d.currentName=name
        if name and name~="" then
            U.names[name]=(U.names[name] or 0)+1
            if U.names[name]==1 then
                U.platesByName[name]=d
            elseif U.names[name]==2 then
                U.platesByName[name]=nil
                C:Clear("n:"..name)
            end
        end
    end
    for p,d in pairs(plates) do
        if d.currentName and d.currentName~="" then
            bind(p,d,mode,d.currentName)
        else
            if d.reset then d.reset(mode=="full") end
            if mode=="full" and p:IsVisible() then self:BeginReveal(d) end
        end
    end
end

-- A new WorldFrame child has no hooks yet. A recycled one can receive
-- its name or regain native opacity after OnShow, without another event.
-- Keep normal combat work on its own schedule while the bindings are stable.
local function bindingChanged()
    if P.active~="full" then return false end
    if WorldFrame:GetNumChildren()~=P.count then return true end
    for p,d in pairs(P.plates) do
        if d.mode=="full" then
            if not p:IsVisible() or d.label:GetText()~=d.name
                or P:NativeExposed(d) then return true end
        elseif p:IsVisible() then
            local name=d.label:GetText()
            if name and name~="" then return true end
            if P:NativeExposed(d) then P:BeginReveal(d) end
        end
    end
    return false
end

DFUI:NewMod("Nameplates",26,function()
    N:Login(function()
        P:WatchVisibility()
        if P.driver then return end
        local driver=CreateFrame("Frame")
        P.driver=driver
        local nextTick=0
        for _,e in ipairs({"PLAYER_TARGET_CHANGED","UPDATE_MOUSEOVER_UNIT","PLAYER_ENTERING_WORLD",
            "PLAYER_COMBO_POINTS","UPDATE_SHAPESHIFT_FORMS","ADDON_LOADED"}) do driver:RegisterEvent(e) end
        -- Some 1.12 variants also report points through the unit event.
        pcall(driver.RegisterEvent,driver,"UNIT_COMBO_POINTS")
        driver:SetScript("OnEvent",function()
            nextTick=0
            if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_TARGET_CHANGED" then P.zoomedTarget=nil end
            if event=="PLAYER_ENTERING_WORLD" then
                P:CleanReveals()
                for _,d in pairs(P.plates) do if d.reset then d.reset() end end
            elseif event=="PLAYER_TARGET_CHANGED" then
                for p,d in pairs(P.plates) do
                    if d.target then
                        d.target,d.unit=false,nil
                        if d.arrowAnchor and d.arrowAnchor.Arrow then d.arrowAnchor.Arrow:Hide() end
                    end
                end
            end
        end)
        driver:SetScript("OnUpdate",function()
            if P.active=="full" and next(P.animations) then
                for d in pairs(P.animations) do P:Animate(d,arg1 or 0) end
            end
            local now=GetTime()
            if P.refreshPending or now>=nextTick or bindingChanged() then
                P.refreshPending=nil
                nextTick=now+.08
                P:Refresh()
            end
        end)
    end)
end)
