-- The raid cells and native unit buttons retain their original click bindings.
local D,R,T,L=DFUI.Dispel,DFUI.Raid,DFUI.Typography,DFUI.L
local atlas=DFUI:GetInfoOrCons("tex").."dispel.tga"
function D.Art(t,x,y,w,h)
    t:SetTexture(atlas)
    t:SetTexCoord(x/512,(x+w)/512,y/512,(y+h)/512)
    return t
end
local pageSize=5
local function size(f,w,h)
    f:SetWidth(w) f:SetHeight(h)
end
local function label(b,x,y,w,h,role,s,right)
    local f=b:CreateFontString(nil,"OVERLAY")
    f:SetPoint("TOPLEFT",b,"TOPLEFT",x,y)
    size(f,w,h)
    f:SetJustifyH(right and "RIGHT" or "LEFT")
    f:SetJustifyV("MIDDLE")
    T.Apply(f,role,nil,nil,s)
    f.base=s
    local _,_,flags=f:GetFont()
    f.flags=flags or ""
    return f
end
local function write(f,text)
    if f.value==text then return end
    f.value=text
    local width=f:GetWidth()
    if width then f:SetFont(T.face,T.Fit(text,width,T.face,f.base,f.flags,9),f.flags) end
    f:SetText(text)
end
-- Raid-FrameHighlights has separate mouseover and target strips.
local function paintEdge(b,bright,nextUp)
    local state=bright and 1 or nextUp and 2 or 0
    if b.edgeState==state then return end
    b.edgeState=state
    if not b.outline then
        b.outline=b:CreateTexture(nil,"OVERLAY")
        b.outline:SetAllPoints(b)
    end
    if state==0 then b.outline:Hide() return end
    D.Art(b.outline,300,bright and 368 or 404,72,36)
    b.outline:Show()
end
local function key()
    return GetBindingKey and GetBindingKey("DFUI_DISPEL")
end
local function effect(a)
    local name=a.name or L(D.school[a.kind][1])
    if a.count and a.count>1 then name=name.." ×"..a.count end
    if a.ends then
        local left=math.ceil(a.ends-GetTime())
        if left>0 then name=name.."  "..left.."s" end
    end
    return name
end
local function hint(row)
    if row.reason then return L(row.reason) end
    if row==D.first and key() then return key().."  "..(row.priority and L("优先驱散") or row.ability.name) end
    if row.priority then return L("优先驱散") end
    if row.unknown then return L("距离未知") end
    return row.ability.name
end
local function tip(b)
    local row=b.row
    if not row then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    GameTooltip:SetText(row.name,1,.83,.41)
    for _,a in ipairs(row.all) do
        local c=D.school[a.kind]
        GameTooltip:AddLine(effect(a).."  ·  "..L(c[1]),c[2],c[3],c[4])
    end
    if row.reason then
        GameTooltip:AddLine(L(row.reason),1,.47,.35)
        if row.reason=="禁止驱散" then
            GameTooltip:AddLine(L("清除该效果可能伤害队友，已锁定相关法术。"),1,.8,.5,1)
        end
    else
        GameTooltip:AddLine(row.ability.name,1,1,.9)
        if row.priority then GameTooltip:AddLine(L("优先驱散"),1,.78,.28) end
        if row.unknown then GameTooltip:AddLine(L("距离未知"),.8,.8,.8) end
        if row==D.first then GameTooltip:AddLine(L("驱散下一位成员").."  "..(key() or ""),1,.83,.41) end
    end
    GameTooltip:Show()
end
local function cell(row)
    local b=R.units and R.units[row.unit]
    if b and b.member==row.name and R:Valid(b) and b:IsVisible()
        and (not b.guid or not row.guid or b.guid==row.guid) then return b end
