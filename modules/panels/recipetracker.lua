-- Temporary positions only. All rectangles use UIParent units, with y increasing down.
setfenv(1,DFUI:GetEnv())
local gap,space=8,10
local function visible(f)
    return type(f)=="table" and f.IsVisible and f:IsVisible() and (not f.GetAlpha or f:GetAlpha()~=0)
end

local function rect(f,screen,owner)
    local s=f.GetEffectiveScale and f:GetEffectiveScale() or owner and owner:GetEffectiveScale()
    local l,r,t,b=f:GetLeft(),f:GetRight(),f:GetTop(),f:GetBottom()
    if not s or s<=0 or not l or not r or not t or not b then return end
    local k=s/screen.scale
    if f.GetHitRectInsets then
        local left,right,top,bottom=f:GetHitRectInsets()
        l,r=l+math.min(0,left or 0),r-math.min(0,right or 0)
        t,b=t-math.min(0,top or 0),b+math.min(0,bottom or 0)
    end
    return {x=l*k,r=r*k,y=screen.h-t*k,b=screen.h-b*k}
end

local function add(screen,f,kind,owner)
    if not visible(f) then return end
    local a=rect(f,screen,owner)
    if not a then screen.pending=true; return end
    if a.r<=a.x or a.b<=a.y then return end
    if a.x>=screen.w or a.y>=screen.h or a.r<=0 or a.b<=0 then return end
    if kind=="quest" then
        screen.bottom=math.max(screen.bottom or 0,a.b)
        screen.left=math.min(screen.left or screen.w,a.x)
    elseif kind=="bar" and a.x>screen.w/2 then
        screen.right=math.min(screen.right,a.x-space)
    elseif kind=="profession" then
        a.b=a.b+30*f:GetEffectiveScale()/screen.scale -- tabs extend below the panel
    end
    table.insert(screen.blocks,a)
end

-- QuestWatchFrame is constrained to a 170 x 5 handle. Its strings and clickable
-- children, including external tracker rows, have their own screen extents.
local function watch(screen,f)
    if not visible(f) then return end
    local before=table.getn(screen.blocks)
    local lines={}
    if f==QuestWatchFrame then
        for i=1,MAX_QUESTWATCH_LINES or 30 do
            local line=_G["QuestWatchLine"..i]
            if line then
                lines[line]=true
                add(screen,line,"quest",f)
            end
        end
    end
    if f.GetRegions then
        for _,v in ipairs({f:GetRegions()}) do
            if not lines[v] and (not v.GetText or (v:GetText() or "")~="") then
                add(screen,v,"quest",f)
            end
        end
    end
    if f.GetChildren then
        for _,child in ipairs({f:GetChildren()}) do
            if visible(child) then
                add(screen,child,"quest",f)
                if child.GetRegions then
                    for _,v in ipairs({child:GetRegions()}) do
                        if not v.GetText or (v:GetText() or "")~="" then add(screen,v,"quest",child) end
                    end
                end
            end
        end
    end
    if f~=QuestWatchFrame or table.getn(screen.blocks)>before or (f.IsMouseEnabled and f:IsMouseEnabled())
        or (GetNumQuestWatches and GetNumQuestWatches()>0) then
        add(screen,f,"quest")
    end
end

local obstacles={"Minimap","DurabilityFrame","WorldMapFrame","PlayerFrame","TargetFrame",
    "TargetofTargetFrame","PetFrame","CastingBarFrame","DFUICastbar","DFUIFocusFrame",
    "DFUIRaidFrame","DFUIPartyGrid","DFUIInventory","DFUIInventoryVault",
    "DFUILootFrame","MultiBarBottomLeft","MultiBarBottomRight","DFUI_MainBar",
    "DFUIAssistAttackBar","DFUI_HealthOrb","DFUI_ManaOrb","MainMenuBarBackpackButton",
    "DFUI_TrackBtn","DFUIMainFrame","DFUITitleFrame"}
local owned={"newPetBar","newShapeshiftBar","topPanel","microMenuContainer","xpBar","repBar","PWB_Panel"}

