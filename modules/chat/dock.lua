-- The 1.12 dock still owns tab widths, drag, resizing, message routing and links.
-- Only decorate the primary dock. Floating windows retain their own controls.
local D={skins={}}
DFUI.ChatDock=D
local atlas=DFUI:GetInfoOrCons("tex").."chat\\dock"
D.copyIcon="Interface\\Buttons\\UI-GuildButton-OfficerNote-Up"
D.gripArt=DFUI:GetInfoOrCons("tex").."chat\\grip-"
local rect={
    left={2,2,16,32},mid={22,2,32,32},right={58,2,16,32},
    selLeft={78,2,16,32},selMid={98,2,32,32},selRight={134,2,16,32},
    sound={174,2,29,29},socket={207,2,27,26},last={44,44,17,15},
}
local function art(parent,key,layer)
    local v=rect[key]
    local t=parent:CreateTexture(nil,layer or "ARTWORK")
    t:SetTexture(atlas)
    t:SetTexCoord(v[1]/256,(v[1]+v[3])/256,v[2]/128,(v[2]+v[4])/128)
    t:SetWidth(v[3]) t:SetHeight(v[4])
    return t
end
local function show(f,on)
    if on then
        if not f:IsShown() then f:Show() end
    elseif f:IsShown() then f:Hide() end
end
local function docked(f)
    return f==ChatFrame1 or f.isDocked
end
function D:Active()
    local f=SELECTED_DOCK_FRAME
    if f and docked(f) and f:IsVisible() then return f end
    if ChatFrame1:IsVisible() then return ChatFrame1 end
end
local function tabArt(tab,active)
    local pieces={}
    for i,key in ipairs(active and {"selLeft","selMid","selRight"} or {"left","mid","right"}) do
        local t=art(tab,key,active and "BORDER" or "BACKGROUND")
        if active then t:SetBlendMode("ADD") t:SetAlpha(.55) end
        t:SetHeight(34)
        if i==1 then t:SetPoint("BOTTOMLEFT",tab,"BOTTOMLEFT",0,0)
        elseif i==3 then t:SetPoint("BOTTOMRIGHT",tab,"BOTTOMRIGHT",0,0)
        else
            t:SetPoint("BOTTOMLEFT",tab,"BOTTOMLEFT",16,0)
            t:SetPoint("BOTTOMRIGHT",tab,"BOTTOMRIGHT",-16,0)
        end
        table.insert(pieces,t)
    end
    return pieces
end
local function createSkin(f,name)
    local tab=_G[name.."Tab"]
    local s={frame=f,tab=tab,flash=_G[name.."TabFlash"],normal=tabArt(tab),selected=tabArt(tab,true),original={},buttons={}}
    for _,suffix in ipairs({"Background","TabLeft","TabMiddle","TabRight"}) do
        local t=_G[name..suffix]
        if t then table.insert(s.original,t) end
    end
    for _,suffix in ipairs({"UpButton","DownButton","BottomButton"}) do
        local b=_G[name..suffix]
        if b then table.insert(s.buttons,b) end
    end
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetPoint("TOPLEFT",f,"TOPLEFT",-2,3)
    bg:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",2,-6)
    s.bg=bg
    D.skins[f]=s
    return s
