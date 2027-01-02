local P=DFUI.MapQuestCompat
local N=DFUI.Tweaks
local hook=DFUI.env.HookScript
local function clamp(n,a,b) return math.max(a,math.min(n,b)) end
-- 10.1 WorldMap 的标题区高 67，导航槽距顶部 25、距地图 9。坐标相对地图上沿。
N.mapInsets={side=22,top=67,bottom=30,navY=25.5}
-- 展开地图的拖放、限位和恢复必须使用同一坐标系。1.12 的 UIParent
-- 即使已经定位也可能返回未缩放的宽高，直接取半会把屏幕中心算偏。
local function mapScreen(map,compact)
    if not compact then return DFUI:GetScreenSizeFor(map) end
    -- 原生缩小态单独适配当前窗口，不参与展开地图的位置存取。
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if UIParent:GetLeft() and w and h and w>0 and h>0 then
        local ratio=DFUI:UIParentToFrameScale(map)
        return w*ratio,h*ratio
    end
    return DFUI:GetScreenSizeFor(map)
end
local function compactMap()
    return WorldMapFrameMaximizeButton and WorldMapFrameMaximizeButton:IsShown()
end

-- 原生 WORLDMAP_WINDOWED 按角色保存大小模式。只为保持出厂窗口布局的
-- 远征角色初始化一次，此后包括手动选回的 0 都以客户端为准。
local function compactPreferences(map,db)
    if not WorldMapFrameMaximizeButton or not WorldMapFrameMinimizeButton
        or type(WorldMapFrame_Minimize)~="function" or type(WorldMapFrame_Maximize)~="function"
        or not DFUI_CUR_PROFILE or WORLDMAP_WINDOWED==nil then return end
    local saved=DFUI_CUR_PROFILE.__mapCompact
    if type(saved)=="table" then return saved end
    local slot=DFUI_CUR_PROFILE.__expeditionWindows
    local preset=DFUI.expedition and DFUI.expedition.profile.WorldMap
    if type(slot)=="table" and slot.active and preset and WORLDMAP_WINDOWED==0
        and not compactMap() and not map:IsShown() and not (map.IsUserPlaced and map:IsUserPlaced())
        and db.windowed==preset.windowed and db.questSidebar==preset.questSidebar
        and db.windowX==preset.windowX and db.windowY==preset.windowY
        and db.windowScale==preset.windowScale and db.windowAlpha==preset.windowAlpha then
        -- 与 patch-9 VARIABLES_LOADED 同一路径，避免原生按钮开关两次地图。
        WORLDMAP_WINDOWED=1
        WorldMapFrame_Minimize()
        if not compactMap() then WORLDMAP_WINDOWED=0 end
    end
    saved={}
    DFUI_CUR_PROFILE.__mapCompact=saved
    return saved
end

-- 进入世界时原生光标更新可能早于登录后的地图皮肤初始化。
local function guardMapCenter(button)
    local update=_G.WorldMapButton_OnUpdate
    if update and button and not button.dfCenterGuard then
        button.dfCenterGuard=true
        _G.WorldMapButton_OnUpdate=function(elapsed)
            if this==button then
                local x,y=button:GetCenter()
                if not x or not y then return end
            end
            return update(elapsed)
        end
    end
end
guardMapCenter(WorldMapButton)