local function measure(panel)
    local w,h=DFUI:GetScreenSizeFor(UIParent)
    local scale=UIParent:GetEffectiveScale()
    if not w or not h or not scale or scale<=0 or w<=0 or h<=0 then return end
    local screen={w=w,h=h,scale=scale,right=w-12,blocks={}}
    watch(screen,QuestWatchFrame)
    watch(screen,QuestTimerFrame)
    local compat=DFUI.MapQuestCompat
    if type(compat)=="table" and compat.Tracker then watch(screen,compat.Tracker()) end
    add(screen,MultiBarRight,"bar")
    add(screen,MultiBarLeft,"bar")
    add(screen,panel,"profession")
    -- Returning to the book exposes clickable tabs outside the main frame.
    local book=DFUI_SpellBookFrame
    if visible(book) then
        add(screen,book)
        for _,tab in ipairs(book.Tabs or {}) do add(screen,tab) end
        for _,tab in ipairs(book.rightTabs or {}) do add(screen,tab) end
    end
    -- The leftmost free column often ends over the chat dock. Its active
    -- window and tab can change independently when switching channels.
    for i=1,NUM_CHAT_WINDOWS or 1 do
        local name="ChatFrame"..i
        add(screen,_G[name])
        add(screen,_G[name.."Tab"])
    end
    if ChatFrame1 then add(screen,ChatFrameEditBox) end
    for _,name in ipairs(obstacles) do add(screen,_G[name]) end
    for i=1,4 do add(screen,_G["PartyMemberFrame"..i]) end
    for _,key in ipairs(owned) do add(screen,DFUI[key]) end
    if not DFUI.mainBar then add(screen,MainMenuBar) end
    if DFUI.castbar~=DFUICastbar then add(screen,DFUI.castbar) end
    if screen.pending then return end
    table.insert(screen.blocks,{x=w/2-229,r=w/2+229,y=176,b=566})
    return screen
end

local function safe(screen,x,y,w,h)
    if x<gap or y<gap or x+w>screen.w-gap or y+h>screen.h-gap then return false end
    for _,a in ipairs(screen.blocks) do
        if x<a.r+gap and x+w>a.x-gap and y<a.b+gap and y+h>a.y-gap then return false end
    end
    return true
end

local function findSpace(s,w,h)
    local x=s.right-w
    if safe(s,x,186,w,h) then return x,186 end
    if s.bottom and safe(s,x,s.bottom+space,w,h) then return x,s.bottom+space end
    if s.left and safe(s,s.left-w-space,186,w,h) then return s.left-w-space,186 end
    if safe(s,s.w-w-12,s.h-h-12,w,h) then return s.w-w-12,s.h-h-12 end
    if safe(s,18,107,w,h) then return 18,107 end
    -- A free rectangle can slide left until it touches an obstacle or the
    -- screen edge. Sweep those columns before shrinking a full list.
    local columns,sorted={gap},{}
    for _,a in ipairs(s.blocks) do table.insert(columns,a.r+gap); table.insert(sorted,a) end
    table.sort(sorted,function(a,b) return a.y<b.y end)
    for _,left in ipairs(columns) do
        if left+w<=s.w-gap then
            local top=gap
            for _,a in ipairs(sorted) do
                if a.y>=top+h+gap then break end
                if left<a.r+gap and left+w>a.x-gap then top=math.max(top,a.b+gap) end
            end
            if safe(s,left,top,w,h) then return left,top end
        end
    end
end

local function same(a,b)
    if not a or a.w~=b.w or a.h~=b.h or a.scale~=b.scale or a.left~=b.left or a.bottom~=b.bottom
        or a.right~=b.right or table.getn(a.blocks)~=table.getn(b.blocks) then return false end
    for i,v in ipairs(a.blocks) do
        local u=b.blocks[i]
        if v.x~=u.x or v.y~=u.y or v.r~=u.r or v.b~=u.b then return false end
    end
    return true
end

