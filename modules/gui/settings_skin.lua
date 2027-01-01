-- Dragonflight SharedXML/Settings. All coordinates below are display sizes.
-- Each sprite is a complete texture. Thin strips repeat their source pixels.
local skin={}
local locked=DFUI.tools.ControlDisabled
DFUI.gui.SettingsSkin=skin
-- ScrollFrame starts 10 units inside the page. Align its headings with
-- the page title and divider at x=23, in both wide and folded layouts.
skin.cardInset=13
local root=DFUI:GetInfoOrCons("tex")
local art=root.."gui\\settings\\"
local scroll=root.."interface\\buttons\\minimal-sb-"

local function texture(parent,name,layer)
    local t=parent:CreateTexture(nil,layer or "ARTWORK")
    t:SetTexture(art..name)
    return t
end
local function corner(f,name,point,x,y,w,h)
    local t=texture(f,name)
    t:SetPoint(point,f,point,x,y)
    t:SetWidth(w) t:SetHeight(h)
    return t
end
local function between(f,name,left,right)
    local t=texture(f,name)
    t:SetPoint("TOPLEFT",left,"TOPRIGHT",0,0)
    t:SetPoint("BOTTOMRIGHT",right,"BOTTOMLEFT",0,0)
    return t
end
function skin.Divider(parent,inset,y,right,bottom)
    local line=texture(parent,"divider")
    local leftPoint=bottom and "BOTTOMLEFT" or "TOPLEFT"
    local rightPoint=bottom and "BOTTOMRIGHT" or "TOPRIGHT"
    line:SetPoint(leftPoint,parent,leftPoint,inset,-y)
    line:SetPoint(rightPoint,parent,rightPoint,-(right or inset),-y)
    line:SetHeight(1)
    return line
end

-- Match the warm black in the Options reference without bleeding HUD art
-- through the window. Options_InnerFrame supplies the edge shading.
function skin.Background(parent,bounds)
    local fill=parent:CreateTexture(nil,"BACKGROUND")
    fill:SetTexture("Interface\\Buttons\\WHITE8X8")
    fill:SetVertexColor(9/255,5/255,3/255,1)
    fill:SetAllPoints(bounds)
    return fill
end

-- Scenic rows from the same 512px sheets as the character panel. Keep the
-- gutters out of the crop and use BORDER above the opaque inset backdrop.
local layoutRows={classic=2,expedition=0,compact=3}
function skin.LayoutArt(parent,key,w,h,selected)
    local t=parent.art
    if not t then
        t=parent:CreateTexture(nil,"BORDER")
        t:SetPoint("RIGHT",parent,"RIGHT",-2,0)
        t:SetWidth(w) t:SetHeight(h)
        parent.art=t
    end
    local row=layoutRows[key]
    local page=row and 3 or 2
    if t.page~=page then
        local prefix=root.."character\\doll-"
        t.page=nil
        if DFUI.TrySetTexture(t,prefix.."rep"..page..".tga") or
            DFUI.TrySetTexture(t,prefix.."r"..page..".blp") then
            t.page=page
        else
            -- Never leave the last layout's art on a failed bind. Retry on
            -- the next render, including after reopening the same dialog.
            t:SetTexture("Interface\\Buttons\\WHITE8X8")
        end
    end
    local scale=math.min(335/w,115/h)
    local x,y=170,60+(row or 0)*120
    t:SetTexCoord((x-w*scale/2)/512,(x+w*scale/2)/512,(y-h*scale/2)/512,(y+h*scale/2)/512)
    if not t.page then
        t:SetGradientAlpha("HORIZONTAL",.12,.09,.06,0,.37,.26,.14,.8)
    elseif selected then
        t:SetGradientAlpha("HORIZONTAL",.6,.42,.24,.1,1,.91,.75,1)
    else
        t:SetGradientAlpha("HORIZONTAL",.33,.32,.31,0,.86,.88,.94,.88)
    end
end