function N:MapWindow()
    local map,button,db=WorldMapFrame,WorldMapButton,DFUI.tempDB.WorldMap
    local windowed,own=self:On(11),self:Own(11)
    guardMapCenter(button)
    -- ShowUIPanel 在 OnShow 之前就会关闭任务窗口，full 还会隐藏 UIParent。
    -- Turtle 切换大小时会重写 area 再调用 ToggleWorldMap，保留表和原开关。
    UIPanelWindows.WorldMapFrame=UIPanelWindows.WorldMapFrame or {}
    local small=own and compactPreferences(map,db)
    local function detach()
        UIPanelWindows.WorldMapFrame.area=nil
    end
    self:Before(_G,"ToggleWorldMap",detach)
    local found=false
    for _,key in ipairs(UISpecialFrames) do if key=="WorldMapFrame" then found=true end end
    if not found then table.insert(UISpecialFrames,"WorldMapFrame") end

    -- 任务窗口可能先于地图打开，也可能在地图打开后接到 NPC 对话。
    -- 仅提升任务窗口，避免动作条、小地图穿透大地图。
    local raised={}
    local function updateStrata(closing)
        for _,panel in pairs({QuestLogFrame,QuestFrame,GossipFrame}) do
            if not closing and map:IsShown() and panel:IsShown() then
                if not raised[panel] and panel:GetFrameStrata()~="TOOLTIP" then
                    raised[panel]=panel:GetFrameStrata()
                    panel:SetFrameStrata("FULLSCREEN_DIALOG")
                end
            elseif raised[panel] then
                if panel:GetFrameStrata()=="FULLSCREEN_DIALOG" then panel:SetFrameStrata(raised[panel]) end
                raised[panel]=nil
            end
        end
    end
    for _,panel in pairs({QuestLogFrame,QuestFrame,GossipFrame}) do
        hook(panel,"OnShow",function() updateStrata() end)
        hook(panel,"OnHide",function() updateStrata() end)
    end
    hook(map,"OnHide",function() updateStrata(true) end)

    -- 展开和收起都要把标题栏留在视口内。临时适配不能覆盖用户滚轮设置。
    local compactScale,fixedScale,lastFit
    if small then
        fixedScale=map:GetScale()
        if self:CheckValue("WorldMap","windowScale",small.scale) then
            compactScale=small.scale
        elseif compactMap() then
            compactScale=map:GetScale()
        end
        local function position()
            if self:CheckValue("WorldMap","windowX",small.x) and self:CheckValue("WorldMap","windowY",small.y) then
                map:ClearAllPoints()
                map:SetPoint("CENTER",UIParent,"CENTER",small.x,small.y)
            end
        end
        function map.dfSaveCompactPosition(x,y)
            if not compactMap() or not x or not y then return end
            -- 存位置与大图共用终态屏幕坐标，不能把 UIParent 未缩放的宽高直接取半。
            local sw,sh=mapScreen(map)
            small.x,small.y=x-sw/2,y-sh/2
            map:SetUserPlaced(false)
            position()
        end
        local dragStop
        local function afterMinimize()
            if not compactMap() then return end
            -- 原生缩小时会重设拖动脚本，并在 OnShow 之后重新居中。
            local previous=map:GetScript("OnDragStop")
            if previous and previous~=dragStop then
                dragStop=function()
                    local x,y=map:GetCenter()
                    previous()
                    map.dfSaveCompactPosition(x,y)
                end
                map:SetScript("OnDragStop",dragStop)
            end
            position()
        end
        afterMinimize()
        self:After(_G,"WorldMapFrame_Minimize",afterMinimize)
    end
    function map.dfLimitJournal(requested)
        if not own then return end
        local compact=compactMap()
        local managed=map.dfSidebarWidth~=nil
        map:SetClampedToScreen(compact or (managed and not windowed))
        if not managed then return end
        local current=map:GetScale()
        local desired
        if compact then
            if small then
                if requested then small.scale=requested end
                compactScale=requested or compactScale or 1
            else
                compactScale=requested or (current==lastFit and compactScale) or current
            end
            desired=compactScale
        elseif windowed then
            desired=db.windowScale
        else
            fixedScale=requested or fixedScale or current
            desired=fixedScale
        end
        local sw,sh=mapScreen(map,compact)
        local fit=math.min(desired,current*sw/(map:GetWidth()+8),current*sh/(map:GetHeight()+8))
        if math.abs(current-fit)>.0001 then map:SetScale(fit) end
        lastFit=compact and map:GetScale() or nil
    end

    -- 切换大小会重挂父框。保持原生 FULLSCREEN 层，保留地图内部的相对层级。
    local belowMap={BACKGROUND=true,LOW=true,MEDIUM=true,HIGH=true,DIALOG=true}
    local function restore()
        detach()
        map:EnableKeyboard(false)
        if own then
            if belowMap[map:GetFrameStrata()] then map:SetFrameStrata("FULLSCREEN") end
            -- 侧栏标题底图在外框上，列表和关闭按钮在更高的子框上。
            local bg=DFUI_WorldMapBg
            if bg and map:GetFrameStrata()=="FULLSCREEN" and belowMap[bg:GetFrameStrata()] then
                bg:SetFrameStrata("FULLSCREEN")
            end
        end
        updateStrata()
        if BlackoutWorld then BlackoutWorld:Hide() end
        if not own then return end
        if compactMap() then return end
        -- 固定模式也必须收回原生全屏鼠标热区，保留原生缩放。
        map:ClearAllPoints()
        local extra=map.dfSidebarWidth or 0
        map:SetWidth(button:GetWidth()+2*N.mapInsets.side+extra)
        map:SetHeight(button:GetHeight()+N.mapInsets.top+N.mapInsets.bottom)
        if windowed and map.dfSidebarWidth==nil then map:SetScale(db.windowScale) end
        map.dfLimitJournal()
        if not windowed then
            map:SetPoint("CENTER",UIParent,"CENTER",0,0)
            return
        end
        map:SetMovable(true)
        map:SetAlpha(db.windowAlpha)
        local sw,sh=mapScreen(map)
        -- 允许两侧和底部离屏，保留标题中心及可重新拖回的区域。
        local x=math.max(0,sw/2-110)
        local top=(sh-map:GetHeight())/2
        local bottom=50-(sh+map:GetHeight())/2
        map:SetPoint("CENTER",UIParent,"CENTER",clamp(db.windowX,-x,x),
            clamp(db.windowY,bottom,top))
    end
    map.dfFitJournal=restore
    hook(map,"OnShow",restore)
    if windowed and self:Turtle() then self:After(_G,"WorldMapFrame_Maximize",restore) end
    restore()
    if windowed then return restore end
end

local function fraction(size,full)
    while full<size do full=full*2 end
    return size/full
end