local function notice(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffffcf54DFUI |r"..text) end
end

function DFUI.AttachRecipeTracker(box,panel,cancel,materials)
    local state={driver=CreateFrame("Frame",nil,UIParent)}
    local driver=state.driver
    driver:Hide()
    -- The 75-unit corner textures of the full panel cannot fit a 40-unit strip.
    local strip=DFUI.CreateRetailInset(box,{anchors={0,0,0,0}})
    strip.bg:SetVertexColor(.55,.55,.55)
    local summary=strip:CreateFontString(nil,"OVERLAY")
    DFUI.Typography.Apply(summary,"body")
    summary:SetPoint("LEFT",box,"LEFT",14,0)
    summary:SetJustifyH("LEFT")
    summary:Hide()

    local toggle=DFUI.CreateActionButton(box,48,DFUI.L("收起"),nil,20)
    local move=DFUI.CreateActionButton(box,104,DFUI.L("本次移到空位"),nil,22)
    move:Hide()
    state.toggle,state.move,state.summary=toggle,move,summary
    local function setControls(folded,conflict)
        for _,edge in ipairs(box.edges) do
            if folded then edge:Hide() else edge:Show() end
        end
        if folded then
            strip:Show()
            box.body:Hide()
            box.title:Hide()
            box.help:Hide()
            box.status:Hide()
            cancel:Hide()
            summary:Show()
        else
            strip:Hide()
            box.body:Show()
            box.title:Show()
            box.help:Show()
            box.status:Show()
            cancel:Show()
            summary:Hide()
        end
        toggle:ClearAllPoints()
        move:ClearAllPoints()
        if folded then
            toggle:SetPoint("RIGHT",box,"RIGHT",-10,0)
            move:SetPoint("RIGHT",toggle,"LEFT",-4,0)
            toggle:SetLabel(DFUI.L("展开"))
        else
            toggle:SetPoint("TOPLEFT",box,"TOPLEFT",10,-5)
            move:SetPoint("RIGHT",cancel,"LEFT",-4,0)
            toggle:SetLabel(DFUI.L("收起"))
        end
        if conflict then move:Show() else move:Hide() end
    end
    setControls(false,false)

    function state:Text()
        if self.folded then
            local width=self.conflict and 162 or 270
            local text=DFUI.L("追踪").." "..self.count.."  ·  "..self.hint
            if not self.userFold then text=text.."  ·  "..DFUI.L("临时收起") end
            summary:SetText(DFUI.TruncateToWidth(text,width,summary))
        elseif self.conflict then
            box.status:SetText(DFUI.L("位置冲突"))
            box.status:SetTextColor(1, .6, .2)
        else
            box.status:SetText(self.status)
            box.status:SetTextColor(unpack(self.color))
        end
    end

    function state:Content(height,count,hint,status,color)
        self.hint,self.status,self.color=hint,status,color
        if not self.active then
            for _,name in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","CVAR_UPDATE",
                "QUEST_LOG_UPDATE","QUEST_WATCH_UPDATE","PLAYER_TARGET_CHANGED"}) do
                driver:RegisterEvent(name)
            end
        end
        if not self.active or self.height~=height or self.count~=count then
            self.height,self.count,self.active=height,count,true
            self.dirty=true
            if not self.folded and not self.held and not self.dragging then box:SetHeight(height) end
            driver:Show()
        end
        self:Text()
    end

    function state:Stop()
        driver:Hide()
        driver:UnregisterAllEvents()
        -- A scaled frame can report a fractional height for the 40-unit strip.
        if self.folded then box:SetHeight(self.height) end
        self.active,self.held,self.dragging,self.last,self.parked=nil,nil,nil,nil,nil
        self.userFold,self.folded,self.conflict,self.untilTime,self.once=nil,nil,nil,nil,nil
        setControls(false,false)
    end

    local function anchor(x,y,k,original)
        box:ClearAllPoints()
        if original then box:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-58,-180)
        else box:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x/k,-y/k) end
    end

    function state:Layout()
        if not self.active or self.held or self.dragging or (self.untilTime and GetTime()<self.untilTime) then return end
        local interaction=DFUI.Interaction
        if interaction and interaction.mode then self.dirty=true; return end
        local ok,s=pcall(measure,panel)
        -- Never spin every frame on an unready region, or keep an invalid snapshot.
        if not ok or not s then self.dirty,self.last=nil,nil; return end
        local k=(box:GetEffectiveScale() or 0)/s.scale
        if k<=0 then self.dirty,self.last=nil,nil; return end
        local w,h=box:GetWidth()*k,(self.userFold and 40 or self.height)*k
        if not self.dirty and k==self.scale and same(self.last,s) then return end
        local manual=box.dfMoved
        if manual and not self.x and not self.parked then
            self.home=rect(box,s)
        end
        if manual and not self.home then self.dirty,self.last=nil,nil; return end
        local ox,oy=s.w-w-58*k,180*k
        if manual then ox,oy=self.home.x,self.home.y end
        local x,y=ox,oy
        local folded,conflict=self.userFold,false
        if safe(s,ox,oy,w,h) then
            self.once=nil
        elseif manual and not self.once then
            conflict=true
        else
            x,y=findSpace(s,w,h)
            if not x and not folded then
                folded=true
                x,y=findSpace(s,w,40*k)
            end
        end
        self.last,self.scale,self.dirty=s,k,nil
        if not x then
            if not self.parked then
                self.parked=true
                box:Hide()
                notice(DFUI.L("制造追踪暂无空位，清单已保留。关闭遮挡窗口后自动恢复，输入 /dftrack 可重试。"))
            end
            return
        end
        local moved=x~=ox or y~=oy
        if self.folded~=folded or self.conflict~=conflict then
            setControls(folded,conflict)
        end
        self.folded,self.conflict=folded,conflict
        self:Text()
        local height=folded and 40 or self.height
        if box:GetHeight()~=height then box:SetHeight(height) end
        if moved then
            if self.x~=x or self.y~=y or self.anchorScale~=k then anchor(x,y,k) end
            self.x,self.y,self.anchorScale=x,y,k
        elseif self.x then
            anchor(ox,oy,k,not manual)
            self.x,self.y=nil,nil
        end
        if self.parked then self.parked=nil; box:Show() end
    end

    local function dirty() state.dirty=true end
    toggle:SetScript("OnClick",function()
        if state.folded and not state.userFold then
            notice(DFUI.L("空间不足，腾出空位后将自动展开。"))
        else
            state.userFold=not state.userFold or nil
        end
        dirty()
    end)
    move:SetScript("OnClick",function() if state.conflict then state.once=true; dirty() end end)
    for _,button in ipairs({toggle,move}) do
        DFUI.GuardPanelPress(button,function() return box.revision,state.folded,state.conflict end)
    end

    local function release()
        if state.held==this then state.held=nil end
    end
    local function hold(f)
        HookScript(f,"OnMouseDown",function() state.held=this end)
        HookScript(f,"OnMouseUp",release)
        HookScript(f,"OnHide",release)
    end
    local function scroll() state.untilTime=GetTime()+.16 end
    HookScript(box,"OnDragStart",function()
        state.dragging=true
        state.home,state.x,state.y,state.once=nil,nil,nil,nil
    end)
    local function dropped()
        if state.dragging then state.dragging,state.held=nil,nil; dirty() end
    end
    HookScript(box,"OnDragStop",dropped)
    HookScript(box,"OnHide",dropped)
    for _,f in ipairs({box,toggle,move,cancel,box.help}) do hold(f) end
    for _,row in ipairs(box.buttons) do
        for _,f in ipairs({row.title,row.up,row.down,row.remove}) do hold(f) end
    end
    for _,line in ipairs(box.lines) do
        local hit=line.nameHit
        hit:SetScript("OnDragStart",box:GetScript("OnDragStart"))
        hit:SetScript("OnDragStop",box:GetScript("OnDragStop"))
        HookScript(hit,"OnMouseWheel",scroll)
    end
    HookScript(box,"OnMouseWheel",scroll)
    HookScript(materials,"OnMouseWheel",scroll)
    for _,f in ipairs({panel,WorldMapFrame}) do
        HookScript(f,"OnShow",dirty)
        HookScript(f,"OnHide",dirty)
    end
    driver:SetScript("OnEvent",dirty)
    -- Only while tracking. A bounded check also catches third-party moves
    -- without replacing their drag, timer, map or quest scripts.
    local elapsed=0
    driver:SetScript("OnUpdate",function()
        if state.parked and box:GetScript("OnUpdate") then box:GetScript("OnUpdate")() end
        elapsed=elapsed+arg1
        if state.held and not state.held:IsVisible() then state.held=nil end
        if state.dirty or elapsed>=.35 then
            elapsed=0
            state:Layout()
        end
    end)
    _G.SLASH_DFUIRECIPEPOSITION1="/dftrack"
    SlashCmdList["DFUIRECIPEPOSITION"]=function()
        if not state.active then notice(DFUI.L("当前没有追踪配方。")); return end
        state.once,state.dirty=true,true
        state:Layout()
        if state.parked then notice(DFUI.L("仍无空位，请先关闭地图或移动遮挡窗口。")) end
    end
    return state
end
