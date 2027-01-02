-- 1.12 没有原版任务边界。对 pfQuest 当前可见的刷新点分片，任务、路线和命中区仍归 pfQuest。
setfenv(1,DFUI:GetEnv())
local P=DFUI.MapQuestCompat
local N,T=DFUI.Tweaks,DFUI.Typography
local art=DFUI:GetInfoOrCons("media").."map\\"
local cols,rows,stride=96,64,128
local maxTiles=512
local function clamp(v,a,b) return math.min(b,math.max(a,v)) end

-- 1.12 没有战役分类。地图、日志和追踪栏统一使用 10.1 QuestCampaignMapIcons
-- 的盾底、内外光和按下态。NumberIcons 只取透明数字，不取圆形底图。
function N:QuestBadge(parent,size,tracker)
    local shield=art.."quest-poi.tga"
    local function sprite(level,w,x,y,len)
        local t=parent:CreateTexture(nil,level)
        t:SetWidth(w) t:SetHeight(w)
        t:SetPoint("CENTER",parent,"CENTER",0,0)
        if x then
            t:SetTexture(shield)
            t:SetTexCoord(x/256,(x+len)/256,y/128,(y+len)/128)
        end
        return t
    end
    local outer=sprite("BACKGROUND",tracker and 50 or size*1.5,1,1,64)
    local icon=sprite("BORDER",size,67,69,32)
    local mark=tracker and sprite("ARTWORK",size,67,35,32)
    local inner=sprite(tracker and "OVERLAY" or "ARTWORK",size,1,67,32)
    local digit=sprite("OVERLAY",size)
    local numbers=DFUI.TrySetTexture(digit,art.."ui-questpoi-numbericons.blp")
    outer:SetBlendMode("ADD")
    inner:SetBlendMode("ADD")
    outer:SetAlpha(.55)
    inner:SetAlpha(.55)
    local text=parent:CreateFontString(nil,"OVERLAY")
    T.Apply(text,size>=32 and "count" or "stack")
    function parent:PaintBadge(number,active,down,hover,turnIn)
        if self.badgeNumber==number and self.chosen==active and self.down==down
            and self.hovered==hover and self.badgeTurnIn==turnIn then return end
        self.badgeNumber,self.chosen,self.down,self.hovered,self.badgeTurnIn=number,active,down,hover,turnIn
        local x,y=67,69
        if down then x,y=101,active and 35 or 1
        elseif active then x,y=101,69 end
        icon:SetTexCoord(x/256,(x+32)/256,y/128,(y+32)/128)
        local dx,dy=down and 1 or 0,down and -1 or 0
        if mark and turnIn then
            mark:SetPoint("CENTER",parent,"CENTER",dx,dy)
            mark:Show() digit:Hide() text:Hide()
        elseif numbers and type(number)=="number" and number>=1 and number<=25 then
            local i=number-1
            local u,v=math.mod(i,8)/8,(active and 0 or .5)+math.floor(i/8)/8
            digit:SetTexCoord(u,u+1/8,v,v+1/8)
            digit:SetPoint("CENTER",parent,"CENTER",dx,dy)
            digit:Show() text:Hide()
        else
            digit:Hide()
            text:SetText(tostring(number))
            text:SetPoint("CENTER",parent,"CENTER",dx,dy+1)
            if active then text:SetTextColor(0,0,0) else text:SetTextColor(unpack(T.gold)) end
            text:Show()
        end
        if mark and not turnIn then mark:Hide() end
        if active then outer:Show() else outer:Hide() end
        if hover then inner:Show() else inner:Hide() end
    end
    return outer,icon,digit,inner,mark
end

-- 3×3 邻域的 512 种二次样条拼片，采样端点位于像素中心，避免相邻图块串色。
function N:QuestAreaTile(t,m)
    if t.mask==m then return end
    -- 10.1 始终使用 Inside / Outside。图集中已含 128 / 192 的透明度，
    -- 选中和悬停由盾牌内外光区分，不再给轮廓叠金色或二次降透明度。
    t.mask=m
    t:SetAlpha(1)
    local x=math.mod(m,32)*16+1.5
    local y=math.floor(m/32)*16+1.5
    t:SetTexCoord(x/512,(x+13)/512,y/512,(y+13)/512)
