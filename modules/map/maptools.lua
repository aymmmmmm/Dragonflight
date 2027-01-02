-- World map controls use the original map button's coordinate system.
-- pfQuest owns its pins, quest search, routes and tracking dropdown.
setfenv(1, DFUI:GetEnv())
local P=DFUI.MapQuestCompat
local N = DFUI.Tweaks
local ART = DFUI:GetInfoOrCons("media") .. "map\\"
local T = DFUI.Typography
local S = DFUI.MapStyle
DFUI:NewDefaults("WorldMap", {
    questSummary={true},questAreas={true},questSpawnPoints={false},questPulse={true},questLevel={true},questDifficulty={true},
    cursorCoords={true},playerCoords={true},wholeCoords={false},mapFade={false},terrainZoom={false},
})

local function mapKey()
    return GetCurrentMapContinent(), GetCurrentMapZone(), GetMapInfo()
end

local function here(point)
    local c,z,file = mapKey()
    return point and c == point.c and z == point.z and file == point.file
end

local function makeWaypoints(host, button, bar)
    local db = _G.DFUI_CharacterDB or {}
    _G.DFUI_CharacterDB = db
    local p = db.mapWaypoint
    if type(p)~="table" or type(p.name)~="string" or type(p.c)~="number" or type(p.z)~="number"
        or p.c<0 or p.z<0 or type(p.x)~="number" or type(p.y)~="number"
        or p.x<0 or p.x>1 or p.y<0 or p.y>1 then p=nil end
    local armed,locating=false,false
    local locate
    local function location()
        return string.format("%s (%.1f, %.1f)",p.name,p.x*100,p.y*100)
    end
    local function share()
        if ChatFrameEditBox and ChatFrameEditBox:IsVisible() then
            ChatFrameEditBox:Insert(location())
        elseif ChatFrame_OpenChat then ChatFrame_OpenChat(location()) end
    end
    local pin = CreateFrame("Frame", "DFUI_MapWaypoint", button)
    pin:EnableMouse(false)
    pin:SetFrameLevel(button:GetFrameLevel()+8)
    pin:SetWidth(34) pin:SetHeight(34)
    local icon = pin:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints(pin)
    icon:SetTexture(ART.."waypoint.tga")
    local toggle=S.MapTool(host,"DFUI_MapPinButton")
    toggle:RegisterForClicks("LeftButtonUp","RightButtonUp")
    local glow = toggle:CreateTexture(nil,"OVERLAY")
    glow:SetAllPoints(toggle)
    glow:SetTexture(ART.."quest-ping.tga")
    local ping=pin:CreateTexture(nil,"OVERLAY")
    ping:SetTexture(ART.."quest-ping.tga")
    ping:SetPoint("CENTER",pin,"CENTER",0,0)
    local started
    local function stopPing()
        ping:Hide()
        pin:SetScript("OnUpdate",nil)
    end
    local nextPulse
    local function animate()
        local now=GetTime()
        if now<nextPulse then return end
        nextPulse=now+.04
        local elapsed=now-started
        if elapsed>=1.5 then stopPing() return end
        local phase=math.mod(elapsed,.75)/.75
        local w=30+phase*34
        ping:SetWidth(w) ping:SetHeight(w) ping:SetAlpha(1-phase)
    end
    stopPing()
    local function refresh()
        toggle:SetTracked(p~=nil)
        if armed then glow:Show() else glow:Hide() end
        bar.status:SetText(armed and DFUI.L("点击地图空白处标点，右键取消") or
            (p and DFUI.TruncateToWidth(DFUI.L("标点").." · "..location(),bar.centerWidth or 380,bar.status) or ""))
        bar.placing=armed
        bar:UpdateCenter()
        locate:SetEnabledDF(p~=nil)
        if (p and not locate:IsShown()) or (not p and locate:IsShown()) then
            if p then locate:Show() else locate:Hide() end
            -- 标点增删不触发 WORLD_MAP_UPDATE，立即归还或收紧地名宽度。
            if host.layoutMapHeader then host.layoutMapHeader(true) end
        end
        local x,y
        if p then
            local c,z,file=mapKey()
            if c==p.c and z==p.z and file==p.file then
                x,y=p.x,p.y
            elseif c and c>0 and c==p.c and z and z>=0 then
                x,y=DFUI.MapNavigation:Project(p,file)
            end
        end
        if not x then pin:Hide() stopPing() return end
        pin.x,pin.y=x*button:GetWidth(),y*button:GetHeight()
        pin:ClearAllPoints()
        pin:SetPoint("CENTER",button,"TOPLEFT",pin.x,-pin.y)
        icon:SetAlpha(p.paused and .55 or 1)
        pin:Show()
        if locating and here(p) then
            locating=false
            started,nextPulse=GetTime(),0
            animate()
            ping:Show()
            pin:SetScript("OnUpdate",animate)
        end
    end
    locate=S.Button(host,84,DFUI.L("查看标点"),function()
        if not p then return end
        armed=false
        locating=true
        if not here(p) then
            if p.c==0 then SetMapZoom(0)
            elseif p.z==0 then SetMapZoom(p.c)
            else SetMapZoom(p.c,p.z) end
        end
        refresh()
    end,"locate",T.dense)
    host.locatePin=locate
    HookScript(locate,"OnEnter",function()
        DFUI.tools.ShowPanelTip(locate,"ANCHOR_LEFT",DFUI.L("查看标点"),p and location() or DFUI.L("尚未标点"))
    end)
    HookScript(locate,"OnLeave",DFUI.tools.LeavePanelTip)
    local function tip()
        DFUI.tools.ShowPanelTip(toggle,"ANCHOR_LEFT",DFUI.L("地图标点"),p and location() or DFUI.L("尚未标点"),
            DFUI.L("左键选择位置，或按 Ctrl / Alt 左键点击地图空白处。"),
            p and DFUI.L("Shift + 左键将坐标填入聊天框，右键清除标点。"),
            p and DFUI.tempDB.Map.trackWaypoint and (p.paused and DFUI.L("左键点击地图上的标点恢复导航。") or DFUI.L("左键点击地图上的标点暂停导航。")))
    end
    toggle:SetScript("OnEnter",tip)
    toggle:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
    toggle:SetScript("OnHide",DFUI.tools.LeavePanelTip)
    toggle:SetScript("OnClick",function()
        locating=false
        stopPing()
        if arg1=="RightButton" then
            p,db.mapWaypoint,armed=nil,nil,false
            DFUI.MapNavigation.guidePoint=nil
            DFUI.MapNavigation:Refresh()
        elseif IsShiftKeyDown() then
            armed=false
            if p then share() end
        else
            armed=not armed
        end
        refresh()
        if GameTooltip:IsOwned(toggle) then tip() end
    end)
    -- Turtle 1.12 的 WorldMapButton 在 OnMouseUp 执行 ProcessMapClick。
    -- 不替换全局 WorldMapButton_OnClick，也不在原生 POI 或任务点上铺热区。
    local script = button:GetScript("OnMouseUp") and "OnMouseUp" or "OnClick"
    local previous = button:GetScript(script)
    button:SetScript(script,function(...)
        if armed and arg1=="RightButton" then armed=false refresh() return end
        -- 只响应已经落到地图底图的抬起事件，保留 pfQuest 图钉及原生 POI 的鼠标优先级。
        if p and pin:IsShown() and not armed and arg1=="LeftButton" and not IsAltKeyDown() and not IsControlKeyDown() then
            local left,top=button:GetLeft(),button:GetTop()
            if left and top then
                local x,y=GetCursorPosition()
                local scale=button:GetEffectiveScale()
                local dx,dy=x/scale-left-pin.x,top-y/scale-pin.y
                if dx*dx+dy*dy<=12*12 then
                    if IsShiftKeyDown() then share() return end
                    if DFUI.tempDB.Map.enabled and DFUI.tempDB.Map.trackWaypoint then
                        DFUI.MapNavigation.rarePoint=nil
                        DFUI.MapNavigation.guidePoint=nil
                        p.paused=not p.paused or nil
                        DFUI.MapNavigation:Refresh()
                        refresh()
                        return
                    end
                end
            end
        end
        if arg1=="LeftButton" and (armed or (not IsShiftKeyDown() and ((IsControlKeyDown() and not IsAltKeyDown()) or (IsAltKeyDown() and not IsControlKeyDown())))) then
            local c,z,file=mapKey()
            local left,top,w,h=button:GetLeft(),button:GetTop(),button:GetWidth(),button:GetHeight()
            if c and c>=0 and z and z>=0 and left and top and w>0 and h>0 then
                local x,y=GetCursorPosition()
                local scale=button:GetEffectiveScale()
                x,y=(x/scale-left)/w,(top-y/scale)/h
                if x>=0 and x<=1 and y>=0 and y<=1 then
                    local name
                    if c==0 then name=DFUI.L("世界")
                    elseif z==0 then name=({GetMapContinents()})[c]
                    else name=({GetMapZones(c)})[z] end
                    p={c=c,z=z,file=file,name=name or file or DFUI.L("地图"),x=x,y=y}
                    locating=false
                    stopPing()
                    db.mapWaypoint=p
                    DFUI.MapNavigation.rarePoint=nil
                    DFUI.MapNavigation.guidePoint=nil
                    DFUI.MapNavigation:Refresh()
                    armed=false
                    refresh()
                    return
                end
            end
        end
        if previous then return previous(unpack(arg)) end
    end)
    local function reset()
        armed=false
        refresh()
    end
    HookScript(WorldMapFrame,"OnHide",function() locating=false armed=false stopPing() end)
    refresh()
    return toggle,reset,refresh