-- The title can stay visible while minimized. Keep the top corners on it,
-- independent of the lower frame. The inner separator belongs to the rail.
-- Transient zoom only. The settings title is a sibling, the HUD manager
-- is a child of the editing overlay. Neither should resize the game UI.
function skin.WindowGestures(panel,handle,resize,reset)
    local grip=CreateFrame("Button",nil,panel)
    grip:SetWidth(16) grip:SetHeight(16)
    grip:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-5,5)
    grip:SetFrameLevel(panel:GetFrameLevel()+8)
    grip:SetNormalTexture(root.."meter\\grip.tga")
    grip:SetHighlightTexture(root.."meter\\grip-hover.tga")
    local function stop()
        grip:SetScript("OnUpdate",nil)
    end
    grip:SetScript("OnMouseUp",stop)
    grip:SetScript("OnHide",stop)
    grip:SetScript("OnMouseDown",function()
        if arg1~="LeftButton" then return end
        local x,y=GetCursorPosition()
        local start,w,h=panel:GetScale(),panel:GetWidth(),panel:GetHeight()
        local unit=UIParent:GetEffectiveScale()
        grip:SetScript("OnUpdate",function()
            local mx,my=GetCursorPosition()
            local dx,dy=(mx-x)/w,(y-my)/h
            resize(start+(math.abs(dx)>math.abs(dy) and dx or dy)/unit)
        end)
    end)
    handle:EnableMouseWheel(true)
    handle:SetScript("OnMouseWheel",function()
        if IsControlKeyDown() then resize(panel:GetScale()+arg1*.05) end
    end)
    local down=handle:GetScript("OnMouseDown")
    local last,lx,ly
    handle:SetScript("OnMouseDown",function()
        if arg1~="LeftButton" then return end
        local now=GetTime()
        local x,y=GetCursorPosition()
        if last and now-last<.32 and math.abs(x-lx)+math.abs(y-ly)<6 then
            last=nil
            panel:StopMovingOrSizing()
            reset()
        else
            last,lx,ly=now,x,y
            if down then down() end
        end
    end)
    return grip
end

function skin.Window(work,title,main,rail,height)
    -- The Escape menu has a fixed title and body on the same frame.
    local single=title==main
    local first=not title.band
    if first then
        local tl=corner(title,"frame-tl","TOPLEFT",-1,0,63.5,32)
        local tr=corner(title,"frame-tr","TOPRIGHT",5,0,75,32)
        title.band=between(title,"frame-top",tl,tr)
    end
    work.titleBand=title.band
    local bl=corner(main,"frame-bl","BOTTOMLEFT",-1,-5,20.5,32)
    local br=corner(main,"frame-br","BOTTOMRIGHT",5,-5,32,32)
    between(main,"frame-bottom",bl,br)
    for _,side in ipairs({"left","right"}) do
        local left=side=="left"
        local point=left and "TOPLEFT" or "TOPRIGHT"
        local bottom=left and "BOTTOMLEFT" or "BOTTOMRIGHT"
        local x=left and -1 or 5
        local width=left and 8 or 16
        if first and not single then
            local upper=texture(title,"frame-"..side)
            upper:SetWidth(width)
            upper:SetPoint(point,title,point,x,-32)
            upper:SetPoint(bottom,title,bottom,x,0)
        end
        local lower=texture(main,"frame-"..side)
        lower:SetWidth(width)
        lower:SetPoint(point,main,point,x,single and -32 or 0)
        lower:SetPoint(bottom,main,bottom,x,27)
    end
    -- Options_InnerFrame, 10.1.0.50000 atlas 733 / member 14460.
    -- Its separator and edge gradients are already baked into the image.
    if work.v2 and not single then
        local inner=main:CreateTexture(nil,"ARTWORK")
        if DFUI.TrySetTexture(inner,art.."options-101.tga") then
            inner:SetTexCoord(1/1024,887/1024,147/1024,765/1024)
            inner:SetWidth(886) inner:SetHeight(618)
            inner:SetPoint("TOPLEFT",main,"TOPLEFT",17,0)
            work.innerFrame=inner
            return
        end
        inner:Hide()
    end
    local pad=single and 10 or work.v2 and 17 or work.rail and 8 or 17
    local top=single and -32 or 0
    local l=corner(main,"inner-left","TOPLEFT",pad,top,32,height)
    local r=corner(main,"inner-right","TOPRIGHT",-pad,top,32,height)
    between(main,"inner-fill",l,r)
    if rail then
        local rule=corner(rail,"inner-rule","TOPRIGHT",0,0,2,height)
        if work.v2 then rule:SetPoint("BOTTOMRIGHT",rail,"BOTTOMRIGHT",0,0) end
    end
end

