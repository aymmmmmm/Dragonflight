local D=DFUI.ChatDock
local hook=DFUI.env.HookScript

-- The vanilla chat template has enableMouse="false". Keep hyperlinks and
-- wheel handling on the original frame, and catch plain clicks underneath.
local owner,pressed,first,pending,linkTime
local hooked={}
local function cancel()
    pressed,first,pending=nil,nil,nil
end
local function plainLeft()
    return (arg1=="LeftButton" or not arg1) and not IsShiftKeyDown() and not IsControlKeyDown()
        and not IsAltKeyDown() and not MOVING_CHATFRAME and not ChatFrame1.resizing
        and not (D.copyPanel and D.copyPanel:IsShown())
        and not (D.selection and D.selection:IsShown())
end
local function near(click,x,y)
    return math.abs(click.x-x)<=8 and math.abs(click.y-y)<=8
end
local function queue()
    -- A link click can follow mouse-up in the same dispatch.
    first,pressed,pending=nil,nil,owner
    D.clickDriver:Show()
end
local function receive()
    return owner and (this==owner or this==D.clickTarget or this==D.scrollBox)
end
local function down()
    if not receive() then return end
    if not plainLeft() or linkTime==GetTime() then cancel() return end
    local x,y=GetCursorPosition()
    pressed={x=x,y=y,time=GetTime()}
end
local function up()
    if not receive() then return end
    if not plainLeft() or not MouseIsOver(owner) or linkTime==GetTime() then cancel() return end
    local x,y=GetCursorPosition()
    local click=pressed
    pressed=nil
    if click and (not near(click,x,y) or GetTime()-click.time>.45) then cancel() return end
    local now=GetTime()
    if first and now==first.time then return end
    if first and now-first.time<=.45 and near(first,x,y) then queue()
    else first={x=x,y=y,time=now} end
end
local function doubleClick()
    if receive() and plainLeft() and linkTime~=GetTime() then queue() end
end
local function finishClick()
    D.clickDriver:Hide()
    local f=pending
    pending=nil
    if not f or f~=owner or f~=D:Active() or not DFUI.tempDB.Chat.doubleClick then return end
    D:SelectChat(f)
end
local function observe(frame)
    if hooked[frame] then return end
    hooked[frame]=true
    hook(frame,"OnMouseDown",down)
    hook(frame,"OnMouseUp",up)
end
function D:UpdateSelection(f)
    if self.selection and self.selection:IsShown() and
        (self.selection.source~=f or MOVING_CHATFRAME or ChatFrame1.resizing) then
        self.selection:Hide()
    end
    if owner==f then return end
    cancel()
    if self.clickTarget then self.clickTarget:Hide() end
    self.scrollBox=nil
    owner=f
    if not f then return end
    if not self.clickDriver then
        self.clickDriver=CreateFrame("Frame")
        self.clickDriver:Hide()
        self.clickDriver:SetScript("OnUpdate",finishClick)
        local b=CreateFrame("Button",nil,UIParent)
        b:RegisterForClicks("LeftButtonUp")
        b:SetScript("OnMouseDown",down)
        b:SetScript("OnClick",up)
        b:SetScript("OnDoubleClick",doubleClick)
        self.clickTarget=b
    end
    local b=self.clickTarget
    b:ClearAllPoints()
    b:SetAllPoints(f)
    b:SetFrameStrata(f:GetFrameStrata())
    b:SetFrameLevel(math.max(0,f:GetFrameLevel()-1))
    b:Show()
    if not hooked[f] then
        observe(f)
        hook(f,"OnHyperlinkClick",function()
            if this==owner then linkTime=GetTime() cancel() end
        end)
    end
    -- ChatMOD creates a full-size child on each tab. Observe it only if
    -- it already accepts mouse clicks, without changing its wheel script.
    local box=_G[f:GetName().."ScrollBox"]
    if box and box:GetParent()==f and box:IsMouseEnabled() then
        self.scrollBox=box
        observe(box)
    end
end

-- Independent of the optional saved history. Keep formatting until the
-- snapshot is opened so combat messages need no parsing on receipt.
local buffers={}
local limit=100
function D:Remember(i,text)
    local d=DFUI.tempDB.Chat
    if not (d.doubleClick or d.copyButton) or not i then return end
    local b=buffers[i]
    if not b then b={head=0,count=0} buffers[i]=b end
    b.head=math.mod(b.head,limit)+1
    b[b.head]=text
    b.count=math.min(limit,b.count+1)
end
function D:CopyOptionsChanged()
    local d=DFUI.tempDB.Chat
    if not d.doubleClick and not d.copyButton then buffers={} end
    if not d.copyButton and self.copyPanel then self.copyPanel:Hide() end
