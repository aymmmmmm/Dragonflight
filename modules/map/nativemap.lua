local N=DFUI.Tweaks
local hook=DFUI.env.HookScript
local function clamp(n,a,b) return math.max(a,math.min(n,b)) end
function N:MapWindow()
    local map,button,db=WorldMapFrame,WorldMapButton,DFUI.tempDB.WorldMap
    local windowed,own=self:On(11),self:Own(11)
    -- ShowUIPanel 在 OnShow 之前就会关闭任务窗口，full 还会隐藏 UIParent。
    -- Turtle 切换大小时会重写 area 再调用 ToggleWorldMap，保留表和原开关。
    UIPanelWindows.WorldMapFrame=UIPanelWindows.WorldMapFrame or {}
    local function detach()
        UIPanelWindows.WorldMapFrame.area=nil
    end
    self:Before(_G,"ToggleWorldMap",detach)
    local found=false
    for _,key in ipairs(UISpecialFrames) do if key=="WorldMapFrame" then found=true end end
    if not found then table.insert(UISpecialFrames,"WorldMapFrame") end

    -- 任务窗口可能先于地图打开，也可能在地图打开后接到 NPC 对话。
    local strata=map:GetFrameStrata()
    local function updateStrata()
        if not map:IsShown() then return end
        local quest=(QuestLogFrame and QuestLogFrame:IsShown())
            or (QuestFrame and QuestFrame:IsShown()) or (GossipFrame and GossipFrame:IsShown())
        map:SetFrameStrata(quest and "LOW" or strata)
    end
    for _,panel in pairs({QuestLogFrame,QuestFrame,GossipFrame}) do
        hook(panel,"OnShow",updateStrata)
        hook(panel,"OnHide",updateStrata)
    end

    local function restore()
        detach()
        map:EnableKeyboard(false)
        updateStrata()
        if BlackoutWorld then BlackoutWorld:Hide() end
        if not own then return end
        if WorldMapFrameMaximizeButton and WorldMapFrameMaximizeButton:IsShown() then return end
        -- 固定模式也必须收回原生全屏鼠标热区，保留原生缩放。
        map:ClearAllPoints()
        map:SetWidth(button:GetWidth()+44)
        map:SetHeight(button:GetHeight()+76)
        if not windowed then
            map:SetPoint("CENTER",UIParent,"CENTER",0,0)
            return
        end
        map:SetMovable(true)
        map:SetScale(db.windowScale)
        map:SetAlpha(db.windowAlpha)
        local sw,sh=DFUI:GetScreenSizeFor(map)
        local x=math.max(0,(sw+map:GetWidth())/2-110)
        local y=sh/2
        map:SetPoint("CENTER",UIParent,"CENTER",clamp(db.windowX,-x,x),
            clamp(db.windowY,-y-map:GetHeight()/2+50,y-map:GetHeight()/2))
    end
    hook(map,"OnShow",restore)
    if windowed and self:Turtle() then self:After(_G,"WorldMapFrame_Maximize",restore) end
    restore()
    if windowed then return restore end
end

local function fraction(size)
    local full=16
    while full<size do full=full*2 end
    return size/full
end

local pool,markers={},{}
local hoverOwner,hoverLabel
local function leaveMarker()
    if hoverOwner and WorldMapTooltip and WorldMapTooltip:IsOwned(hoverOwner) then
        WorldMapTooltip:Hide()
    end
    hoverOwner,hoverLabel=nil,nil
end
-- Hit-test the existing textures without placing mouse-enabled frames over quest pins.
local function checkMarker(owner)
    local tip=WorldMapTooltip
    if not tip or not markers[1] then return end
    if tip:IsShown() and not tip:IsOwned(owner) then leaveMarker() return end
    local left,top=WorldMapDetailFrame:GetLeft(),WorldMapDetailFrame:GetTop()
    if not left or not top then leaveMarker() return end
    local x,y=GetCursorPosition()
    local scale=WorldMapDetailFrame:GetEffectiveScale()
    x,y=x/scale-left,top-y/scale
    for _,mark in ipairs(markers) do
        if math.abs(mark.x-x)<=8 and math.abs(mark.y-y)<=8 then
            if hoverLabel==mark.label and tip:IsShown() then return end
            hoverOwner,hoverLabel=owner,mark.label
            tip:SetOwner(owner,"ANCHOR_CURSOR")
            tip:ClearLines()
            tip:AddLine(GetLocale()=="zhCN" and "探索点" or "Exploration Point",.3,1,.8)
            tip:AddLine(mark.label,1,1,1)
            tip:Show()
            return
        end
    end
    leaveMarker()