local pool,markers={},{}
local drawn,paths=nil,{}
local hoverOwner,hoverMarker
local function highlightMarker(mark,lit)
    -- 沿原探索图块的透明边缘着色，不在任务点上方增设鼠标热区。
    for i=mark.firstTile,mark.lastTile do
        local t=pool[i]
        t:SetVertexColor(lit and .55 or 1,lit and .82 or 1,1)
        t:SetAlpha(lit and 1 or .72)
    end
end
local function leaveMarker()
    if hoverOwner and WorldMapTooltip and WorldMapTooltip:IsOwned(hoverOwner) then
        WorldMapTooltip:Hide()
    end
    if hoverMarker then highlightMarker(hoverMarker,false) end
    hoverOwner,hoverMarker=nil,nil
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
            if hoverMarker==mark and tip:IsShown() then return end
            if hoverMarker then highlightMarker(hoverMarker,false) end
            hoverOwner,hoverMarker=owner,mark
            highlightMarker(mark,true)
            tip:SetOwner(owner,"ANCHOR_CURSOR")
            tip:ClearLines()
            tip:AddLine(DFUI.L("探索点"),.3,1,.8)
            tip:AddLine(mark.label,1,1,1)
            tip:Show()
            return
        end
    end
    leaveMarker()
end
local function clear()
    if not drawn then return end
    drawn=nil
    leaveMarker()
    while table.getn(markers)>0 do table.remove(markers) end
    for _,t in ipairs(pool) do t:Hide() end
end
local function overlayKey(path)
    local key=string.gsub(string.lower(path),"/","\\")
    return (string.gsub(key,"%.blp$",""))
end

local function overlayPath(prefix,asset)
    if string.sub(asset,1,1)=="|" then return string.sub(asset,2) end
    return prefix..asset
end

-- 同一路径在两版客户端中可能使用不同裁切和偏移。优先匹配客户端
-- 已探索图块的实际几何；完全未探索时再用客户端特征，不依赖功能开关。
local function indexOverlays(prefix,rows)
    local index={}
    for _,row in ipairs(rows) do index[overlayKey(overlayPath(prefix,row[1]))]=row end
    return index
end
local function matchesOverlay(row,w,h,x,y)
    return row and row[2]==w and row[3]==h and row[4]==x and row[5]==y or false
end
local indexedZone,vanillaIndex,turtleIndex

-- ShaguTweaks-extras 的开关只维护模块内的局部状态，不能通过写 DFUI 的配置替代。
function N:MapRevealControl()
    local cb=_G.shagutweaks_mapreveal_onmap
    if cb and cb.GetChecked and cb.Click and cb:GetScript("OnClick") then return cb end
end

function N:ToggleMapReveal()
    local cb=self:MapRevealControl()
    if cb then cb:Click()
    else DFUI.gui.Settings:Shortcut("WorldMap","reveal",not DFUI.tempDB.WorldMap.reveal) end
end

local function reveal(explore)
    if not WorldMapFrame:IsShown() then
        explore:Hide()
        return clear()
    end
    -- extras 已加载不代表探索模块已启用。只在实际的开关就绪时让出绘制。
    local cb=N:MapRevealControl()
    if cb then
        clear()
        explore:Update(nil,nil,cb:GetChecked(),cb)
        return
    end
    local zone=GetMapInfo()
    local vanilla=DFUI_Libs.mapVanilla and DFUI_Libs.mapVanilla[zone]
    local turtle=DFUI_Libs.mapTurtle and DFUI_Libs.mapTurtle[zone]
    if not WorldMapDetailFrame or not (vanilla or turtle) then
        explore:Update()
        return clear()
    end
    local prefix="Interface\\WorldMap\\"..zone.."\\"
    local rows
    if not vanilla or not turtle then rows=vanilla or turtle end
    -- 同区探索也会改变图块。逐项比对路径，不能只看区域或数量。
    local enabled=DFUI.tempDB.WorldMap.enabled~=false and DFUI.tempDB.WorldMap.reveal and true or false
    local count,showMarkers=GetNumMapOverlays(),enabled and DFUI.tempDB.WorldMap.markers
    local same=drawn and drawn.count==count
        and drawn.markers==showMarkers and drawn.enabled==enabled
    for i=1,count do
        local path,w,h,x,y=GetMapOverlayInfo(i)
        if paths[i]~=path then same=false end
        paths[i]=path
        if not rows and path and w and h and x and y then
            if indexedZone~=zone then
                indexedZone=zone
                vanillaIndex=indexOverlays(prefix,vanilla)
                turtleIndex=indexOverlays(prefix,turtle)
            end
            local key=overlayKey(path)
            local old=matchesOverlay(vanillaIndex[key],w,h,x,y)
            local modern=matchesOverlay(turtleIndex[key],w,h,x,y)
            if old~=modern then rows=modern and turtle or vanilla end
        end
    end
    if not rows then
        local modern=N:TurtleClient() or (WORLDMAP_WINDOWED_SCALE and WorldMapFrame_Minimize)
        rows=modern and turtle or vanilla
    end
    if same and drawn.rows==rows then return end
    clear()
    drawn={rows=rows,count=count,markers=showMarkers,enabled=enabled}
    local known={}
    for i=1,count do
        if paths[i] then known[overlayKey(paths[i])]=true end
    end
    local used,found=0,0
    -- patch-9 的边缘 BLP 最小为 8 像素，普通客户端为 16。
    local modern=rows==turtle
    local minimum=modern and 8 or 16
    local function tile(path,x,y,w,h,marker,firstTile)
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
        t:SetTexCoord(0,fraction(w,minimum),0,fraction(h,minimum))
        t:SetDrawLayer(marker and "OVERLAY" or "ARTWORK")
        t.label=marker
        if marker then
            t.x,t.y=x+w/2,y+h/2
            t.firstTile,t.lastTile=firstTile,used-1
            table.insert(markers,t)
        end
        t:SetAlpha(marker and 1 or .72)
        t:Show()
    end
    for _,row in ipairs(rows) do
        local asset,w,h,x,y=unpack(row)
        local path=overlayPath(prefix,asset)
        if known[overlayKey(path)] then
            found=found+1
        elseif enabled then
            if not modern then
                if zone=="Tirisfal" and asset=="BRIGHTWATERLAKE" and x==587 then x=584 end
                if zone=="Silverpine" and asset=="BERENSPERIL" and y==417 then y=415 end
            end
            local n,firstTile=0,used+1
            for dy=0,h-1,256 do
                for dx=0,w-1,256 do
                    n=n+1
                    tile(path..n,x+dx,y+dy,math.min(256,w-dx),math.min(256,h-dy))
                end
                -- patch-9 在整倍宽度后仍写入一列空白图块，换行需跳过。
                if modern and math.mod(w,256)==0 then n=n+1 end
            end
            if showMarkers then
                tile("Interface\\WorldMap\\WorldMap-MagnifyingGlass",x+w/2-8,y+h/2-8,16,16,zone.." ("..asset..")",firstTile)
            end
        end
    end
    explore:Update(found,table.getn(rows),enabled)
