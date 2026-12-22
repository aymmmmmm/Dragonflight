-- 1.12 没有原版任务边界。对 pfQuest 当前可见的刷新点分片，任务、路线和命中区仍归 pfQuest。
setfenv(1,DFUI:GetEnv())
local P=DFUI.MapQuestCompat
local N,T=DFUI.Tweaks,DFUI.Typography
local art=DFUI:GetInfoOrCons("media").."map\\"
local cols,rows,stride=96,64,128
local neighbors={-1,1,-128,128,-129,-127,127,129}
local maxTiles,maxRegions=512,32
local function clamp(v,a,b) return math.min(b,math.max(a,v)) end

-- 10.1 QuestPOI_UpdateNumericStyleTextures：普通任务使用圆形底和两套数字。
-- 本地编号可超过图集的 25 个数字，此时保留同一个编号并用文字绘制。
local function numericBadge(parent,size)
    local sheet=art.."ui-questpoi-numbericons.blp"
    local icon=parent:CreateTexture(nil,"BORDER")
    local glow=parent:CreateTexture(nil,"BACKGROUND")
    if not DFUI.TrySetTexture(icon,sheet) or not DFUI.TrySetTexture(glow,art.."ui-questpoi-iconglow.blp") then
        icon:Hide() glow:Hide()
        return false
    end
    local digits=parent:CreateTexture(nil,"OVERLAY")
    local inner=parent:CreateTexture(nil,"ARTWORK")
    digits:SetTexture(sheet) inner:SetTexture(sheet)
    inner:SetTexCoord(.625,.75,.375,.5)
    inner:SetBlendMode("ADD")
    glow:SetBlendMode("ADD")
    for _,part in ipairs({icon,glow,digits,inner}) do
        local w=part==glow and size*50/32 or size
        part:SetWidth(w) part:SetHeight(w)
        part:SetPoint("CENTER",parent,"CENTER",0,0)
        part:Hide()
    end
    local text=parent:CreateFontString(nil,"OVERLAY")
    text:SetFont(T.face,size>=34 and 11 or 10,"")
    text:Hide()
    function parent:PaintBadge(number,active,down,hover)
        if self.badgeNumber==number and self.chosen==active and self.down==down and self.hovered==hover then return end
        self.badgeNumber,self.chosen,self.down,self.hovered=number,active,down,hover
        local u,v=down and .375 or .5,active and .375 or .875
        icon:SetTexCoord(u,u+.125,v,v+.125)
        icon:Show()
        if active then glow:Show() else glow:Hide() end
        if hover then inner:Show() else inner:Hide() end
        local x,y=down and 1 or 0,down and -1 or 0
        if number>=1 and number<=25 then
            u=math.mod(number-1,8)/8
            v=math.floor((number-1)/8)/8+(active and 0 or .5)
            digits:SetTexCoord(u,u+.125,v,v+.125)
            digits:SetPoint("CENTER",parent,"CENTER",x,y)
            text:Hide() digits:Show()
        else
            text:SetText(tostring(number))
            if active then text:SetTextColor(.12,.06,.02) else text:SetTextColor(1,.84,.18) end
            text:SetPoint("CENTER",parent,"CENTER",x,y)
            digits:Hide() text:Show()
        end
    end
    return true
end