end
local function style(s,on,selected,hover,force)
    local d=DFUI.tempDB.Chat
    if s.on~=on then
        force=true
        s.on=on
        local f=s.frame
        if f.GetSpacing and f.SetSpacing then
            local gap=f:GetSpacing()
            if on and type(gap)=="number" and gap>=0 and gap<2 then
                s.spacing=gap
                f:SetSpacing(2)
            elseif not on and s.spacing then
                if gap==2 then f:SetSpacing(s.spacing) end
                s.spacing=nil
            end
        end
        for _,t in ipairs(s.original) do
            if on then
                s[t]=t:IsShown()
                t:Hide()
            else show(t,s[t]) end
        end
        show(s.bg,on)
        for _,t in ipairs(s.normal) do show(t,on) end
        if not on and s.revealed and not s.tab.hasBeenFaded then s.tab:Hide() end
        if not on then
            s.revealed=nil
            s.tab:SetAlpha(docked(s.frame) and not selected and .5 or 1)
        end
    end
    if s.active~=(on and selected) then
        s.active=on and selected
        for _,t in ipairs(s.selected) do show(t,s.active) end
    end
    if on then
        if force then
            s.bg:SetTexture(0,0,0,d.dockOpacity)
            local v=1-d.chatDarkMode
            for _,t in ipairs(s.normal) do t:SetVertexColor(v*d.chatColor[1],v*d.chatColor[2],v*d.chatColor[3]) end
        end
        if SIMPLE_CHAT~="1" and CHAT_LOCKED~="1" and not MOVING_CHATFRAME then
            if not s.tab:IsShown() then s.tab:Show() s.revealed=true end
            local alpha=hover and (selected and 1 or .6) or (selected and .4 or .2)
            if s.flash and s.flash:IsShown() then alpha=1 end
            if s.tab:GetAlpha()~=alpha then s.tab:SetAlpha(alpha) end
        elseif s.revealed and not MOVING_CHATFRAME then
            s.tab:Hide()
            s.revealed=nil
        end
    end
    -- ChatMOD may reshow BottomButton from a separate OnUpdate. Leave that
    -- script intact and take its hit area out of the way while skinned.
    local replace=on and not d.blizzardButtons
    if s.replace~=replace then
        for _,b in ipairs(s.buttons) do
            if replace then
                s[b]={alpha=b:GetAlpha(),mouse=b:IsMouseEnabled()}
                b:SetAlpha(0) b:EnableMouse(false)
            elseif s[b] then
                b:SetAlpha(s[b].alpha) b:EnableMouse(s[b].mouse)
                show(b,d.showButtons)
            end
        end
        s.replace=replace
    end