end

local icons={WorldMap={},BattlefieldMinimap={}}
local function restoreIcon(icon,t)
    if t and t.old then
        icon:SetAlpha(t.old)
        t.old,t.member,t.class=nil,nil,nil
        t:Hide()
    end
end
-- BattlefieldMinimap fills visible slots in order but leaves .unit at its XML
-- value. Rebuild the same compact list, skipping self and off-map members.
local battlefieldUnits={}
local function battlefieldRoster()
    local count=0
    for i=1,GetNumRaidMembers() do
        local unit="raid"..i
        local x,y=GetPlayerMapPosition(unit)
        if x and y and (x~=0 or y~=0) and not UnitIsUnit(unit,"player") then
            count=count+1
            battlefieldUnits[count]=unit
        end
    end
    return count
end

local function members(prefix)
    local cache=icons[prefix]
    if not N:On(29) then
        if cache.active then
            cache.active=nil
            for icon,t in pairs(cache) do restoreIcon(icon,t) end
        end
        return
    end
    cache.active=true
    local party={}
    for i=1,GetNumPartyMembers() do
        local name=UnitName("party"..i)
        if name then party[name]=true end
    end
    local battleCount=prefix=="BattlefieldMinimap" and battlefieldRoster()
    for i=1,44 do
        local key=i>40 and "Party"..(i-40) or "Raid"..i
        local frame=_G[prefix..key]
        local icon=_G[prefix..key.."Icon"]
        if frame and icon then
            local t=cache[icon]
            local color,unit,member,class
            -- Named battlefield positions may still have the previous member's unit.
            if frame:IsVisible() and not frame.name then
                if i>40 then unit=string.lower(key)
                elseif battleCount then
                    if i<=battleCount then unit=battlefieldUnits[i] end
                else unit=frame.unit end
            end
            if unit and UnitExists(unit) then
                -- 原生地图会复用同一槽位，队伍编号也会换人。按当前角色缓存职业。
                member=UnitName(unit)
                if t and member and member~=UNKNOWNOBJECT and t.member==member then
                    class=t.class
                else
                    local _,token=UnitClass(unit)
                    class=token
                end
                color=DFUI:GetClassColor(class)
            end
            if color then
                if not t then
                    t=frame:CreateTexture(nil,"OVERLAY")
                    cache[icon]=t
                    t:SetPoint("CENTER",frame,"CENTER",0,0)
                    t:SetWidth(24) t:SetHeight(24)
                end
                t.member,t.class=member,class
                if not t.old then
                    t.old=icon:GetAlpha()
                    icon:SetAlpha(0)
                    t:Show()
                end
                local asset=(i>40 or party[member]) and "circleparty" or "circleraid"
                if t.asset~=asset then
                    t:SetTexture(DFUI:GetInfoOrCons("media").."map\\"..asset)
                    t.asset=asset
                end
                if t.r~=color.r or t.g~=color.g or t.b~=color.b then
                    t:SetVertexColor(color.r,color.g,color.b)
                    t.r,t.g,t.b=color.r,color.g,color.b
                end
            else
                restoreIcon(icon,t)
            end
        end
    end
