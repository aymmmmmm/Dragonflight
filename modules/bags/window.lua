local I=DFUI.Inventory
local label=I.Label
-- One drag only. Compare cursor and frame in the same unscaled coordinates.
local function traceDrag(w)
    I.traceNextDrag=nil
    local probe=w.dragProbe or CreateFrame("Frame",nil,UIParent)
    w.dragProbe=probe
    local x=GetCursorPosition()
    local left=w:GetLeft()*w:GetEffectiveScale()
    local generation=w.generation or 0
    local peak,travel,gap,refresh=-1,0,0,0
    local function sample()
        local dx=GetCursorPosition()-x
        if dx<=peak or not w:GetLeft() then return end
        peak=dx
        local scale=w:GetEffectiveScale()
        travel=w:GetLeft()*scale-left
        gap=DFUI:GetScreenSizeFor(UIParent)*UIParent:GetEffectiveScale()-(w:GetLeft()+w:GetWidth())*scale
        refresh=(w.generation or 0)-generation
    end
    sample()
    probe:SetScript("OnUpdate",sample)
    probe:Show()
    w.finishTrace=function()
        sample()
        probe:Hide()
        probe:SetScript("OnUpdate",nil)
        w.finishTrace=nil
        I:Message(string.format("拖动峰值  鼠标 %.1f  背包 %.1f  右侧剩余 %.1f  刷新 %d  缩放 %.3f/%.3f",
            peak,travel,gap,refresh,UIParent:GetEffectiveScale(),w:GetEffectiveScale()))
    end
end

local function base(name,width,archive,close)
    local w=DFUI.CreatePaperDollFrame(name,UIParent,width,220,(archive or close) and 1 or "HeldBagLayout")
    w:Hide()
    DFUI.SetWindowLayer(w)
    w:SetClampedToScreen(true)
    w:EnableMouse(true)
    w:SetMovable(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart",function()
        if w==I.pack and I.traceNextDrag then traceDrag(w) end
        w.moving=true
        w:StartMoving()
    end)
    w:SetScript("OnDragStop",function()
        if not w.moving then return end
        if w.finishTrace then w.finishTrace() end
        -- StopMovingOrSizing may switch to a right-relative anchor. Capture the
        -- visible drop before that switch and normalize it before the next render.
        local left,top=w:GetLeft(),w:GetTop()
        w:StopMovingOrSizing()
        w.moving,w.moved=nil,true
        if left and top then
            if w==I.pack then
                local scale=w:GetScale()
                local edge=DFUI:GetScreenSizeFor(UIParent)/scale-w:GetWidth()
                w.atRight=(edge-left)*scale*UIParent:GetEffectiveScale()<=1
                if w.atRight then left=edge end
            end
            w:ClearAllPoints()
            w:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left,top)
        end
        I.dirty=true
    end)
    w.title=label(w,"TOP",0,-6,"windowTitle")
    DFUI.StylePanelTitle(w,w.title)
    w.title:SetWidth(width-112)
    local exit=DFUI.CreateRedButton(w,"close",close or function() w:Hide() end)
    exit:SetPoint("TOPRIGHT",w,"TOPRIGHT",-3,-2)
    w.parents,w.buttons,w.headers={},{},{}
    w:SetScript("OnHide",function()
        if w.moving then w:GetScript("OnDragStop")() end
        if I.menu and I.menu.owner==w then I.menu.cover:Hide() end
        if w.hoveredBag then w.hoveredBag=nil GameTooltip:Hide() end
        I:ClearBagHover(w)
        w.selectedBag=nil
        I:HighlightBag(w)
        I.dragging=nil
        w.filter:ClearFocus()
        if w.archive or not (I:Shown() or (I.vault and I.vault:IsShown())) then w.filter:SetText("") end
        if w==I.pack then
            I:SyncBagBar()
            w.hudExpanded=nil
            I:Stop()
            I.glowing={}
            if ContainerFrame1 then ContainerFrame1.backpackWasOpen=nil end
            I.autoOpened=nil
            I.fresh={}
            I:UpdateChecks(false)
        end
        I.dirty=true
    end)
    if not close then table.insert(UISpecialFrames,name) end
    return w
