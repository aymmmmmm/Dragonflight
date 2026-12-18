-- 1.12 没有原版任务边界。对 pfQuest 当前可见的刷新点分片，任务、路线和命中区仍归 pfQuest。
setfenv(1,DFUI:GetEnv())
local N,T=DFUI.Tweaks,DFUI.Typography
local art=DFUI:GetInfoOrCons("media").."map\\"
local cols,rows,stride=96,64,128
local neighbors={-1,1,-128,128,-129,-127,127,129}
local maxTiles,maxRegions=512,32
local function clamp(v,a,b) return math.min(b,math.max(a,v)) end

-- 10.1 UiTextureAtlas 1555，普通、按下和选中任务编号的盾牌。
function N:QuestBadge(parent,size)
    local function sprite(level,w,x,y,len)
        local t=parent:CreateTexture(nil,level)
        t:SetTexture(art.."quest-poi.tga")
        t:SetWidth(w) t:SetHeight(w)
        t:SetPoint("CENTER",parent,"CENTER",0,0)
        if x then
            t:SetTexCoord(x/256,(x+len)/256,y/128,(y+len)/128)
            t:SetBlendMode("ADD")
            t:SetAlpha(.55)
            t:Hide()
        end
        return t
    end
    local outer=sprite("BACKGROUND",size*(size>34 and 1.52 or 1.2),1,1,64)
    local icon=sprite("BORDER",size)
    local inner=sprite("ARTWORK",size,1,67,32)
    local text=parent:CreateFontString(nil,"OVERLAY")
    text:SetFont(T.face,size>=32 and 12 or 10,"OUTLINE")
    function parent:PaintBadge(number,active,down,hover)
        if self.badgeNumber~=number then
            text:SetText(tostring(number))
            self.badgeNumber=number
        elseif self.chosen==active and self.down==down and self.hovered==hover then return end
        self.chosen,self.down,self.hovered=active,down,hover
        local x,y=67,69
        if down then x,y=101,active and 35 or 1
        elseif active then x,y=101,69 end
        icon:SetTexCoord(x/256,(x+32)/256,y/128,(y+32)/128)
        text:SetPoint("CENTER",parent,"CENTER",down and 1 or 0,down and 0 or 1)
        if active then outer:Show() else outer:Hide() end
        if hover then inner:Show() else inner:Hide() end
        if active or hover then text:SetTextColor(1,1,.85) else text:SetTextColor(1,.86,.38) end
    end
end

-- 3×3 邻域的 512 种二次样条拼片，采样端点位于像素中心，避免相邻图块串色。
function N:QuestAreaTile(t,m,lit)
    if t.mask==m and t.lit==lit then return end
    t.mask,t.lit=m,lit
    local x=math.mod(m,32)*16+1.5
    local y=math.floor(m/32)*16+1.5+(lit and 256 or 0)
    t:SetTexCoord(x/512,(x+13)/512,y/512,(y+13)/512)
end