end
function D:Link()
    local hovered=self.hover and self.hover.row
    if not hovered and self.byUnit and R.hover and R:Valid(R.hover) then hovered=self.byUnit[R.hover.unit] end
    if self.queue then
        for _,b in ipairs(self.queue.lines) do
            if b.row then paintEdge(b,b.row==hovered,b.row==self.first) end
        end
    end
    -- Overlays have no mouse input. Recheck the live mapping after grid layout.
    for i=1,2 do
        local row=hovered
        if i==1 then row=self.first end
        local anchor=row and cell(row)
        local mark=self.marks[i]
        if anchor and (i==2 or row~=hovered) then
            if not mark then
                mark=CreateFrame("Frame",nil,anchor)
                mark:EnableMouse(false)
                self.marks[i]=mark
            end
            if mark.anchor~=anchor then
                mark:ClearAllPoints()
                mark:SetParent(anchor)
                mark:SetAllPoints(anchor)
                mark.anchor=anchor
            end
            mark:SetFrameLevel(anchor:GetFrameLevel()+6)
            paintEdge(mark,i==2,true)
            mark:Show()
        elseif mark then mark:Hide() end
    end
end
D.marks={}
function R.dispelLink()
    if D.live and D.rows[1] then D:Link() end
end
local function leave(b)
    if D.hover==b then
        D.hover=nil
        if GameTooltip:IsOwned(b) then GameTooltip:Hide() end
        D:Link()
    end
end
local function create(parent,inline,w,h)
    local b=CreateFrame("Button",nil,parent)
    b.inline=inline
    size(b,w,h)
    local icon=b:CreateTexture(nil,"ARTWORK")
    local inset=inline and 2 or 5
    icon:SetPoint("TOPLEFT",b,"TOPLEFT",inset,-inset)
    size(icon,h-2*inset,h-2*inset)
    icon:SetTexCoord(.07,.93,.07,.93)
    b.icon=icon
    b.rim=b:CreateTexture(nil,"OVERLAY")
    if inline then
        local art=DFUI.ActionButtonArt
        b.rim:SetTexture(art.path)
        b.rim:SetPoint("TOPLEFT",b,"TOPLEFT",1,-1)
        size(b.rim,(w-2)*46/45,h-2)
        b.rim:SetTexCoord(unpack(art.normal))
        b.hot=b:CreateTexture(nil,"OVERLAY")
        b.hot:SetTexture(art.path)
        b.hot:SetAllPoints(b.rim)
        b.hot:SetTexCoord(unpack(art.hover))
        b.hot:SetBlendMode("ADD")
        b.hot:Hide()
        b.key=label(b,0,0,w-2,13,"button",11,true)
        b.key:SetTextColor(unpack(T.warm))
        if w==28 then
            b.info=label(b,w+5,0,96,16,"button",12)
            b.detail=label(b,w+5,-16,106,14,"note",11)
        else
            b.info=label(b,-3,-h-1,80,15,"button",11)
            b.detail=label(b,-3,-h-16,90,14,"note",11)
        end

    else
        D.Art(b.rim,380,368,34,34)
        b.rim:SetAllPoints(icon)
        b.title=label(b,40,-3,121,16,"body",13)
        b.group=label(b,163,-3,w-170,16,"note",11,true)
        b.detail=label(b,40,-20,112,15,"note",11)
        b.info=label(b,154,-20,w-161,15,"button",11,true)
    end
    b:RegisterForClicks("LeftButtonUp")
    b:SetScript("OnEnter",function()
        D.hover=this
        tip(this)
        if inline then paintEdge(this,true) this.hot:Show() end
        D:Link()
    end)
    b:SetScript("OnLeave",function()
        if inline then paintEdge(this,false,this.row==D.first) this.hot:Hide() end
        leave(this)
    end)
    b:SetScript("OnHide",function()
        this.press=nil
        leave(this)
    end)
    b:SetScript("OnMouseDown",function()
        if arg1=="LeftButton" then
            this.press=this.row
            if inline and this.row and not this.row.reason then
                this.rim:SetTexCoord(unpack(DFUI.ActionButtonArt.down))
            end
        end
    end)
    b:SetScript("OnMouseUp",function()
        if inline then this.rim:SetTexCoord(unpack(DFUI.ActionButtonArt.normal)) end
    end)
    b:SetScript("OnClick",function()
        local held=this.press
        this.press=nil
        if held and this:IsVisible() and D.Same(held,this.row) then D:Activate(held) end
    end)
    return b
