-- Octo 1.12 has no player nameplate anchor. Keep this HUD independent of
-- world nameplates, camera movement and the player portrait module.
DFUI:NewDefaults("PersonalResource", {
    enabled = {true},
    combatOnly = {true, "checkbox", nil, nil, "个人战斗资源条", 1, "仅在战斗中显示"},
    combo = {false, "checkbox", nil, nil, "个人战斗资源条", 2, "内嵌连击点"},
})

-- Dragonflight 10.1 NamePlateDriverMixin: horizontal/vertical scales 1.
-- The player plate is 110*1.1 wide, inset 12 on each side. Both bars
-- inherit 4*1.2, snapped as in PixelUtil. The outside edge is >= 2 pixels.
local art=DFUI:GetInfoOrCons("tex").."unitframes\\personal\\"
local fill=art.."barfill.tga"
local function dimensions()
    local _,screenHeight=DFUI:GetScreenSizeFor(UIParent)
    local pixel=DFUI_Libs.libnameplate:PlatePixel(768/screenHeight)
    local function snap(n,min)
        return math.max(min or 1,math.floor(n/pixel+.5))*pixel
    end
    return 121-2*snap(12),snap(4.8),snap(1,2)
end

local function color(id)
    local c=DFUI.powerColors and DFUI.powerColors[id]
    -- Preserve explicitly configured colours. The personal mana bar uses
    -- its own blue in both Dragonflight and Camelot.
    local default=DFUI.defaults.Colors.colorMana[1]
    if c and (id~=0 or c[1]~=default[1] or c[2]~=default[2] or c[3]~=default[3]) then
        return c[1],c[2],c[3]
    end
    if id==0 then return .1,.25,1 end
    if id==2 then return 1,.5,.25 end
    return DFUI:GetEnv().GetPowerColor(id)
end

local function pointLayout(cat,i)
    local step=(20+(cat and 6 or 4))*.7
    return (i-3)*step,((cat and 7 or 10)+13/2)*.7,(cat and 2 or 4)*.7
end
local function pointPath(cat)
    return art..(cat and "druid-" or "rogue-")
end

-- Preview uses the same top-centre origin, shared seam and original art.
function DFUI.DrawPersonalResourceSample(draw,combo,settings)
    local w,h,e=dimensions()
    local _,class=UnitClass("player")
    local cat=class=="DRUID"
    -- The settings toggle demonstrates rogue points for non-combo classes.
    -- The layout editor only shows what the current class can actually use.
    combo=combo and (settings or class=="ROGUE" or cat)
    local r,g,b=color(combo and 3 or UnitPowerType and UnitPowerType("player") or 0)
    local x=-w/2
    draw(x-e,0,w+2*e,e,0,0,0)
    draw(x-e,e,e,2*h,0,0,0)
    draw(-x,e,e,2*h,0,0,0)
    draw(x-e,e+2*h,w+2*e,e,0,0,0)
    draw(x,e,w,2*h,.2,.2,.2,nil,.85)
    draw(x,e,w*.76,h,0,1,0,fill)
    draw(x,e+h,w*.53,h,r,g,b,fill)
    draw(x,e+h,w,e,0,0,0)
    if combo then
        local path=pointPath(cat)
        for i=1,5 do
            local cx,dy,shadow=pointLayout(cat,i)
            local cy=e+2*h+dy
            draw(cx-11.2,cy-11.2+shadow,22.4,22.4,1,1,1,path.."shadow.tga")
            draw(cx-11.2,cy-11.2,22.4,22.4,1,1,1,path..(i<=3 and "active.tga" or "empty.tga"))
            if i<=3 then draw(cx-5.6,cy-5.6,11.2,11.2,1,1,1,path.."point.tga") end
        end
    end
end