end

-- 底栏属于金属外框，不占用原生地图或任务点的鼠标范围。
function N:MapFooter(frame)
    if frame.mapFooter then return frame.mapFooter end
    local bar=CreateFrame("Frame",nil,frame)
    frame.mapFooter=bar
    bar:EnableMouse(false)
    bar:SetFrameLevel(frame:GetFrameLevel()+4)
    bar:SetPoint("TOPLEFT",WorldMapButton,"BOTTOMLEFT",0,-4)
    bar:SetPoint("TOPRIGHT",WorldMapButton,"BOTTOMRIGHT",0,-4)
    bar:SetHeight(19)
    local bg=bar:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(bar)
    bg:SetTexture(.039,.027,.016,.65)
    local line=bar:CreateTexture(nil,"BORDER")
    line:SetPoint("TOPLEFT",bar,"TOPLEFT",0,0)
    line:SetPoint("TOPRIGHT",bar,"TOPRIGHT",0,0)
    line:SetHeight(1)
    line:SetTexture(.663,.51,.29,.5)
    local function label(side,dx)
        local fs=bar:CreateFontString(nil,"OVERLAY")
        fs:SetPoint(side,bar,side,dx,-.5)
        DFUI.Typography.Apply(fs,"note")
        return fs
    end
    bar.cursor,bar.player=label("LEFT",10),label("RIGHT",-10)
    bar.status=label("CENTER",0)
    bar.task=label("CENTER",0)
    bar.task:Hide()
    local goal=label("CENTER",0)
    goal:SetTextColor(1,.82,0)
    goal:Hide()
    -- 左右坐标各保留 136，未探索按钮另占 96 和 8 间隔。
    -- 摘要、临时高亮标题和标点提示共用剩余区域，避免小窗挤压坐标。
    function bar:LayoutCenter(width)
        local extra=self.explore and 104 or 0
        self.centerWidth=math.max(1,width-272-extra)
        self.status:SetPoint("CENTER",self,"CENTER",extra/2,-.5)
        self.task:SetPoint("CENTER",self,"CENTER",extra/2,-.5)
        goal:SetPoint("CENTER",self,"CENTER",extra/2,-.5)
        if self.goalText then self:UpdateCenter() end
        if self.summary then self.summary:SetPoint("CENTER",self,"CENTER",extra/2,0) end
    end
    function bar:UpdateCenter()
        -- 放置期间让出底栏。摘要已包含任务名和难度色，无需重复显示高亮标题。
        local summary=self.summary
        if self.goalText and not self.placing then
            self.task:Hide()
            self.status:Hide()
            if summary then summary:Hide() end
            goal:SetText(DFUI.TruncateToWidth(self.goalText,self.centerWidth or 380,goal))
            goal:Show()
            return
        end
        goal:Hide()
        if summary and summary.name and not self.placing and (not self.focused or self.focusID==summary.id) then
            self.task:Hide()
            self.status:Hide()
            summary:Show()
            return
        end
        if summary then summary:Hide() end
        if self.focused and not self.placing then
            self.status:Hide()
            self.task:Show()
        else
            self.task:Hide()
            self.status:Show()
        end
    end
    return bar
end

