-- One alternate page in the existing journal. No quest or waypoint data is replaced.
setfenv(1,DFUI:GetEnv())
local R,T=DFUI.Rares,DFUI.Typography
local nav=DFUI.MapNavigation
local function label(frame,role,point,x,y)
    local text=DFUI.MapStyle.Text(frame:CreateFontString(nil,"OVERLAY"),role)
    text:SetPoint(point,frame,point,x,y)
    return text
end

local function divider(frame,y)
    local line=DFUI.MapStyle.Image(frame,"divider","BACKGROUND",nil,32)
    line:SetPoint("TOPLEFT",frame,"TOPLEFT",9,y)
    line:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-9,y)
    return line
end

local function options(panel)
    local S=DFUI.MapStyle
    local toggle,cover,menu=S.Filter(panel,94,DFUI.L("设置"),266,T.dense)
    toggle:SetPoint("BOTTOMLEFT",panel,"BOTTOMLEFT",12,10)
    menu:ClearAllPoints()
    menu:SetPoint("BOTTOMLEFT",toggle,"TOPLEFT",0,4)
    local controls={}
    local y=12
    local function sync()
        local db=DFUI.tempDB.WorldMap
        for _,b in ipairs(controls) do
            if b.values then
                b.fullValue=b.format(db[b.key])
                b:SetLabel(DFUI.TruncateToWidth(b.fullValue,b:GetWidth()-12,b.label))
            else b:SetChecked(db[b.key]) end
        end
    end
    local function add(key,title,values,format)
        local b
        local caption=DFUI.L(title)
        local function update()
            local value=DFUI.tempDB.WorldMap[key]
            if values then
                local i=1
                while values[i] and values[i]~=value do i=i+1 end
                if arg1=="RightButton" then value=values[i-1] or values[table.getn(values)]
                else value=values[i+1] or values[1] end
            else value=not value end
            DFUI:SetTempDB("WorldMap",key,value)
            if key=="rareEnabled" and not value then R:Reset() end
            if key=="rareAuto" and not value then
                for _,r in pairs(R.active) do r.auto=nil end
            end
            sync()
        end
        local text,width
        if values then
            b=S.Button(menu,100,"",update,nil,T.dense)
            b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            b:SetPoint("TOPRIGHT",menu,"TOPRIGHT",-12,-y)
            b.values,b.format=values,format
            text=label(menu,"rowMain","TOPLEFT",16,-y-5)
            width=menu:GetWidth()-136
            y=y+27
        else
            b=S.Checkbox(menu,caption,T.dense)
            b:SetPoint("TOPLEFT",menu,"TOPLEFT",14,-y)
            text,width=b.label,menu:GetWidth()-50
            DFUI.tools.CheckboxArea(b,4,width+2,1)
            b:SetScript("OnClick",update)
            y=y+25
        end
        text:SetText(DFUI.TruncateToWidth(caption,width,text))
        HookScript(b,"OnEnter",function()
            if text:GetText()~=caption or (values and b.label:GetText()~=b.fullValue) then
                DFUI.tools.ShowPanelTip(b,"ANCHOR_LEFT",caption,b.fullValue)
            end
        end)
        HookScript(b,"OnLeave",DFUI.tools.LeavePanelTip)
        b.key=key
        table.insert(controls,b)
    end
    add("rareEnabled","稀有追踪")
    add("rareNormal","稀有")
    add("rareElite","稀有精英")
    add("rareSound","提示音")
    add("rareFlash","闪光提醒")
    add("rareAuto","脱战无目标时自动选中")
    divider(menu,19-y)
    y=y+8
    add("rareRange","自动选择距离",{20,30,40},function(n) return n..DFUI.L(" 码") end)
    add("rareRepeat","重复提醒间隔",{60,300,600,1800},function(n) return SecondsToTime(n) end)
    add("rareDuration","提醒显示时间",{5,8,12,20},function(n) return SecondsToTime(n) end)
    menu:SetHeight(y+8)
    function cover:BeforeOpen() sync() end
    panel.settings=cover
end
local function makePin()
    local f=CreateFrame("Frame",nil,WorldMapButton)
    f:SetFrameLevel(WorldMapButton:GetFrameLevel()+10)
    f:EnableMouse(false)
    local t=f:CreateTexture(nil,"OVERLAY")
    t:SetAllPoints(f)
    f:Hide()
    function f:Draw(point)
        if not point or point.file~=GetMapInfo() then self:Hide() return end
        local size=point.elite and 33 or 23
        self:SetWidth(size) self:SetHeight(size)
        t:SetTexture(R.Icon(point.elite))
        self:ClearAllPoints()
        self:SetPoint("CENTER",WorldMapButton,"TOPLEFT",point.x*WorldMapButton:GetWidth(),-point.y*WorldMapButton:GetHeight())
        self:Show()
    end
    return f