function skin.Group(parent,width,height)
    local f=CreateFrame("Frame",nil,parent)
    f:SetWidth(width)
    f:SetHeight(height)
    return f
end

function skin.Inset(f,shade)
    f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1,
        insets={left=1,right=1,top=1,bottom=1}})
    f:SetBackdropColor(shade,shade*.82,shade*.72,1)
    f:SetBackdropBorderColor(.235,.215,.205,1)
end

function skin.Search(edit)
    edit:SetBackdrop(nil)
    local size=DFUI.tools.ScaledSize(DFUI.Typography.body)
    local hint,clear=DFUI.StylePanelSearch(edit,size,DFUI.tools.GUIFont())
    local height=math.max(22,size+8)
    for _,t in ipairs({edit.capLeft,edit.center,edit.capRight}) do t:SetHeight(height) end
    DFUI.tools.TrackFont(edit)
    DFUI.tools.TrackFont(hint)
    clear:SetScript("OnClick",function() edit:SetText("") edit:SetFocus() end)
end

-- Some of the GUI factories also supply chat, the meter and the game menu.
function skin.Contains(parent)
    while parent and parent~=UIParent do
        if parent.dfSettingsRoot then return true end
        parent=parent:GetParent()
    end
end

function skin.ListEntry(b)
    if b.dfListEntry then return end
    b.dfListEntry=true
    local t=b.dfHighlight
    t:ClearAllPoints()
    t:SetAllPoints(b)
    t:SetTexture(art.."hover")
    t:SetBlendMode("BLEND")
end
function skin.MenuEntry(b)
    skin.ListEntry(b)
    b.text:SetFont(DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(DFUI.Typography.style.option.size),"")
    DFUI.Typography.Shadow(b.text)
    -- Reserve a stable check column even when scrolling through long labels.
    b.text:ClearAllPoints()
    b.text:SetPoint("LEFT",b,"LEFT",27,0)
    b.text:SetJustifyH("LEFT")
    b.dfMenuCheck=corner(b,"menu-check","LEFT",6,0,15,14)
    b.dfMenuCheck:Hide()
end
function skin.MarkChoice(b,selected)
    if not b.dfMenuCheck then return end
    if selected then
        if not b.dfMenuBand then
            local band=texture(b,"selected","BACKGROUND")
            band:SetAllPoints(b)
            band:SetAlpha(.45)
            b.dfMenuBand=band
        end
        b.dfMenuCheck:Show()
        b.dfMenuBand:Show()
    else
        b.dfMenuCheck:Hide()
        if b.dfMenuBand then b.dfMenuBand:Hide() end
    end
end
function skin.MenuArrow(b)
    local t=corner(b,"menu-arrow","RIGHT",-13,0,12,5)
    b.dfMenuArrow=t
    t:SetDrawLayer("OVERLAY")
    b.text:ClearAllPoints()
    b.text:SetPoint("CENTER",b,"CENTER",-10,0)
end

-- Measure the full localized label again on resize. The item ID used by
-- the menu and the profile must never contain the displayed ellipsis.
function skin.ChoiceLabel(b,label)
    local width=math.max(1,b:GetWidth()-(b.dfMenuArrow and 40 or 20))
    if b.text.dfFullCaption and b.text.dfClipped==label then label=b.text.dfFullCaption end
    local path=DFUI.tools.GUIFont()
    local size=DFUI.Typography.Fit(label,width,path,DFUI.tools.ScaledSize(13),"",10)
    b.text:SetFont(path,size,"")
    local shown=DFUI.TruncateToWidth(label,width,b.text)
    b.text:SetText(shown)
    b.text.dfFullCaption=shown~=label and label or nil
    b.text.dfClipped=shown~=label and shown or nil
end
function skin.MenuOpen(b,open)
    if not b.dfFace or not b.dfSettingsPopup then return end
    b.dfFace:SetTexture(art..(open and "dropdown-open" or "dropdown"))
    if b.dfMenuArrow then b.dfMenuArrow:SetTexCoord(0,1,open and 1 or 0,open and 0 or 1) end
end
function skin.Category(b,index,full)
    local bg=texture(b,"header"..(1+math.mod(index-1,3)),"BACKGROUND")
    bg:SetPoint("TOPLEFT",b,"TOPLEFT",0,0)
    bg:SetWidth(b:GetWidth())
    bg:SetHeight(full and 144 or math.floor(b:GetWidth()*144/199))
    return bg
