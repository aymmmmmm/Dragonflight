setfenv(1,DFUI:GetEnv())
local M,T,P=DFUI.Meter,DFUI.tools,DFUI.Typography
local L=M.L
local gold=P.gold
local tex=DFUI:GetInfoOrCons("tex")
local art=tex.."meter\\"
-- A running 1.12 client can reload Lua before it sees newly installed files.
local fallback={
    header={.105,.078,.044,.98}, socket={.24,.17,.075,1},
    rail={.06,.05,.04,1}, radio={.25,.21,.15,.8},
    hover={1,.82,.35,.14},
    fill="Interface\\TargetingFrame\\UI-StatusBar",
    arrow="Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up",
    gear="Interface\\Icons\\INV_Misc_Gear_01",
    minus="Interface\\Buttons\\UI-MinusButton-Up",
    plus="Interface\\Buttons\\UI-PlusButton-Up",
    close="Interface\\Buttons\\UI-Panel-MinimizeButton-Up",
    next="Interface\\Buttons\\UI-SpellbookIcon-NextPage-Up",
    selected="Interface\\Buttons\\UI-CheckBox-Check",
}
function M:Skin(texture,name)
    local path=art..name..".tga"
    local ok=texture:SetTexture(path)
    if (ok and ok~=0) or (ok==nil and texture:GetTexture()==path) then return true end
    local alt=fallback[name]
    if type(alt)=="table" then texture:SetTexture(unpack(alt))
    elseif alt then texture:SetTexture(alt) end
    return false
end
local headerHeight=32
local floor,max,min=math.floor,math.max,math.min
local function show(f,on) if on then f:Show() else f:Hide() end end
local function mouse(f,on) if on then f:EnableMouse(true) else f:EnableMouse(false) end end
local function size(f,w,h) f:SetWidth(w) f:SetHeight(h) end
local function text(f,value,n,align,color)
    local fs=T.CreateFont(f,n,value,color or P.white,align)
    fs:SetFont(T.GUIFont(),n,"OUTLINE")
    fs:SetJustifyH(align or "LEFT")
    fs:SetHeight(n+4)
    return fs
end
M.Text=text
local function fill(f,layer,r,g,b,a)
    local t=f:CreateTexture(nil,layer)
    t:SetTexture(r,g,b,a)
    t:SetAllPoints(f)
    return t
end
-- The 68-unit popup sprite includes a nine-unit outer shadow. Stretch only its
-- middle so the bevel stays one unit wide on both submenus and wide spell panes.
local function popupSkin(f)
    local first=f:CreateTexture(nil,"BACKGROUND")
    if not M:Skin(first,"panel") then return false end
    local uv={0,18/68,50/68,1}
    for row=1,3 do
        for col=1,3 do
            local t=first
            if row~=1 or col~=1 then
                t=f:CreateTexture(nil,"BACKGROUND")
                M:Skin(t,"panel")
            end
            t:SetTexCoord(uv[col],uv[col+1],uv[row],uv[row+1])
            local x=col==3 and "RIGHT" or "LEFT"
            local y=row==3 and "BOTTOM" or "TOP"
            t:SetPoint("TOPLEFT",f,y..x,col==2 and 9 or -9,row==2 and -9 or 9)
            x=col==1 and "LEFT" or "RIGHT"
            y=row==1 and "TOP" or "BOTTOM"
            t:SetPoint("BOTTOMRIGHT",f,y..x,col==2 and -9 or 9,row==2 and 9 or -9)
            t:SetVertexColor(1,.81,.39)
        end
    end
    return true
end
function M:Panel(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    if popupSkin(f) then return f end
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",
        tile=true,tileSize=8,edgeSize=10,insets={left=2,right=2,top=2,bottom=2}})
    f:SetBackdropColor(.008,.006,.005,.985)
    f:SetBackdropBorderColor(.58,.43,.22,.95)
    return f