end
local function plainText(text)
    text=string.gsub(text,"||","\001")
    text=string.gsub(text,"|H.-|h(.-)|h","%1")
    text=string.gsub(text,"|[cC]%x%x%x%x%x%x%x%x","")
    text=string.gsub(text,"|[rR]","")
    text=string.gsub(text,"|T.-|t","")
    return (string.gsub(text,"\001","|"))
end
local function snapshot(i)
    local b=buffers[i]
    local rows={}
    if b then
        for n=b.count-1,0,-1 do
            local index=math.mod(b.head-1-n+limit,limit)+1
            table.insert(rows,plainText(b[index]))
        end
    end
    return table.concat(rows,"\n"),table.getn(rows)
end

-- A native message frame cannot select text. Temporarily cover only its
-- message area with a frozen, selectable view, leaving the live log intact.
local function createSelection()
    local s=CreateFrame("ScrollFrame","DFUI_ChatSelection",UIParent)
    s:Hide()
    s:SetFrameStrata("MEDIUM")
    s:EnableMouse(true)
    s:EnableMouseWheel(true)
    table.insert(UISpecialFrames,s:GetName())
    local bg=s:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(s)
    bg:SetTexture(.035,.04,.05,1)
    s.empty=DFUI.Typography.Apply(s:CreateFontString(nil,"OVERLAY"),"note")
    s.empty:SetPoint("CENTER",s,"CENTER",0,0)
    s.empty:SetText(DFUI.L("当前页签暂无可复制的消息，按 Esc 返回"))
    local edit=CreateFrame("EditBox",nil,s)
    edit:SetMultiLine(true)
    edit:SetMaxLetters(0)
    -- 打开时换成被选取聊天窗的字体和字号
    DFUI.Typography.SearchInput(edit,DFUI.Typography.face,DFUI.Typography.style.input.size)
    edit:SetAutoFocus(false)
    edit:EnableMouse(true)
    edit:SetScript("OnEscapePressed",function() s:Hide() end)
    edit:SetScript("OnEditFocusLost",function() if s:IsShown() then s:Hide() end end)
    edit:SetScript("OnTextChanged",function()
        if s.text and not s.restoring and edit:GetText()~=s.text then
            s.restoring=true
            edit:SetText(s.text)
            s.restoring=nil
        end
    end)
    s:SetScrollChild(edit)
    s.edit=edit
    function s:MoveTo(offset)
        local range=self:GetVerticalScrollRange() or 0
        local pos=math.min(range,math.max(0,offset))
        if pos~=self:GetVerticalScroll() then self:SetVerticalScroll(pos) end
        if D.scroll:IsVisible() then
            local h=self.source:GetHeight()
            D.scroll.UpdateThumb(pos,range,h,h+range)
            if pos<range then D.last:Show() else D.last:Hide() end
        end
    end
    function s:Step(delta)
        if IsShiftKeyDown() then self:MoveTo(delta<0 and 0 or self:GetVerticalScrollRange())
        else self:MoveTo((self:GetVerticalScroll() or 0)+delta*self.line) end
    end
    s:SetScript("OnMouseWheel",function() s:Step(-arg1) end)
    s:SetScript("OnHide",function()
        s:SetScript("OnUpdate",nil)
        s.source,s.text=nil,nil
        edit:ClearFocus()
        edit:SetText("")
        D.scroll.chatHeight=nil
    end)
    return s
end
function D:SelectChat(f)
    local text,count=snapshot(f:GetID())
    if not self.selection then self.selection=createSelection() end
    local s=self.selection
    local face,size,flags=f:GetFont()
    s.source,s.text,s.line=f,text,size or 14
    s:ClearAllPoints()
    s:SetScale(f:GetEffectiveScale()/UIParent:GetEffectiveScale())
    s:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
    s:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",0,0)
    s.edit:SetWidth(f:GetWidth())
    s.edit:SetHeight(f:GetHeight())
    s.edit:SetFont(face or DFUI.tools.GUIFont(),s.line,flags or "")
    if count==0 then s.empty:Show() else s.empty:Hide() end
    local offset=f.GetCurrentScroll and f:GetCurrentScroll() or 0
    local top=f.AtTop and f:AtTop() and not f:AtBottom()
    s:Show()
    s.edit:SetText(text)
    s.edit:SetFocus()
    s.edit:HighlightText(0,0)
    s:SetScript("OnUpdate",function()
        s:SetScript("OnUpdate",nil)
        s:UpdateScrollChildRect()
        s:MoveTo(top and 0 or (s:GetVerticalScrollRange() or 0)-offset*s.line)
    end)
end