end
local function control(parent,w,h,tip,click)
    local b=CreateFrame("Button",nil,parent)
    b:SetWidth(w) b:SetHeight(h)
    b:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight","ADD")
    b:SetScript("OnClick",click)
    b:SetScript("OnEnter",function()
        GameTooltip:SetOwner(b,"ANCHOR_TOP")
        GameTooltip:AddLine(type(tip)=="function" and tip() or tip)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end
local function resizeHint()
    if FCF_Get_ChatLocked() then return "聊天窗口已全局锁定，请先在界面设置中解锁。" end
    if DEFAULT_CHAT_FRAME.isLocked then return "窗口已锁定，请右键主聊天页签解锁。" end
    return "按住左键拖动，调整聊天窗口大小"
end
local function startResize()
    local f=DEFAULT_CHAT_FRAME
    if arg1~="LeftButton" or D.sizing or not D:Active() or MOVING_CHATFRAME
        or FCF_Get_ChatLocked() or f.isLocked or f.resizing then return end
    -- FCF_Resize sizes this:GetParent(), which here is the scrollbar holder.
    -- All docked tabs share the primary frame's resize bounds and position.
    GameTooltip:Hide()
    D.sizing=f
    f.resizing=1
    f:StartSizing("BOTTOMRIGHT")
end
local function stopResize()
    local f=D.sizing
    if not f then return end
    D.sizing=nil
    f:StopMovingOrSizing()
    f.resizing=nil
    FCF_DockUpdate()
end
local function scroll(delta)
    if D.selection and D.selection:IsShown() then return D.selection:Step(delta) end
    local f=D:Active()
    if not f then return end
    if delta<0 then
        if IsShiftKeyDown() then f:ScrollToTop() else f:ScrollUp() end
    elseif IsShiftKeyDown() then f:ScrollToBottom() else f:ScrollDown() end
end
local function seek(ratio)
    if D.selection and D.selection:IsShown() then
        return D.selection:MoveTo(ratio*D.selection:GetVerticalScrollRange())
    end
    local f=D:Active()
    if not f then return end
    if ratio<=0 then f:ScrollToTop() return end
    if ratio>=1 then f:ScrollToBottom() return end
    local goal=math.floor((1-ratio)*D.scroll.lastMaxOffset+.5)
    if f.SetScrollFromBottom then f:SetScrollFromBottom(goal)
    elseif f.GetCurrentScroll then
        local diff=goal-f:GetCurrentScroll()
        for i=1,math.min(math.abs(diff),100) do
            if diff>0 then f:ScrollUp() else f:ScrollDown() end
        end
    end
end
local function syncScroll(f)
    local sb=D.scroll
    if not sb:IsVisible() then return end
    if D.selection and D.selection:IsShown() then
        return D.selection:MoveTo(D.selection:GetVerticalScroll() or 0)
    end
    local visible=math.max(1,f.GetNumLinesDisplayed and f:GetNumLinesDisplayed() or 1)
    local total=f.GetNumMessages and f:GetNumMessages() or visible
    local offset=f.GetCurrentScroll and f:GetCurrentScroll() or 0
    local range=math.max(0,total-visible,offset)
    local bottom=f:AtBottom()
    if bottom then offset=0 elseif f.AtTop and f:AtTop() then offset=range end
    local height=f:GetHeight()
    if sb.lastOffset~=range-offset or sb.lastMaxOffset~=range or sb.lines~=visible or sb.chatHeight~=height then
        sb.UpdateThumb(range-offset,range,visible,visible+range)
        sb.lines,sb.chatHeight=visible,height
    end
    show(D.last,not bottom)
end
function D:Create()
    local rail=CreateFrame("Frame",nil,UIParent)
    self.rail=rail
    rail:SetFrameStrata("LOW")
    rail:SetWidth(26)
    rail:SetPoint("TOPRIGHT",ChatFrame1,"TOPLEFT",-2,3)
    rail:SetPoint("BOTTOMRIGHT",ChatFrame1,"BOTTOMLEFT",-2,-6)
    rail:Hide()
    local bg=rail:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(rail)
    self.railBg=bg
    local sound=control(rail,24,24,"频道与窗口设置",function()
        local f=D:Active()
        if f then
            local name=f:GetName().."Tab"
            ToggleDropDownMenu(1,nil,_G[name.."DropDown"],name,0,0)
        end
    end)
    self.soundButton=sound
    art(sound,"socket","BACKGROUND"):SetAllPoints(sound)
    local glyph=art(sound,"sound")
    glyph:SetPoint("CENTER",sound,"CENTER",0,0)
    self.sound=glyph
    self.menuSocket=art(rail,"socket","BORDER")
    local copy=control(rail,24,24,"复制当前页签最近 100 条消息",function() D:OpenCopy() end)
    art(copy,"socket","BACKGROUND"):SetAllPoints(copy)
    local paper=copy:CreateTexture(nil,"ARTWORK")
    paper:SetTexture(self.copyIcon)
    paper:SetPoint("CENTER",copy,"CENTER",0,0)
    self.paper=paper
    self.copyButton=copy
    local holder=CreateFrame("Frame",nil,UIParent)
    holder:SetFrameStrata("LOW")
    holder:SetWidth(17)
    self.holder=holder
    self.scrollBg=holder:CreateTexture(nil,"BACKGROUND")
    self.scrollBg:SetAllPoints(holder)
    holder:Hide()
    holder:EnableMouseWheel(true)
    holder:SetScript("OnMouseWheel",function() scroll(-arg1) end)
    self.scroll=DFUI.CreateMinimalScrollbar(holder,holder,{
        textures=DFUI.MinimalScrollAtlas,disabledAlpha=.6,thumbMinH=23,
        width=17,slim=true,xOffset=0,arrowH=11,arrowTopPad=0,arrowBotPad=0,
        topInset=1,botInset=32,onScrollDelta=scroll,onScrollAbs=seek,
    })
    local last=control(holder,17,15,"回到最新消息",function()
        seek(1)
    end)
    art(last,"last"):SetAllPoints(last)
    last:SetPoint("BOTTOM",holder,"BOTTOM",0,16)
    self.last=last
    local grip=control(holder,16,16,resizeHint)
    grip:SetPoint("BOTTOMRIGHT",holder,"BOTTOMRIGHT",0,0)
    grip:SetFrameLevel(holder:GetFrameLevel()+6)
    grip:SetNormalTexture(self.gripArt.."up.tga")
    grip:SetPushedTexture(self.gripArt.."down.tga")
    grip:SetHighlightTexture(self.gripArt.."highlight.tga","ADD")
    grip:SetScript("OnMouseDown",startResize)
    grip:SetScript("OnMouseUp",function() if arg1=="LeftButton" then stopResize() end end)
    grip:SetScript("OnHide",stopResize)
    self.grip=grip
end
-- Native MenuButton keeps its own scale and click handler. Its 32-wide
-- bubble has eight blank pixels on the right, so only shift the artwork.
local function bubbleOffset(menu,x)
    for _,t in pairs({menu:GetNormalTexture(),menu:GetPushedTexture()}) do
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",menu,"TOPLEFT",x,0)
        t:SetPoint("BOTTOMRIGHT",menu,"BOTTOMRIGHT",x,0)
    end
end
local function layoutButtons(menu,rail)
    local scale=rail:GetEffectiveScale()
    local ratio=scale/menu:GetEffectiveScale()
    local height=(ChatFrame1:GetHeight() or 0)*ChatFrame1:GetEffectiveScale()/scale+9
    local size=math.min(24,math.max(12,math.floor((height-10)/3)))
    if D.menuRatio==ratio and D.buttonSize==size then return end
    D.menuRatio,D.buttonSize=ratio,size
    for i,b in ipairs({D.soundButton,D.menuSocket,D.copyButton}) do
        b:SetWidth(size) b:SetHeight(size)
        b:SetPoint("TOP",rail,"TOP",0,-2-(i-1)*(size+3))
    end
    D.sound:SetWidth(size-7) D.sound:SetHeight(size-7)
    D.paper:SetWidth(size-5) D.paper:SetHeight(size-5)
    menu:SetWidth(size*ratio) menu:SetHeight(size*ratio)
    menu:SetPoint("TOP",rail,"TOP",0,-(size+5)*ratio)
    bubbleOffset(menu,size*ratio/8)
end
local function positionControls(d,active,hover)
    local rail,holder,menu=D.rail,D.holder,ChatFrameMenuButton
    local replace=d.dockStyle and not d.blizzardButtons
    local controls=replace and d.showButtons and active
    -- ChatMOD fades the same button on every frame. Pause only its dedicated
    -- child while docked, leaving the original script and click target intact.
    local fade=ChatFrameMenuButtonAutohide
    if replace and fade and fade==menu.hover and fade:GetParent()==menu and fade:IsShown() then
        D.pausedFade=fade
        fade:Hide()
    elseif not replace and D.pausedFade then
        D.pausedFade:Show()
        D.pausedFade=nil
    end
    if replace and not D.menuPoint then
        D.menuAlpha=menu:GetAlpha()
        -- Stock follows the up button. ChatMOD attaches to the chat's top
        -- right. Keep custom offsets in menu units, including its own scale.
        local x,y=DFUI:RelativeOffset(menu,ChatFrame1UpButton,"BOTTOM","TOP")
        if x and (math.abs(x)>.01 or math.abs(y)>.01) then
            local dx,dy=DFUI:RelativeOffset(menu,ChatFrame1,"BOTTOMRIGHT","TOPRIGHT")
            if dx then D.menuPoint={"BOTTOMRIGHT",ChatFrame1,"TOPRIGHT",dx,dy} end
        end
        if not D.menuPoint then
            if not x and fade and fade==menu.hover then
                D.menuPoint={"BOTTOMRIGHT",ChatFrame1,"TOPRIGHT",5,0}
            else
                D.menuPoint={"BOTTOM",ChatFrame1UpButton,"TOP",0,0}
            end
        end
        D.menuWidth,D.menuHeight=menu:GetWidth(),menu:GetHeight()
        menu:ClearAllPoints()
    elseif not replace and D.menuPoint then
        bubbleOffset(menu,0)
        menu:SetWidth(D.menuWidth) menu:SetHeight(D.menuHeight)
        D.menuRatio=nil
        menu:ClearAllPoints()
        menu:SetPoint(unpack(D.menuPoint))
        menu:SetAlpha(D.menuAlpha)
        show(menu,d.showButtons)
        D.menuPoint=nil
    end
    if replace then
        layoutButtons(menu,rail)
        show(menu,controls)
    end
    show(D.copyButton,controls and d.copyButton)
    show(rail,controls)
    show(holder,controls and (hover or D.scroll.thumb.dragging or D.sizing))
    if not controls then return end
    if D.opacity~=d.dockOpacity then
        D.opacity=d.dockOpacity
        D.railBg:SetTexture(0,0,0,D.opacity)
        D.scrollBg:SetTexture(0,0,0,D.opacity)
    end
    local alpha=hover and 1 or .2
    if rail:GetAlpha()~=alpha then rail:SetAlpha(alpha) end
    if menu:GetAlpha()~=alpha then menu:SetAlpha(alpha) end
    local v=1-d.chatDarkMode
    D.sound:SetVertexColor(v*d.chatColor[1],v*d.chatColor[2],v*d.chatColor[3])
    D.paper:SetVertexColor(v*d.chatColor[1],v*d.chatColor[2],v*d.chatColor[3])
    syncScroll(active)
end
-- This client can crash inside GetPoint on the main chat frame. Use only
-- resolved bounds and the same UIParent origin as FCF_UpdateDockPosition.
-- Keep the pre-inset coordinates in memory, never in the player's profile.
local inset
-- #132: never enumerate the native dock's anchors, even inside pcall.
-- The HUD owns the outer selection rectangle. Only the message area is
-- written back to the client, in its own units relative to UIParent.
local function usable(f)
    return not D.loggingOut and f and f==ChatFrame1 and f==DEFAULT_CHAT_FRAME and SIMPLE_CHAT~="1"
        and not MOVING_CHATFRAME and not f.resizing and f.SetUserPlaced
end
function D:HUDMetrics()
    local f=ChatFrame1
    if not usable(f) or not self:Active() then return end
    local scale=f:GetEffectiveScale()
    local parent=UIParent:GetEffectiveScale()
    if not scale or not parent or not (scale>0 and parent>0) then return end
    local k=scale/parent
    if not (k>.01 and k<10) then return end
    local d=DFUI.tempDB.Chat
    local controls=self.rail and d and d.dockStyle and d.showButtons and not d.blizzardButtons
    local left=controls and self.rail:GetWidth()+2 or 2*k
    local right=controls and self.holder:GetWidth()+2 or 3*k
    local tab=ChatFrame1Tab
    local top=3*k+(tab and tab:GetHeight() or 0)
    return {scale=k,left=left,top=top,bottom=6*k,extraW=left+right,extraH=top+6*k}
end
local function placeDock(f,x,y,w,h)
    -- Width/height may be unresolved between clearing a dual anchor and
    -- setting its replacement. Do not query the frame in that interval.
    local width,height=f:GetWidth(),f:GetHeight()
    f:ClearAllPoints()
    if not width or math.abs(width-w)>.001 then f:SetWidth(w) end
    if not height or math.abs(height-h)>.001 then f:SetHeight(h) end
    f:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x,y)