end
local function button(f,title,w,h)
    local b=T.CreateButton(f,title,w,h,true,gold)
    b.text:SetFont(T.GUIFont(),13,"OUTLINE")
    return b
end
local function updateFace(b)
    local name=b.symbol
    local suffix=""
    if name~="close" then
        if b.pressed then suffix="-down"
        elseif name~="minus" and name~="plus" then
            if b.menuOpen then suffix="-open"
            elseif b.over then suffix="-hover" end
        end
    end
    local key=name..suffix
    if b.faceKey==key then return end
    if suffix=="" or not M:Skin(b.face,key) then M:Skin(b.face,name) end
    b.faceKey=key
end
function M:MenuFace(b)
    if self.openFace then
        self.openFace.menuOpen=nil
        updateFace(self.openFace)
    end
    self.openFace=b
    if b then b.menuOpen=true updateFace(b) end
end
function M:Face(b,name)
    if not b.face then
        b.face=b:CreateTexture(nil,"BACKGROUND")
        local pad=name=="socket" and 7 or name=="arrow" and 1 or 0
        b.face:SetPoint("TOPLEFT",b,"TOPLEFT",-pad,pad)
        b.face:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",pad,-pad)
        b.dfHighlight:Hide()
        if name=="minus" or name=="plus" or name=="close" then
            local hover=b:CreateTexture(nil,"HIGHLIGHT")
            hover:SetAllPoints(b)
            hover:SetBlendMode("ADD")
            self:Skin(hover,"hover")
        end
        local enter,leave=b:GetScript("OnEnter"),b:GetScript("OnLeave")
        b:SetScript("OnEnter",function()
            this.over=true updateFace(this)
            if enter then enter() end
        end)
        b:SetScript("OnLeave",function()
            this.over,this.pressed=nil,nil updateFace(this)
            if leave then leave() end
        end)
        b:SetScript("OnMouseDown",function() this.pressed=true updateFace(this) end)
        b:SetScript("OnMouseUp",function() this.pressed=nil updateFace(this) end)
        b:SetScript("OnHide",function() this.over,this.pressed=nil,nil updateFace(this) end)
    end
    b.symbol=name
    updateFace(b)
end
local function tip()
    if not this.tip then return end
    GameTooltip:SetOwner(this,"ANCHOR_TOP")
    GameTooltip:SetText(this.tip,1,.82,.18)
    if this.note then GameTooltip:AddLine(this.note,.9,.9,.9,true) end
    GameTooltip:Show()
end
local function leave() if GameTooltip:IsOwned(this) then GameTooltip:Hide() end end
function M:Tip(b,label)
    b.tip=label
    b:SetScript("OnEnter",tip)
    b:SetScript("OnLeave",leave)
end
local function number(n,rate)
    if n>=1000000 then return string.format("%.2fM",n/1000000) end
    if n>=10000 then return string.format("%.1fk",n/1000) end
    if rate then return string.format("%.1f",n) end
    return tostring(floor(n+.5))
end
local actions={deaths=true,interrupts=true,dispels=true}
function M:Clock(seconds)
    return string.format("[%02d:%02d]",floor(seconds/60),math.mod(floor(seconds),60))
end
function M:Value(mode,row,seconds,total,format)
    if mode=="threat" then
        return number(row.value)..(row.percent and row.percent>=0 and "  "..row.percent.."%" or "")
    end
    local n=row.value
    local value=number(n)
    if not actions[mode] then
        local other=number(n/seconds,true)
        if mode=="dps" or mode=="hps" then value,other=other,value end
        if format>=2 then value=value.." ("..other..")" end
    end
    if format==3 and total>0 then value=value.."  "..floor(n*100/total+.5).."%" end
    return value
end

local function scroll()
    local w=this.window
    local key=this.detail and "scroll" or "offset"
    w[key]=max(0,w[key]-arg1)
    M:Draw(w)