end
local function render(b,row)
    local same=D.Same(b.row,row)
    if not same then
        b.press=nil
        if b.inline then b.rim:SetTexCoord(unpack(DFUI.ActionButtonArt.normal)) end
    end
    b.row=row
    if not row then
        leave(b)
        if b.inline then b.hot:Hide() end
        b:Hide()
        return
    end
    local a=row.aura
    local tint=D.school[a.kind]
    local ability=row.ability or D.primary
    b.icon:SetTexture(b.inline and ability and ability.icon or a.texture)
    local lum=row.reason and .43 or 1
    b.icon:SetVertexColor(lum,lum,lum)
    if not b.inline then
        b.rim:SetVertexColor(tint[2],tint[3],tint[4])
        write(b.title,row.name)
        write(b.group,row.group and string.format(L("第 %d 队"),row.group) or "")
    end
    write(b.detail,effect(a))
    b.detail:SetTextColor(tint[2],tint[3],tint[4])
    if b.inline then
        write(b.key,row==D.first and key() or "")
        write(b.info,row.reason and L(row.reason) or row.ability.name)
    else write(b.info,hint(row)) end
    b.info:SetTextColor(unpack(row.reason=="禁止驱散" and T.red or row.reason and T.light or T.pale))
    paintEdge(b,D.hover==b,row==D.first)
    b:Show()
    if D.hover==b and GameTooltip:IsOwned(b) then tip(b) end
end
local queueID="DFUIDispelQueue"
-- The HUD owns an explicitly saved position. Older characters still use
-- their title-drag position until the first HUD edit.
local function storePosition(pos)
    if DFUI_FRAMEPOS and DFUI_FRAMEPOS[queueID] then
        DFUI_FRAMEPOS[queueID]=pos
        local editor=DFUI.Interaction and DFUI.Interaction.editor
        local lib=editor and editor:CurrentLibrary()
        if lib and type(lib.positions)=="table" then lib.positions[queueID]=pos end
        if lib and type(lib.meta)=="table" and type(lib.meta.links)=="table" then lib.meta.links[queueID]=nil end
    elseif pos then
        if not DFUI_CharacterDB then _G.DFUI_CharacterDB={} end
        DFUI_CharacterDB.dispelPos=pos
    end
end
function D:ResetQueuePosition()
    storePosition(nil)
    if DFUI_CharacterDB then DFUI_CharacterDB.dispelPos=nil end
    if self.queue then self.queue.placed=nil end
end
local function stop(q)
    if not q.moving then return end
    q:StopMovingOrSizing()
    q.moving=nil
    local x,y=DFUI:RelativeOffset(q,UIParent,"TOPLEFT")
    if x and y then
        local s=DFUI:UIParentToFrameScale(q)
        storePosition({point="TOPLEFT",ox=x/s,oy=y/s})
    end
end
local function flip()
    if D.queue.editing then return end
    D.page=math.max(1,math.min(D.pages,D.page-(arg1>0 and 1 or -1)))
    D:Paint()
end
local function wheel(f)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",flip)
end
local function makeQueue()
    local q=CreateFrame("Frame",queueID,UIParent)
    q:SetWidth(242)
    q:SetFrameStrata("MEDIUM")
    DFUI.CreateRetailInset(q,{anchors={0,0,0,0},levelOffset=0}):Show()
    q:SetMovable(true)
    q:SetClampedToScreen(true)
    q:SetScript("OnHide",function() stop(q) end)
    wheel(q)
    local head=CreateFrame("Button",nil,q)
    head:SetPoint("TOPLEFT",q,"TOPLEFT",5,-2)
    size(head,232,25)
    head:RegisterForDrag("LeftButton")
    head:SetScript("OnDragStart",function()
        if not q.editing then q.moving=true q:StartMoving() end
    end)
    head:SetScript("OnDragStop",function() stop(q) end)
    head:SetScript("OnEnter",function()
        GameTooltip:SetOwner(this,"ANCHOR_RIGHT")
        GameTooltip:SetText(L("驱散助手"),1,.84,.5)
        GameTooltip:AddLine(L("拖动标题移动，滚轮翻页"),1,1,1)
        GameTooltip:Show()
    end)
    head:SetScript("OnLeave",function() if GameTooltip:IsOwned(this) then GameTooltip:Hide() end end)
    wheel(head)
    q.head=head
    q.heading=label(head,3,0,93,24,"groupTitle",14)
    write(q.heading,L("驱散助手"))
    q.title=label(head,98,0,88,24,"body",12,true)
    q.number=label(head,188,0,40,24,"body",12,true)
    q.lines={}
    for i=1,pageSize do
        local b=create(q,false,232,38)
        b:SetPoint("TOPLEFT",q,"TOPLEFT",5,-28-(i-1)*39)
        wheel(b)
        q.lines[i]=b
    end
    return q