end

-- 手动回看目标使用独立的临时层，避免 pfQuest 下次刷新时删掉已完成目标。
-- 不写入个人标点，不接管图钉点击。所有点与地图同缩放，切区和关图都释放数据。
local goalLayer,goalBar
-- 只保存目标身份，不保留侧栏行、任务对象或 pfQuest 图钉。进度变更后仍能识别同一目标。
function N:IsLocatedQuest(index,id,name)
    local layer=goalLayer
    return layer and layer.points and index and id==layer.id and name==layer.questName
        and (id~=nil or index==layer.index)
end

function N:LocatedJournalGoal(q)
    if not q or not self:IsLocatedQuest(q.index,q.id,q.name) then return end
    local layer=goalLayer
    local goal=q.goals and q.goals[layer.slot]
    if goal and goal.kind==layer.kind and self:JournalProgress(goal.text)==layer.label then return goal.slot end
end

local function refreshGoalRows()
    local side=N.journalSidebar
    if side and side:IsShown() and side.RefreshGoalRows then side:RefreshGoalRows() end
end

local function createGoalLayer(map,button)
    local layer=CreateFrame("Frame",nil,button)
    layer:SetAllPoints(button)
    layer:SetFrameLevel(button:GetFrameLevel()+10)
    layer:EnableMouse(false)
    local icons={}
    -- 有原区域时沿用它的编号。单点任务临时使用下一个编号，不改区域索引。
    local function numberFor(id,reindexing)
        local side=N.journalSidebar
        if not side or not side.areas then return end
        local regions=side.areas.regions
        local region=regions[id]
        local number
        if id and not region then
            number=1
            for _,entry in pairs(regions) do number=math.max(number,entry.number+1) end
        end
        local old=side.goalRegion
        if (old and (not number or old.id~=id or old.number~=number)) or (number and not old) then
            side.goalRegion=number and {id=id,number=number} or nil
            -- 重建索引后侧栏会立即读取新编号，避免跨区返回时再排一次刷新。
            if reindexing~=true and map:IsShown() and side:IsShown() then side:Schedule() end
        end
        return number or (region and region.number)
    end
    local function releaseCaption()
        if goalBar and goalBar.goalText then
            goalBar.goalText=nil
            goalBar:UpdateCenter()
        end
    end
    local function stop(reindexing)
        if not layer.points then return end
        layer:SetScript("OnUpdate",nil)
        layer:UnregisterEvent("WORLD_MAP_UPDATE")
        layer.points,layer.id,layer.c,layer.zone,layer.file=nil,nil,nil,nil,nil
        layer.sites,layer.targetName=nil,nil
        local side=N.journalSidebar
        if side and side.areas then side.areas:Locate(nil) end
        layer.count=0
        layer.questName,layer.index,layer.slot,layer.kind,layer.label=nil,nil,nil,nil,nil
        numberFor(nil,reindexing)
        layer:Hide()
        releaseCaption()
        if reindexing~=true then refreshGoalRows() end
    end
    layer.Clear=stop
    local function marker(i)
        local pin=CreateFrame("Frame",nil,layer)
        pin:EnableMouse(false)
        pin:SetWidth(24) pin:SetHeight(24)
        pin.badge=CreateFrame("Frame",nil,pin)
        pin.badge:SetAllPoints(pin)
        pin.badge:EnableMouse(false)
        if N.QuestBadge then N:QuestBadge(pin.badge,34) end
        pin.ping=pin:CreateTexture(nil,"OVERLAY")
        pin.ping:SetTexture(ART.."quest-ping.tga")
        pin.ping:SetPoint("CENTER",pin,"CENTER",0,0)
        pin.ping:SetAlpha(0)
        icons[i]=pin
        return pin
    end
    local function draw(reindexing)
        if not layer.points then return end
        if layer.c~=GetCurrentMapContinent() or layer.zone~=GetCurrentMapZone()
            or (layer.file and GetMapInfo()~=layer.file) then stop(reindexing) return end
        local w,h=button:GetWidth(),button:GetHeight()
        if not w or not h or w<=0 or h<=0 then return end
        local number=numberFor(layer.id,reindexing)
        local side=N.journalSidebar
        local badge
        if side and side.areas then
            badge=side.areas:Locate(layer.id,layer.kind,layer.targetName,layer.sites[1])
        end
        local n=0
        for _,pos in ipairs(layer.sites) do
            local x,y=pos[1]*w/100,pos[2]*h/100
            local near=false
            for j=1,n do
                local dx,dy=icons[j].cx-x,icons[j].cy-y
                if dx*dx+dy*dy<24*24 then near=true break end
            end
            if not near then
                n=n+1
                local pin=icons[n] or marker(n)
                pin.cx,pin.cy=x,y
                pin:ClearAllPoints()
                pin:SetPoint("CENTER",button,"TOPLEFT",x,-y)
                -- 位置光圈不拦截原点。任务仅有一个编号，非任务的指南坐标维持原样。
                pin.numbered=pin.badge.PaintBadge and (not layer.id or (not badge and n==1))
                if pin.numbered then
                    pin.badge:PaintBadge(number or "",true)
                    pin.badge:Show()
                    pin.ping:SetAlpha(0)
                else
                    pin.badge:Hide()
                    pin.ping:SetWidth(24) pin.ping:SetHeight(24) pin.ping:SetAlpha(.82)
                end
                pin:Show()
                if n==32 then break end
            end
        end
        for i=n+1,table.getn(icons) do
            icons[i].ping:SetAlpha(0)
            icons[i]:Hide()
        end
        layer.count=n
    end
    local function pulse()
        local elapsed=GetTime()-layer.start
        if elapsed<layer.next then return end
        layer.next=elapsed+.04
        local phase=math.mod(elapsed,.8)/.8
        if elapsed>=2.4 then
            layer:SetScript("OnUpdate",nil)
            releaseCaption()
        end
        for i=1,layer.count do
            local pin=icons[i]
            local size=30+phase*24
            pin.ping:SetWidth(size) pin.ping:SetHeight(size)
            if elapsed<2.4 and DFUI.tempDB.WorldMap.questPulse and (not layer.id or i==1) then
                pin.ping:SetAlpha(1-phase)
            elseif pin.numbered then pin.ping:SetAlpha(0)
            else pin.ping:SetWidth(24) pin.ping:SetHeight(24) pin.ping:SetAlpha(.82) end
        end
    end
    function layer:Display(q,g,c,z,points,text,targetName)
        -- Guide coordinates have no quest-log identity or sidebar number.
        q=q or {}
        self.id,self.c,self.zone,self.points=q.id,c,z,points
        self.sites,self.targetName=points,targetName
        if q.id and P.QuestSites then
            self.sites={}
            for _,site in ipairs(P.QuestSites(points)) do table.insert(self.sites,site.rep) end
        end
        self.file=GetMapInfo and GetMapInfo()
        self.questName,self.index,self.slot,self.kind=q.name,q.index,g and g.slot,g and g.kind
        self.label=g and N:JournalProgress(g.text)
        self.start,self.next,self.count=GetTime(),0,0
        self:RegisterEvent("WORLD_MAP_UPDATE")
        self:Show()
        draw()
        refreshGoalRows()
        if goalBar then goalBar.goalText=text goalBar:UpdateCenter() end
        self:SetScript("OnUpdate",pulse)
        pulse()
    end
    layer.Draw=draw
    layer:SetScript("OnEvent",draw)
    layer:SetScript("OnSizeChanged",draw)
    HookScript(map,"OnHide",stop)
    layer:Hide()
    return layer