end
local function createRow(w,parent,detail)
    local b=CreateFrame("Button",nil,parent)
    b.window,b.detail=w,detail
    b.base=b:CreateTexture(nil,"BACKGROUND")
    b.edge=b:CreateTexture(nil,"ARTWORK")
    M:Skin(b.edge,"edge")
    b.bar=b:CreateTexture(nil,"BORDER")
    M:Skin(b.bar,"fill")
    b.icon=b:CreateTexture(nil,"ARTWORK")
    b.icon:SetPoint("LEFT",b,"LEFT",0,0)
    -- The row renderer owns both fonts, including changes of locale and size.
    b.nameFS=b:CreateFontString(nil,"OVERLAY")
    b.amount=b:CreateFontString(nil,"OVERLAY")
    b.nameFS:SetJustifyH("LEFT")
    b.amount:SetJustifyH("RIGHT")
    b.nameFS:SetTextColor(unpack(P.white))
    b.amount:SetTextColor(unpack(P.white))
    b.line=fill(b,"ARTWORK",1,.82,.3,.12)
    fill(b,"HIGHLIGHT",1,.87,.52,.18)
    b:SetScript("OnMouseWheel",scroll)
    M:Tip(b)
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",function()
        if M.editing==w or w.cfg.mode=="threat" then return end
        M:Dismiss()
        if detail or w.selected==this.entry.name then w.selected=nil
        else w.selected=this.entry.name end
        w.sticky=IsShiftKeyDown() and w.selected
        w.away=nil
        w.scroll=0
        M:Draw(w)
    end)
    return b
end

local function rowIcon(b,row,class,detail)
    local coords=class and DFUI_CLASS_ICON_COORDS[class]
    if coords then
        b.icon:SetTexture(tex.."ui\\UI-Classes-Circles.tga")
        b.icon:SetTexCoord(unpack(coords))
    else
        local name=string.gsub(row.name," %(.+%)$","")
        local path
        if detail and name==M.auto then path="Interface\\Icons\\INV_Sword_04"
        elseif detail and b.window.cfg.mode=="deaths" then
            path="Interface\\Icons\\INV_Misc_Bone_HumanSkull_01"
        elseif detail then
            path=DFUI_Libs.libcast:PlayerTexture(name)
        end
        b.icon:SetTexture(path or "Interface\\Icons\\INV_Misc_QuestionMark")
        DFUI.ItemArt.Icon(b.icon)
    end