end
-- Keep a partial window private until all of its controls are usable.
local pendingPack
function I:MakePack(oneStep)
    if self.pack then return self.pack end
    if not pendingPack then
        pendingPack=base("DFUIInventory",430)
        pendingPack:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-20,88)
        self:Portrait(pendingPack,"Interface\\Icons\\INV_Misc_Bag_08")
        if oneStep then return end
    end
    local w=pendingPack
    if not w.money then
        self:Search(w,330,18,"TOPLEFT",62,-37)
        self:PackControls(w)
        if oneStep then return end
    end
    if not self.menu and oneStep then self:InventoryMenu() return end
    self:CreateBagStrip(w)
    self.pack,pendingPack=w,nil
    return w
end
function I:MakeVault()
    local w=base("DFUIInventoryVault",self.bankGridWidth+62,false,function() CloseBankFrame() end)
    self.vault=w
    w:SetPoint("TOPLEFT",UIParent,"TOPLEFT",20,-32)
    w.title:SetText(DFUI.L("银行"))
    self:Portrait(w,"Interface\\Icons\\INV_Box_01",true)
    self:Search(w,110,20,"TOPRIGHT",-46,-34)
    self:VaultControls(w)
    return w
end
function I:MakeArchive()
    local w=base("DFUIInventoryArchive",430,true)
    self.archive=w
    w.archive=true
    w:SetPoint("CENTER",UIParent,"CENTER",0,0)
    self:Portrait(w,"Interface\\Icons\\INV_Misc_Bag_08",true,true)
    self:CreateRockBackdrop(w,"archive-rock")
    self:Search(w,110,20,"TOPRIGHT",-14,-34)
    label(w,"TOP",0,-36,"note"):SetText(DFUI.L("历史记录 · 只读"))
    w.count=label(w,"TOPLEFT",14,-65,"body")
    w.character=label(w,"TOP",0,-87,"groupTitle")
    w.character:SetWidth(360)
    w.character:SetHeight(16)
    local switch=DFUI.CreateActionButton(w,96,"切换角色",function()
        local keys=self:HistoryKeys()
        for i,key in ipairs(keys) do
            if key==w.key then w.key=keys[i+1] or keys[1] break end
        end
        w.page=1
        self.dirty=true
    end,21)
    switch:SetPoint("TOPRIGHT",w,"TOPRIGHT",-14,-61)
    w.switch=switch
    local divider=self:CreateDivider(w,408,10,.75)
    divider:SetPoint("BOTTOM",w,"BOTTOM",0,61)
    w.prev=DFUI.CreateActionButton(w,64,"上页",function() w.page=w.page-1 self.dirty=true end,21)
    w.next=DFUI.CreateActionButton(w,64,"下页",function() w.page=w.page+1 self.dirty=true end,21)
    w.prev:SetPoint("BOTTOM",w,"BOTTOM",-90,34)
    w.next:SetPoint("BOTTOM",w,"BOTTOM",90,34)
    w.pages=label(w,"BOTTOM",0,38)
    w.stamp=label(w,"BOTTOM",0,11)
    local function tab(area,title)
        return w:AddTab(title,function() w.area,w.page=area,1 self.dirty=true end,88)
    end
    w.bankTab=tab("bank","银行")
    w.packTab=tab("bags","背包")
    return w
end
function I:OpenHistory(area)
    if not self:Active() or not self:Option("rememberStock") then
        self:Message(DFUI.L("请先启用背包库存快照并关闭其他背包接管"))
        return
    end
    local w=self.archive or self:MakeArchive()
    w.key,w.area,w.page=self.key,area,1
    w.selectedTab:SetSelected(false)
    w.selectedTab=area=="bank" and w.bankTab or w.packTab
    w.selectedTab:SetSelected(true)
    w.filter:SetText("")
    w:Show()
    self.dirty=true
end


-- Search only the edges of occupied rectangles, in UIParent units. Keep
-- the pack still across target switches, even when it was opened without a target.
local obstacles={n=0}
local function protect(f,hidden)
    local l,b,r,t=DFUI.HUDBounds(f,hidden)
    if not l then return end
    local n=obstacles.n+1
    local box=obstacles[n] or {}
    box.l,box.b,box.r,box.t=l,b,r,t
    obstacles[n],obstacles.n=box,n