end
local function position(q)
    if q.moving then return end
    local anchor=R.active and R.root and R.root:IsVisible() and R.root
    local pos=DFUI_FRAMEPOS and DFUI_FRAMEPOS[queueID] or DFUI_CharacterDB and DFUI_CharacterDB.dispelPos
    local scale=DFUI.tempDB.Dispel.scale
    if q.placed and q.anchor==anchor and q.saved==pos and q.zoom==scale then return end
    q.placed,q.anchor,q.saved,q.zoom=true,anchor,pos,scale
    q:SetScale(scale)
    if DFUI:ApplyFramePos(q,pos) then return end
    q:ClearAllPoints()
    if anchor then
        local right=anchor:GetRight()
        local room=right and UIParent:GetRight()*UIParent:GetEffectiveScale()-right*anchor:GetEffectiveScale()
        if room and room<(242+12)*q:GetEffectiveScale() then
            q:SetPoint("TOPRIGHT",anchor,"TOPLEFT",-12,0)
        else q:SetPoint("TOPLEFT",anchor,"TOPRIGHT",12,0) end
    else
        q:SetPoint("TOPLEFT",UIParent,"CENTER",100,110)
    end
end
local function showQueue(rows)
    local n=table.getn(rows)
    local q=D.queue
    if q and q.editing then return end
    if n==0 then
        if q and q:IsShown() then
            for _,b in ipairs(q.lines) do render(b,nil) end
            q:Hide()
        end
        D.page=1
        return
    end
    if not q then q=makeQueue() D.queue=q end
    D.pages=math.ceil(n/pageSize)
    D.page=math.min(D.page,D.pages)
    local offset=(D.page-1)*pageSize
    local ready=0
    for _,row in ipairs(rows) do if not row.reason then ready=ready+1 end end
    q:SetHeight(32+math.min(n-offset,pageSize)*39)
    position(q)
    write(q.title,string.format(L("可驱散 %d 人"),ready))
    write(q.number,D.pages>1 and D.page.."/"..D.pages or "")
    for i,b in ipairs(q.lines) do render(b,rows[i+offset]) end
    q:Show()
end
-- Use the full five-row footprint in the editor. Only textures and labels
-- are sampled. No synthetic unit enters the scan, cast or hover paths.
function D:EditQueue(on)
    local q=self.queue
    if on then
        if not self.live then return end
        if not q then q=makeQueue() self.queue=q end
        stop(q)
    elseif not q or not q.editing then return end
    q.editing=on
    q.placed=nil
    q:EnableMouseWheel(not on)
    q.head:EnableMouse(not on)
    q.head:EnableMouseWheel(not on)
    for _,b in ipairs(q.lines) do
        b:EnableMouse(not on)
        b:EnableMouseWheel(not on)
        b.press=nil
        render(b,nil)
        b.icon:SetTexCoord(.07,.93,.07,.93)
    end
    if not on then
        self:Paint()
        return
    end
    q:SetHeight(32+pageSize*39)
    position(q)
    write(q.title,L("仅预览"))
    write(q.number,"1/1")
    local kinds={"Magic","Poison","Curse","Disease","Poison"}
    local icons={3,1,6,5,4}
    for i,b in ipairs(q.lines) do
        local tint=self.school[kinds[i]]
        D.Art(b.icon,icons[i]*64,160,58,58)
        b.icon:SetVertexColor(1,1,1)
        b.rim:SetVertexColor(tint[2],tint[3],tint[4])
        write(b.title,L("队友").." "..i)
        write(b.group,string.format(L("第 %d 队"),math.ceil(i/2)))
        write(b.detail,L(tint[1]))
        b.detail:SetTextColor(tint[2],tint[3],tint[4])
        write(b.info,i==1 and L("优先驱散") or i>3 and L("禁止驱散") or self.names[4987][1])
        b.info:SetTextColor(unpack(i>3 and T.red or T.pale))
        paintEdge(b,false,i==1)
        b:Show()
    end
    q:Show()