end
local sample={
    {name="Aster",class="HUNTER",value=740},{name="Cinder",class="ROGUE",value=516},
    {name="Lumen",class="PRIEST",value=329},{name="Talia",class="MAGE",value=245},
    {name="Briar",class="DRUID",value=169}
}
local function paint(w,pane,rows,total,seconds,detail)
    local c=w.cfg
    local key=detail and "scroll" or "offset"
    local interactive=not c.pass and M.editing~=w
    local count=table.getn(rows)
    local rh,gap=c.bar,c.gap
    -- The spell pane has no header. Keep the same insets whether empty or populated.
    local top=detail and 12 or w.header:GetHeight()+2
    local left=detail and 13 or 5
    local bottom=detail and 14 or 6
    local height=pane:GetHeight()
    rh=min(rh,height-top-bottom)
    local limit=max(1,floor((height-top-bottom+gap)/(rh+gap)))
    local scrolling=count>limit
    -- Two arrow buttons and the thumb need vertical travel. Keep wheel scrolling below that.
    local scrollbar=scrolling and interactive and height>=86
    local right=detail and 14 or 1
    if scrollbar then right=right+(detail and 20 or 15)
    elseif detail and w.sticky then right=right+16
    elseif not detail and height<86 and not c.lock then right=right+15 end
    local width=pane:GetWidth()-left-right
    local preview=M.editing==w
    local offset=preview and 0 or min(w[key],max(0,count-limit))
    if not preview then w[key]=offset end
    local sizePx=min(c.font,rh-(c.style==2 and 4 or 2))
    local thin=c.style==2
    local indent=c.icons and rh+((thin or c.style==3) and 5 or 0) or 0
    local pinTop,pinBottom
    if not preview and not detail and c.mode~="enemy" and c.mode~="deaths" and scrolling and limit>1 then
        for i,row in ipairs(rows) do
            if row.name==M.player then
                if i<=offset then pinTop=i elseif i>offset+limit then pinBottom=i end
                break
            end
        end
    end
    local font=T.GUIFont()
    local numberFont=DFUI_FONT_PATHS["PT-Sans-Narrow-Bold"]
    for i=1,min(limit,count) do
        local index=(i==1 and pinTop) or (i==limit and pinBottom) or i+offset
        local row=rows[index]
        local b=pane.pool[i]
        if not b then b=createRow(w,pane,detail) pane.pool[i]=b end
        b.entry=row
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT",pane,"TOPLEFT",left,-top-(i-1)*(rh+gap))
        size(b,width,rh)
        local spellRow=detail and c.mode~="enemy"
        local class=row.class or M.classes[spellRow and w.selected or row.name]
        local tint=c.colors and DFUI:GetClassColor(class)
        local r,g,blue=.89,.65,.25
        if tint then r,g,blue=tint.r,tint.g,tint.b end
        local barWidth=width-indent-(thin and 0 or 4)
        local barHeight=thin and max(2,rh-sizePx-2) or rh-2
        local length=max(1,barWidth*row.value/max(1,rows[1].value))
        local bordered=c.style==3
        if b.style~=c.style then
            if not M:Skin(b.base,bordered and "bordered" or "rail") and bordered then
                M:Skin(b.base,"rail")
            end
            show(b.edge,not bordered)
        end
        b.base:ClearAllPoints()
        b.base:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",indent-2,bordered and -6 or -1)
        size(b.base,barWidth+(bordered and 8 or 4),barHeight+(bordered and 9 or 4))
        b.edge:ClearAllPoints()
        b.edge:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",indent-2,-1)
        size(b.edge,barWidth+4,barHeight+4)
        b.bar:ClearAllPoints()
        b.bar:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",indent,1)
        size(b.bar,length,barHeight)
        b.bar:SetVertexColor(r,g,blue,1)
        b.style=c.style
        show(b.line,not preview and (w.selected==row.name or index==pinTop or index==pinBottom))
        show(b.icon,c.icons)
        if c.icons then
            size(b.icon,rh,rh)
            rowIcon(b,row,not spellRow and class,spellRow)
        end
        local title=(detail and "" or index..". ")..row.name
        if row.tank then title=title.." *" end
        local format=detail and 3 or c.numbers
        local amount=M:Value(c.mode,row,seconds,total,format)
        local fullAmount=amount
        local room=barWidth-5
        local maxValueWidth=min(floor(room*.66),room-38)
        -- Drop optional fields before clipping the primary number. Hover still shows everything.
        local measured=math.ceil(DFUI.MeasureWidth(amount,numberFont,sizePx,"OUTLINE"))+3
        while measured>maxValueWidth and (format>1 or c.mode=="threat") do
            if DFUI.MeasureWidth(amount,numberFont,9,"OUTLINE")+3<=maxValueWidth then break end
            if c.mode=="threat" then
                amount=number(row.value)
            else
                format=format-1
                amount=M:Value(c.mode,row,seconds,total,format)
            end
            measured=math.ceil(DFUI.MeasureWidth(amount,numberFont,sizePx,"OUTLINE"))+3
            if c.mode=="threat" then break end
        end
        local valueWidth=min(maxValueWidth,measured)
        if valueWidth<6 then valueWidth=floor(room*.48) end
        local labelWidth=room-valueWidth-min(25,max(5,room-valueWidth-95))
        local amountSize=P.Fit(amount,valueWidth,numberFont,sizePx,"OUTLINE",9)
        local y=thin and math.floor((barHeight+1)/2) or 0
        local titleFont=not string.find(title,"[\128-\255]") and numberFont or font
        b.nameFS:ClearAllPoints()
        b.nameFS:SetPoint("LEFT",b,"LEFT",indent+2,y)
        P.CombatFont(b.nameFS,titleFont,P.Fit(title,labelWidth,titleFont,sizePx,"OUTLINE",10))
        size(b.nameFS,labelWidth,rh)
        local shownTitle=DFUI.TruncateToWidth(title,labelWidth,b.nameFS)
        if b.nameFS:GetText()~=shownTitle then b.nameFS:SetText(shownTitle) end
        b.amount:ClearAllPoints()
        b.amount:SetPoint("RIGHT",b,"RIGHT",thin and -3 or -7,y)
        P.CombatFont(b.amount,numberFont,amountSize)
        size(b.amount,valueWidth,rh)
        if b.amount:GetText()~=amount then b.amount:SetText(amount) end
        b.tip,b.note=title.."   "..fullAmount,nil
        if row.tank then b.note=L("当前坦克","Current tank")
        elseif c.mode~="threat" and not detail then
            b.note=L("点击查看明细，Shift 点击固定","Click for details, Shift-click to pin")
        end
        mouse(b,interactive)
        b:EnableMouseWheel(interactive)
        b:Show()
    end
    for i=min(limit,count)+1,table.getn(pane.pool) do pane.pool[i]:Hide() end
    show(pane.scrollbar,scrollbar)
    if scrollbar then
        pane.scrollbar.UpdateThumb(offset,count-limit,limit,count)
    end