end

function N:ClearGoalLocation()
    if goalLayer and goalLayer.points then goalLayer:Clear() end
end

function N:ShowGoalLocation(q,target,g)
    local map,button=WorldMapFrame,WorldMapButton
    if not map or not button or not GetMapZones or not GetMapContinents or not SetMapZoom then return end
    local zones=P.GoalLocations(target)
    local names={}
    for id in pairs(zones) do
        local name=P.GoalZone(id)
        if name then names[string.gsub(name,"%s+$","")]=id end
        -- A static point can also resolve without pfQuest's localized database.
        if target.point and target.zoneNames and id==target.point[3] then
            for _,alias in ipairs(target.zoneNames) do names[alias]=id end
        end
    end
    if not next(names) then return end
    local c,z,points,label,preferred
    local currentC,currentZ=GetCurrentMapContinent(),GetCurrentMapZone()
    for continent in ipairs({GetMapContinents()}) do
        for zone,name in ipairs({GetMapZones(continent)}) do
            local id=names[string.gsub(name,"%s+$","")]
            local list=zones[id]
            local current=continent==currentC and zone==currentZ
            if list and not preferred and (current or not points or table.getn(list)>table.getn(points)) then
                c,z,points,label,preferred=continent,zone,list,name,current
            end
        end
    end
    if not points then return end
    if not map:IsShown() then
        if ToggleWorldMap then ToggleWorldMap() else map:Show() end
    end
    if not map:IsShown() then return end
    if GetCurrentMapContinent()~=c or GetCurrentMapZone()~=z then SetMapZoom(c,z) end
    if GetCurrentMapContinent()~=c or GetCurrentMapZone()~=z then return end
    if not goalLayer or goalLayer:GetParent()~=button then goalLayer=createGoalLayer(map,button) end
    local text=target.name.."  ·  "..label
    if not points[2] then text=text..string.format("  %.1f, %.1f",points[1][1],points[1][2]) end
    goalLayer:Display(q,g,c,z,points,text,target.name)
    return true
end

local function makeSummary(map,bar,preview,leave,host)
    local b=CreateFrame("Button",nil,bar)
    bar.summary=b
    b:SetPoint("CENTER",bar,"CENTER",0,0)
    b:SetHeight(18)
    local setOpen=DFUI.MapButtonFeedback(b,"BORDER")
    local label=b:CreateFontString(nil,"OVERLAY")
    label:SetPoint("CENTER",b,"CENTER",0,-.5)
    T.Apply(label,"rowMain",nil,nil,T.dense)
    b.label=label
    local panel=DFUI.CreateRetailInset(b,{levelOffset=12})
    panel:ClearAllPoints()
    panel:SetPoint("BOTTOM",b,"TOP",0,4)
    panel.bg:SetVertexColor(.48,.45,.4)
    panel:EnableMouse(false)
    panel:Hide()
    b.panel=panel
    local rows={}
    local function releaseGoals()
        for _,fs in ipairs(rows) do if fs.hit then fs.hit:Bind() end end
    end
    HookScript(map,"OnHide",releaseGoals)
    local function row(i,text,done,ratio,q,goal)
        local fs=rows[i]
        if not fs then
            fs=panel:CreateFontString(nil,"OVERLAY")
            S.Text(fs,i==1 and "groupTitle" or "rowMain")
            fs:SetPoint("TOPLEFT",panel,"TOPLEFT",12,-10-(i-1)*20)
            rows[i]=fs
        end
        if i>1 then fs:SetTextColor(unpack(done and T.green or T.white)) end
        local available=panel:GetWidth()-24
        if ratio and DFUI.MeasureWidth(text,fs)>available then
            -- 长目标截断时，保留计数。
            local suffix="  "..ratio
            local goal=string.gsub(text,"%d+%s*/%s*%d+","")
            text=DFUI.TruncateToWidth(goal,available-DFUI.MeasureWidth(suffix,fs),fs)..suffix
        end
        fs:SetText(DFUI.TruncateToWidth(text,available,fs))
        if goal then
            if not fs.hit then
                fs.hit=N:JournalGoalButton(panel)
                fs.hit:SetPoint("TOPLEFT",panel,"TOPLEFT",6,-8-(i-1)*20)
                fs.hit:SetPoint("BOTTOMRIGHT",panel,"TOPRIGHT",-6,-28-(i-1)*20)
            end
            fs.hit:Bind(q,goal)
        elseif fs.hit then fs.hit:Bind() end
        fs:Show()
    end
    local function render()
        if not b.name then return end
        local suffix="  ·  "..b.progress..(panel:IsShown() and "  -" or "  +")
        local width=math.min(420,bar.centerWidth or 380)
        b:SetWidth(width)
        local d=DFUI.tempDB.WorldMap
        local color=d.questDifficulty and S.QuestColor(b.level)
        if color then label:SetTextColor(color.r,color.g,color.b)
        else label:SetTextColor(T.Color("rowMain")) end
        local prefix=d.questPulse and d.questLevel and b.level and b.level>0 and ("["..b.level.."] ") or ""
        label:SetText(DFUI.TruncateToWidth(prefix..b.name,width-DFUI.MeasureWidth(suffix,label)-8,label)..suffix)
    end
    b:SetScript("OnClick",function()
        if panel:IsShown() then panel:Hide() else panel:Show() end
        setOpen(panel:IsShown())
        render()
    end)
    local overSummary=false
    HookScript(b,"OnEnter",function()
        overSummary=true
        if b.id then preview(b.id,b.name,b.level) end
    end)
    local function exitSummary()
        if overSummary then overSummary=false leave() end
    end
    HookScript(b,"OnLeave",exitSummary)
    HookScript(b,"OnHide",function()
        if panel:IsShown() then panel:Hide() render() end
        exitSummary()
    end)
    function b:Refresh(entry)
        local q
        if map:IsShown() and DFUI.tempDB.WorldMap.questSummary and GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
            -- 摘要复用本轮侧栏读取的目标。折叠侧栏或选中跨区任务时只读单条。
            -- 可接预览不改变原生选中项。布局、筛选和图钉刷新都要保留预览身份。
            local detail=host.journal and host.journal.detail
            local offer=detail and detail.quest
            q=entry or (offer and not offer.index and offer) or N:JournalSelection(nil,"goals")
        end
        local index,name,level=q and q.index,q and q.name,q and q.level
        local changed=self.name~=name or self.index~=index or self.level~=level or self.id~=(q and q.id)
        if changed then
            exitSummary()
            self.id=nil
            setOpen(false)
            panel:Hide()
        end
        self.index,self.name,self.level=index,name,level
        if name then
            self.id=q.id
            local goals=q.goals or {}
            local count=table.getn(goals)
            local done,ratio=0,nil
            panel:SetWidth(math.min(420,bar.centerWidth or 380))
            row(1,name)
            for i,goal in ipairs(goals) do
                local text,finished=goal.text,goal.done
                if finished then done=done+1 end
                local _,value=N:JournalProgress(text)
                row(i+1,(finished and DFUI.L("已完成").."  " or "·  ")..text,finished,value,q,goal)
                if count==1 then ratio=value end
            end
            local cleared=q.ready or (count>0 and done==count)
            self.progress=q.failed and DFUI.L("失败") or cleared and DFUI.L("已完成") or ratio
                or (count>0 and (done.."/"..count)) or DFUI.L("进行中")
            if not index then
                self.progress=DFUI.L("可接任务")
                row(2,P.Giver(q.id) or q.detail or self.progress)
            elseif count==0 then
                local objective
                if not q.protected and GetQuestLogQuestText then
                    local _,goal=GetQuestLogQuestText()
                    objective=goal and string.gsub(goal,"%s+"," ")
                end
                row(2,objective and objective~="" and objective or self.progress,cleared)
            end
            local n=math.max(count,1)+1
            for i=n+1,table.getn(rows) do
                rows[i]:Hide()
                if rows[i].hit then rows[i].hit:Bind() end
            end
            panel:SetHeight(20+n*20)
            render()
        else releaseGoals() end
        bar:UpdateCenter()
    end
    b:Hide()
    return b