end
function skin.Navigation(b,index)
    if index then skin.Category(b,index) end
    skin.ListEntry(b)
    b.marker=texture(b,"selected")
    b.marker:SetAllPoints(b)
    if not index and (b:GetWidth()==199 or b:GetWidth()==187) then
        for _,t in ipairs({b.marker,b.dfHighlight}) do
            t:ClearAllPoints()
            t:SetPoint("CENTER",b,"CENTER",0,0)
            t:SetWidth(187) t:SetHeight(21)
        end
    end
    b.marker:Hide()
end

function skin.Tab(b,active)
    if not b.tabLeft then
        -- Tabs are created without a button skin. The client releases a normal
        -- texture when it is cleared, so never re-use it as part of a tab.
        b.dfHighlight:Hide()
        b.text:SetFont(DFUI.tools.GUIFont(),math.min(16,math.max(11,DFUI.tools.ScaledSize(13))),"")
        DFUI.Typography.Shadow(b.text)
        b.tabLeft=corner(b,"tab-left","BOTTOMLEFT",0,0,7,23)
        b.tabRight=corner(b,"tab-right","BOTTOMRIGHT",0,0,7,23)
        b.tabMiddle=between(b,"tab-middle",b.tabLeft,b.tabRight)
        b.tabAccent=skin.Divider(b,4,0,nil,true)
        b.tabAccent:SetVertexColor(1,.76,.36)
    end
    local prefix=art..(active and "active-" or "tab-")
    b.tabLeft:SetTexture(prefix.."left")
    b.tabRight:SetTexture(prefix.."right")
    b.tabMiddle:SetTexture(prefix.."middle")
    if active then b.tabAccent:Show() else b.tabAccent:Hide() end
    local green,blue=active and .83 or 1,active and .59 or 1
    b.tabLeft:SetVertexColor(1,green,blue)
    b.tabRight:SetVertexColor(1,green,blue)
    b.tabMiddle:SetVertexColor(1,green,blue)
    b.tabLeft:SetHeight(active and 26 or 23)
    b.tabRight:SetHeight(active and 26 or 23)
    b.text:ClearAllPoints()
    b.text:SetPoint("CENTER",b,"BOTTOM",0,active and 13 or 11)
    DFUI.tools.ButtonRole(b,"subTab",active)
end

function skin.WindowButton(b,name)
    b:SetWidth(18) b:SetHeight(19)
    b.text:Hide()
    -- 图标按钮不显示文字，保留完整操作名，避免沿用创建时的截断标题。
    if b.text.dfClipped and b.text:GetText()==b.text.dfClipped then
        b.text:SetText(b.text.dfFullCaption)
    end
    b.text.dfClipped,b.text.dfFullCaption=nil,nil
    b:SetNormalTexture(art..name)
    b:SetPushedTexture(art..name.."-pressed")
    b.dfHighlight:ClearAllPoints()
    b.dfHighlight:SetAllPoints(b)
    b.dfHighlight:SetTexture(art.."window-highlight")
    b.dfHighlight:SetAlpha(1)
end

-- UIPanelButtonNoTooltipTemplate keeps both 12px end caps fixed. Change
-- the three files in place without detaching any native texture handles.
local function panelButton(b,fullFace)
    local h=fullFace and b:GetHeight() or math.min(b:GetHeight(),math.max(22,DFUI.tools.ScaledSize(13)+8))
    local left=corner(b,"button-left","LEFT",0,0,12,h)
    local right=corner(b,"button-right","RIGHT",0,0,12,h)
    local mid=between(b,"button",left,right)
    if fullFace then
        -- Remove the shadow padding so the metal rim meets the hit rectangle.
        left:SetTexCoord(3/16,1,3/32,31/32)
        mid:SetTexCoord(0,1,3/32,31/32)
        right:SetTexCoord(0,13/16,3/32,31/32)
    end
    b.dfFace=mid
    local hi=b.dfHighlight
    hi:ClearAllPoints()
    hi:SetPoint("TOPLEFT",left,"TOPLEFT",0,0)
    hi:SetPoint("BOTTOMRIGHT",right,"BOTTOMRIGHT",0,0)
    hi:SetTexture(art.."button-hover")
    function b:PaintPanel(state)
        if self.dfPanelState==state then return end
        self.dfPanelState=state
        local path=art.."button"..state
        left:SetTexture(path.."-left")
        mid:SetTexture(path)
        right:SetTexture(path.."-right")
    end
    b.dfPanelState=""
    local function release()
        if b.dfPanelState=="-down" then b:PaintPanel("") end
    end
    b:SetScript("OnMouseDown",function()
        if b.dfPanelState~="-disabled" then b:PaintPanel("-down") end
    end)
    b:SetScript("OnMouseUp",release)
    b:SetScript("OnHide",release)