-- 使用客户端已探索图块与本区数据的交集，预览贴图不会计入角色进度。
local function explorationButton(bar)
    local b=CreateFrame("Button","DFUI_MapUnexplored",bar)
    b:SetWidth(96) b:SetHeight(19)
    b:SetPoint("LEFT",bar,"LEFT",136,0)
    local bg=b:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(b)
    local icon=b:CreateTexture(nil,"ARTWORK")
    icon:SetTexture("Interface\\WorldMap\\WorldMap-MagnifyingGlass")
    icon:SetWidth(14) icon:SetHeight(14)
    icon:SetPoint("LEFT",b,"LEFT",5,0)
    local text=b:CreateFontString(nil,"OVERLAY")
    b.label=text
    local function position(pressed)
        text:SetPoint("LEFT",b,"LEFT",pressed and 24 or 23,pressed and -1.5 or -.5)
    end
    position(false)
    local function paint()
        local T=DFUI.Typography
        T.Apply(text,"button",not b.available and "disabled" or b.over and "hover" or nil,nil,T.dense)
        -- 绿色表示正在显示未探索地形
        if b.available and b.revealing and not b.over then text:SetTextColor(unpack(T.green)) end
        if b.revealing then bg:SetTexture(.08,.38,.32,b.over and .8 or .46)
        else bg:SetTexture(.5,.35,.12,b.over and .5 or .2) end
    end
    local function tip()
        if not b.total then
            local msg
            if b.external then msg=DFUI.L("ShaguTweaks-extras · 点击切换未探索地形")
            else msg="当前地图没有探索数据，请切换到区域地图。" end
            DFUI.tools.ShowPanelTip(b,"ANCHOR_TOP",DFUI.L("未探索区域"),msg)
            return
        end
        DFUI.tools.ShowPanelTip(b,"ANCHOR_TOP",DFUI.L("区域探索"),
            DFUI.L("已探索").." "..b.found.."/"..b.total.." · "..DFUI.L("剩余").." "..(b.total-b.found),
            b.revealing and DFUI.L("点击隐藏未探索区域") or DFUI.L("点击显示未探索区域"),
            DFUI.L("仅预览地形，不改变角色的探索进度。"))
    end
    -- 只移动原版默认锚点上的复选框，保留其点击脚本和自定义布局。
    local docked,caption,level
    local function at(frame,relative,point,x,y)
        if not frame.GetNumPoints or frame:GetNumPoints()~=1 then return false end
        local dx,dy=DFUI:RelativeOffset(frame,relative,point)
        return dx and math.abs(dx-x)<.01 and math.abs(dy-y)<.01
    end
    local function undock()
        if not docked then return end
        if at(docked,b,"LEFT",1,0) then
            docked:ClearAllPoints()
            docked:SetPoint("TOPLEFT",WorldMapButton,"TOPLEFT",1,19)
            docked:SetFrameLevel(level)
        end
        if docked.text and (docked.text:GetText() or "")=="" then docked.text:SetText(caption or "") end
        docked=nil
        icon:Show()
    end
    function b:Update(found,total,enabled,cb)
        if docked and docked~=cb then undock() end
        if cb and not docked and cb.text and at(cb,WorldMapButton,"TOPLEFT",1,19) then
            docked,caption,level=cb,cb.text:GetText(),cb:GetFrameLevel()
            cb:ClearAllPoints()
            cb:SetPoint("LEFT",b,"LEFT",1,0)
            cb:SetFrameLevel(b:GetFrameLevel()+1)
            cb.text:SetText("")
            icon:Hide()
        end
        self.found,self.total,self.revealing,self.external=found,total,enabled,cb
        self.available=total or cb
        paint() -- 首次刷新时先由 T.Apply 为无模板的文字设置字体。
        text:SetText(total and (DFUI.L("未探索 ")..(total-found)) or DFUI.L("未探索"))
        if bar.syncReveal then bar.syncReveal() end
        self:Show()
        if self.over then tip() end
    end
    b:SetScript("OnEnter",function() b.over=true paint() tip() end)
    local function leave()
        b.over=nil
        position(false)
        paint()
        DFUI.tools.LeavePanelTip()
    end
    b:SetScript("OnLeave",leave)
    b:SetScript("OnHide",function() undock() leave() end)
    b:SetScript("OnMouseDown",function()
        if b.available then position(true) end
    end)
    b:SetScript("OnMouseUp",function() position(false) end)
    b:SetScript("OnClick",function()
        if not b.available then return end
        N:ToggleMapReveal()
        if b.external then reveal(b) end
    end)
    b:Hide()
    return b
end

-- 两个框体不一定继承同一个缩放。首次布局尚无坐标时等下次采样。
local function overlaps(a,b)
    local l,r,t,d=a:GetLeft(),a:GetRight(),a:GetTop(),a:GetBottom()
    local x,y,u,v=b:GetLeft(),b:GetRight(),b:GetTop(),b:GetBottom()
    if not (l and r and t and d and x and y and u and v) then return end
    local s=a:GetEffectiveScale()/b:GetEffectiveScale()
    return l*s<y and r*s>x and d*s<u and t*s>v
end