end

local offsets={129,128,127,1,0,-1,-127,-128,-129}
local bits={1,2,4,8,16,32,64,128,256}
-- 所有距离均按 3:2 的地图归一化，窗口尺寸、字号变化不改变分组和编号。
local function before(a,b)
    if a[2]==b[2] then return a[1]<b[1] end
    return a[2]<b[2]
end
local function distance(a,b)
    local x,y=a.x-b.x,a.y-b.y
    return x*x+y*y
end
local function largest(a,b)
    if a.size~=b.size then return a.size>b.size end
    if a.rep.x==b.rep.x and a.rep.y==b.rep.y then return (a.key or "")<(b.key or "") end
    return before(a.rep,b.rep)
end

-- 输入为单项目标的百分比坐标。相同坐标只计一次密度，保留每个原始命中对象。
-- 只允许密集核心相连；边缘点只能归属一个核心，稀疏点链不能跨越空地搭桥。
function P.QuestSites(points)
    local ordered,cells,nodes,sites={},{},{},{}
    for _,p in ipairs(points) do table.insert(ordered,p) end
    table.sort(ordered,before)
    -- 大量坐标挤在同一个小格时，按 1/4 格累计密度。用格内第一个真实坐标
    -- 参与邻域计算，重复坐标不加权，所有原始按钮都参与恢复和目标命中。
    local compact=table.getn(ordered)>128 and {}
    local prev,last
    for _,p in ipairs(ordered) do
        local extra=p.pin
        if not last or p[1]~=last[1] or p[2]~=last[2] then
            local x,y=p[1]*cols/100,p[2]*rows/100
            local cell=compact and math.floor(x*4)+stride*4*math.floor(y*4)
            prev=compact and compact[cell]
            if prev then
                prev.weight=prev.weight+1
            else
                local k=math.floor(x/4)+stride*math.floor(y/4)
                prev={p[1],p[2],x=x,y=y,cell=k,pin=p.pin,degree=0,weight=1}
                if compact then compact[cell]=prev end
                if not cells[k] then cells[k]={} end
                table.insert(cells[k],prev)
                table.insert(nodes,prev)
                extra=nil
            end
            last=p
        end
        if extra then
            if not prev.extra then prev.extra={} end
            table.insert(prev.extra,extra)
        end
    end
    local function nearby(point,visit)
        for _,d in ipairs(offsets) do
            local cell=cells[point.cell+d]
            if cell then
                for _,p in ipairs(cell) do
                    local r=distance(point,p)
                    if r<=16 then visit(p,r) end
                end
            end
        end
    end
    for _,p in ipairs(nodes) do
        nearby(p,function(other,r)
            if r<=6.25 then p.degree=p.degree+other.weight end
        end)
    end
    local function attach(site,p)
        p.site=site
        table.insert(site.points,p)
    end
    local function create(p,dense)
        local site={points={},dense=dense}
        table.insert(sites,site)
        attach(site,p)
        return site
    end
    for _,p in ipairs(nodes) do
        if not p.site and p.degree>=4 then
            local site=create(p,true)
            local head=1
            while site.points[head] do
                local core=site.points[head]
                head=head+1
                nearby(core,function(other,r)
                    if not other.site and other.degree>=4 and
                        (r<=9 or (core.degree>=6 and other.degree>=6 and r<=12.25)) then
                        other.link=core
                        attach(site,other)
                    end
                end)
            end
        end
    end
    for _,p in ipairs(nodes) do
        if not p.site then
            local best,dist
            nearby(p,function(other,r)
                if other.degree>=4 and r<=6.25 and (not dist or r<dist) then best,dist=other,r end
            end)
            if best then attach(best.site,p) end
        end
    end
    for _,p in ipairs(nodes) do
        if not p.site then
            local site=create(p,false)
            nearby(p,function(other,r)
                if not other.site and r<=6.25 then attach(site,other) end
            end)
        end
    end
    for _,site in ipairs(sites) do
        local center={x=0,y=0}
        site.size=0
        for _,p in ipairs(site.points) do
            site.size=site.size+p.weight
            center.x,center.y=center.x+p.x*p.weight,center.y+p.y*p.weight
        end
        center.x,center.y=center.x/site.size,center.y/site.size
        -- 只在真实点中挑选代表点，优先密度、其次中心距离，绝不把指引移到空隙。
        local best,middle
        for _,p in ipairs(site.points) do
            if not best or p.degree>best.degree or (p.degree==best.degree and
                distance(center,p)<distance(center,best)) then best=p end
            if p.degree>=4 and (not middle or distance(center,p)<distance(center,middle)) then middle=p end
            p.site=nil
        end
        site.rep=best
        site.center=middle or best
    end
    table.sort(sites,largest)
    return sites