end

-- 与 pfMap:ShowTooltip 使用相同的本地化名称。仅在用户指向具体目标时检查
-- 已索引的至多 32 个点；聚合点没有明细时保留整项任务的高亮。
local function goalPins(active)
    local goal=active.goal
    if not goal or not active.pins then return active.pins end
    local pattern=goal.kind=="monster" and QUEST_MONSTERS_KILLED or goal.kind=="item" and QUEST_OBJECTS_FOUND
    local name=P.GoalName(goal.text,pattern) or N:JournalProgress(goal.text)
    -- 已完成后，pfQuest 可能只留下交付点，不允许把它高亮为采集位置。
    if goal.done then
        local byName=active.pins[goal.kind]
        return byName and byName[name] or {},name
    end
    if not name then return active.pins end
    local byName=active.pins[goal.kind]
    if byName then return byName[name] or {},name end
    return P.GoalPins(active,goal.kind,name),name
end

local function makeFocus(map,button,bar,host)
    local layer=CreateFrame("Frame","DFUI_MapQuestFocus",button)
    layer:SetAllPoints(button)
    layer:SetFrameLevel(button:GetFrameLevel()+9)
    layer:EnableMouse(false)
    local title=bar.task
    local rings,active={},nil
    -- pfQuest 的同一任务可能在很小的区域内有几十个刷新点。仅合并装饰光圈，
    -- 所有原始图钉及其鼠标操作均保持不变。只在重绘时比较坐标。
    local function nearby(n,x,y)
        if not x or not y then return false end
        for i=1,n do
            local other=rings[i]
            if other.cx and other.cy then
                local dx,dy=x-other.cx,y-other.cy
                if dx*dx+dy*dy<28*28 then return true end
            end
        end
        return false
    end
    local function releaseRings(first)
        for i=first,table.getn(rings) do
            local ring=rings[i]
            if ring.pin then
                ring:Hide()
                ring:ClearAllPoints()
                ring.pin,ring.cx,ring.cy=nil,nil,nil
            end
        end
    end
    local function stop()
        active=nil
        releaseRings(1)
        if host.journal and host.journal.areas then host.journal.areas:Focus(nil) end
        bar.focused,bar.focusID=false,nil
        bar:UpdateCenter()
        layer:SetScript("OnUpdate",nil)
        layer:Hide()
    end
    stop()
    local pulse
    local function draw()
        if not active then return end
        if not P.Pins() or not here(active) then stop() return end
        local d=DFUI.tempDB.WorldMap
        if not d.questPulse and not active.preview then stop() return end
        local level=active.level
        local color=d.questDifficulty and S.QuestColor(level)
        local r,g,b=unpack(T.selected)
        if color then r,g,b=color.r,color.g,color.b end
        local n,checked=0,0
        local areas=host.journal and host.journal.areas
        local region=areas and areas.regions[active.id]
        local targets,name=goalPins(active)
        -- 区域与光圈共用同一次目标匹配。没有明细时维持整项任务预览。
        if areas then areas:Focus(active.id,active.preview,targets~=active.pins and targets or nil,
            active.goal and active.goal.kind,name) end
        if not d.questPulse then
            releaseRings(1)
            active.n=0
            bar.focused,bar.focusID=false,nil
            bar:UpdateCenter()
            layer:SetScript("OnUpdate",nil)
            layer:Hide()
            return
        end
        -- 装饰光圈仍限 32 个。先使用完整的目标分区，再补共享点、交接点等原始图钉。
        local markers,hinted={},{}
        if region then
            -- 已有轮廓的分区无需逐片闪烁。只脉冲主编号和每项目标的首个独立提示。
            for _,site in ipairs(region.sites) do
                if site.hint and site==region.primary and region.badge then
                    table.insert(markers,region.badge)
                elseif site.hint and not site.step and not hinted[site.goal] then
                    table.insert(markers,site.rep.pin)
                    hinted[site.goal]=true
                end
                if table.getn(markers)==32 then break end
            end
        end
        local points=targets or P.Pins()
        local count=table.getn(markers)
        for i=1,count+table.getn(points) do
            local point,badge
            if i<=count then badge=markers[i]
            else
                point=points[i-count]
                if region and region.byPin[point] then point=nil end
            end
            local pin=badge or point
            if (badge and badge:IsShown())
                or (point and P.WorldPin(pin) and P.Matches(pin,active.id)) then
                local x,y
                if pin.GetCenter then x,y=pin:GetCenter() end
                checked=checked+1
                if not nearby(n,x,y) then
                    n=n+1
                    if not rings[n] then
                        local t=layer:CreateTexture(nil,"OVERLAY")
                        t:SetTexture(ART.."quest-ping.tga")
                        rings[n]=t
                    end
                    local ring=rings[n]
                    ring.pin,ring.cx,ring.cy=pin,x,y
                    ring.strength=badge and .6 or 1
                    ring:ClearAllPoints()
                    ring:SetPoint("CENTER",pin,"CENTER",0,0)
                    if active.preview then ring:SetVertexColor(1,.85,.34)
                    else ring:SetVertexColor(r,g,b) end
                    ring:Show()
                end
                if checked>=32 then break end
            end
        end
        releaseRings(n+1)
        active.n=n
        -- 无标记的悬停预览由节点更新唤醒。点击高亮仍需在四秒后到期。
        layer:SetScript("OnUpdate",(n>0 or active.finish) and pulse or nil)
        local prefix=d.questLevel and level and level>0 and ("["..level.."] ") or ""
        title:SetTextColor(r,g,b)
        bar.focused,bar.focusID=n>0,active.id
        title:SetText(n>0 and DFUI.TruncateToWidth(prefix..active.name,bar.centerWidth,title) or "")
        bar:UpdateCenter()
    end
    pulse=function()
        local now=GetTime()
        if active.finish and now>=active.finish then stop() return end
        if active.redraw then
            active.redraw=nil
            draw()
            if not active then return end
        end
        if active.n==0 or now<active.next then return end
        active.next=now+.04
        local phase=math.mod(now-active.start,.85)/.85
        local size=28+phase*22
        for i=1,active.n do
            local t=rings[i]
            t:SetWidth(size) t:SetHeight(size)
            -- pfQuest 按 Ctrl 时将聚合点淡出到透明，IsShown() 仍为真。
            t:SetAlpha(t.pin:IsShown() and t.strength*(1-phase*.8)*t.pin:GetAlpha() or 0)
        end
    end
    local supported=P.Pins()~=nil or P.HasUpdates()
    local function highlight(id,name,level,preview,pins,goal)
        if not supported or not id or id<=0 then return end
        if not DFUI.tempDB.WorldMap.questPulse and not (preview and DFUI.tempDB.WorldMap.questAreas) then return end
        local c,z,file=mapKey()
        local now=GetTime()
        -- 摘要和原生日志选中事件也优先使用当前地图索引，避免重复扫描 pfQuest。
        local journal=host.journal
        if not pins and journal and journal:IsShown() then
            pins=journal.targets and journal.targets[id] or {}
        end
        active={id=id,c=c,z=z,file=file,name=name,level=level,start=now,next=0,preview=preview,pins=pins,goal=goal}
        if not preview then active.finish=now+4 end
        draw()
        if not active then return end
        if DFUI.tempDB.WorldMap.questPulse then layer:Show() end
        pulse()
    end
    local function preview(id,name,level,pins,goal)
        if active and active.id==id and active.preview and active.goal==goal then return end
        highlight(id,name,level,true,pins,goal)
    end
    local function leave() if active and active.preview then stop() end end
    local summary=makeSummary(map,bar,preview,leave,host)
    local function refreshLocation()
        if goalLayer and goalLayer.points then goalLayer.Draw(true) end
    end
    local journal=N:MapQuestSidebar(host,{
        preview=preview,leave=leave,stop=stop,
        summary=function(q) summary:Refresh(q) end,
        close=function() if active and active.pins then stop() end end,
        refreshLocation=refreshLocation,
        reindex=function(targets)
            refreshLocation()
            if active then
                active.pins,active.redraw=targets[active.id] or {},nil
                draw()
                if active and DFUI.tempDB.WorldMap.questPulse then layer:Show() end
            end
        end,
        select=function(q,goal)
            N:ClearGoalLocation()
            stop()
            summary:Refresh(q)
            if q.pinned then highlight(q.id,q.name,q.level,false,q.pinned,goal) end
        end,
    })
    local function focus(quiet)
        N:ClearGoalLocation()
        stop()
        if not map:IsShown() then return end
        local db=DFUI.tempDB.WorldMap
        local defer=journal and db.questSidebar
        local q=N:JournalSelection(nil,not defer and db.questSummary and "goals")
        -- GetQuestIDs 的兼容分支会切换选中项。只在明确点击且没有可用 ID 时兜底。
        if q and not quiet and not q.id and supported and DFUI.tempDB.WorldMap.questPulse
            and not N:SkipMapObjectives(nil,q.name) then
            q.id=P.SelectedID(q.index)
        end
        if defer then journal:FollowSelection(q,quiet) else summary:Refresh(q) end
        if q and not quiet then highlight(q.id,q.name,q.level,false) end
    end
    N:After(_G,"QuestLogTitleButton_OnClick",function()
        if map:IsShown() then
            focus((this and this.isHeader) or IsShiftKeyDown() or IsControlKeyDown() or IsAltKeyDown())
        end
    end)
    -- 原生自动追踪到期可能只触发 QuestWatch_Update，没有 QUEST_LOG_UPDATE。
    if journal then
        N:After(_G,"QuestWatch_Update",function()
            if map:IsShown() then journal:ScheduleWatch() end
        end)
    end
    if supported then
        -- pfQuest 可以在延迟更新路线时复用图钉。
        P.BindMap(function() focus() end,function()
            if not map:IsShown() then return end
            -- 侧栏的高亮和任务列表共用下一帧的索引，避免每次节点回收都扫描整张图。
            if active and journal and journal:IsShown() then layer:Hide()
            elseif active and journal then
                active.redraw=true
                layer:SetScript("OnUpdate",pulse)
            elseif active then draw() end
            if journal then journal:Schedule(true) end
        end)
    end
    return supported,draw,stop,summary,journal