-- 1.12 anchors both the HUD and third party pins to WorldMapButton.
-- Render a read-only detail view without moving or reparenting that button.
local function terrainView(b)
    local view,tiles,source,drag
    local zoom,dx,dy=1,0,0
    local function reset()
        zoom,dx,dy,drag=1,0,0,nil
        if view then
            view:Hide()
            view:SetScript("OnUpdate",nil)
            for _,t in ipairs(tiles) do t:Hide() t:SetTexture(nil) end
        end
        source=nil
    end
    local function position()
        local x,y=GetCursorPosition()
        local s=b:GetEffectiveScale()
        return x/s-b:GetLeft(),b:GetTop()-y/s
    end
    local function draw()
        local w,h=b:GetWidth(),b:GetHeight()
        dx,dy=clamp(dx,0,w*(zoom-1)),clamp(dy,0,h*(zoom-1))
        for i,a in ipairs(source) do
            local x,y=a.x*zoom-dx,a.y*zoom-dy
            local tw,th=a.w*zoom,a.h*zoom
            local l,r,t,d=math.max(0,x),math.min(w,x+tw),math.max(0,y),math.min(h,y+th)
            local tile=tiles[i]
            if r>l and d>t then
                tile:ClearAllPoints()
                tile:SetPoint("TOPLEFT",view,"TOPLEFT",l,-t)
                tile:SetWidth(r-l) tile:SetHeight(d-t)
                tile:SetTexCoord(a.u+(l-x)*a.du/tw,a.u+(r-x)*a.du/tw,a.v+(t-y)*a.dv/th,a.v+(d-y)*a.dv/th)
                tile:Show()
            else tile:Hide() end
        end
    end
    local function start()
        if not WorldMapDetailFrame or not WorldMapDetailTile1 or not WorldMapDetailTile1.GetTexCoord then return end
        if not view then
            view=CreateFrame("Frame",nil,b)
            view:Hide()
            view:SetAllPoints(b)
            view:SetFrameLevel(b:GetFrameLevel()+18)
            view:EnableMouse(true)
            tiles={}
            local label=DFUI.Typography.New(view,nil,"OVERLAY","GameFontNormal")
            label:SetPoint("TOP",view,"TOP",0,-8)
            label:SetText(DFUI.L("地形预览  ·  左键拖动  ·  右键返回原图"))
            view:SetScript("OnMouseDown",function()
                if arg1~="LeftButton" then return end
                local x,y=position()
                drag={x=x+dx,y=y+dy}
                view:SetScript("OnUpdate",function()
                    local u,v=position()
                    dx,dy=drag.x-u,drag.y-v
                    draw()
                end)
            end)
            view:SetScript("OnMouseUp",function()
                if arg1=="RightButton" then reset() return end
                drag=nil view:SetScript("OnUpdate",nil)
            end)
        end
        source={}
        local function add(t)
            if not t or not t:IsShown() or not t:GetTexture() or not t:GetLeft() or not t:GetTop() then return end
            local u,v,_,bottom,right=t:GetTexCoord()
            if not right then return end
            local i=table.getn(source)+1
            source[i]={x=t:GetLeft()-b:GetLeft(),y=b:GetTop()-t:GetTop(),w=t:GetWidth(),h=t:GetHeight(),
                u=u,v=v,du=right-u,dv=bottom-v}
            local tile=tiles[i] or view:CreateTexture(nil,"ARTWORK")
            tiles[i]=tile
            tile:SetTexture(t:GetTexture())
            tile:SetAlpha(t:GetAlpha())
        end
        for i=1,NUM_WORLDMAP_DETAIL_TILES do add(_G["WorldMapDetailTile"..i]) end
        if table.getn(source)~=NUM_WORLDMAP_DETAIL_TILES then reset() return end
        for i=1,NUM_WORLDMAP_OVERLAYS do add(_G["WorldMapOverlay"..i]) end
        for _,t in ipairs(pool) do if not t.label then add(t) end end
        view:Show()
        return true
    end
    local function wheel(delta)
        local z=clamp(zoom+delta*.5,1,4)
        if z==1 then reset() return true end
        if drag or not b:GetLeft() or not b:GetTop() then return true end
        if not source and not start() then return end
        local x,y=position()
        dx,dy=(x+dx)*z/zoom-x,(y+dy)*z/zoom-y
        zoom=z
        draw()
        return true
    end
    local function coords(x,y)
        return (x+dx/b:GetWidth())/zoom,(y+dy/b:GetHeight())/zoom
    end
    return wheel,reset,coords,function() return zoom>1 end
end