end
-- Keep the real click target parented to its unit. The editor moves a
-- preview even when there's no dispellable aura and no button exists.
local player={unit="player",parent="PlayerFrame",at="TOPLEFT",x=237,y=-23,size=32}
local target={unit="target",parent="TargetFrame",at="TOPRIGHT",x=-29,y=-23,size=32}
local party={unit="party1",parent="PartyMemberFrame1",at="TOPLEFT",x=128,y=-5,size=28}
local function positionIcon(b,layout)
    local v=layout.value
    local scale=v and v.scale or 1
    b:SetScale(scale)
    local k=DFUI:UIParentToFrameScale(b)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT",b:GetParent(),layout.at,layout.x/scale+(v and v.x*k or 0),layout.y/scale+(v and v.y*k or 0))
end
local function bind(layout,title)
    local function live()
        local b=D.buttons[layout.unit]
        return b and b:IsVisible()
    end
    local function sample(t)
        if D.primary and D.primary.icon then
            t:SetTexture(D.primary.icon)
            t:SetTexCoord(.07,.93,.07,.93)
        else D.Art(t,420,248,58,58) end
    end
    DFUI.hudParts:Bind({
        id=layout.parent.."Dispel",parent=layout.parent,category=4,short="驱散助手",
        title=L(title).." · "..L("驱散助手"),live=live,
        apply=function(x,y,s,v)
            layout.value=v
            if layout==party then
                for i=1,4 do
                    local b=D.buttons["party"..i]
                    if b then positionIcon(b,layout) end
                end
            elseif D.buttons[layout.unit] then positionIcon(D.buttons[layout.unit],layout) end
        end,
        rect=function(v)
            local parent=getglobal(layout.parent)
            if not parent then return end
            local k=1/DFUI:UIParentToFrameScale(parent)
            local side=layout.size*k*v.scale
            return parent,"TOPLEFT",layout.at,layout.x*k+v.x,layout.y*k+v.y,side,side
        end,
        paint=function(box)
            if not box.sample then
                box.sample=box:CreateTexture(nil,"ARTWORK")
                box.sample:SetAllPoints(box)
            end
            if live() then box.sample:Hide() else sample(box.sample) box.sample:Show() end
        end,
        preview=function(d,get,z)
            sample(d.tile(0,0,layout.size*z,layout.size*z,atlas))
        end,
    })
end
function D:BindHUD()
    if not DFUI.hudParts then return end
    bind(player,"玩家框体")
    bind(target,"目标框体")
    bind(party,"小队框体")
end
local function portrait(row)
    local layout=row.index>0 and D.mode=="party" and party or row.unit=="target" and target or player
    local parent=getglobal(layout==party and "PartyMemberFrame"..row.index or layout.parent)
    if not parent or not parent:IsVisible() or parent:GetAlpha()==0 then return end
    local b=D.buttons[row.unit]
    if not b then
        b=create(parent,true,layout.size,layout.size)
        b:SetFrameLevel(parent:GetFrameLevel()+7)
        positionIcon(b,layout)
        D.buttons[row.unit]=b
    end
    render(b,row)
    return true
end
function D:Paint()
    local queue=self.rows
    if self.mode~="raid" then
        queue={}
        for _,row in ipairs(self.rows) do
            if not portrait(row) then table.insert(queue,row) end
        end
    end
    for unit,b in pairs(self.buttons) do
        if b.row and (not self.byUnit[unit] or b.row~=self.byUnit[unit]) then render(b,nil) end
    end
    showQueue(queue)
    self:Link()
end