end
local function matches(row,query)
    if query=="" then return true end
    local kind=DFUI.L(row[3]==2 and "稀有精英" or "稀有")
    return string.find(string.lower(row[4]),query,1,true) or string.find(row[5],query,1,true)
        or string.find(string.lower(R.Name(row)),query,1,true) or string.find(string.lower(kind),query,1,true)
end
local function order(a,b)
    local nearA,nearB=false,false
    for _,r in pairs(R.active) do
        if r.id==a[1] then nearA=true end
        if r.id==b[1] then nearB=true end
    end
    if nearA~=nearB then return nearA end
    if a[2]~=b[2] then return a[2]<b[2] end
    return a[1]<b[1]
end
local function build(side)
    local S=DFUI.MapStyle
    local p=DFUI.CreateRetailInset(side,{levelOffset=20,anchors={0,0,0,0}})
    S.Inset(p)
    S.Set(p.bg,"book")
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    local rowHeight=27
    divider(p,-8)
    local zone=label(p,"groupTitle","TOPLEFT",14,-11)
    local page=label(p,"note","TOPRIGHT",-14,-12)
    p.pageLabel=page
    local msg=label(p,"note","TOP",0,-62)
    msg:SetText(DFUI.L("未收录稀有怪"))
    local previous,nextPage
    local foot=CreateFrame("Frame",nil,p)
    foot:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",0,0)
    foot:SetPoint("BOTTOMRIGHT",p,"BOTTOMRIGHT",0,0)
    foot:SetHeight(72)
    divider(foot,21)
    local current=label(foot,"rowMain","BOTTOMLEFT",14,46)
    local coords=label(foot,"rowSub","BOTTOMRIGHT",-14,46)
    local points=S.Button(foot,133,"",function()
        local i=p.coord+2
        p:Select(p.selected,p.selected[i] and i or 7)
    end,nil,T.secondary)
    points:SetPoint("BOTTOMRIGHT",foot,"BOTTOMRIGHT",-12,40)
    p.points,p.coords=points,coords
    local route=S.Button(p,118,DFUI.L("开始导航"),function()
        if nav.rarePoint then
            nav.rarePoint=nil
        elseif p.point and p.point.file==GetMapInfo() and nav:CanTrack() then
            nav.rarePoint=p.point
        end
        nav:Refresh()
    end,nil,T.dense)
    route:SetPoint("BOTTOMRIGHT",p,"BOTTOMRIGHT",-12,10)
    p.route=route
    function p:Route()
        local can=nav:CanTrack()
        route:SetEnabledDF(nav.rarePoint or (can and self.point))
        route:SetLabel(DFUI.L(nav.rarePoint and "停止导航" or "开始导航"))
        side.rarePin:Draw(self.point or nav.rarePoint)
    end
    HookScript(route,"OnEnter",function()
        if nav.rarePoint or route.dfDisabled then
            DFUI.tools.ShowPanelTip(route,"ANCHOR_LEFT",nav.rarePoint and nav.rarePoint.name or DFUI.L("小地图追踪标点"))
        end
    end)
    HookScript(route,"OnLeave",DFUI.tools.LeavePanelTip)
    function p:Select(row,index)
        self.selected,self.point,self.coord=row,nil,index or 7
        if row then
            local i=self.coord
            local name=R.Name(row)
            self.point={file=self.file,x=row[i]/100,y=row[i+1]/100,name=name,elite=row[3]==2}
            local count=(table.getn(row)-6)/2
            local position=string.format("%.1f, %.1f",row[i],row[i+1])
            local width
            if count>1 then
                coords:Hide()
                points:SetLabel(position.."   "..((i-5)/2).."/"..count)
                points:Show()
                width=points:GetWidth()
            else
                points:Hide()
                coords:SetText(position)
                coords:Show()
                width=DFUI.MeasureWidth(position,coords)
            end
            current:SetText(DFUI.TruncateToWidth(name,side:GetWidth()-38-width,current))
        else
            points:Hide()
            coords:Hide()
            current:SetText("")
        end
        for _,b in ipairs(self.rows) do
            if row and b.row==row then b.wash:Show() else b.wash:Hide() end
        end
        self:Route()
    end
    local function newRow(i)
        local b=CreateFrame("Button",nil,p)
        local y=-36-(i-1)*rowHeight
        b:SetPoint("TOPLEFT",p,"TOPLEFT",9,y)
        b:SetPoint("TOPRIGHT",p,"TOPRIGHT",-9,y)
        b:SetHeight(rowHeight-1)
        b.wash=S.Image(b,"mapSelected","BACKGROUND")
        b.wash:SetAllPoints(b)
        b.wash:SetAlpha(.82)
        local glow=S.Image(b,"shine","BORDER")
        glow:SetAllPoints(b)
        glow:SetBlendMode("ADD")
        glow:SetVertexColor(1,.714,.165,.36)
        glow:Hide()
        b.icon=b:CreateTexture(nil,"ARTWORK")
        b.icon:SetPoint("CENTER",b,"LEFT",13,0)
        b.level=label(b,"rowSub","LEFT",29,-.5)
        b.caption=label(b,"rowMain","LEFT",63,-.5)
        b.status=label(b,"rowSub","RIGHT",-6,-.5)
        b:SetScript("OnClick",function() p:Select(b.row) end)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel",function() p:Page(p.offset-arg1) end)
        local function tip()
            local row=b.row
            if not row then return end
            glow:Show()
            local name=R.Name(row)
            local kind=DFUI.L(row[3]==2 and "稀有精英" or "稀有")
            local info=kind..(name~=row[4] and ("  ·  "..row[4]) or "")
            local interval=DFUI.L("参考刷新间隔").."  "..(row[6]>0 and SecondsToTime(row[6]) or DFUI.L("未知"))
            local status,near,died=R:Status(row,time())
            if died and date then
                status=DFUI.L("确认死亡").."  "..date("%m-%d %H:%M",died)
                if row[6]>0 then
                    status=status.."\n"..DFUI.L("预计刷新").."  "..date("%m-%d %H:%M",died+row[6])
                end
            elseif not near and not died then status=DFUI.L("尚未记录死亡") end
            DFUI.tools.ShowPanelTip(b,"ANCHOR_LEFT",name,info,interval,status)
        end
        b.tip=tip
        b:SetScript("OnEnter",tip)
        local function leave()
            glow:Hide()
            DFUI.tools.LeavePanelTip()
        end
        b:SetScript("OnLeave",leave)
        b:SetScript("OnHide",leave)
        return b
    end
    p.rows={}
    function p:Times()
        local now=time()
        self.stamp=now
        for _,b in ipairs(self.rows) do
            if b.row then
                local status,near,_,clock=R:Status(b.row,now)
                if b.last~=status then
                    b.last=status
                    local value=status
                    if status==DFUI.L("暂无记录") then value="" end
                    -- Reserve a stable column for the timer. Changing seconds never shifts the name.
                    local mode=clock and "timer" or value
                    if b.mode~=mode then
                        b.mode=mode
                        local space=side:GetWidth()-89
                        local width=0
                        if clock then
                            local sample=DFUI.L("预计刷新").."  88:88:88"
                            width=DFUI.MeasureWidth(sample,b.status)
                            b.shortTime=width>space-84
                            if b.shortTime then width=DFUI.MeasureWidth("~88:88:88",b.status) end
                        elseif value~="" then width=DFUI.MeasureWidth(value,b.status) end
                        b.caption:SetText(DFUI.TruncateToWidth(R.Name(b.row),space-width-8,b.caption))
                        b.status:SetTextColor(unpack(near and T.green or clock and T.pale or T.hint))
                        if GameTooltip:IsOwned(b) then b.tip() end
                    end
                    b.status:SetText(clock and b.shortTime and ("~"..clock) or value)
                end
            end
        end
    end
    function p:Page(n,keep)
        local count=table.getn(self.results)
        local pages=math.max(1,math.ceil(count/self.limit))
        if n<1 or n>pages then return end
        self.offset=n
        page:SetText(pages>1 and (self.offset.."/"..pages) or "")
        if count==0 then msg:Show() else msg:Hide() end
        if pages>1 then previous:Show() nextPage:Show() else previous:Hide() nextPage:Hide() end
        previous:SetEnabledDF(self.offset>1)
        nextPage:SetEnabledDF(self.offset<pages)
        for i=1,math.max(self.limit,table.getn(self.rows)) do
            local row=i<=self.limit and self.results[(self.offset-1)*self.limit+i]
            local b=self.rows[i]
            if row then
                if not b then b=newRow(i) self.rows[i]=b end
                b.row,b.last,b.mode=row,nil,nil
                local size=row[3]==2 and 25 or 17
                b.icon:SetTexture(R.Icon(row[3]==2))
                b.icon:SetWidth(size) b.icon:SetHeight(size)
                b.level:SetText("["..row[2].."]")
                b.caption:SetTextColor(unpack(row[3]==2 and T.orange or T.gold))
                b:Show()
            elseif b then b.row=nil b:Hide() end
        end
        self:Times()
        if keep then self:Select(keep,self.coord)
        else self:Select(self.rows[1] and self.rows[1].row) end
    end
    previous=S.Button(p,22,"‹",function() p:Page(p.offset-1) end,nil,T.dense)
    nextPage=S.Button(p,22,"›",function() p:Page(p.offset+1) end,nil,T.dense)
    previous:SetPoint("TOPRIGHT",p,"TOPRIGHT",-86,-7)
    nextPage:SetPoint("TOPRIGHT",p,"TOPRIGHT",-60,-7)
    p:SetScript("OnMouseWheel",function() p:Page(p.offset-arg1) end)
    function p:Refresh()
        local file=GetMapInfo()
        local query=string.lower(side.search:GetText() or "")
        self.file,self.results=file,{}
        self.limit=math.max(1,math.floor((side.height-36-foot:GetHeight())/rowHeight))
        local z=GetCurrentMapZone()
        local c=GetCurrentMapContinent()
        local name=c and c>0 and z and z>0 and ({GetMapZones(c)})[z] or DFUI.L("稀有追踪")
        zone:SetText(DFUI.TruncateToWidth(name,side:GetWidth()-128,zone))
        for _,row in ipairs(R.spawns[file] or {}) do
            if matches(row,query) then table.insert(self.results,row) end
        end
        table.sort(self.results,order)
        local text=DFUI.L("稀有").." "..table.getn(self.results)
        side.rareCount:SetText(DFUI.MeasureWidth(text,side.rareCount)>55 and tostring(table.getn(self.results)) or text)
        -- Reopening or resizing can change the page size and nearby-first order.
        for i,row in ipairs(self.results) do
            if row==self.selected then
                self:Page(math.ceil(i/self.limit),row)
                return
            end
        end
        self:Page(1)
    end
    local elapsed=0
    p:SetScript("OnUpdate",function()
        elapsed=elapsed+arg1
        if elapsed>=1 then
            elapsed=0
            if time()~=p.stamp then p:Times() end
        end
    end)
    options(p)
    return p