function N:MapLayers(frame,window)
    local map,b,db=WorldMapFrame,WorldMapButton,DFUI.tempDB.WorldMap
    if window then
        local drag=CreateFrame("Frame",nil,frame)
        drag:SetPoint("TOPLEFT",frame,"TOPLEFT",15,0)
        drag:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-60,0)
        drag:SetHeight(22)
        drag:SetFrameLevel(frame:GetFrameLevel()+2)
        drag:EnableMouse(true)
        drag:RegisterForDrag("LeftButton")
        local dragging=false
        drag:SetScript("OnDragStart",function() dragging=true map:StartMoving() end)
        local function stop()
            if not dragging then return end
            dragging=false
            local x,y=map:GetCenter()
            map:StopMovingOrSizing()
            map:SetUserPlaced(false)  -- 由档案保存位置，避免引擎重放旧锚点
            if compactMap() then
                if map.dfSaveCompactPosition then map.dfSaveCompactPosition(x,y) end
                return
            end
            if x and y then
                local sw,sh=mapScreen(map)
                db.windowX=x-sw/2
                db.windowY=y-sh/2
                window()  -- 重锚回屏幕中心，保持下次打开和再次缩放的位置一致
            end
        end
        drag:SetScript("OnDragStop",stop)
        hook(map,"OnHide",stop)
    end
    local zoom,resetZoom,viewCoords,zoomed=terrainView(b)
    local lastX,lastY,movingUntil,faded
    local function fade(active)
        if active and not faded then
            faded=true
            map:SetAlpha(db.windowAlpha*.45)
        elseif not active and faded then
            faded=nil
            map:SetAlpha(db.windowAlpha)
        end
    end
    local function resetView()
        resetZoom()
        lastX,lastY,movingUntil=nil,nil,nil
        fade(false)
    end
    map:EnableMouseWheel(1)
    hook(map,"OnMouseWheel",function()
        if window and IsShiftKeyDown() then
            fade(false)
            db.windowAlpha=clamp(db.windowAlpha+arg1*.1,.25,1)
            map:SetAlpha(db.windowAlpha)
        elseif db.terrainZoom and MouseIsOver(b) and not IsControlKeyDown() and not IsShiftKeyDown() and zoom(arg1) then
            leaveMarker()
        elseif window or (not IsShiftKeyDown() and not IsControlKeyDown()) then
            local scale=clamp(map:GetScale()+arg1*.1,.5,1.6)
            -- 缩小态的滚轮比例单独保存，不能改写大图偏好。
            if window and not compactMap() then
                db.windowScale=scale
                window()
            else
                map:SetScale(scale)
                if map.dfLimitJournal then map.dfLimitJournal(scale) end
            end
        end
    end)
    local f=CreateFrame("Frame",nil,b)
    frame.exploreOwner=f
    f:SetAllPoints(b)
    f:SetFrameLevel(b:GetFrameLevel()+5)
    local bar=self:MapFooter(frame)
    bar.explore=explorationButton(bar)
    local function refreshExploration() reveal(bar.explore) end
    local cursor,player=bar.cursor,bar.player
    local function coords(label,prefix,x,y)
        local whole=db.wholeCoords
        if label.dfPrefix==prefix and label.dfX==x and label.dfY==y and label.dfWhole==whole then return end
        label.dfPrefix,label.dfX,label.dfY,label.dfWhole=prefix,x,y,whole
        local text=""
        if prefix then
            local valid=x and y and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0)
            text=prefix..(valid and string.format(whole and "%.0f, %.0f" or "%.1f, %.1f",x*100,y*100) or "--")
        end
        if label.dfCoords~=text then
            label.dfCoords=text
            label:SetText(text)
        end
    end
    -- pfQuest 开图时主动升层，Hide 会写入 showtracker。只临时调整相交的
    -- 原版追踪框，不碰其缓存、锚点和显隐，其他插件接管后也不抢回层级。
    local lowered
    local function releaseTracker()
        if lowered and lowered.strata=="FULLSCREEN_DIALOG" and lowered:GetFrameStrata()=="BACKGROUND" then
            lowered:SetFrameStrata("FULLSCREEN_DIALOG")
        end
        lowered=nil
    end
    local function updateTracker()
        local tracker=P.Tracker()
        if not tracker or not tracker:IsVisible()
            or tracker.strata~="FULLSCREEN_DIALOG" then
            if lowered then releaseTracker() end
            return
        end
        if lowered and lowered~=tracker then releaseTracker() end
        local hit=overlaps(frame,tracker)
        if hit and tracker:GetFrameStrata()=="FULLSCREEN_DIALOG" then
            tracker:SetFrameStrata("BACKGROUND")
            lowered=tracker
        elseif hit==false and lowered then releaseTracker() end
    end
    local nextTick=0
    local parentW,parentH
    local function rememberSize()
        parentW,parentH=UIParent:GetWidth(),UIParent:GetHeight()
    end
    f:SetScript("OnUpdate",function()
        if GetTime()<nextTick then return end
        nextTick=GetTime()+.1
        -- 1.12 没有 10.1 的整套尺寸事件。复用坐标采样，只在视口尺寸改变时重新限位。
        if map.dfSidebarWidth and map.dfFitJournal and map.dfLimitJournal then
            local w,h=UIParent:GetWidth(),UIParent:GetHeight()
            if w and h and w>0 and h>0 and (w~=parentW or h~=parentH) then
                if parentW then
                    if compactMap() then map.dfLimitJournal() else map.dfFitJournal() end
                end
                parentW,parentH=w,h
            end
        end
        updateTracker()
        local external=bar.explore.external
        if external~=N:MapRevealControl() or (external and external:GetChecked()~=bar.explore.revealing) then
            refreshExploration()
        end
        local enabled=N:On(10)
        if enabled and db.cursorCoords and b:GetLeft() and b:GetTop() and b:GetWidth()>0 and b:GetHeight()>0 then
            local x,y=GetCursorPosition()
            local s=b:GetEffectiveScale()
            coords(cursor,"光标 ",viewCoords((x/s-b:GetLeft())/b:GetWidth(),(b:GetTop()-y/s)/b:GetHeight()))
        else coords(cursor) end
        local x,y
        if (enabled and db.playerCoords) or (window and db.mapFade) then x,y=GetPlayerMapPosition("player") end
        if enabled and db.playerCoords then coords(player,"玩家 ",x,y) else coords(player) end
        if window and db.mapFade and x and y and x>0 and y>0 and x<=1 and y<=1 then
            if lastX and (x~=lastX or y~=lastY) then movingUntil=GetTime()+.4 end
            lastX,lastY=x,y
            fade(movingUntil and GetTime()<movingUntil and not MouseIsOver(map))
        else
            lastX,lastY,movingUntil=nil,nil,nil
            fade(false)
        end
        if zoomed() then
            if not db.terrainZoom then resetZoom() end
        else checkMarker(f) end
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
        if event=="ADDON_LOADED" then setupBattle() else resetView() refreshExploration() end
    end)
    hook(map,"OnHide",function()
        resetView()
        parentW,parentH=nil,nil
        releaseTracker()
        bar.explore:Hide()
        clear()
    end)
    hook(map,"OnShow",function() rememberSize() refreshExploration() end)
    if map:IsShown() then rememberSize() end
    DFUI:NewCallbacks("WorldMap",{reveal=refreshExploration,markers=refreshExploration})
end