end

-- 共用筛选菜单的银框、暗岩底和 Esc 行为。只在打开菜单时读取区域列表。
local function fitLabel(btn,name,width,padding)
    btn:SetWidth(width)
    local short=DFUI.TruncateToWidth(name,width-(padding or 16),btn.label)
    if btn._label or btn.sel then btn.label:SetText(short) else btn:SetLabel(short) end
    btn.fullName=short~=name and name or nil
end

local function travelTip(b)
    HookScript(b,"OnEnter",function()
        if b.fullName then DFUI.tools.ShowPanelTip(b,"ANCHOR_RIGHT",b.fullName) end
    end)
    HookScript(b,"OnLeave",DFUI.tools.LeavePanelTip)
    HookScript(b,"OnHide",DFUI.tools.LeavePanelTip)
    return b
end

local function makeSwitcher(host,reset)
    local anchor=CreateFrame("Frame",nil,host)
    anchor:SetWidth(27) anchor:SetHeight(30)
    anchor:SetFrameLevel(host:GetFrameLevel()+11)
    local toggle=S.NavDrop(anchor)
    toggle:SetAllPoints(anchor)
    local _,cover,menu=DFUI.CreatePanelFilter(anchor,"WorldMapFilter",T.dense,420,toggle)
    function cover:OpenAt(owner)
        menu:ClearAllPoints()
        menu:SetPoint("TOP",owner,"BOTTOM",0,-4)
        self:Open()
    end
    toggle:SetScript("OnClick",function() cover:OpenAt(toggle) end)
    host.regionButton,host.regionMenu=toggle,cover
    local zones,selected,page,pages
    local slots,tabs={},{}
    local count=18
    local caption=menu:CreateFontString(nil,"OVERLAY")
    T.Apply(caption,"note")
    caption:SetPoint("BOTTOM",menu,"BOTTOM",0,16)
    local back,nextPage,showPage
    local function wheel() showPage(page-arg1) end
    local function choose(btn)
        if btn.current then return end
        cover:Hide()
        SetMapZoom(selected,btn.zone)
    end
    showPage=function(index)
        pages=math.max(1,math.ceil(table.getn(zones)/count))
        page=math.max(1,math.min(pages,index))
        local first=(page-1)*count
        local rows=math.min(9,math.ceil(table.getn(zones)/2))
        menu:SetHeight(84+rows*24)
        local current=selected==GetCurrentMapContinent() and GetCurrentMapZone()
        for i=1,count do
            local z=first+i
            local b=slots[i]
            if zones[z] then
                if not b then
                    b=DFUI.CreateSocialRow(menu,{onLeftClick=choose,onWheel=wheel,
                        columns={{name="label",offsetX=8}}})
                    b:SetHeight(23)
                    S.Text(b.label,"rowMain")
                    b.sel:SetVertexColor(.86,.57,.16,.34)
                    b:SetPoint("TOPLEFT",menu,"TOPLEFT",12+math.mod(i-1,2)*200,-44-math.floor((i-1)/2)*24)
                    travelTip(b)
                    slots[i]=b
                end
                b.zone=z
                fitLabel(b,zones[z],196)
                b.current=z==current
                b:SetSelected(b.current)
                b.label:SetTextColor(T.Color("rowMain",b.current and "selected"))
                b:Show()
            elseif b then b:Hide() end
        end
        caption:SetText(page.." / "..pages)
        back:SetEnabledDF(page>1)
        nextPage:SetEnabledDF(page<pages)
    end
    local function selectContinent(btn)
        selected=btn.continent
        zones={GetMapZones(selected)}
        for i,t in ipairs(tabs) do t:SetSelected(i==selected) end
        local current=selected==GetCurrentMapContinent() and GetCurrentMapZone() or 0
        showPage(math.max(1,math.ceil((current or 0)/count)))
    end
    back=DFUI.CreateActionButton(menu,74,DFUI.L("上一页"),function() showPage(page-1) end,20)
    back:SetPoint("BOTTOMLEFT",menu,"BOTTOMLEFT",12,12)
    nextPage=DFUI.CreateActionButton(menu,74,DFUI.L("下一页"),function() showPage(page+1) end,20)
    nextPage:SetPoint("BOTTOMRIGHT",menu,"BOTTOMRIGHT",-12,12)
    menu:EnableMouseWheel(true)
    menu:SetScript("OnMouseWheel",wheel)
    local overview=DFUI.CreateActionButton(menu,88,DFUI.L("大陆全图"),function()
        cover:Hide()
        SetMapZoom(selected)
    end,20)
    overview:SetPoint("TOPRIGHT",menu,"TOPRIGHT",-12,-12)
    function cover:BeforeOpen()
        reset()
        local continents={GetMapContinents()}
        local step=304/math.max(1,table.getn(continents))
        for i,name in ipairs(continents) do
            local b=tabs[i]
            if not b then
                b=DFUI.CreateSubTab(menu,"",step-8)
                b.label=b._label
                b.continent=i
                b:SetScript("OnClick",function() selectContinent(this) end)
                tabs[i]=travelTip(b)
            end
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",menu,"TOPLEFT",12+(i-1)*step,-12)
            fitLabel(b,name,step-8)
            b:RefreshSubTabWidth()
            b:Show()
        end
        for i=table.getn(continents)+1,table.getn(tabs) do tabs[i]:Hide() end
        local c=GetCurrentMapContinent()
        local tab=continents[1] and tabs[continents[c] and c or 1]
        overview:SetEnabledDF(tab~=nil)
        if tab then selectContinent(tab) else zones={} showPage(1) end
    end
    return anchor,cover