function N:QuestBadge(parent,size)
    -- 热重载尚未识别新文件时仍保留原来的图钉与任务联动。
    if numericBadge(parent,size) then return end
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
    t:SetAlpha(lit and 1 or .78)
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
    local sets,focus,over,hoverPin,hoverID,questPins
    local used,count=0,0
    layer.badges,layer.regions=badges,{}
    local function restore(texture,alpha)
        if texture:GetAlpha()==0 then texture:SetAlpha(alpha) end
    end
    function layer:Clear()
        if used==0 and count==0 and not sets then return end
        for texture,alpha in pairs(muted) do restore(texture,alpha) end
        for i=1,used do tiles[i]:Hide() end
        for i=1,count do badges[i]:Hide() end
        used,count,muted,sets,over,hoverPin=0,0,{},nil,nil,nil
        self.regions,focus,hoverID,questPins={},nil,nil,nil
    end
    function layer:Begin()
        self:Clear()
        if DFUI.tempDB.WorldMap.questAreas and P.Log() and (GetCurrentMapZone() or 0)>0 then
            sets,questPins={},{}
            return true
        end
    end
    function layer:Add(pin)
        if not sets then return end
        local id,index,title,x,y=P.AreaPoint(pin)
        if not id then
            -- 交接任务图标保留原始位置与点击权，只在本轮布局中避让。
            if pin:GetAlpha()~=0 then
                for _,_,meta in P.Nodes(pin) do
                    local kind=meta.QTYPE
                    if kind=="NPC_START" or kind=="NPC_END" or kind=="OBJECT_START" or kind=="OBJECT_END" then
                        local px,py=tonumber(meta.x),tonumber(meta.y)
                        if px and py and px>=0 and px<=100 and py>=0 and py<=100 then
                            table.insert(questPins,{x=px*button:GetWidth()/100,y=py*button:GetHeight()/100})
                            break
                        end
                    end
                end
            end
            return
        end
        local set=sets[id]
        if not set then
            set={id=id,index=index,title=title,cells={},vertices={},seeds={},n=0}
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
        local focused=focus==id
        local hover=focused and (over or hoverID or layer.preview) and true or false
        -- 同一编号可以包含多块区域。选中保留金色编号，目标预览只点亮命中的轮廓。
        local pointed=focused and (over or (hoverPin and region.byPin[hoverPin]))
        local filtered=focused and layer.active==id and not over and not hoverID and region.filtered
        region.lit=false
        for _,b in ipairs(region.markers) do
            local match=(not pointed or pointed==b) and (not filtered or b.matches)
            local lit=(chosen or focused) and match or false
            if b.lit~=lit then
                b.lit=lit
                for i=b.tileFirst,b.tileLast do
                    local t=region.tiles[i]
                    N:QuestAreaTile(t,t.mask,lit)
                end
            end
            if lit then region.lit=true end
            b:PaintBadge(region.number,chosen,b.pressed,hover and match or false)
        end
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
    function layer:Focus(id,preview,targets)
        local region=self.regions[id]
        if region then
            region.filtered=targets~=nil
            if targets then
                for _,b in ipairs(region.markers) do b.matches=false end
                for _,pin in ipairs(targets) do
                    local marker=region.byPin[pin]
                    if marker then marker.matches=true end
                end
            end
        end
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
        local prior=hoverPin and P.Texture(hoverPin)
        if prior and muted[prior] then prior:SetAlpha(0) end
        hoverPin,hoverID=nil,nil
        if pin then
            local tex=P.Texture(pin)
            if tex and muted[tex] then restore(tex,muted[tex]) end
            local best
            for _,id in P.Nodes(pin) do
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
            if free then
                for _,p in ipairs(questPins) do
                    if math.abs(x-p.x)<23 and math.abs(y-p.y)<27 then
                        free=false
                        break
                    end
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
        local first=table.getn(region.tiles)+1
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
        b.tileFirst,b.tileLast,b.lit,b.matches=first,table.getn(region.tiles),false,false
        b.cx,b.cy,b.id,b.title,b.number=x,y,set.id,set.title,number
        b:SetPoint("CENTER",button,"TOPLEFT",x,-y)
        b.pressed=nil
        b:PaintBadge(number,false,nil,false)
        b:Show()
        table.insert(region.markers,b)
        for _,p in ipairs(points) do
            region.byPin[p]=b
            local tex=P.Texture(p)
            if tex and not muted[tex] then
                muted[tex]=tex:GetAlpha()
                tex:SetAlpha(0)
            end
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
        sets,questPins=nil,nil
        focus=nil
        if self.selected then state(self.selected) end
        highlight()
    end
    return layer
end