end

local function initPane(f,w,detail)
    f.pool={}
    f.window,f.detail=w,detail
    local key=detail and "scroll" or "offset"
    local function jump(offset)
        w[key]=max(0,offset)
        M:Draw(w)
    end
    -- Keep arrow hit areas clear of the detail close button and main resize grip.
    f.scrollbar=DFUI.CreateMinimalScrollbar(f,f,{
        topInset=detail and 22 or headerHeight+2,botInset=detail and 14 or 16,
        xOffset=detail and -10 or -1,scale=.74,arrowTopPad=0,arrowBotPad=0,
        onScrollDelta=function(delta) jump(w[key]+delta) end,
        onScrollAbs=function(ratio) jump(floor(f.scrollbar.lastMaxOffset*ratio+.5)) end
    })
    f.scrollbar:Hide()
    f:SetScript("OnMouseWheel",scroll)
end

-- Hide handles away from the pointer without moving the text or re-sorting rows.
function M:Emphasis(w)
    local f=w.frame
    local over=self.editing==w or self.resizing==w or (MouseIsOver and MouseIsOver(f))
    f.scrollbar:SetAlpha(over and 1 or .3)
    w.grip:SetAlpha(over and 1 or 0)
end
function M:Beside(f,parent)
    local sw=self.screenWidth or DFUI:GetScreenSizeFor(UIParent)
    local right=sw-(parent:GetRight() or sw)
    local left=parent:GetLeft() or 0
    if f.detail and max(left,right)>0 then
        f:SetWidth(min(f:GetWidth(),max(240,max(left,right)-8)))
    end
    f:ClearAllPoints()
    if right>=f:GetWidth()+8 or right>left then
        f:SetPoint("TOPLEFT",parent,"TOPRIGHT",8,0)
    else
        f:SetPoint("TOPRIGHT",parent,"TOPLEFT",-8,0)
    end