end

function skin.Button(b,primary,fullFace)
    if b.dfFace or b.tabLeft then return end
    b:SetBackdrop(nil)
    local text=b.text:GetText()
    local size=DFUI.Typography.Fit(text or "",b:GetWidth()-12,DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(13),"",10)
    b.text:SetFont(DFUI.tools.GUIFont(),size,"")
    DFUI.Typography.Shadow(b.text)
    local arrow=not b.popup and (text=="<" or text==">")
    if not arrow and primary then return panelButton(b,fullFace) end
    local name=arrow and (text=="<" and "back" or "next") or "dropdown"
    local face=texture(b,name)
    face:SetAllPoints(b)
    b.dfFace=face
    b:SetNormalTexture(face)
    local hi=b.dfHighlight
    hi:ClearAllPoints()
    hi:SetAllPoints(b)
    if arrow then
        b.text:Hide()
        hi:SetTexture(art..name)
        hi:SetAlpha(.35)
        b:SetPushedTexture(art..name.."-down")
        b:SetDisabledTexture(art..name.."-disabled")
    else
        hi:SetTexture(art.."dropdown-open")
        hi:SetAlpha(.28)
        b:SetPushedTexture(art.."dropdown-open")
    end
end
function skin.Checkbox(w)
    if w.dfCheck then return end
    w.dfCheck=true
    w:SetNormalTexture(art.."box")
    w:SetPushedTexture(art.."box")
    if w.SetDisabledCheckedTexture then w:SetDisabledCheckedTexture(art.."check-off.tga") end
    w:SetCheckedTexture(art.."check.tga")
    -- The template may reuse the original check region. Reset only its tint.
    local mark=w.GetCheckedTexture and w:GetCheckedTexture()
    if mark and mark.SetVertexColor then mark:SetVertexColor(1,1,1,1) end
    w:SetHighlightTexture(art.."box","ADD")
end
-- 多列勾选项排版后，文字和可点击区域一起收放。复用已有的高亮贴图。
function skin.FitCheckArea(cb,limit,vertical)
    local right=math.min(limit,math.ceil(DFUI.MeasureWidth(cb.label:GetText(),cb.label))+6)
    cb:SetHitRectInsets(0,-right,-vertical,-vertical)
    cb.areaGlow:SetWidth(cb:GetWidth()+right)
end
-- 可编辑的多行文本使用独立滚动范围，不借用设置列表的滑块。
function skin.TextScroll(parent,scroll)
    local function move(y)
        scroll:SetVerticalScroll(math.max(0,math.min(y,scroll:GetVerticalScrollRange())))
    end
    local bar=DFUI.CreateMinimalScrollbar(parent,scroll,{
        slim=true,width=16,xOffset=19,topInset=5,botInset=5,
        onScrollDelta=function(delta) move(scroll:GetVerticalScroll()+delta*24) end,
        onScrollAbs=function(ratio) move(scroll:GetVerticalScrollRange()*ratio) end,
    })
    local function sync()
        local range=scroll:GetVerticalScrollRange() or 0
        if range<=0 or not scroll:IsShown() then bar:Hide() return end
        local top,bottom=scroll:GetTop(),scroll:GetBottom()
        local h=top and bottom and top>bottom and top-bottom or math.max(1,scroll:GetHeight())
        bar:Show()
        bar.UpdateThumb(scroll:GetVerticalScroll(),range,h,h+range)
    end
    bar:Hide()
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel",function() move(scroll:GetVerticalScroll()-arg1*36) end)
    scroll:SetScript("OnVerticalScroll",sync)
    scroll:SetScript("OnScrollRangeChanged",sync)
    scroll:SetScript("OnShow",sync)
    scroll:SetScript("OnHide",function() bar:Hide() end)
    return bar
end