end
local function autoPack(x,y,w,h,sw,sh)
    obstacles.n=0
    protect(TargetFrame,true)
    local target=obstacles.n
    protect(MultiBarRight) protect(MultiBarLeft)
    local bars=obstacles.n
    protect(MultiBarBottomLeft) protect(MultiBarBottomRight) protect(DFUI.mainBar)
    protect(PlayerFrame) protect(DFUI.castbar) protect(DFUI.targetCastbar)
    local combat=obstacles.n
    if DFUI.HUDFree(obstacles,x,y,w,h,sw,sh,8) then return x,y end
    protect(TargetofTargetFrame) protect(DFUIFocusFrame)
    protect(Minimap) protect(MerchantFrame) protect(DFUI_ProfessionFrame)
    local bestX,bestY,best
    local function search()
        for i=0,obstacles.n do
            local left=i==0 and x or obstacles[i].l-w-8
            if left>=20 and left<=x then
                for j=0,obstacles.n do
                    local bottom=j==0 and y or obstacles[j].t+8
                    if bottom>=y and bottom+h<=sh-32 then
                        local cost=(x-left)^2+(bottom-y)^2
                        if (not best or cost<best) and DFUI.HUDFree(obstacles,left,bottom,w,h,sw,sh,8) then
                            bestX,bestY,best=left,bottom,cost
                        end
                    end
                end
            end
        end
    end
    search()
    -- A tall inventory may not clear everything. Prefer the target and side
    -- actions over the original position without changing configured scale.
    for _,n in ipairs({combat,bars,target}) do
        if best then break end
        if n>0 and n<obstacles.n then obstacles.n=n search() end
    end
    return bestX or x,bestY or y
end

-- This client reports unscaled UIParent dimensions. Use the same scaled
-- coordinate extent for layout and drag release, then apply child scale once.
local function fit(w,height)
    local width,screen=DFUI:GetScreenSizeFor(UIParent)
    local vault=I.bankState and I.vault
    local dual=vault and I:Shown() and not w.archive
    local bank=w==I.vault
    local span=w:GetWidth()
    if dual then span=vault:GetWidth()+18+430 end
    local bottom=w==I.pack and 88 or (w.archive and 36 or 20)
    local hud=MainMenuBarBackpackButton
    if w==I.pack and not w.moved and hud and hud:IsVisible() then
        -- The HUD can be scaled and moved independently of the inventory.
        local ratio=hud:GetEffectiveScale()/UIParent:GetEffectiveScale()
        local edge,right=hud:GetTop(),hud:GetRight()
        if edge and right and edge*ratio<screen/3 and right*ratio>width-20-430*I:Option("inventoryScale") then
            bottom=math.max(bottom,edge*ratio+8)
        end
    end
    local scale=math.min(I:Option("inventoryScale"),(width-40)/span,(screen-bottom-32)/height)
    if dual and not bank then scale=math.min(scale,(screen-52)/vault:GetHeight()) end
    w:SetHeight(height)
    w:SetScale(scale)
    if w.moving then return end
    if w.archive then
        -- Bottom tabs extend 30 units beyond the draggable frame.
        if w.moved and w:GetBottom() and w:GetBottom()<32 then
            local left=w:GetLeft()
            w:ClearAllPoints()
            w:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",left,32)
        end
        return
    end
    local left,top
    if w.moved then left,top=w:GetLeft(),w:GetTop() end
    -- The 20-unit default margin must not push a manually placed pack back.
    local right=(width-(w==I.pack and w.moved and 0 or 20))/scale
    local maxY=(screen-32)/scale
    if bank then
        right=right-w:GetWidth()-(dual and (430+18) or 0)
        left=math.min(right,math.max(20/scale,left or 20/scale))
        top=math.min(maxY,math.max(height+20/scale,top or maxY))
    else
        right=right-w:GetWidth()
        if w.atRight then left=right end
        local minX=20/scale
        if dual then
            minX=((vault:GetLeft() or 20/vault:GetScale())+vault:GetWidth()+18)*vault:GetScale()/scale
        end
        left=math.min(right,math.max(minX,left or right))
        top=math.min(maxY,math.max(height+20/scale,top or height+bottom/scale))
        if not dual and not w.moved then
            local x,y=autoPack(left*scale,(top-height)*scale,w:GetWidth()*scale,height*scale,width,screen)
            left,top=x/scale,y/scale+height
        end
    end
    w:ClearAllPoints()
    w:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left,top)