local offsets={129,128,127,1,0,-1,-127,-128,-129}
local bits={1,2,4,8,16,32,64,128,256}
local function component(set,seed)
    local queue,points,masks={seed},{},{}
    local head,tail=1,1
    set.vertices[seed]=nil
    while head<=tail do
        local k=queue[head]
        head=head+1
        local bucket=set.cells[k]
        if bucket then
            for _,p in ipairs(bucket) do table.insert(points,p) end
        end
        for i,d in ipairs(offsets) do
            masks[k+d]=(masks[k+d] or 0)+bits[i]
        end
        for _,d in ipairs(neighbors) do
            local v=k+d
            if set.vertices[v] then
                set.vertices[v]=nil
                tail=tail+1
                queue[tail]=v
            end
        end
    end
    return points,masks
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
    local sets,focus,over,hoverPin,hoverID
    local used,count=0,0
    layer.badges,layer.regions=badges,{}
    local function restore(pin,alpha)
        if pin.tex and pin.tex:GetAlpha()==0 then pin.tex:SetAlpha(alpha) end
    end
    function layer:Clear()
        if used==0 and count==0 and not sets then return end
        for pin,alpha in pairs(muted) do restore(pin,alpha) end
        for i=1,used do tiles[i]:Hide() end
        for i=1,count do badges[i]:Hide() end
        used,count,muted,sets,over,hoverPin=0,0,{},nil,nil,nil
        self.regions,focus,hoverID={},nil,nil
    end
    function layer:Begin()
        self:Clear()
        if DFUI.tempDB.WorldMap.questAreas and pfQuest and pfQuest.questlog and (GetCurrentMapZone() or 0)>0 then
            sets={}
            return true
        end
    end
    function layer:Add(pin)
        if not sets or not pin.tex or pin.texture or pin.cluster or pin.arrow or pin.func or pin.icon or pin:GetAlpha()==0
            or (pin.pic and pin.pic:IsShown()) or pin:GetScript("OnClick")~=pfMap.NodeClick then return end
        local first,meta=next(pin.node)
        if not first or next(pin.node,first) or not meta or meta.texture or meta.cluster or not meta.questid
            or (meta.addon and meta.addon~="PFQUEST") or (meta.QTYPE and not string.find(meta.QTYPE,"OBJECTIVE",1,true)) then return end
        local id=tonumber(meta.questid)
        local log=id and pfQuest.questlog[id]
        if not log or not log.qlogid or not log.title then return end
        local x,y=tonumber(meta.x),tonumber(meta.y)
        if not x or not y or x<0 or x>100 or y<0 or y>100 then return end
        local set=sets[id]
        if not set then
            set={id=id,index=log.qlogid,title=log.title,cells={},vertices={},seeds={},n=0}
            sets[id]=set
        end
        -- 用客户端地图的宽高比建网格。只记录有点的格子，悬停无需再查坐标库。
        local gx,gy=math.min(cols-.0001,x*cols/100),math.min(rows-.0001,y*rows/100)
        local ix,iy=math.floor(gx),math.floor(gy)
        local k=ix+stride*iy
        if not set.cells[k] then
            set.cells[k]={}
            table.insert(set.seeds,k)
        end
        for j=math.max(0,iy-1),math.min(rows-1,iy+1) do
            local dy=j+.5-gy
            for i=math.max(0,ix-1),math.min(cols-1,ix+1) do
                local dx=i+.5-gx
                if dx*dx+dy*dy<=2.2 then set.vertices[i+j*stride]=true end
            end
        end
        table.insert(set.cells[k],pin)
        set.n=set.n+1
    end

    local function state(id)
        local region=layer.regions[id]
        if not region then return end
        local chosen=layer.selected==id
        local lit=chosen or focus==id
        local hover=focus==id and (over or hoverID or layer.preview) and true or false
        if region.lit~=lit then
            region.lit=lit
            for _,t in ipairs(region.tiles) do N:QuestAreaTile(t,t.mask,lit) end
        end
        for _,b in ipairs(region.markers) do b:PaintBadge(region.number,chosen,b.pressed,hover) end
    end
    local function highlight()
        local prev=focus
        focus=(over and over.id) or hoverID or layer.active
        if prev==focus then
            if focus then state(focus) end
            return
        end
        if prev then state(prev) end
        if focus then state(focus) end
    end
    function layer:Focus(id,preview)
        self.active,self.preview=id,preview
        highlight()
    end
    function layer:Select(id)
        local prev=self.selected
        if prev==id then return end
        self.selected=id
        if prev then state(prev) end
        if id then state(id) end
    end
    function layer:Hover(pin)
        if hoverPin and muted[hoverPin] then hoverPin.tex:SetAlpha(0) end
        hoverPin,hoverID=nil,nil
        if pin and type(pin.node)=="table" then
            if muted[pin] then restore(pin,muted[pin]) end
            local best
            for _,meta in pairs(pin.node) do
                local id=tonumber(meta.questid)
                local r=self.regions[id]
                if r and (not best or r.number<best.number or id==self.selected) then
                    hoverPin,hoverID,best=pin,id,r
                    if id==self.selected then break end
                end
            end
        end
        highlight()
    end
    local function marker()
        local b=CreateFrame("Button",nil,layer)
        b:SetWidth(23) b:SetHeight(26)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        N:QuestBadge(b,38)
        b:SetScript("OnEnter",function()
            over=b
            highlight()
            if not side:AreaHover(b.id,b) then
                DFUI.tools.ShowPanelTip(b,"ANCHOR_LEFT",b.title,"左键查看详情  ·  右键更多操作","Shift + 左键切换追踪")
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
            if b.down then state(b.id) end
        end
        b:SetScript("OnLeave",leave)
        b:SetScript("OnHide",leave)
        b:SetScript("OnMouseDown",function() b.pressed=true state(b.id) end)
        b:SetScript("OnMouseUp",function() b.pressed=nil state(b.id) end)
        b:SetScript("OnClick",function() side:AreaClick(b,b.id,arg1) end)
        return b
    end

    -- 靠边时向其余方向尝试，每次重新检查所有已落位的编号。
    local shifts={{0,0},{-1,0},{1,0},{0,-1},{0,1},{-1,-1},{1,-1},{-1,1},{1,1},
        {-2,0},{2,0},{0,-2},{0,2},{-2,-1},{2,-1},{-2,1},{2,1}}
    local function position(cx,cy)
        for _,d in ipairs(shifts) do
            local x=clamp(cx+d[1]*27,16,button:GetWidth()-16)
            local y=clamp(cy+d[2]*29,16,button:GetHeight()-16)
            local free=true
            for i=1,count do
                if math.abs(x-badges[i].cx)<25 and math.abs(y-badges[i].cy)<28 then
                    free=false
                    break
                end
            end
            if free then return x,y end
        end
    end

    -- 图形超出预算时保留整组原始点，不留下只有部分轮廓的区域。
    local function draw(set,points,masks,number)
        local sx,sy=button:GetWidth()/cols,button:GetHeight()/rows
        local spans={}
        local top,left,right=rows,cols,0
        for k,m in pairs(masks) do
            local x,y=math.mod(k,stride),math.floor(k/stride)
            if x>=0 and x<cols and y>=0 and y<rows then
                if math.mod(math.floor(m/16),2)==1 then
                    if y<top then top,left,right=y,x,x
                    elseif y==top then left,right=math.min(left,x),math.max(right,x) end
                end
                local flat=m==511 or m==7 or m==56 or m==63 or m==448 or m==504
                if not flat or x==0 or masks[k-1]~=m then
                    local span=1
                    while flat and x+span<cols and masks[k+span]==m do span=span+1 end
                    table.insert(spans,{x=x,y=y,w=span,m=m})
                    if used+table.getn(spans)>maxTiles then return end
                end
            end
        end
        if not spans[1] then return end
        local mid=(left+right)/2
        local anchor=left
        for i=left+1,right do
            local m=masks[top*stride+i]
            if m and math.mod(math.floor(m/16),2)==1 and math.abs(i-mid)<math.abs(anchor-mid) then anchor=i end
        end
        local x,y=position((anchor+.5)*sx,top*sy-6)
        if not x then return end
        local region=layer.regions[set.id]
        if not region then
            region={number=number,tiles={},markers={},byPin={},lit=false}
            layer.regions[set.id]=region
        end
        for _,s in ipairs(spans) do
            used=used+1
            local t=tiles[used]
            if not t then
                t=layer:CreateTexture(nil,"ARTWORK")
                t:SetTexture(art.."quest-areas.tga")
                tiles[used]=t
            end
            N:QuestAreaTile(t,s.m,false)
            t:SetPoint("TOPLEFT",button,"TOPLEFT",s.x*sx,-s.y*sy)
            t:SetWidth(s.w*sx) t:SetHeight(sy)
            t:Show()
            table.insert(region.tiles,t)
        end
        count=count+1
        local b=badges[count] or marker()
        badges[count]=b
        b.cx,b.cy,b.id,b.title,b.number=x,y,set.id,set.title,number
        b:SetPoint("CENTER",button,"TOPLEFT",x,-y)
        b.pressed=nil
        b:PaintBadge(number,false,nil,false)
        b:Show()
        table.insert(region.markers,b)
        for _,p in ipairs(points) do
            region.byPin[p]=b
            muted[p]=p.tex:GetAlpha()
            p.tex:SetAlpha(0)
        end
    end
    function layer:Finish()
        if not sets then return end
        local list={}
        for _,set in pairs(sets) do if set.n>=4 then table.insert(list,set) end end
        table.sort(list,order)
        local number=1
        for _,set in ipairs(list) do
            table.sort(set.seeds)
            for _,seed in ipairs(set.seeds) do
                if count>=maxRegions or used>=maxTiles then break end
                if set.vertices[seed] then
                    local points,masks=component(set,seed)
                    if points[4] then draw(set,points,masks,number) end
                end
            end
            if self.regions[set.id] then number=number+1 end
        end
        sets=nil
        focus=nil
        if self.selected then state(self.selected) end
        highlight()
    end
    return layer
end