function skin.Scrollbar(slider,height,base)
    if slider.dfThumb then
        slider.dfThumb:SetHeight(height)
        if slider.up then slider.up:Hide() slider.down:Hide() end
        return
    end
    local track=slider:CreateTexture(nil,"BACKGROUND")
    track:SetWidth(8)
    track:SetPoint("TOP",slider,"TOP",0,0)
    track:SetPoint("BOTTOM",slider,"BOTTOM",0,0)
    track:SetTexture(scroll.."track-mid")
    local thumb=slider:CreateTexture(nil,"OVERLAY")
    thumb:SetWidth(8) thumb:SetHeight(height)
    thumb:SetTexture(scroll.."thumb")
    slider:SetThumbTexture(thumb)
    slider.dfThumb=thumb
    if not base then return end
    -- Follow the native thumb so dragging and scrolling use the same range.
    local function cap(region,name,layer,point,relative)
        local t=slider:CreateTexture(nil,layer)
        t:SetTexture(scroll..name)
        t:SetWidth(8) t:SetHeight(8)
        t:SetPoint(point,region,relative,0,0)
        return t
    end
    cap(track,"track-top","BACKGROUND","BOTTOM","TOP")
    cap(track,"track-bot","BACKGROUND","TOP","BOTTOM")
    local top=cap(thumb,"thumb-top","OVERLAY","BOTTOM","TOP")
    local bot=cap(thumb,"thumb-bot","OVERLAY","TOP","BOTTOM")
    local over,down
    local function paint()
        local state=down and "-down" or over and "-over" or ""
        top:SetTexture(scroll.."thumb-top"..state)
        thumb:SetTexture(scroll.."thumb"..state)
        bot:SetTexture(scroll.."thumb-bot"..state)
    end
    slider:SetScript("OnEnter",function() over=true paint() end)
    slider:SetScript("OnLeave",function() over=nil paint() end)
    slider:SetScript("OnMouseDown",function() base:StopScroll() down=true paint() end)
    slider:SetScript("OnMouseUp",function() down=nil paint() end)
    slider:SetScript("OnHide",function() over,down=nil,nil paint() end)
    local function arrow(name,dir,anchor,relative)
        local b=CreateFrame("Button",nil,slider)
        b:SetPoint(anchor,slider,relative,0,8*dir)
        b:SetWidth(17) b:SetHeight(11)
        b:SetNormalTexture(scroll.."arrow-"..name)
        local path=art.."arrow-"..(dir>0 and "top" or "bottom")
        b:SetPushedTexture(path.."-down")
        b:SetHighlightTexture(path.."-over","BLEND")
        b:SetScript("OnClick",function() if not b.dfBlocked then base:ScrollByWheel(dir) end end)
        return b
    end
    slider.up=arrow("up",1,"BOTTOM","TOP")
    slider.down=arrow("down",-1,"TOP","BOTTOM")
end
local function setStepBlocked(b,blocked)
    if b.dfBlocked==blocked then return end
    b.dfBlocked=blocked
    if blocked then b:Disable() else b:Enable() end
    b:SetAlpha(blocked and .5 or 1)
end
function skin.ScrollPosition(slider,value,range)
    if not slider.up then return end
    setStepBlocked(slider.up,value<=0)
    setStepBlocked(slider.down,value>=range)
end
function skin.Slider(w)
    if w.dfThumb then return end
    w:SetBackdrop(nil)
    if w.valueText then
        w.valueText:SetFont(DFUI.tools.GUIFont(),DFUI.tools.ScaledSize(DFUI.Typography.style.value.size),"")
        DFUI.Typography.Shadow(w.valueText)
    end
    local left=corner(w,"slider-left","LEFT",0,0,11,17)
    local right=corner(w,"slider-right","RIGHT",0,0,11,17)
    between(w,"slider-middle",left,right)
    local thumb=texture(w,"thumb","OVERLAY")
    thumb:SetWidth(20) thumb:SetHeight(19)
    w:SetThumbTexture(thumb)
    w.dfThumb=thumb
end