function D:DrawClipboard(button)
    local function part(x,y,w,h,r,g,b)
        local t=button:CreateTexture(nil,"ARTWORK")
        t:SetTexture(r,g,b)
        t:SetWidth(w) t:SetHeight(h)
        t:SetPoint("TOPLEFT",button,"TOPLEFT",x,-y)
    end
    part(5,5,12,14,.85,.54,.10)
    part(6,6,10,12,1,.87,.46)
    part(8,3,6,4,.54,.31,.05)
    part(9,3,4,3,1,.84,.15)
    for i=0,2 do part(8,9+i*3,i==2 and 4 or 6,1,.40,.24,.05) end
end

local function createPanel()
    local p=DFUI.CreatePaperDollFrame("DFUI_ChatCopy",UIParent,560,382,2)
    p:Hide()
    p:SetFrameStrata("DIALOG")
    p:SetPoint("CENTER",UIParent,"CENTER",0,0)
    p:SetClampedToScreen(true)
    p:EnableMouse(true)
    p:SetMovable(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart",function() p:StartMoving() end)
    p:SetScript("OnDragStop",function() p:StopMovingOrSizing() p:SetUserPlaced(false) end)
    table.insert(UISpecialFrames,p:GetName())
    p.title=p:CreateFontString(nil,"OVERLAY")
    DFUI.StylePanelTitle(p,p.title)
    p.title:SetWidth(480)
    p.close=DFUI.CreateRedButton(p,"close",function() p:Hide() end)
    p.close:SetPoint("TOPRIGHT",p,"TOPRIGHT",-3,-2)
    local hint=DFUI.Typography.Apply(p:CreateFontString(nil,"OVERLAY"),"note")
    hint:SetPoint("BOTTOM",p,"BOTTOM",0,13)
    hint:SetText(DFUI.L("拖动选取文字     Ctrl+A 全选     Ctrl+C 复制     Esc 关闭"))
    local body=DFUI.CreateRetailInset(p,{anchors={12,-31,-12,38}})
    body:Show()
    local scroll=CreateFrame("ScrollFrame",nil,body)
    scroll:SetPoint("TOPLEFT",body,"TOPLEFT",11,-9)
    scroll:SetWidth(492) scroll:SetHeight(295)
    local edit=CreateFrame("EditBox",nil,scroll)
    edit:SetMultiLine(true)
    edit:SetMaxLetters(99999)
    edit:SetWidth(492) edit:SetHeight(295)
    edit:SetAutoFocus(false)
    DFUI.Typography.SearchInput(edit,DFUI.Typography.face,DFUI.Typography.style.input.size)
    edit:SetScript("OnEscapePressed",function() p:Hide() end)
    scroll:SetScrollChild(edit)
    local bar
    local function move(pos)
        local range=scroll:GetVerticalScrollRange() or 0
        local offset=math.min(range,math.max(0,pos))
        scroll:SetVerticalScroll(offset)
        bar.UpdateThumb(offset,range,295,295+range)
    end
    local function step(delta) move((scroll:GetVerticalScroll() or 0)+delta*42) end
    bar=DFUI.CreateMinimalScrollbar(body,scroll,{width=17,slim=true,xOffset=23,
        onScrollDelta=step,onScrollAbs=function(ratio) move(ratio*scroll:GetVerticalScrollRange()) end})
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel",function() step(-arg1) end)
    edit:SetScript("OnTextChanged",function()
        scroll:UpdateScrollChildRect()
        move(scroll:GetVerticalScroll() or 0)
    end)
    p:SetScript("OnHide",function()
        p:SetScript("OnUpdate",nil)
        edit:ClearFocus()
        edit:SetText("")
        if ChatFrameEditBox:IsVisible() then ChatFrameEditBox:SetFocus() end
    end)
    p.edit=edit
    p.scroll=scroll
    p.bottom=function()
        p:SetScript("OnUpdate",nil)
        scroll:UpdateScrollChildRect()
        move(scroll:GetVerticalScrollRange() or 0)
    end
    return p
end
function D:OpenCopy()
    local f=self:Active()
    if not f or not DFUI.tempDB.Chat.copyButton then return end
    if self.selection then self.selection:Hide() end
    if not self.copyPanel then self.copyPanel=createPanel() end
    local p=self.copyPanel
    local text,count=snapshot(f:GetID())
    local tab=_G[f:GetName().."Tab"]
    p.title:SetText(DFUI.L("复制聊天").."  ·  "..(tab:GetText() or "").."  ("..count..")")
    p:Show()
    p.edit:SetText(text)
    p.edit:SetFocus()
    p.edit:HighlightText()
    p:SetScript("OnUpdate",p.bottom)
end