end
function D:PreviewHUD(a,screenH)
    local f,m=a.f,a.chat
    if not usable(f) then return end
    local k=m.scale
    local w,h=(a.w-m.extraW)/k,(a.h-m.extraH)/k
    local x,y=(a.x+m.left)/k,(screenH-a.y-a.h+m.bottom)/k
    if not (w>0 and w<32768 and h>0 and h<32768 and math.abs(x)<32768 and math.abs(y)<32768) then return end
    if not self.hud then
        local l,b,r,t=f:GetLeft(),f:GetBottom(),f:GetRight(),f:GetTop()
        if not l or not b or not r or not t or not (r>l and t>b and math.abs(l)<32768
            and math.abs(b)<32768 and r-l<32768 and t-b<32768) then return end
        self.hud={f=f,x=l,y=b,w=r-l,h=t-b}
    end
    placeDock(f,x,y,w,h)
end
function D:FinishHUD(save)
    local old=self.hud
    if not old then return end
    self.hud=nil
    if save then inset=nil
    else placeDock(old.f,old.x,old.y,old.w,old.h) end
end
local function fitRail(f,enabled)
    if not enabled and not inset then return end
    local left,right=f:GetLeft(),f:GetRight()
    if not left or not right or right<=left then return end
    local scale=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
    if not (scale>0) then return end
    local screen=DFUI:GetScreenSizeFor(UIParent)
    if D.hud or MOVING_CHATFRAME==f or f.resizing then return screen-right*scale end

    -- A new position belongs to the player. A bottom-right resize changes
    -- width and bottom independently of the space reserved on the left.
    if inset and math.abs(left-inset.x)>.01 then inset=nil end
    local x=inset and inset.left or left
    local width=right-left
    local originalWidth=width
    if inset and math.abs(width-inset.width)<.01 then originalWidth=inset.originalWidth end
    local target=x
    local targetWidth=originalWidth
    if enabled then
        local margin=(D.rail:GetWidth()+2)/scale
        if x<margin-.01 then
            target=margin
            -- Only oversized custom frames can run out of room on the right.
            targetWidth=math.min(originalWidth,screen/scale-margin)
            if targetWidth<=0 then return end
        end
    end
    local move=math.abs(left-target)>.01
    local resize=math.abs(width-targetWidth)>.01
    if move or resize then
        local bottom,height=f:GetBottom(),f:GetHeight()
        if not bottom or not height or height<=0 then return end
        if move then
            -- The old position may have been defined by multiple anchors.
            -- Preserve its resolved size when switching to a single point.
            f:ClearAllPoints()
            f:SetWidth(targetWidth)
            f:SetHeight(height)
            f:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",target,bottom)
        else
            f:SetWidth(targetWidth)
        end
        if target~=x then
            inset={left=x,x=target,originalWidth=originalWidth,width=targetWidth}
        else
            inset=nil
        end
        right=target+targetWidth
    end
    return screen-right*scale