DFUI:NewMod("PersonalResource", 2, function()
    local U=DFUI_Libs.libunitscan
    local _,class=UnitClass("player")
    local cat=class=="DRUID"
    local usesPoints=cat or class=="ROGUE"
    local root=CreateFrame("Frame","DFUIPersonalResource",UIParent)
    -- Octo lacks the moving self-nameplate anchor. Leave the original
    -- standalone combo row at its own location. Saved anchors take priority.
    local separate=usesPoints and DFUI_ComboPoints
    root:SetPoint("TOP",UIParent,"CENTER",0,separate and -70 or -80)
    root:SetFrameStrata("LOW")
    root:EnableMouse(false)
    root:Hide()

    local function bar()
        local f=CreateFrame("StatusBar",nil,root)
        f:SetStatusBarTexture(fill)
        f:EnableMouse(false)
        local bg=f:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(f)
        bg:SetTexture(.2,.2,.2,.85)
        return f
    end
    local hp,power=bar(),bar()
    hp:SetStatusBarColor(0,1,0)
    hp:SetFrameLevel(power:GetFrameLevel()+1)
    -- NamePlateFullBorderTemplate above NamePlateSecondaryBarBorderTemplate.
    -- Health owns the common edge. No opaque backing under the empty area.
    local function edge(owner,p,q)
        local t=owner:CreateTexture(nil,"BACKGROUND")
        t:SetTexture(0,0,0,1)
        t:SetPoint(p,owner,q,0,0)
        return t
    end
    local top=edge(hp,"BOTTOM","TOP")
    local seam=edge(hp,"TOP","BOTTOM")
    local bottom=edge(power,"TOP","BOTTOM")
    local left=edge(hp,"TOPRIGHT","TOPLEFT")
    local right=edge(hp,"TOPLEFT","TOPRIGHT")
    local secondLeft=edge(power,"TOPRIGHT","TOPLEFT")
    local secondRight=edge(power,"TOPLEFT","TOPRIGHT")
    local function layout()
        local w,h,e=dimensions()
        root:SetWidth(w+2*e)
        root:SetHeight(2*(h+e)+(usesPoints and DFUI.tempDB.PersonalResource.combo and 23 or 0))
        hp:SetWidth(w) hp:SetHeight(h)
        hp:ClearAllPoints() hp:SetPoint("TOP",root,"TOP",0,-e)
        power:SetWidth(w) power:SetHeight(h)
        power:ClearAllPoints() power:SetPoint("TOP",hp,"BOTTOM",0,0)
        top:SetWidth(w+2*e) top:SetHeight(e)
        seam:SetWidth(w+2*e) seam:SetHeight(e)
        bottom:SetWidth(w+2*e) bottom:SetHeight(e)
        left:SetWidth(e) left:SetHeight(h)
        right:SetWidth(e) right:SetHeight(h)
        secondLeft:SetWidth(e) secondLeft:SetHeight(h)
        secondRight:SetWidth(e) secondRight:SetHeight(h)
    end
    local function update(f,value,maximum)
        if not value or not maximum or maximum<=0 then f:Hide() return end
        if maximum~=f.maximum then
            f:SetMinMaxValues(0,maximum)
            f.maximum=maximum
        end
        f:SetValue(math.min(maximum,math.max(0,value)))
        f:Show()
    end

    local points,standalone={},nil
    local path=pointPath(cat)
    local function point(i)
        local x,y,shadow=pointLayout(cat,i)
        local function sprite(layer,file,size,offset)
            local t=root:CreateTexture(nil,layer)
            t:SetPoint("CENTER",power,"BOTTOM",x,-y-offset)
            t:SetWidth(size) t:SetHeight(size)
            t:SetTexture(path..file..".tga")
            return t
        end
        return {shadow=sprite("BACKGROUND","shadow",22.4,shadow),
            socket=sprite("BORDER","empty",22.4,0),gem=sprite("ARTWORK","point",11.2,0)}
    end
    local inWorld,combat,kind
    local shownPoints=0
    local function drawPoints(count)
        if shownPoints==count then return end
        shownPoints=count
        -- Only restore a bar we hid ourselves. Its children keep receiving
        -- their original target events, including while the HUD is hidden.
        if count>0 and DFUI_ComboPoints and DFUI_ComboPoints:IsShown() then
            standalone=DFUI_ComboPoints
            standalone:Hide()
        elseif count==0 and standalone then
            standalone:Show()
            standalone=nil
        end
        for i=1,5 do
            local t=points[i] or point(i)
            points[i]=t
            if count==0 then t.shadow:Hide() t.socket:Hide() t.gem:Hide()
            else
                t.shadow:Show() t.socket:Show()
                if i<=count then t.socket:SetTexture(path.."active.tga") t.gem:Show()
                else t.socket:SetTexture(path.."empty.tga") t.gem:Hide() end
            end
        end
    end
    local function refreshPoints()
        local n=0
        if DFUI.tempDB.PersonalResource.combo and usesPoints and (not cat or UnitPowerType("player")==3)
            and UnitExists("target") and not UnitIsDeadOrGhost("target") then
            n=GetComboPoints("target") or 0
        end
        drawPoints(n)
    end
    -- A reload can briefly report a zero maximum without a subsequent
    -- UNIT_MAX* event. Only poll missing data, never delay a normal event.
    local retry=CreateFrame("Frame",nil,UIParent)
    retry:Hide()
    local function hide()
        retry:Hide()
        if root:IsShown() then root:Hide() drawPoints(0) end
    end
    local function refresh()
        if not inWorld or (not combat and DFUI.tempDB.PersonalResource.combatOnly)
            or U.PendingDeath(root,"player") or UnitIsDeadOrGhost("player") then
            hide() return
        end
        local health,maximum=UnitHealth("player"),UnitHealthMax("player")
        local mana,capacity=UnitMana("player"),UnitManaMax("player")
        local id=UnitPowerType("player")
        if not health or (maximum or 0)<=0 or not mana or (capacity or 0)<=0 or id==nil then
            if not retry:IsShown() then
                retry.elapsed,retry.nextAt=0,.5
                retry:Show()
            end
        else retry:Hide() end
        if (health or 0)<=0 or (maximum or 0)<=0 then
            root:Hide() drawPoints(0) return
        end
        update(hp,health,maximum)
        if id~=kind and id~=nil then
            kind=id
            power:SetStatusBarColor(color(id))
        end
        if id==nil then power:Hide()
        else update(power,mana,capacity) end
        refreshPoints()
        root:Show()
    end
    retry:SetScript("OnUpdate",function()
        retry.elapsed=retry.elapsed+arg1
        if retry.elapsed<retry.nextAt then return end
        retry.nextAt=retry.elapsed+.5
        refresh()
        if retry.elapsed>=8 then retry:Hide() end
    end)
    for _,e in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_REGEN_ENABLED",
        "PLAYER_REGEN_DISABLED","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST",
        "UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_FLAGS","UNIT_DISPLAYPOWER","UNIT_MANA","UNIT_MAXMANA",
        "UNIT_RAGE","UNIT_MAXRAGE","UNIT_ENERGY","UNIT_MAXENERGY","UNIT_FOCUS","UNIT_MAXFOCUS",
        "PLAYER_COMBO_POINTS","PLAYER_TARGET_CHANGED","DISPLAY_SIZE_CHANGED"}) do root:RegisterEvent(e) end
    root:SetScript("OnEvent",function()
        if event=="PLAYER_LEAVING_WORLD" then inWorld=nil hide() return end
        if event=="DISPLAY_SIZE_CHANGED" then layout() return end
        if event=="PLAYER_ENTERING_WORLD" then
            layout()
            inWorld=true
            combat=UnitAffectingCombat("player")
        elseif event=="PLAYER_REGEN_DISABLED" then combat=true
        elseif event=="PLAYER_REGEN_ENABLED" then combat=false
        elseif event=="PLAYER_COMBO_POINTS" or event=="PLAYER_TARGET_CHANGED" then
            if root:IsShown() and DFUI.tempDB.PersonalResource.combo then refreshPoints() end
            return
        elseif arg1 and arg1~="player" and string.sub(event,1,5)=="UNIT_" and not UnitIsUnit(arg1,"player") then
            if arg1=="target" and (event=="UNIT_HEALTH" or event=="UNIT_FLAGS")
                and root:IsShown() and DFUI.tempDB.PersonalResource.combo then refreshPoints() end
            return
        end
        U.PlayerLife(root,event)
        refresh()
    end)
    DFUI:NewCallbacks("PersonalResource",{combatOnly=refresh,combo=function() layout() refresh() end})
    local key="Colors_colorRefresh_changed"
    DFUI.callbacks[key]=DFUI.callbacks[key] or {}
    table.insert(DFUI.callbacks[key],function() kind=nil refresh() end)
end)