end

function I:Render(w,list)
    local pack=w==self.pack
    local grouped=pack and self:Option("inventoryMode")=="分类"
    local query=self:Query(w)
    local x,y=8,pack and 75 or 64
    if w.archive then
        local pages,stamp,exists,total,matched
        list,w.page,pages,stamp,exists,total,matched=self:HistoryPage(w.key,w.area,query,w.page)
        w.title:SetText((w.area=="bank" and DFUI.L("银行") or DFUI.L("背包")).." · "..DFUI.L("历史库存"))
        w.character:SetText(w.key)
        w.count:SetText(DFUI.L("已记录").." "..total..DFUI.L(" 件")..(query~="" and ("  ·  "..DFUI.L("匹配").." "..matched..DFUI.L(" 件")) or ""))
        w.stamp:SetText(not exists and DFUI.L("尚无快照") or (stamp and stamp~="" and (DFUI.L("记录时间  ")..stamp) or DFUI.L("记录时间未知")))
        w.pages:SetText(w.page.." / "..pages)
        y=110
        w.prev:SetEnabledDF(w.page>1)
        w.next:SetEnabledDF(w.page<pages)
        query=""
    else
        w.left:SetText(DFUI.L("空闲  ")..list.free.." / "..table.getn(list))
        if pack then
            w.title:SetText(grouped and DFUI.L("分类背包") or DFUI.L("组合背包"))
            self:UpdatePack(w)
        end
    end
    local bank=w==self.vault
    local positions,headers,height=self:Layout(list,grouped,bank and self.bankColumns)
    if not w.archive then self:UpdateBagStrip(w,list,query) end
    if bank then
        x,y=(w:GetWidth()-self.bankGridWidth)/2,92
        height=math.max(height,37)+y+self:UpdateVault(w,query)
    elseif w.archive then
        -- Keep paging controls stationary even on an empty or partial page.
        height=y+6*42-5+80
    else
        height=math.max(height,37)+y+12+w.money:GetHeight()
        w.specialBags={}
    end
    fit(w,height)
    if w.rockBackdrop then w.rockBackdrop:SyncSize(w:GetWidth(),height) end
    for _,h in ipairs(w.headers) do h:Hide() end
    for i,group in ipairs(headers) do
        local h=w.headers[i] or label(w,"TOPLEFT",x,-y,"groupTitle")
        w.headers[i]=h
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT",w,"TOPLEFT",x,-y-group.y)
        h:SetText(group.text)
        h:Show()
    end
    w.generation=(w.generation or 0)+1
    local generation=w.generation
    local function paint(btn,pos)
        btn.generation=generation
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT",w,"TOPLEFT",x+pos.x,-y-pos.y)
        self:Paint(w,btn,pos.data,query)
    end
    -- A prebuilt button still has to load its first item icon. Budget that
    -- work like creation, but never delay updates to a live, clickable slot.
    -- A later refresh supersedes the whole snapshot, including slot order.
    local missing
    for i,pos in ipairs(positions) do
        local btn=self:Slot(w,pos.data,i,not w.archive)
        if btn and (w.archive or btn.generation) then paint(btn,pos)
        else
            missing=missing or {}
            table.insert(missing,pos)
        end
    end
    if missing then
        local index=1
        local function fill()
            if w.generation~=generation or not self:Combined() or
                (w==self.vault and not self:BankActive()) then return true end
            local pos=missing[index]
            paint(self:Slot(w,pos.data),pos)
            index=index+1
            return not missing[index]
        end
        local step=fill
        if w==self.vault then
            step=function() return self:PaintBank(fill,w) end
        end
        if not DFUI:StagePanel(w,step) then
            for _,pos in ipairs(missing) do paint(self:Slot(w,pos.data),pos) end
        end
    end
    for _,btn in pairs(w.buttons) do
        if btn.generation~=w.generation then
            self.glowing[btn]=nil
            btn:Hide()
            btn.record=nil
        end
    end
end