-- The step buttons stay with their page when a widget is borrowed. Both
-- layouts call the same handlers as Shift-wheel and the drop-down menu.
function skin.Steppers(row,input,hud)
    input=input or row.input
    local function step(name,delta,point,relative)
        local b=CreateFrame("Button",nil,row)
        b:SetWidth(18) b:SetHeight(26)
        b:SetPoint(point,input,relative,0,0)
        local t=b:CreateTexture(nil,"ARTWORK")
        -- CommonIcons has separate 256px back/forward arrows. Keep the slider
        -- glyphs for settings and for clients that have not indexed the new BLP.
        local face=art.."hud-step-arrows.blp"
        local hd=hud and DFUI.TrySetTexture(t,face)
        if not hd then
            face=art..name
            t:SetTexture(face)
        end
        b:SetNormalTexture(t)
        t:ClearAllPoints()
        t:SetPoint("CENTER",b,"CENTER",0,0)
        local u=delta<0 and 0 or .5
        if hd then
            t:SetWidth(20) t:SetHeight(20)
            t:SetTexCoord(u,u+.5,0,1)
        else
            t:SetWidth(delta<0 and 11 or 9)
            t:SetHeight(hud and delta>0 and 18 or 19)
        end
        if hud then
            local hi=b:CreateTexture(nil,"HIGHLIGHT")
            hi:SetTexture(face)
            b:SetHighlightTexture(hi,"ADD")
            hi:ClearAllPoints()
            hi:SetAllPoints(t)
            if hd then hi:SetTexCoord(u,u+.5,0,1) end
            hi:SetAlpha(.36)
        end
        b:SetScript("OnClick",function() if not b.dfBlocked then input:StepValue(delta) end end)
        return b
    end
    return step("less",-1,"RIGHT","LEFT"),step("more",1,"LEFT","RIGHT")
end

local function choiceStep(panel,w,delta)
    local b=DFUI.tools.CreateButton(panel,delta<0 and "<" or ">",31,31)
    b:SetPoint(delta<0 and "RIGHT" or "LEFT",w,delta<0 and "LEFT" or "RIGHT",0,0)
    b:SetScript("OnClick",function() if not b.dfBlocked then w:StepChoice(delta) end end)
    return b
end

-- Only the settings row arrows stop at the ends. Preview selectors can cycle.
function skin.UpdateSteps(w)
    if not w.dfSteps then return end
    local disabled=locked(w)
    local low,high,value
    local tolerance=0
    if w.dfItems then
        low,high=1,table.getn(w.dfItems)
        for i,item in ipairs(w.dfItems) do
            if item==w.selectedValue then value=i break end
        end
    else
        low,high=w:GetMinMaxValues()
        value=w:GetValue()
        tolerance=(w.dfStep or 0)*.5
        w.dfThumb:SetAlpha(disabled and .7 or 1)
    end
    if disabled and w.dfRowGlow then w.dfRowGlow:Hide() end
    for i,b in ipairs(w.dfSteps) do
        local blocked=disabled or not value or (i==1 and value<=low+tolerance) or (i==2 and value>=high-tolerance)
        setStepBlocked(b,blocked)
    end
end

-- Keep the preset slider and its existing save/preview handlers behind the swatch.
local function colorChip(panel,w)
    local chip=CreateFrame("Button",nil,panel)
    w.dfChip=chip
    chip:SetWidth(24) chip:SetHeight(24)
    skin.Inset(chip,0)
    chip:SetBackdropBorderColor(1,1,1,1)
    local fill=chip:CreateTexture(nil,"ARTWORK")
    chip.fill=fill
    fill:SetTexture("Interface\\Buttons\\WHITE8X8")
    fill:SetPoint("TOPLEFT",chip,"TOPLEFT",3,-3)
    fill:SetPoint("BOTTOMRIGHT",chip,"BOTTOMRIGHT",-3,3)
    w:RefreshValue(DFUI:GetTempDB(w.moduleName,w.configKey))
    w.swatch:Hide()
    function chip:Expand(show)
        if show then w:Show() else w:Hide() end
        for _,step in ipairs(w.dfSteps) do
            if show then step:Show() else step:Hide() end
        end
    end
    chip:SetScript("OnClick",function()
        if not locked(w) then chip:Expand(not w:IsShown()) end
    end)
    chip:SetScript("OnHide",function()
        chip:SetBackdropBorderColor(1,1,1,1)
        if w:GetParent()==panel then chip:Expand(false) end
    end)
    chip:SetScript("OnEnter",function()
        if locked(w) then return end
        chip:SetBackdropBorderColor(1,.82,0,1)
        GameTooltip:SetOwner(chip,"ANCHOR_RIGHT")
        GameTooltip:SetText(DFUI.L("点击切换调色滑条，Shift + 滚轮选择颜色"))
        GameTooltip:Show()
    end)
    chip:SetScript("OnLeave",function()
        chip:SetBackdropBorderColor(1,1,1,1)
        if GameTooltip:IsOwned(chip) then GameTooltip:Hide() end
    end)
    chip:EnableMouseWheel(true)
    chip:SetScript("OnMouseWheel",function()
        if not locked(w) and IsShiftKeyDown() then w:StepValue(arg1>0 and 1 or -1)
        else DFUI.gui.Base:ScrollByWheel(arg1) end
    end)
    chip:Expand(false)