end

-- 同一块轮廓的完整和简化版本都来自真实点及已通过密度检查的短连接。
-- 粗网格沿用相同半径，不扩大覆盖范围去填两个营地之间的空白。
local horizontal={[7]=true,[56]=true,[63]=true,[448]=true,[504]=true,[511]=true}
local vertical={[73]=true,[146]=true,[219]=true,[292]=true,[438]=true}
local fringe={[1]=true,[4]=true,[64]=true,[256]=true}
local function outline(site,step)
    if site[step] then return site[step] end
    local vertices,masks,spans={},{},{}
    local width,height=cols/step,rows/step
    local function stamp(x,y,radius)
        x,y=x/step,y/step
        local ix,iy=math.floor(x),math.floor(y)
        for j=math.max(0,iy-1),math.min(height-1,iy+1) do
            for i=math.max(0,ix-1),math.min(width-1,ix+1) do
                local dx,dy=i+.5-x,j+.5-y
                if (dx*dx+dy*dy)*step*step<=radius then vertices[i+stride*j]=true end
            end
        end
    end
    for _,p in ipairs(site.points) do
        stamp(p.x,p.y,p.degree>=4 and 2.25 or 2)
        if p.link then stamp((p.x+p.link.x)/2,(p.y+p.link.y)/2,2) end
    end
    -- 只闭合单格小孔，不做全图膨胀。
    local holes={}
    for k in pairs(vertices) do
        local m=k+1
        if not vertices[m] and vertices[m+1] and vertices[m-stride] and vertices[m+stride] then
            holes[m]=true
        end
    end
    for k in pairs(holes) do vertices[k]=true end
    for k in pairs(vertices) do
        for i,d in ipairs(offsets) do masks[k+d]=(masks[k+d] or 0)+bits[i] end
    end
    for k,m in pairs(masks) do
        local x,y=math.mod(k,stride),math.floor(k/stride)
        if x>=0 and x<width and y>=0 and y<height then
            local across,down=horizontal[m],vertical[m]
            if not fringe[m] and not (across and x>0 and masks[k-1]==m)
                and not (down and y>0 and masks[k-stride]==m) then
                local w,h=1,1
                while across and x+w<width and masks[k+w]==m do w=w+1 end
                while down and y+h<height and masks[k+h*stride]==m do h=h+1 end
                table.insert(spans,{x=x*step,y=y*step,w=w*step,h=h*step,m=m})
            end
        end
    end
    site[step]=spans
    return spans
end

local function order(a,b)
    if a.index==b.index then return a.id<b.id end
    return a.index<b.index
end