end
local function layoutScroll(holder,room)
    local scrollX=math.min(2,room-holder:GetWidth())
    if D.scrollX~=scrollX then
        holder:ClearAllPoints()
        holder:SetPoint("TOPLEFT",ChatFrame1,"TOPRIGHT",scrollX,3)
        holder:SetPoint("BOTTOMLEFT",ChatFrame1,"BOTTOMRIGHT",scrollX,-6)
        D.scrollX=scrollX
    end
end
function D:Refresh(force)
    if not self.rail then return end
    local active=self:Active()
    local d=DFUI.tempDB.Chat
    self:UpdateSelection(d.doubleClick and active)
    if not force and not d.dockStyle and not inset then return end
    local f=ChatFrame1
    local enabled=d.dockStyle and d.showButtons and not d.blizzardButtons
    if self.sizing and (not enabled or not active or self.sizing.isLocked or FCF_Get_ChatLocked()) then stopResize() end
    local room=fitRail(f,enabled)
    if enabled then
        if not room then return end
        layoutScroll(self.holder,room)
    end
    local hover=active and (self.sizing or MouseIsOver(active,35,-12,-50,50))
    if active and not hover and self.rail:IsVisible() then
        hover=MouseIsOver(self.rail) or MouseIsOver(ChatFrameMenuButton)
    end
    for i=1,NUM_CHAT_WINDOWS do
        local name="ChatFrame"..i
        local frame=_G[name]
        if frame then
            local on=d.dockStyle and active and docked(frame) and true or false
            local skin=self.skins[frame]
            if not skin and on and _G[name.."Background"] then skin=createSkin(frame,name) end
            if skin then style(skin,on,frame==active,hover,force) end
        end
    end
    positionControls(d,active,hover)
end
function D:Bind()
    local function update() D:Refresh(true) end
    local function copyOptions()
        D:CopyOptionsChanged()
        update()
    end
    DFUI:NewCallbacks("Chat",{dockStyle=update,dockOpacity=update,doubleClick=copyOptions,copyButton=copyOptions})
    for _,key in ipairs({"showButtons","blizzardButtons","chatDarkMode","chatColor"}) do
        table.insert(DFUI.callbacks["Chat_"..key.."_changed"],update)
    end
end
function D:Start()
    if self.rail or not ChatFrame1Background then return end
    self:Create()
    self:Refresh(true)
    local driver=CreateFrame("Frame")
    driver:RegisterEvent("PLAYER_LOGOUT")
    driver:SetScript("OnEvent",function()
        driver:SetScript("OnUpdate",nil)
        stopResize()
        D.loggingOut=true
        D:FinishHUD(false)
        fitRail(ChatFrame1,false)
    end)
    local elapsed=0
    driver:SetScript("OnUpdate",function()
        elapsed=elapsed+arg1
        if elapsed<.1 then return end
        elapsed=0
        D:Refresh()
    end)
end