end

-- Keep hover art behind labels and controls. No extra mouse target over the
-- scroll frame, and no row highlight when the workspace borrows this widget.
local function rowHighlight(panel,w,y,height)
    local glow=w.dfRowGlow
    if not glow then
        glow=panel:CreateTexture(nil,"BACKGROUND")
        glow:SetTexture(1,1,1,.1)
        glow:Hide()
        w.dfRowGlow=glow
        local function enter()
            if w:GetParent()==panel and not locked(w)
                and not (this and this.dfBlocked) then glow:Show() end
        end
        local function leave() glow:Hide() end
        local function watch(control)
            DFUI.env.HookScript(control,"OnEnter",enter)
            DFUI.env.HookScript(control,"OnLeave",leave)
            DFUI.env.HookScript(control,"OnHide",leave)
        end
        watch(w)
        for _,step in ipairs(w.dfSteps) do watch(step) end
        if w.dfChip then watch(w.dfChip) end
    end
    glow:ClearAllPoints()
    glow:SetPoint("TOPLEFT",panel,"TOPLEFT",8,2-y)
    glow:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-6,2-y)
    glow:SetHeight(height)
end

-- The workspace borrows these widgets. Keep their actual home placement
-- as we lay them out so releasing a row never has to query native anchors.
function skin.AnchorControl(w,panel,point,x,y)
    w.dfHome={point,panel,point,x,y}
    w:SetPoint(point,panel,point,x,y)
end
function skin.PlaceControl(panel,w,kind,column,y,rowHeight)
    local space=panel:GetWidth()-column-6
    local height=rowHeight-6
    w:ClearAllPoints()
    if kind=="checkbox" then
        w:SetWidth(30) w:SetHeight(29)
        skin.AnchorControl(w,panel,"TOPLEFT",column,-y)
        local left,right=column-8,space-30
        -- The independent help target must never toggle its neighbouring checkbox.
        if w.dfInline then left=8 end
        if w.SetHitRectInsets then w:SetHitRectInsets(-left,-right,-2,31-height) end
        local glow=w.areaGlow
        glow:ClearAllPoints()
        glow:SetPoint("TOPLEFT",w,"TOPLEFT",-left,2)
        glow:SetWidth(30+left+right)
        glow:SetHeight(height)
        glow:SetTexture(1,1,1,.1)
        glow:SetBlendMode("BLEND")
        glow:SetAlpha(w.isDisabled and 0 or 1)
    elseif kind=="dropdown" then
        w:SetWidth(math.min(230,space-62)) w:SetHeight(35)
        skin.AnchorControl(w,panel,"TOPLEFT",column+31,-y+2)
        if not w.dfSteps then w.dfSteps={choiceStep(panel,w,-1),choiceStep(panel,w,1)} end
        skin.ChoiceLabel(w,w.choiceLabel(w.selectedValue))
    else
        if not w.dfSteps then w.dfSteps={skin.Steppers(panel,w)} end
        if kind=="colour" then
            if not w.dfChip then colorChip(panel,w) end
            w.dfChip:ClearAllPoints()
            w.dfChip:SetPoint("TOPLEFT",panel,"TOPLEFT",column+3,-y-3)
            column=column+36
            space=space-36
        end
        w:SetWidth(math.min(212,space-(kind=="colour" and 78 or 94)))
        skin.AnchorControl(w,panel,"TOPLEFT",column+18,-y-3)
        w.valueText:ClearAllPoints()
        w.dfValueOffset=23
        w.valueText:SetPoint("LEFT",w,"RIGHT",w.dfValueOffset,0)
    end
    if w.dfSteps then rowHighlight(panel,w,y,height) end
    skin.UpdateSteps(w)
end