end

local function makeHeader(host,button,bar,toggle,pin,reset,refresh)
    local player=S.Button(host,84,DFUI.L("我的位置"),function()
        reset()
        SetMapToCurrentZone()
        if WorldMapFrame_PingPlayerPosition then WorldMapFrame_PingPlayerPosition() end
    end,"locate",T.dense)
    host.locatePlayer=player
    local switch,regionMenu=makeSwitcher(host,reset)
    -- 从右向左固定筛选、标点和玩家定位。查看标点的显隐不移动其他热区。
    local toolGap,dividerGap,locateGap=3,12,6
    pin:SetPoint("RIGHT",toggle,"LEFT",-toolGap,0)
    player:SetPoint("RIGHT",pin,"LEFT",-dividerGap,0)
    host.locatePin:SetPoint("RIGHT",player,"LEFT",-locateGap,0)
    local toolsWidth=toggle:GetWidth()+toolGap+pin:GetWidth()+dividerGap
    local divider=pin:CreateTexture(nil,"ARTWORK")
    divider:SetWidth(1) divider:SetHeight(20)
    divider:SetPoint("CENTER",pin,"LEFT",-dividerGap/2,0)
    divider:SetTexture(unpack(T.questTitle))
    divider:SetAlpha(.65)
    travelTip(player)
    HookScript(host.locatePin,"OnHide",DFUI.tools.LeavePanelTip)

    local path=CreateFrame("Frame","DFUI_WorldMapCrumb",host)
    local centerY=N.mapInsets.navY
    path:SetFrameLevel(host:GetFrameLevel()+6)
    path:SetHeight(30)
    path:EnableMouse(false)
    local rail=S.NavPath(path,host)
    path.rail=rail
    local crumbs,seps={},{}
    local function up(btn)
        if btn.region then regionMenu:OpenAt(host.regionButton) return end
        reset()
        SetMapZoom(btn.continent)
    end
    for i=1,3 do
        local b=travelTip(S.Button(path,100,"",up,"crumb",T.dense))
        crumbs[i]=b
        b:SetFrameLevel(path:GetFrameLevel()+4-i)
        b:SetHeight(30)
        b.navInset=i==1 and 10 or 20
        if rail then S.NavSegment(b,i==1)
        elseif i>1 then
            local sep=path:CreateFontString(nil,"OVERLAY")
            T.Apply(sep,"note",nil,nil,T.title)
            sep:SetText("›")
            sep:SetPoint("LEFT",crumbs[i-1],"RIGHT",3,1)
            seps[i]=sep
        end
    end
    -- 上级文字返回大陆，旁边的小箭头单独展开已有的大陆/区域菜单。
    local continents=S.NavDrop(crumbs[2])
    continents:SetPoint("RIGHT",crumbs[2],"RIGHT",-2,0)
    continents:SetScript("OnClick",function() regionMenu:OpenAt(continents) end)
    local lastC,lastZ,lastWidth,lastReserve,lastDrop,lastScale,lastFold
    local function layout(waypointChanged)
        local c,z=GetCurrentMapContinent(),GetCurrentMapZone()
        local scale=host:GetEffectiveScale()
        local width=math.floor(button:GetWidth()*button:GetEffectiveScale()/scale+.5)
        local drop=P.Dropdown()
        if drop and drop._dfScope then drop=nil end
        -- Unknown pfQuest versions keep their own top-level menu and spacing.
        if drop and not drop._dfHeaderHook then
            drop._dfHeaderHook=true
            local function resize()
                lastWidth=nil
                if WorldMapFrame:IsShown() then layout() end
            end
            HookScript(drop,"OnShow",resize)
            HookScript(drop,"OnHide",resize)
        end
        local ratio=drop and drop:GetEffectiveScale()/scale or 1
        local fold=host.journal and not DFUI.tempDB.WorldMap.questSidebar
        -- 收起日志时，开关独占导航槽外的位置，第三方菜单和工具整组让位。
        local foldWidth=fold and host.journal.toggle:GetWidth()+6 or 0
        local right=8+foldWidth
        local reserve=right
        local styled=drop and drop:IsShown() and P.DropParts()
        local dw=width<840 and 115 or 146
        if styled then reserve=reserve+dw+9
        elseif drop and drop:IsShown() then
            reserve=reserve+math.max(166,math.ceil((drop:GetWidth()-14)*ratio)+6)
        end
        if not waypointChanged and lastWidth==width and lastReserve==reserve and lastC==c and lastZ==z
            and lastDrop==drop and lastScale==ratio and lastFold==fold then return end
        lastWidth,lastReserve,lastC,lastZ,lastDrop,lastScale,lastFold=width,reserve,c,z,drop,ratio,fold
        if drop then
            drop:ClearAllPoints()
            drop:SetPoint("RIGHT",button,"TOPRIGHT",14-right/ratio,centerY/ratio)
            if styled then S.QuestDrop(drop,dw,ratio) end
        end
        toggle:SetPoint("RIGHT",button,"TOPRIGHT",-reserve,centerY)
        local compact=width<840 or width-reserve<640
        local actionWidth=compact and 76 or 88
        fitLabel(player,DFUI.L("我的位置"),actionWidth,16)
        fitLabel(host.locatePin,DFUI.L("查看标点"),actionWidth,16)
        local space=width-reserve-toolsWidth-actionWidth-6
        if host.locatePin:IsShown() then space=space-actionWidth-locateGap end
        local portrait=button:GetEffectiveScale()/scale<.9 and space>=190
        -- 缩小态从窗口左沿 66 起，展开态从地形左沿 8 起。右端留 4 给内框。
        local shift=portrait and 66-N.mapInsets.side or 8
        if host.SetMapPortrait then host:SetMapPortrait(portrait) end
        path:SetPoint("LEFT",button,"TOPLEFT",shift,centerY)
        space=space-shift
        path:SetWidth(math.max(1,space))
        local level=c and c>0 and (z and z>0 and 3 or 2) or 1
        local labels={DFUI.L("世界")}
        if level>=2 then labels[2]=({GetMapContinents()})[c] or DFUI.L("大陆") end
        if level==3 then labels[3]=({GetMapZones(c)})[z] or DFUI.L("区域") end
        -- 箭头绘制在下一段上，不重复计算段间宽度。只为最末端预留一次。
        if rail then rail:SetWidth(width-shift-foldWidth-4) end
        local tail=rail and (level==1 and 15 or 21) or 0
        local padding={level==1 and 50 or 35,53,53}
        local widths,first,used={},level,tail
        for i=level,1,-1 do
            local measured=math.ceil(DFUI.MeasureWidth(labels[i],crumbs[i].label))
            local w=(measured>0 and measured or 60)+padding[i]
            if i==1 then w=math.min(w,113) end
            if i<level and used+w>space then break end
            first=i
            widths[i]=math.max(1,math.min(w,space-used))
            used=used+widths[i]
        end
        if first<=2 and level==3 then continents:Show()
        else continents:Hide() end
        for i,b in ipairs(crumbs) do
            if i>=first and i<=level and space>=tail+66 then
                b:ClearAllPoints()
                if i==first then b:SetPoint("LEFT",path,"LEFT",0,0)
                else b:SetPoint("LEFT",crumbs[i-1],"RIGHT",0,0) end
                b.continent=i==1 and 0 or c
                b.region=i==level
                fitLabel(b,labels[i],widths[i],padding[i])
                b.dfPaintLabel()
                b:Show()
                if seps[i] then
                    if i==first then seps[i]:Hide() else seps[i]:Show() end
                end
            else
                b:Hide()
                if seps[i] then seps[i]:Hide() end
            end
        end
        switch:ClearAllPoints()
        if crumbs[level]:IsShown() then switch:SetPoint("RIGHT",crumbs[level],"RIGHT",-2,0)
        else switch:SetPoint("LEFT",path,"LEFT",0,0) end
        local previous=bar.centerWidth
        bar:LayoutCenter(width)
        if previous and previous~=bar.centerWidth then bar.summary:Refresh() end
        if not waypointChanged then refresh() end
    end
    return layout,regionMenu