end

function R:Attach(side,hint,total)
    local toggle=CreateFrame("Button",nil,side)
    side.rareToggle=toggle
    toggle:SetFrameLevel(side:GetFrameLevel()+9)
    toggle:SetWidth(25) toggle:SetHeight(25)
    toggle:SetPoint("RIGHT",side,"TOPRIGHT",-65,side.headerY)
    local star=toggle:CreateTexture(nil,"ARTWORK")
    star:SetAllPoints(toggle)
    star:SetTexture(self.Icon(false))
    local mark=DFUI.MapButtonFeedback(toggle,"OVERLAY")
    side.rarePin=makePin()
    side.rareCount=DFUI.MapStyle.Text(side:CreateFontString(nil,"OVERLAY"),"note")
    side.rareCount:SetPoint("RIGHT",side,"TOPRIGHT",-5,side.headerY)
    side.rareCount:Hide()
    local search=side.search
    function side:SetRare(open)
        if (not open)==(not self.rareOpen) then return end
        search:ClearFocus()
        self:ClearInteraction()
        if open then
            self:Back(true)
            self.list:Hide()
            self.taskQuery=search:GetText() or ""
            self.rareOpen=true
            self.rarePanel=self.rarePanel or build(self)
            total:Hide() self.rareCount:Show()
            hint:SetText(DFUI.L("搜索稀有怪"))
            search:SetText(self.rareQuery or "")
            self.rarePanel:Show()
            self.rarePanel:Refresh()
        else
            self.rareQuery=search:GetText()
            self.rareOpen=nil
            self.rarePanel.settings:Hide()
            self.rarePanel:Hide()
            self.list:Show()
            total:Show() self.rareCount:Hide()
            hint:SetText(DFUI.L("搜索任务或目标"))
            search:SetText(self.taskQuery or "")
            self.taskQuery=nil
            self.rarePin:Draw(nav.rarePoint)
        end
        mark(open)
    end
    toggle:SetScript("OnClick",function() side:SetRare(not side.rareOpen) end)
    HookScript(toggle,"OnEnter",function()
        DFUI.tools.ShowPanelTip(toggle,"ANCHOR_LEFT",DFUI.L(side.rareOpen and "地图和任务日志" or "稀有追踪"))
    end)
    HookScript(toggle,"OnLeave",DFUI.tools.LeavePanelTip)
    function side:RareMapChanged()
        if self.rareOpen then self.rarePanel:Refresh() else self.rarePin:Draw(nav.rarePoint) end
    end
end