end
local function clear()
    leaveMarker()
    while table.getn(markers)>0 do table.remove(markers) end
    for _,t in ipairs(pool) do t:Hide() end
end
local function reveal()
    clear()
    if not N:On(45) or not WorldMapDetailFrame or not WorldMapFrame:IsShown() then return end
    local zone=GetMapInfo()
    local zones=N:Turtle() and DFUI_Libs.mapTurtle or DFUI_Libs.mapVanilla
    if not zone or not zones[zone] then return end
    local known={}
    for i=1,GetNumMapOverlays() do
        local path=GetMapOverlayInfo(i)
        if path then known[string.lower(path)]=true end
    end
    local used=0
    local function tile(path,x,y,w,h,marker)
        used=used+1
        local t=pool[used]
        if not t then
            t=WorldMapDetailFrame:CreateTexture(nil,"ARTWORK")
            pool[used]=t
        end
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",WorldMapDetailFrame,"TOPLEFT",x,-y)
        t:SetWidth(w) t:SetHeight(h)
        t:SetTexture(path)
        t:SetTexCoord(0,fraction(w),0,fraction(h))
        t:SetDrawLayer(marker and "OVERLAY" or "ARTWORK")
        if marker then
            t.x,t.y,t.label=x+w/2,y+h/2,marker
            table.insert(markers,t)
        end
        t:SetAlpha(marker and 1 or .72)
        t:Show()
    end
    local prefix="Interface\\WorldMap\\"..zone.."\\"
    for _,row in ipairs(zones[zone]) do
        local asset,w,h,x,y=unpack(row)
        local path=prefix..asset
        if string.sub(asset,1,1)=="|" then path=string.sub(asset,2) end
        if not known[string.lower(path)] then
            if zone=="Tirisfal" and asset=="BRIGHTWATERLAKE" and x==587 then x=584 end
            if zone=="Silverpine" and asset=="BERENSPERIL" and y==417 then y=415 end
            local n=0
            for dy=0,h-1,256 do
                for dx=0,w-1,256 do
                    n=n+1
                    tile(path..n,x+dx,y+dy,math.min(256,w-dx),math.min(256,h-dy))
                end
            end
            if DFUI.tempDB.WorldMap.markers then
                tile("Interface\\WorldMap\\WorldMap-MagnifyingGlass",x+w/2-8,y+h/2-8,16,16,zone.." ("..asset..")")
            end
        end
    end
end

local icons={}
local function members(prefix)
    local party={}
    for i=1,GetNumPartyMembers() do
        local name=UnitName("party"..i)
        if name then party[name]=true end
    end
    for i=1,44 do
        local key=i>40 and "Party"..(i-40) or "Raid"..i
        local unit=string.lower(key)
        local frame=_G[prefix..key]
        local icon=_G[prefix..key.."Icon"]
        if frame and icon then
            local t=icons[icon]
            local color
            if N:On(29) and frame:IsVisible() and UnitExists(unit) then
                local _,class=UnitClass(unit)
                color=DFUI:GetClassColor(class)
            end
            if color then
                if not t then
                    t=frame:CreateTexture(nil,"OVERLAY")
                    icons[icon]=t
                    t:SetPoint("CENTER",frame,"CENTER",0,0)
                    t:SetWidth(24) t:SetHeight(24)
                end
                if not t.old then t.old=icon:GetAlpha() end
                icon:SetAlpha(0)
                local asset=(i>40 or party[UnitName(unit)]) and "circleparty" or "circleraid"
                t:SetTexture(DFUI:GetInfoOrCons("media").."map\\"..asset)
                t:SetVertexColor(color.r,color.g,color.b)
                t:Show()
            elseif t and t.old then
                icon:SetAlpha(t.old) t.old=nil t:Hide()
            end
        end
    end
end