end

-- 在同一个菜单内翻页，保留筛选的关闭/ESC 行为，不覆盖 pfQuest 的任务范围菜单。
local function makeLegend(menu,cover,options,reset,supported)
    local page=CreateFrame("Frame",nil,menu)
    page:SetAllPoints(menu)
    local y=12
    local function entry(text,asset,r,g,b)
        local label=page:CreateFontString(nil,"OVERLAY")
        S.Text(label,asset and "rowMain" or "groupTitle")
        label:SetText(text)
        label:SetPoint("TOPLEFT",page,"TOPLEFT",asset and 46 or 15,-y-3)
        if asset then
            local icon=page:CreateTexture(nil,"ARTWORK")
            icon:SetWidth(22) icon:SetHeight(22)
            icon:SetPoint("TOPLEFT",page,"TOPLEFT",15,-y)
            icon:SetTexture(asset)
            if asset==ART.."quest-areas.tga" then N:QuestAreaTile(icon,27) end
            if r then icon:SetVertexColor(r,g,b) end
        end
        y=y+26
    end
    entry(DFUI.L("标点与导航"))
    entry(DFUI.L("个人标点"),ART.."waypoint.tga")
    if DFUI.tempDB.Map.enabled then entry(DFUI.L("小地图导航方向"),ART.."navigation.tga") end
    if N:Own(29) then
        entry(DFUI.L("队伍成员"))
        entry(DFUI.L("小队成员"),ART.."circleparty.tga",.25,.78,1)
        entry(DFUI.L("其他团队成员"),ART.."circleraid.tga",.25,.78,1)
    end
    entry(DFUI.L("探索与任务"))
    entry(DFUI.L("未探索区域"),"Interface\\WorldMap\\WorldMap-MagnifyingGlass")
    if supported then
        if N.MapQuestAreas and N.QuestAreaTile then entry(DFUI.L("蓝色区域 · 任务刷新范围"),ART.."quest-areas.tga") end
        entry(DFUI.L("任务目标高亮"),ART.."quest-ping.tga",1,.82,.18)
    end
    -- 标记是全图操作，和重置 DFUI 筛选分开。复用 pfQuest 的回调及其刷新队列。
    local markers
    if P.Button("buttonClean") and P.Button("buttonReset") then
        markers=CreateFrame("Frame",nil,menu)
        cover.questMarkers=markers
        markers:SetWidth(166) markers:SetHeight(25)
        markers:SetPoint("BOTTOM",menu,"BOTTOM",0,39)
        local function marker(key,title,point,tip)
            local b=S.Button(markers,81,title,function()
                cover:Hide()
                P.Click(key)
            end,nil,T.dense)
            b:SetPoint(point,markers,point,0,0)
            markers[key]=b
            HookScript(b,"OnEnter",function() DFUI.tools.ShowPanelTip(b,"ANCHOR_LEFT",tip) end)
            HookScript(b,"OnLeave",DFUI.tools.LeavePanelTip)
            HookScript(b,"OnHide",DFUI.tools.LeavePanelTip)
        end
        marker("buttonClean",DFUI.L("清空标记"),"LEFT",DFUI.L("清空所有 pfQuest 任务标记"))
        DFUI.SetButtonRole(markers.buttonClean,"danger")
        marker("buttonReset",DFUI.L("重建标记"),"RIGHT",DFUI.L("按当前追踪设置重建所有 pfQuest 任务标记"))
    end
    -- Keep the original four pfQuest actions, trackingmethod and ResetAll.
    local scope=P.Dropdown()
    if scope and pfQuest and pfQuest.mapButton==scope and scope.UpdateMenu and scope.SetParent and P.DropParts() then
        local slot=CreateFrame("Frame",nil,menu)
        slot:SetWidth(166) slot:SetHeight(25)
        slot:SetPoint("BOTTOM",menu,"BOTTOM",0,markers and 68 or 39)
        scope._dfScope=slot
        scope:SetParent(slot)
        scope:ClearAllPoints()
        scope:SetPoint("RIGHT",slot,"RIGHT",14,0)
        local function style() S.QuestDrop(scope,166,scope:GetEffectiveScale()/slot:GetEffectiveScale()) end
        HookScript(scope,"OnShow",style)
        style()
    else scope=nil end
    local toggle
    local function flip(show)
        if scope then
            if show then scope._dfScope:Hide() else scope._dfScope:Show() end
        end
        if markers then
            if show then markers:Hide() else markers:Show() end
        end
        if show then
            for _,cb in ipairs(options) do cb:Hide() end
            reset:Hide()
            page:Show()
            menu:SetHeight(y+48)
            toggle:SetLabel(DFUI.L("返回筛选"))
        else
            page:Hide()
            for _,cb in ipairs(options) do cb:Show() end
            reset:Show()
            menu:SetHeight(54+26*table.getn(options)+(markers and 29 or 0)+(scope and 29 or 0))
            toggle:SetLabel(DFUI.L("地图图例"))
        end
    end
    toggle=DFUI.CreateActionButton(menu,80,DFUI.L("地图图例"),function() flip(not page:IsShown()) end)
    toggle:SetPoint("BOTTOMLEFT",menu,"BOTTOMLEFT",11,10)
    cover.legendButton,cover.legend=toggle,page
    flip(false)
    return flip
end