end
function M:Draw(w)
    local c,f,d=w.cfg,w.frame,w.details
    local editing=self.editing==w
    -- Size hidden pooled frames too, so the global editor can preview their footprint.
    local mini=c.mini and not editing
    local shortFrame=c.height<60
    local h=shortFrame and 24 or headerHeight
    size(f,c.width,mini and h or c.height)
    local visible=editing or c.visibility==1 or c.visibility==2 and self.fighting
        or c.visibility==3 and (GetNumPartyMembers()>0 or GetNumRaidMembers()>0)
    if not visible then
        f:Hide() d:Hide()
        if self.menu and self.menu.owner==w then self:Dismiss() end
        return
    end
    local interactive=editing or not c.pass
    local mode=c.mode
    local scope=w.scope
    local s=scope=="overall" and self.overall or type(scope)=="table" and scope or self.current
    local seconds=self:Duration(s,GetTime())
    f:Show()
    w.header:SetHeight(h)
    f:SetAlpha(c.alpha/100)
    f.bg:SetAlpha(c.background/100)
    show(f.bg,not mini)
    self:Emphasis(w)
    show(w.overlay,editing)
    mouse(f,interactive)
    f:EnableMouseWheel(interactive and not mini)
    for _,b in ipairs(w.controls) do mouse(b,interactive) end
    show(w.grip,interactive and not mini and (editing or not c.lock))
    local live=mode=="threat"
    local label=self.labels[mode]
    if live and self.target then label=label.." · "..self.target end
    local timed=not editing and not live and (type(scope)=="table" or self.fighting and self.active)
    local timer=timed and self:Clock(seconds) or ""
    -- Keep the legacy 140-wide windows usable without changing their saved rectangle.
    local compact=c.width<170 or shortFrame
    local arrow,gear,fold=25,27,18
    if compact then arrow,gear,fold=19,20,16 end
    local short=live and "*" or scope=="current" and "C" or scope=="overall" and "O" or tostring(s.id)
    local timeWidth=string.len(short)>1 and (compact and 24 or 32) or (compact and 16 or 18)
    size(w.type,arrow,arrow)
    size(w.gear,gear,gear)
    size(w.fold,fold,compact and 17 or 19)
    w.fold:ClearAllPoints()
    w.fold:SetPoint("TOPRIGHT",f,"TOPRIGHT",-3,shortFrame and -3 or -5)
    size(w.time,timeWidth,18)
    w.time.text:SetText(DFUI.TruncateToWidth(short,timeWidth-2,w.time.text))
    -- One unit before the arrow, one after, five before the session button.
    local available=c.width-1-arrow-1-5-timeWidth-2-gear-2-fold-3
    local timerWidth=timed and math.ceil(DFUI.MeasureWidth(timer,w.timer))+4 or 0
    if available-timerWidth<52 then timer,timerWidth="",0 end
    w.timer:SetText(timer)
    w.type:ClearAllPoints()
    w.type:SetPoint("TOPLEFT",f,"TOPLEFT",timerWidth+1,shortFrame and -2 or compact and -6 or -3)
    available=available-timerWidth
    local face=self:TitleFont(c)
    if w.titleFace~=face or w.titleSize~=c.titleSize or w.titleChoice~=c.titleFont then
        if c.titleFont==1 then T.TrackFont(w.title.text) else T.UntrackFont(w.title.text) end
        w.title.text:SetFont(face,c.titleSize,"")
        w.titleFace,w.titleSize,w.titleChoice=face,c.titleSize,c.titleFont
    end
    size(w.title,available,h-2)
    w.title.text:SetHeight(h-2)
    w.title.text:SetWidth(available)
    w.title.text:SetText(DFUI.TruncateToWidth(label,available,w.title.text))
    w.title.tip,w.title.note=label,self.hints[mode]
    w.time.tip=live and L("实时目标","Live target") or string.format("%s  %d:%02d",
        scope=="overall" and L("总计","Overall") or s.enemy or L("当前战斗","Current segment"),floor(seconds/60),math.mod(floor(seconds),60))
    self:Face(w.fold,mini and "plus" or "minus")
    w.fold.tip=mini and L("展开","Expand") or L("最小化","Minimize")
    if mini then
        for _,b in ipairs(f.pool) do b:Hide() end
        f.scrollbar:Hide() w.empty:Hide() d:Hide()
        return
    end
    local rows,total
    if editing then rows,total,seconds=sample,1999,21
    else rows,total=self:Rows(s,mode) end
    paint(w,f,rows,total,seconds,false)
    -- Inactive regular sessions have an empty list in the reference.
    show(w.empty,live and not rows[1] and not editing)
    if live and not rows[1] then
        local hint=self.target and L("等待服务器仇恨数据","Waiting for threat data")
            or L("组队后选择战斗中的敌人","Target an enemy in group combat")
        w.empty:SetText(DFUI.TruncateToWidth(hint,c.width-8,w.empty))
        w.time.note=hint
    else
        w.time.note=nil
    end
    if w.selected and not editing and not live and not c.pass then
        local list,sum=self:Rows(s,mode,w.selected)
        if list[1] then
            size(d,max(200,c.width),max(86,c.height))
            self:Beside(d,f)
            show(d.close,w.sticky)
            d:Show()
            paint(w,d,list,sum,seconds,true)
            return
        end
        w.selected=nil
    end
    d:Hide()