function N:MapQuestAreas(button,side)
    local layer=CreateFrame("Frame",nil,button)
    layer:SetAllPoints(button)
    layer:SetFrameLevel(button:GetFrameLevel()+2)
    layer:EnableMouse(false)
    local tiles,badges,muted={},{},{}
    local sets,over,hoverPin,hoverID,questPins,spawnPins,updateAnchor
    local used,count=0,0
    local drawn,location={},nil
    local redrawing,clearing
    layer.badges,layer.regions=badges,{}
    -- 仅恢复本层最后写入的透明度，不撤销 pfQuest 或其他插件随后的修改。
    local function mute(pin,hide)
        local tex=P.Texture(pin)
        if not tex then return end
        local alpha=muted[tex]
        if hide then
            if not alpha then muted[tex]=tex:GetAlpha() tex:SetAlpha(0) end
        elseif alpha then
            if tex:GetAlpha()==0 then tex:SetAlpha(alpha) end
            muted[tex]=nil
        end
    end
    function layer:Clear()
        clearing=true
        for tex,alpha in pairs(muted) do
            if tex:GetAlpha()==0 then tex:SetAlpha(alpha) end
        end
        for i=1,used do tiles[i]:Hide() end
        for i=1,count do badges[i]:Hide() end
        used,count,muted,sets,over,hoverPin=0,0,{},nil,nil,nil
        self.regions,drawn,hoverID,questPins,spawnPins={},{},nil,nil,nil
        self.active,self.preview,self.watched,self.tileCount=nil,nil,nil,0
        clearing=nil
    end
    function layer:Begin()
        self:Clear()
        if DFUI.tempDB.WorldMap.questAreas and P.Log() and (GetCurrentMapZone() or 0)>0
            and button:GetWidth()>0 and button:GetHeight()>0 then
            sets,questPins,spawnPins={},{},{}
            return true
        end
    end
    function layer:Add(pin)
        if not sets then return end
        local id,index,title,x,y,meta=P.AreaPoint(pin)
        if not id then
            -- 交接、共享、稀有和自定义图钉只参与避让，保留原始贴图与点击权。
            if pin:GetAlpha()~=0 then
                for _,_,node in P.Nodes(pin) do
                    local px,py=tonumber(node.x),tonumber(node.y)
                    if px and py and px>=0 and px<=100 and py>=0 and py<=100 then
                        table.insert(questPins,{x=px*button:GetWidth()/100,y=py*button:GetHeight()/100})
                        break
                    end
                end
            end
            return
        end
        local set=sets[id]
        table.insert(spawnPins,{x=x*button:GetWidth()/100,y=y*button:GetHeight()/100})
        if not set then
            set={id=id,index=index,title=title,goals={},sites={},byPin={},tiles={},markers={}}
            sets[id]=set
        end
        local key,items=P.AreaGoal(meta)
        local goal=set.goals[key]
        if not goal then
            goal={points={},item=items,monster={}}
            set.goals[key]=goal
        end
        if type(meta.spawn)=="string" then goal.monster[meta.spawn]=true end
        table.insert(goal.points,{x,y,pin=pin})
    end

    local function showRep(site,show)
        if site.visible==show then return end
        site.visible=show
        local pin=site.rep.pin
        if pin~=hoverPin and not DFUI.tempDB.WorldMap.questSpawnPoints then mute(pin,not show) end
    end
    local function primary()
        if layer.regions[layer.selected] then return layer.selected end
        return layer.watched
    end
    local function paint(region)
        local b=region.badge
        if not b then return end
        local id=region.id
        local chosen=((location and location.id) or layer.detailID or primary())==id
        local hover=over==b or hoverID==id or (layer.active==id and layer.preview) or false
        b.lit=region.lit
        b:PaintBadge(region.number,chosen,b.pressed,hover)
        b:SetAlpha(layer.detailID and layer.detailID~=id and not hover and .42 or 1)
    end
    local function draw(region,site)
        local spans=site[site.step]
        local sx,sy=button:GetWidth()/cols,button:GetHeight()/rows
        for _,s in ipairs(spans) do
            used=used+1
            local t=tiles[used]
            if not t then
                t=layer:CreateTexture(nil,"ARTWORK")
                t:SetTexture(art.."quest-areas.tga")
                tiles[used]=t
            end
            N:QuestAreaTile(t,s.m)
            t:SetPoint("TOPLEFT",button,"TOPLEFT",s.x*sx,-s.y*sy)
            t:SetWidth(s.w*sx) t:SetHeight(s.h*sy)
            t:Show()
            table.insert(region.tiles,t)
        end
    end
    local function matches(site,filter)
        if not filter then return true end
        local names=site.goal[filter.kind]
        if names and filter.name and names[filter.name] then return true end
        return filter.sites and filter.sites[site] or false
    end
    -- 优先让每一片都有完整轮廓，再把剩余拼片分给较大的区域。避免前一片
    -- 多用几十个拼片，后几片只能退回散点。预算最终只限制绘制，不裁掉索引。
    local function budget(sites)
        local left=maxTiles-used
        for _,site in ipairs(sites) do left=left-table.getn(outline(site,1)) end
        if left>=0 then
            for _,site in ipairs(sites) do site.step=1 end
            return
        end
        left=maxTiles-used
        for _,site in ipairs(sites) do
            local step=table.getn(outline(site,2))<table.getn(site[1]) and 2 or 1
            local cost=table.getn(site[step])
            if cost<=left then site.step=step left=left-cost end
        end
        for _,site in ipairs(sites) do
            if site.step==2 then
                local cost=table.getn(site[1])-table.getn(site[2])
                if cost<=left then site.step=1 left=left-cost end
            end
        end
    end
    -- 整项任务预览时，只合并相邻的装饰提示，不能用这些距离去连接轮廓。
    -- 具体目标、鼠标指向和“全部刷新点”仍保留精确位置。
    local function distinct(site,shown)
        for _,other in ipairs(shown) do
            if site.goal==other.goal and distance(site.rep,other.rep)<36 then return false end
        end
        return true
    end
    local function render(region,pointed,filter)
        if not region or drawn[region] then return end
        drawn[region]=true
        region.lit=false
        local dense={}
        for _,site in ipairs(region.sites) do
            site.lit=(not pointed or pointed==site) and matches(site,filter)
            site.step=nil
            if site.lit then
                region.lit=true
                if site.dense then table.insert(dense,site) end
            end
        end
        budget(dense)
        local shown={}
        for _,site in ipairs(region.sites) do
            if site.step then draw(region,site) end
            site.hint=site.lit and (site.dense or filter~=nil or distinct(site,shown))
            if site.hint then table.insert(shown,site) end
            showRep(site,site.hint and not site.step or not region.badge and site==region.sites[1])
        end
        paint(region)
    end
    local function highlight()
        if clearing or redrawing then return end
        redrawing=true
        local old,previous=drawn,used
        drawn,used={},0
        for region in pairs(old) do region.tiles={} end
        local id=(over and over.id) or hoverID or layer.active
        local target=layer.regions[id]
        local pointed=target and hoverPin and target.byPin[hoverPin]
        local filter
        if not over and not hoverID and target then filter=target.filter end
        render(target,pointed,filter)
        if location then
            render(layer.regions[location.id],nil,location)
        else
            render(layer.regions[layer.detailID or primary()])
        end
        for region in pairs(old) do
            if not drawn[region] then
                region.lit=false
                for _,site in ipairs(region.sites) do
                    site.step,site.lit,site.hint=nil,false,false
                    showRep(site,not region.badge and site==region.sites[1])
                end
                paint(region)
            end
        end
        for i=used+1,previous do tiles[i]:Hide() end
        layer.tileCount=used
        redrawing=nil
    end
    function layer:Focus(id,preview,targets,kind,name)
        local prior=self.regions[self.active]
        local region=self.regions[id]
        if region then
            region.filter=nil
            if targets then
                local sites={}
                for _,pin in ipairs(targets) do
                    local site=region.byPin[pin]
                    if site then sites[site]=true end
                end
                region.filter={sites=sites,kind=kind,name=name}
            end
        end
        self.active,self.preview=id,preview
        if prior and prior~=region then updateAnchor(prior) end
        if region then updateAnchor(region) end
        highlight()
    end
    function layer:Select(id)
        if self.selected==id then return end
        local old=self.regions[primary()]
        self.selected=id
        if old then paint(old) end
        highlight()
    end
    -- 1.12 无 supertracked ID。无本图选中项时，沿用原生追踪顺序中首个可见任务。
    function layer:RefreshWatch(defer)
        local first
        if GetNumQuestWatches and GetQuestIndexForWatch then
            for i=1,GetNumQuestWatches() or 0 do
                local index=GetQuestIndexForWatch(i)
                for id,region in pairs(self.regions) do
                    if region.index==index then first=id break end
                end
                if first then break end
            end
        end
        if self.watched==first then return end
        self.watched=first
        if not defer then highlight() end
    end
    function layer:Detail(id)
        if self.detailID==id then return end
        self.detailID=id
        for _,region in pairs(self.regions) do paint(region) end
        highlight()
    end
    function layer:Hover(pin)
        if pin==hoverPin then return end
        local previous=self.regions[hoverID]
        if hoverPin then
            local region=self.regions[hoverID]
            local site=region and region.byPin[hoverPin]
            if site and not (site.rep.pin==hoverPin and site.visible) and not DFUI.tempDB.WorldMap.questSpawnPoints then
                mute(hoverPin,true)
            end
        end
        hoverPin,hoverID=nil,nil
        if pin then
            local best
            for _,id in P.Nodes(pin) do
                local r=self.regions[id]
                if r and (not best or r.number<best.number or id==self.selected) then
                    hoverPin,hoverID,best=pin,id,r
                    if id==self.selected then break end
                end
            end
            if best and best.byPin[pin] then mute(pin,false) end
        end
        local region=self.regions[hoverID]
        if previous and previous~=region then updateAnchor(previous) end
        if region then updateAnchor(region) end
        highlight()
    end
    local function marker()
        local b=CreateFrame("Button",nil,layer)
        b:SetWidth(23) b:SetHeight(26)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        N:QuestBadge(b,32)
        b:SetScript("OnEnter",function()
            over=b
            highlight()
            if not side:AreaHover(b.id,b) then
                DFUI.tools.ShowPanelTip(b,"ANCHOR_LEFT",b.title,DFUI.L("左键查看详情  ·  右键更多操作"),DFUI.L("Shift + 左键切换追踪"))
            end
        end)
        local function leave()
            b.pressed=nil
            if over==b then
                over=nil
                highlight()
                side:AreaHover(nil)
                DFUI.tools.LeavePanelTip()
            end
            if b.down and not clearing then paint(layer.regions[b.id]) end
        end
        b:SetScript("OnLeave",leave)
        b:SetScript("OnHide",leave)
        b:SetScript("OnMouseDown",function() b.pressed=true paint(layer.regions[b.id]) end)
        b:SetScript("OnMouseUp",function() b.pressed=nil paint(layer.regions[b.id]) end)
        b:SetScript("OnClick",function() side:AreaClick(b,b.id,arg1) end)
        return b
    end

    -- 只有其他编号、交接、聚合及特殊图钉可以把编号挤出当前位置。
    -- 隐藏的刷新点仍有鼠标命中区，优先在同一片范围内找一处空隙。
    local function free(x,y,except)
        for i=1,count do
            local b=badges[i]
            if b~=except and math.abs(x-b.cx)<25 and math.abs(y-b.cy)<28 then return false end
        end
        for _,p in ipairs(questPins) do
            if math.abs(x-p.x)<23 and math.abs(y-p.y)<27 then return false end
        end
        return true
    end

    local near={{0,-1},{-1,0},{1,0},{0,1},{-1,-1},{1,-1},{-1,1},{1,1}}
    local function anchor(point,except,site)
        local w,h=button:GetWidth(),button:GetHeight()
        local center=site and site.center or point
        local cx=clamp(center[1]*w/100,16,w-16)
        local cy=clamp(center[2]*h/100,16,h-16)
        local dense=site and site.dense and not DFUI.tempDB.WorldMap.questSpawnPoints
            and not (hoverPin and except and layer.regions[except.id].byPin[hoverPin]==site)
        -- pfQuest 世界地图普通点默认宽 14，中心错开 8 个 UI 单位即可。
        local radius=dense and 8 or 19
        local bestX,bestY,cost
        local function try(x,y)
            x,y=clamp(x,16,w-16),clamp(y,16,h-16)
            local dx,dy=x-cx,y-cy
            local score=dx*dx+dy*dy
            if (cost and score>=cost) or not free(x,y,except) then return end
            for _,p in ipairs(spawnPins) do
                if math.abs(x-p.x)<radius and math.abs(y-p.y)<radius then
                    -- 普通点的避让只影响就近选位，不能累加为整格、两格的位移。
                    score=score+(dense and 15*15 or radius*radius*3)
                    break
                end
            end
            if not cost or score<cost then bestX,bestY,cost=x,y,score end
        end
        local function around(x,y)
            for _,d in ipairs(near) do try(x+d[1]*radius,y+d[2]*radius) end
            try(x,y)
        end
        around(cx,cy)
        if dense and (not cost or cost>radius*radius) then
            -- 只在同一分区的真实刷新点附近补选，避免凹形区域落在空心处。
            for _,p in ipairs(site.points) do
                local x,y=p[1]*w/100,p[2]*h/100
                if math.abs(x-cx)<=32 and math.abs(y-cy)<=32 then around(x,y) end
                if cost and cost<=radius*radius then break end
            end
        end
        if not cost then
            -- 中心被可交互图标完全占满时才退到相邻一格。边角以夹紧后的坐标为准。
            for _,d in ipairs(near) do try(cx+d[1]*25,cy+d[2]*28) end
        end
        return bestX,bestY
    end

    local function place(b,x,y)
        b.cx,b.cy=x,y
        b:SetPoint("CENTER",button,"TOPLEFT",x,-y)
    end
    -- 单目标预览和点击定位共用主编号。离开预览先恢复点击目标，再回到任务锚点。
    updateAnchor=function(region)
        local b=region.badge
        if not b then return end
        local filter=layer.active==region.id and region.filter
        local point,target
        region.primary=region.home
        if hoverPin and region.byPin[hoverPin] then
            target=region.byPin[hoverPin]
        elseif filter then
            for _,site in ipairs(region.sites) do
                if matches(site,filter) then
                    target=site
                    break
                end
            end
        elseif location and location.id==region.id then
            point=location.point
            -- 定位数据来自完整坐标库，画面可能只剩下部分目标。只复用实际命中的分区。
            if point then
                for _,site in ipairs(region.sites) do
                    if matches(site,location) then
                        for _,p in ipairs(site.points) do
                            if math.abs(point[1]-p[1])<.3 and math.abs(point[2]-p[2])<.4 then
                                target=site
                                break
                            end
                        end
                        if target then break end
                    end
                end
            end
        end
        if target then
            region.primary=target
            point=target~=region.home and target.rep or nil
        end
        if point then
            local x,y=anchor(point,b,target)
            if x then place(b,x,y) return end
        end
        place(b,b.homeX,b.homeY)
    end
    function layer:Locate(id,kind,name,point)
        local old=location and self.regions[location.id]
        location=id and {id=id,kind=kind,name=name,point=point} or nil
        if old then updateAnchor(old) paint(old) end
        local region=self.regions[id]
        if region and region~=old then updateAnchor(region) end
        highlight()
        return region and region.badge
    end
    function layer:Finish()
        if not sets then return end
        local list={}
        for _,set in pairs(sets) do table.insert(list,set) end
        table.sort(list,order)
        for number,region in ipairs(list) do
            region.number,region.lit=number,false
            self.regions[region.id]=region
            for key,goal in pairs(region.goals) do
                for _,site in ipairs(P.QuestSites(goal.points)) do
                    site.key,site.goal=key,goal
                    table.insert(region.sites,site)
                end
                goal.points=nil
            end
            table.sort(region.sites,largest)
            local function index(pin,site)
                region.byPin[pin]=site
                if not DFUI.tempDB.WorldMap.questSpawnPoints then mute(pin,true) end
            end
            for _,site in ipairs(region.sites) do
                for _,p in ipairs(site.points) do
                    index(p.pin,site)
                    if p.extra then for _,pin in ipairs(p.extra) do index(pin,site) end end
                end
            end
            for _,site in ipairs(region.sites) do
                local x,y=anchor(site.rep,nil,site)
                if x then
                    count=count+1
                    local b=badges[count] or marker()
                    badges[count]=b
                    b.id,b.title,b.number,b.pressed=region.id,region.title,number,nil
                    b.homeX,b.homeY=x,y
                    place(b,x,y)
                    region.badge,region.primary,region.home=b,site,site
                    region.markers[1]=b
                    paint(region)
                    b:Show()
                    break
                end
            end
            if not region.badge then showRep(region.sites[1],true) end
        end
        sets=nil
        self:RefreshWatch(true)
        if location then self:Locate(location.id,location.kind,location.name,location.point)
        else highlight() end
    end
    return layer
end