function N:MapTools(host)
    local map,button=WorldMapFrame,WorldMapButton
    local toggle=S.MapTool(host)
    toggle:SetScript("OnEnter",function() DFUI.tools.ShowPanelTip(toggle,"ANCHOR_LEFT",DFUI.L("筛选")) end)
    toggle:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
    HookScript(toggle,"OnHide",DFUI.tools.LeavePanelTip)
    local _,cover,menu=DFUI.CreatePanelFilter(host,"WorldMapFilter",T.dense,188,toggle)
    HookScript(cover,"OnShow",function() toggle:LockHighlight() end)
    HookScript(cover,"OnHide",function() toggle:UnlockHighlight() end)
    local bar=self:MapFooter(host)
    goalBar=bar
    local pinButton,resetPin,refresh=makeWaypoints(host,button,bar)
    local layout,regionMenu=makeHeader(host,button,bar,toggle,pinButton,resetPin,refresh)
    host.layoutMapHeader=layout
    local supported,redraw,stop,summary,journal=makeFocus(map,button,bar,host)
    local options={}
    local revealOption,markerOption
    function bar.syncReveal()
        local external=N:MapRevealControl()
        local active=DFUI.tempDB.WorldMap.reveal
        if external then active=external:GetChecked() end
        if revealOption then revealOption:SetChecked(active and true or false) end
        if markerOption then
            if active and not external then markerOption:Enable() else markerOption:Disable() end
        end
    end
    local function toggleReveal()
        N:ToggleMapReveal()
        bar.syncReveal()
    end
    local function delegated(cb)
        return (cb.key=="reveal" or cb.key=="markers") and N:MapRevealControl()
    end
    local function set(cb,value)
        if cb.localOption then DFUI:SetTempDB("WorldMap",cb.key,value)
        else DFUI.gui.Settings:Shortcut(cb.module,cb.key,value) end
    end
    local function sync()
        local d=DFUI.tempDB.WorldMap
        for _,cb in ipairs(options) do
            if cb.key~="reveal" then
                cb:SetChecked(DFUI.tempDB[cb.module][cb.key] and true or false)
                if cb.parentKey and not d[cb.parentKey] then cb:Disable() else cb:Enable() end
            end
        end
        bar.syncReveal()
    end
    local function add(key,label,parentKey,localOption,module)
        local cb=S.Checkbox(menu,label,T.dense)
        cb:SetPoint("TOPLEFT",menu,"TOPLEFT",14,-12-26*table.getn(options))
        DFUI.tools.CheckboxArea(cb,6,140,2)
        cb.key,cb.parentKey,cb.localOption,cb.module=key,parentKey,localOption,module or "WorldMap"
        cb:SetScript("OnClick",function()
            if key=="reveal" then toggleReveal() return end
            if delegated(cb) then sync() return end
            set(cb,not DFUI.tempDB[cb.module][key])
            sync()
            if key=="questSummary" then summary:Refresh() return end
            if key~="questPulse" and key~="questAreas" and key~="questSpawnPoints" and key~="questLevel" and key~="questDifficulty" then return end
            if journal and key=="questPulse" then journal:RefreshActions() end
            if journal and (key=="questAreas" or key=="questSpawnPoints") then journal:Schedule(true) end
            if journal and key=="questDifficulty" then journal:Schedule(false) end
            if key=="questLevel" or key=="questDifficulty" then summary:Refresh() end
            redraw()
        end)
        table.insert(options,cb)
        return cb
    end
    if self:Own(10) then
        add("coordinates",DFUI.L("地图坐标"))
        add("cursorCoords",DFUI.L("显示光标坐标"),"coordinates",true)
        add("playerCoords",DFUI.L("显示玩家坐标"),"coordinates",true)
        add("wholeCoords",DFUI.L("坐标取整"),"coordinates",true)
    end
    if DFUI.tempDB.Map.enabled then add("trackWaypoint",DFUI.L("小地图追踪标点"),nil,nil,"Map") end
    if self:Own(29) then add("memberColors",DFUI.L("队友职业色")) end
    revealOption=add("reveal",DFUI.L("显示未探索区域"))
    revealOption:SetScript("OnEnter",function()
        DFUI.tools.ShowPanelTip(revealOption,"ANCHOR_BOTTOM",DFUI.L("显示未探索区域"),
            DFUI.L("预览区域地图的未探索地形，不改变角色探索进度。"),
            N:MapRevealControl() and DFUI.L("当前由 ShaguTweaks-extras 控制。") or DFUI.L("点击可随时恢复探索迷雾。"))
    end)
    revealOption:SetScript("OnLeave",DFUI.tools.LeavePanelTip)
    revealOption:SetScript("OnHide",DFUI.tools.LeavePanelTip)
    markerOption=add("markers",DFUI.L("探索点提示"),"reveal")
    bar.syncReveal()
    add("questSummary",DFUI.L("任务摘要与进度"),nil,true)
    if supported then
        if journal and journal.areas then
            add("questAreas",DFUI.L("任务区域显示"),nil,true)
            add("questSpawnPoints",DFUI.L("显示全部刷新点"),"questAreas",true)
        end
        add("questPulse",DFUI.L("任务目标高亮"),nil,true)
        add("questLevel",DFUI.L("高亮时显示任务等级"),"questPulse",true)
        add("questDifficulty",DFUI.L("按任务难度着色"),nil,true)
    end
    add("terrainZoom",DFUI.L("滚轮放大地形"),nil,true)
    if DFUI.tempDB.WorldMap.windowed then add("mapFade",DFUI.L("移动时淡出地图"),nil,true) end
    local reset=DFUI.CreateActionButton(menu,80,DFUI.L("重置筛选"),function()
        for _,cb in ipairs(options) do
            local value=DFUI.defaults[cb.module][cb.key][1]
            if not delegated(cb) and DFUI.tempDB[cb.module][cb.key]~=value then set(cb,value) end
        end
        sync()
        if journal then journal:RefreshActions() journal:Schedule(true) end
        summary:Refresh()
        redraw()
    end)
    DFUI.SetButtonRole(reset,"danger")
    reset:SetPoint("BOTTOMRIGHT",menu,"BOTTOMRIGHT",-11,10)
    local legend=makeLegend(menu,cover,options,reset,supported)
    function cover:BeforeOpen()
        legend(false)
        resetPin()
        sync()
    end
    if not options[1] then toggle:Hide() end
    local c,z,file=mapKey()
    local function changed()
        if not map:IsShown() then return end
        layout()
        local a,b,f=mapKey()
        if a~=c or b~=z or f~=file then
            c,z,file=a,b,f
            if journal and journal.RareMapChanged then journal:RareMapChanged() end
            if journal then journal:Schedule(true) end
            -- pfQuest 的“显示”可能已完成跳区和定位，地图事件稍后才到达。
            redraw()
            resetPin()
            cover:Hide()
            regionMenu:Hide()
        end
    end
    local events=CreateFrame("Frame",nil,map)
    events:RegisterEvent("WORLD_MAP_UPDATE")
    events:RegisterEvent("QUEST_LOG_UPDATE")
    events:RegisterEvent("PLAYER_LEVEL_UP")
    events:RegisterEvent("QUEST_WATCH_UPDATE")
    if journal then
        events:RegisterEvent("PARTY_MEMBERS_CHANGED")
        events:RegisterEvent("UNIT_QUEST_LOG_CHANGED")
        events:RegisterEvent("UPDATE_FACTION")
    end
    local function refreshQuest()
        events:SetScript("OnUpdate",nil)
        summary:Refresh()
    end
    events:SetScript("OnEvent",function()
        -- 原生 QuestLog_OnEvent 也会在这两个事件中重读详情。仅同步已打开的日志任务。
        if event=="UNIT_QUEST_LOG_CHANGED" or event=="UPDATE_FACTION" then
            if event=="UNIT_QUEST_LOG_CHANGED" and arg1~="player" then return end
            local detail=journal and journal.detail
            if map:IsShown() and detail and detail.quest and detail.quest.index then
                detail.dirty=true
                journal:Schedule(false,DFUI.tempDB.WorldMap.questSummary)
            end
            return
        end
        -- 没有 UpdateNodes 的版本只能在现有地图/任务事件上重新取图钉。
        if journal and map:IsShown() and (event=="WORLD_MAP_UPDATE" or event=="QUEST_LOG_UPDATE")
            and P.HasMap() and not P.HasUpdates() then journal:Schedule(true) end
        if event=="WORLD_MAP_UPDATE" then changed()
        elseif event=="PARTY_MEMBERS_CHANGED" then
            if journal and map:IsShown() then journal:RefreshActions() end
        elseif map:IsShown() then
            local db=DFUI.tempDB.WorldMap
            if journal and db.questSidebar then
                if (event=="QUEST_LOG_UPDATE" or event=="PLAYER_LEVEL_UP") and journal.detail then journal.detail.dirty=true end
                events:SetScript("OnUpdate",nil)
                journal:Schedule(false,db.questSummary)
            elseif db.questSummary then events:SetScript("OnUpdate",refreshQuest) end
        end
    end)
    HookScript(map,"OnShow",function() changed() resetPin() refreshQuest() end)
    HookScript(map,"OnHide",function()
        events:SetScript("OnUpdate",nil)
        cover:Hide() regionMenu:Hide() stop() summary:Hide()
    end)
    if map:IsShown() then layout() refreshQuest() end
end