end

function M:Place(w)
    local c=w.cfg
    local f=w.frame
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    self.screenWidth=sw
    f:ClearAllPoints()
    local h=c.mini and self.editing~=w and (c.height<60 and 24 or headerHeight) or c.height
    local scale=c.hudScale or 1
    if f:GetScale()~=scale then f:SetScale(scale) end
    f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",max(0,min(sw-c.width*scale,sw-c.width*scale+c.x))/scale,min(0,max(h*scale-sh,c.y))/scale)
end
function M:SavePosition(w,left,top)
    local sw,sh=DFUI:GetScreenSizeFor(UIParent)
    if not left or not top then left,top=w.frame:GetLeft(),w.frame:GetTop() end
    if not left or not top then return end
    local scale=w.cfg.hudScale or 1
    w.cfg.x,w.cfg.y=(left+w.cfg.width)*scale-sw,top*scale-sh
    w.frame:SetUserPlaced(false)
    self:Place(w)
end
function M:MakeWindow()
    local w={offset=0,scroll=0,controls={}}
    local f=CreateFrame("Frame",nil,UIParent)
    w.frame=f
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f.bg=f:CreateTexture(nil,"BACKGROUND")
    f.bg:SetAllPoints(f)
    if not self:Skin(f.bg,"background") then f.bg:SetTexture(0,0,0,1) end
    initPane(f,w,false)
    local top=f:CreateTexture(nil,"BORDER")
    top:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
    top:SetPoint("TOPRIGHT",f,"TOPRIGHT",0,0)
    w.header=top
    if not self:Skin(top,"header") then
        local edge=f:CreateTexture(nil,"ARTWORK")
        edge:SetPoint("BOTTOMLEFT",top,"BOTTOMLEFT",0,0)
        edge:SetPoint("BOTTOMRIGHT",top,"BOTTOMRIGHT",0,0)
        edge:SetHeight(1)
        edge:SetTexture(.65,.46,.2,.95)
    end
    local n=self.headerFontSize
    w.timer=text(f,"",n,"LEFT",gold)
    w.timer:SetFont(T.GUIFont(),n,"")
    P.Shadow(w.timer)
    w.timer:SetPoint("LEFT",top,"LEFT",1,1)
    local function control(label,hint)
        local b=button(f,label,18,18)
        M:Tip(b,hint)
        table.insert(w.controls,b)
        return b
    end
    w.type=control("",L("统计类型","Category"))
    M:Face(w.type,"arrow")
    w.title=control("")
    w.title.dfHighlight:Hide()
    w.title:SetPoint("LEFT",w.type,"RIGHT",1,1)
    w.title.text:ClearAllPoints()
    w.title.text:SetPoint("LEFT",w.title,"LEFT",0,0)
    w.title.text:SetJustifyH("LEFT")
    P.Shadow(w.title.text)
    w.fold=control("")
    M:Face(w.fold,"minus")
    w.gear=control("",L("设置","Settings"))
    w.gear:SetPoint("RIGHT",w.fold,"LEFT",-2,-2)
    M:Face(w.gear,"gear")
    w.time=control("C")
    w.time:SetPoint("RIGHT",w.gear,"LEFT",-2,3)
    w.time.text:SetFont(T.GUIFont(),n,"")
    P.Shadow(w.time.text)
    M:Face(w.time,"socket")
    w.empty=text(f,"",12,"CENTER",P.hint)
    w.empty:SetPoint("CENTER",f,"CENTER",0,-headerHeight/2)
    w.type:SetScript("OnClick",function() M:Menu(w,"category") end)
    w.title:SetScript("OnClick",w.type:GetScript("OnClick"))
    w.title:RegisterForDrag("LeftButton")
    w.title:SetScript("OnDragStart",function()
        if not w.cfg.lock or M.editing==w then M:Dismiss() f:StartMoving() end
    end)
    w.title:SetScript("OnDragStop",function()
        local left,top=f:GetLeft(),f:GetTop()
        f:StopMovingOrSizing()
        M:SavePosition(w,left,top)
        M:Draw(w)
        if M.editing==w then M:PlaceEditor() end
    end)
    w.time:SetScript("OnClick",function() if w.cfg.mode~="threat" then M:Menu(w,"time") end end)
    w.gear:SetScript("OnClick",function() M:Menu(w,"options") end)
    w.fold:SetScript("OnClick",function()
        M:Dismiss()
        if M.editing==w then M:EndEdit(false) else w.cfg.mini=not w.cfg.mini M:Draw(w) end
    end)
    w.grip=button(f,"",15,15)
    w.grip:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",0,0)
    w.grip:SetFrameLevel(f:GetFrameLevel()+3)
    local grip=w.grip:CreateTexture(nil,"BACKGROUND")
    -- Retain a small hit box so resizing never steals clicks from the last row.
    w.grip.dfHighlight:Hide()
    size(grip,60,60)
    grip:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",9,-8)
    if not self:Skin(grip,"grip") then w.grip.text:SetText("//") end
    w.grip:SetScript("OnEnter",function() M:Skin(grip,"grip-hover") end)
    w.grip:SetScript("OnLeave",function() M:Skin(grip,"grip") end)
    w.grip:SetScript("OnMouseDown",function()
        if arg1=="LeftButton" then M.resizing=w M:Skin(grip,"grip-down") end
    end)
    w.grip:SetScript("OnMouseUp",function()
        M.resizing=nil
        M:Skin(grip,"grip")
        if M.editing==w then M:PlaceEditor() end
    end)
    local d=M:Panel(f)
    w.details=d
    initPane(d,w,true)
    d:EnableMouseWheel(true)
    d.close=button(d,"",18,18)
    M:Face(d.close,"close")
    d.close:SetPoint("TOPRIGHT",d,"TOPRIGHT",-2,-2)
    d.close:SetFrameLevel(d:GetFrameLevel()+7)
    d.close:SetScript("OnClick",function() w.selected=nil M:Draw(w) end)
    local overlay=CreateFrame("Frame",nil,f)
    w.overlay=overlay
    overlay:SetPoint("TOPLEFT",f,"TOPLEFT",-3,3)
    overlay:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",3,-3)
    overlay:SetFrameLevel(f:GetFrameLevel()+10)
    overlay:SetBackdrop({edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=10})
    overlay:SetBackdropBorderColor(1,.86,.23,1)
    overlay:EnableMouse(false)
    overlay:Hide()
    d:Hide()
    f:Hide()
    return w
end