function N:MapLayers(frame,window)
    local map,b,db=WorldMapFrame,WorldMapButton,DFUI.tempDB.WorldMap
    if window then
        local drag=CreateFrame("Frame",nil,frame)
        drag:SetPoint("TOPLEFT",frame,"TOPLEFT",15,0)
        drag:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-60,0)
        drag:SetHeight(22)
        drag:EnableMouse(true)
        drag:RegisterForDrag("LeftButton")
        local dragging=false
        drag:SetScript("OnDragStart",function() dragging=true map:StartMoving() end)
        local function stop()
            if not dragging then return end
            dragging=false
            map:StopMovingOrSizing()
            map:SetUserPlaced(false)  -- 由档案保存位置，避免引擎重放旧锚点
            local x,y=map:GetCenter()
            if x and y then
                local sw,sh=DFUI:GetScreenSizeFor(map)
                db.windowX=x-sw/2
                db.windowY=y-sh/2
                window()  -- 重锚回屏幕中心，保持下次打开和再次缩放的位置一致
            end
        end
        drag:SetScript("OnDragStop",stop)
        hook(map,"OnHide",stop)
    end
    map:EnableMouseWheel(1)
    hook(map,"OnMouseWheel",function()
        if window and IsShiftKeyDown() then
            db.windowAlpha=clamp(db.windowAlpha+arg1*.1,.25,1)
            map:SetAlpha(db.windowAlpha)
        elseif window or (not IsShiftKeyDown() and not IsControlKeyDown()) then
            local scale=clamp(map:GetScale()+arg1*.1,.5,1.6)
            if window then
                db.windowScale=scale
                window()
            else
                map:SetScale(scale)
            end
        end
    end)
    local f=CreateFrame("Frame",nil,b)
    f:SetAllPoints(b)
    f:SetFrameLevel(b:GetFrameLevel()+5)
    local cursor=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    local player=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    cursor:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",8,6)
    player:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-8,6)
    local function coords(x,y)
        if not x or not y or x<0 or x>1 or y<0 or y>1 or (x==0 and y==0) then return "--" end
        return string.format("%.1f, %.1f",x*100,y*100)
    end
    local nextTick=0
    f:SetScript("OnUpdate",function()
        if GetTime()<nextTick then return end
        nextTick=GetTime()+.1
        if N:On(10) and b:GetLeft() and b:GetWidth()>0 and b:GetHeight()>0 then
            local x,y=GetCursorPosition()
            local s=b:GetEffectiveScale()
            cursor:SetText("光标 "..coords((x/s-b:GetLeft())/b:GetWidth(),(b:GetTop()-y/s)/b:GetHeight()))
            player:SetText("玩家 "..coords(GetPlayerMapPosition("player")))
        else cursor:SetText("") player:SetText("") end
        checkMarker(f)
        members("WorldMap")
    end)
    local battle
    local function setupBattle()
        if battle or not BattlefieldMinimap then return end
        battle=CreateFrame("Frame",nil,BattlefieldMinimap)
        local tick=0
        battle:SetScript("OnUpdate",function()
            if GetTime()<tick then return end
            tick=GetTime()+.15
            members("BattlefieldMinimap")
        end)
    end
    setupBattle()
    f:RegisterEvent("ADDON_LOADED")
    f:RegisterEvent("WORLD_MAP_UPDATE")
    f:SetScript("OnEvent",function()
        if event=="ADDON_LOADED" then setupBattle() else reveal() end
    end)
    hook(map,"OnHide",clear)
    hook(map,"OnShow",reveal)
    if N:Own(45) then
        local cb=CreateFrame("CheckButton","DFUIRevealMap",map,"UICheckButtonTemplate")
        cb:SetWidth(20) cb:SetHeight(20)
        DFUI.tools.CheckboxArea(cb,0,48,1)
        DFUIRevealMapText:SetFont(DFUI.Typography.face,DFUI.Typography.body,"OUTLINE")
        cb:SetPoint("TOPRIGHT",b,"TOPRIGHT",-185,21)
        DFUIRevealMapText:SetText("未探索")
        cb:SetScript("OnClick",function() DFUI.gui.Settings:Shortcut("WorldMap","reveal",cb:GetChecked() and true or false) end)
        DFUI:NewCallbacks("WorldMap",{reveal=function(v) cb:SetChecked(v) reveal() end,markers=reveal})
    end
end
