-- 1.12 retains ownership of events, input, layout and hit testing.
setfenv(1, DFUI:GetEnv())
DFUI.Tweaks:Login(function()
    if not DFUI:GetTempDB("Ui","enabled") then return end
    local A, N = DFUI.SmallWindowArt, DFUI.Tweaks
    local root = DFUI:GetInfoOrCons("tex").."small\\"
    local function file(key) return root..A[key][1]..".tga" end
    local function bind(t,key,keep)
        if not t or not DFUI.TrySetTexture(t,file(key)) then return end
        local a=A[key]
        if not keep then t:SetTexCoord(a[2],a[3],a[4],a[5]) end
        return t
    end
    local function part(f,key,layer)
        local t=f:CreateTexture(nil,layer or "BACKGROUND")
        return bind(t,key)
    end
    local function regions(f,fn)
        if not f or not f.GetRegions then return end
        for _,t in ipairs({f:GetRegions()}) do
            if t:GetObjectType()=="Texture" then
                local path=t:GetTexture()
                if type(path)=="string" then fn(t,string.lower(path)) end
            end
        end
    end
    local function size(t,w,h) t:SetWidth(w) t:SetHeight(h) end
    local function textHeight(t)
        return t.GetStringHeight and t:GetStringHeight() or t:GetHeight() or 0
    end
    local function cover(t,f,x,y)
        t:SetPoint("TOPLEFT",f,"TOPLEFT",-x,y)
        t:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",x,-y)
    end
    local function buttons(names)
        for name in string.gfind(names,"%S+") do
            local b=_G[name]
            if b then
                bind(b:GetNormalTexture(),"btn")
                bind(b:GetPushedTexture(),"push")
                local hi=bind(b:GetHighlightTexture(),"over")
                if hi then hi:SetBlendMode("ADD") end
                if b.GetDisabledTexture then bind(b:GetDisabledTexture(),"disabled") end
            end
        end
    end
    local function checkbox(b)
        if not b then return end
        bind(b:GetNormalTexture(),"square")
        bind(b:GetPushedTexture(),"checkDown")
        bind(b:GetHighlightTexture(),"checkOver")
        if b.GetCheckedTexture then bind(b:GetCheckedTexture(),"check") end
        if b.GetDisabledCheckedTexture then bind(b:GetDisabledCheckedTexture(),"checkOff") end
    end
    local function thumb(b,key)
        if not b or not b.GetThumbTexture then return end
        local t=b:GetThumbTexture()
        if t and t:GetTexture() and bind(t,key,true) and key=="slider" then size(t,32,32) end
    end
    local function highlight(b)
        if not b or not b.GetHighlightTexture then return end
        local t=b:GetHighlightTexture()
        if not t and b.SetHighlightTexture then
            b:SetHighlightTexture(file("hilite"),"ADD")
            t=b:GetHighlightTexture()
        end
        if bind(t,"hilite") then t:SetBlendMode("ADD") t:SetAlpha(.55) end
    end
    local function dialog(f,compact)
        if not f or f.dfSmallMetal then return end
        -- StaticPopup reserves 16 units. Older utility frames leave as little
        -- as 8. Keep even the corner shadow (58/128) inside that smaller budget
        -- without moving the frame, its hit rect or its neighbours.
        local c=compact and 24 or 36
        local overhang=compact and 3 or 0
        local inset=compact and 2 or 7
        local border=DFUI.ApplyDiamondMetalBorder(f,{cornerSize=c,overhang=overhang,levelOffset=0})
        f.dfSmallMetal=border
        local lastW,lastH
        local function fit()
            -- Crop only the straight inner runs on very short windows.
            local w=math.min(c,math.max(1,math.floor(((f:GetWidth() or 0)+2*overhang-1)/2)))
            local h=math.min(c,math.max(1,math.floor(((f:GetHeight() or 0)+2*overhang-1)/2)))
            if lastW==w and lastH==h then return end
            lastW,lastH=w,h
            local du,dv=w/c,h/c
            for k,t in pairs(border.corners) do
                local u=(k=="tl" or k=="bl") and 0 or 1-du
                local v=(k=="tl" or k=="tr") and 0 or 1-dv
                size(t,w,h)
                t:SetTexCoord(u,u+du,v,v+dv)
            end
            local e=border.edges
            e.top:SetHeight(h) e.top:SetTexCoord(0,1,0,dv)
            e.bot:SetHeight(h) e.bot:SetTexCoord(0,1,1-dv,1)
            e.left:SetWidth(w) e.left:SetTexCoord(0,du,0,1)
            e.right:SetWidth(w) e.right:SetTexCoord(1-du,1,0,1)
        end
        f:SetBackdrop({bgFile=file("dark"),tile=true,tileSize=64,
            insets={left=inset,right=inset,top=inset,bottom=inset}})
        fit()
        HookScript(f,"OnSizeChanged",fit)
        regions(f,function(t,p)
            if string.find(p,"macropopup-",1,true)
                or string.find(p,"mailpopup-",1,true) or string.find(p,"helpframe\\helpframe-",1,true)
                or string.find(p,"ui-dialogbox-corner",1,true) then t:Hide() end
            if string.find(p,"ui-dialogbox-header",1,true) then bind(t,"header",true) end
        end)
    end

    -- Menu backdrops are separate children. The queue skin can still fade its
    -- own backdrop independently of the native buttons.
    local function menu(f)
        if not f or f.dfSmallMenu then return end
        local tl,tr,bl,br=part(f,"ttl"),part(f,"ttr"),part(f,"tbl"),part(f,"tbr")
        local top,bot,left,right=part(f,"ttop"),part(f,"tbot"),part(f,"tleft"),part(f,"tright")
        local center=part(f,"tc")
        if not (tl and tr and bl and br and top and bot and left and right and center) then return end
        f:SetBackdrop(nil)
        if f==DropDownList1MenuBackdrop then
            for _,edge in ipairs({tl,tr,bl,br,top,bot,left,right}) do edge:SetDrawLayer("BORDER") end
        end
        local function corner(t,point)
            size(t,7,7)
            t:SetPoint(point,f,point,0,0)
        end
        corner(tl,"TOPLEFT") corner(tr,"TOPRIGHT")
        corner(bl,"BOTTOMLEFT") corner(br,"BOTTOMRIGHT")
        top:SetHeight(7) bot:SetHeight(7) left:SetWidth(7) right:SetWidth(7)
        top:SetPoint("TOPLEFT",tl,"TOPRIGHT",0,0) top:SetPoint("TOPRIGHT",tr,"TOPLEFT",0,0)
        bot:SetPoint("BOTTOMLEFT",bl,"BOTTOMRIGHT",0,0) bot:SetPoint("BOTTOMRIGHT",br,"BOTTOMLEFT",0,0)
        left:SetPoint("TOPLEFT",tl,"BOTTOMLEFT",0,0) left:SetPoint("BOTTOMLEFT",bl,"TOPLEFT",0,0)
        right:SetPoint("TOPRIGHT",tr,"BOTTOMRIGHT",0,0) right:SetPoint("BOTTOMRIGHT",br,"TOPRIGHT",0,0)
        cover(center,f,-7,-7)
        center:SetVertexColor(.09,.09,.12,1)
        f.dfSmallMenu=center
    end
    DFUI.StyleSmallMenu=menu

    -- UnitPopup_OnUpdate enables buttons by their original indices. Only move
    -- the existing rows. Section titles and dividers must not take a button ID.
    local function targetMenu(list,bg)
        if not list or not bg or not bg.dfSmallMenu then return end
        local center=bg.dfSmallMenu
        local saved
        local headings={}
        local function heading(key)
            if not headings[key] then
                -- A running 1.12 client may not have indexed a new TGA yet.
                local line=bg:CreateTexture(nil,"ARTWORK")
                bind(line,"menuDivider")
                local label=DFUI.Typography.New(bg,nil,"OVERLAY","GameFontNormalSmall")
                label:SetText(DFUI.L(key))
                line:SetHeight(8)
                line:Hide() label:Hide()
                headings[key]={line=line,label=label}
            end
            return headings[key]
        end
        local function place(region,parent,x,y)
            region:ClearAllPoints()
            region:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
        end
        local function indent(row,x)
            row.text:ClearAllPoints()
            row.text:SetPoint("LEFT",row.button,"LEFT",x,0)
        end
        local top={RAID_TARGET_ICON=true,DFUI_SET_FOCUS=true,DFUI_CLEAR_FOCUS=true}
        local other={REPORT=true,IGNORE=true,MOVE=true,MOVE_RESET=true,CANCEL=true}
        HookScript(list,"OnShow",function()
            if saved or UIDROPDOWNMENU_OPEN_MENU~="TargetFrameDropDown" or list.noResize then return end
            local d=TargetFrameDropDown
            if not d or d.unit~="target" or (d.which~="PLAYER" and d.which~="PARTY") then return end
            local n=list.numButtons or 0
            if n<2 or not DropDownList1Button1 or DropDownList1Button1:GetText()~=d.name then return end
            local rows={w=list:GetWidth(),h=list:GetHeight()}
            local groups={{},{title="互动"},{title="其他"}}
            local width,height=104,16
            for i=1,n do
                local key="DropDownList1Button"..i
                local b,t,hi=_G[key],_G[key.."NormalText"],_G[key.."Highlight"]
                -- Only borrow the stock, left-aligned UnitPopup rows.
                if not b or not t or not hi or not b.notCheckable or b.hasColorSwatch
                    or (i>1 and b.owner~=d.which) then return end
                local x,y=DFUI:RelativeOffset(b,list,"TOPLEFT")
                if not x then return end
                local r={button=b,text=t,hi=hi,x=x,y=y,w=b:GetWidth(),h=b:GetHeight()}
                rows[i]=r
                local length=t:GetStringWidth() or 0
                if length<=0 then length=t:GetWidth() end
                width=math.max(width,math.ceil(length)+32+(b.hasArrow and 20 or 0))
                height=math.max(height,r.h,math.ceil(textHeight(t))+3)
                local group=groups[2]
                if i==1 or top[b.value] then group=groups[1]
                elseif other[b.value] then group=groups[3] end
                if b.value=="INVITE" and i>1 then table.insert(group,1,r) else table.insert(group,r) end
            end
            local y=10
            for _,group in ipairs(groups) do
                if group.title and group[1] then
                    local h=heading(group.title)
                    width=math.max(width,math.ceil(h.label:GetStringWidth() or 0)+32)
                    group.header=h
                    group.y=y
                    y=y+8+math.max(16,math.ceil(textHeight(h.label))+3)
                end
                for _,row in ipairs(group) do
                    row.offset=y
                    y=y+height
                end
            end
            -- ToggleDropDownMenu checks screen edges immediately after OnShow.
            saved=rows
            size(list,width,y+10)
            -- TooltipDefaultLayout overlaps the translucent edges by 4 units.
            center:ClearAllPoints()
            cover(center,bg,-3,-3)
            for _,group in ipairs(groups) do
                local h=group.header
                if h then
                    place(h.line,bg,14,group.y)
                    h.line:SetWidth(width-28)
                    place(h.label,bg,16,group.y+10)
                    h.line:Show() h.label:Show()
                end
            end
            for _,r in ipairs(rows) do
                -- The stock highlight fills the button. Keep both edges one
                -- unit inside the 7-unit NineSlice, with 8 more before text.
                place(r.button,list,8,r.offset)
                size(r.button,width-16,height)
                indent(r,8)
                r.hi:SetDrawLayer("HIGHLIGHT")
            end
        end)
        HookScript(list,"OnHide",function()
            if not saved then return end
            for _,h in pairs(headings) do h.line:Hide() h.label:Hide() end
            center:ClearAllPoints()
            cover(center,bg,-7,-7)
            size(list,saved.w,saved.h)
            for _,r in ipairs(saved) do
                place(r.button,list,r.x,-r.y)
                size(r.button,r.w,r.h)
                indent(r,0)
                r.hi:Hide()
                r.hi:SetDrawLayer("BACKGROUND")
            end
            saved=nil
        end)
    end

    -- Preserve dynamic SetBackdropBorderColor calls (quality, reactions).
    local function tooltip(f)
        if not f or f.dfSmallTip then return end
        local r,g,b,a
        if f.GetBackdropBorderColor then r,g,b,a=f:GetBackdropBorderColor() end
        f:SetBackdrop({bgFile=file("tipFill"),edgeFile=file("border"),tile=true,tileSize=64,
            edgeSize=16,insets={left=4,right=4,top=4,bottom=4}})
        f:SetBackdropColor(.08,.08,.12,.96)
        if r then f:SetBackdropBorderColor(r,g,b,a or 1) end
        f.dfSmallTip=true
    end
    DFUI.StyleSmallTooltip=tooltip
    -- 10.1 InputBoxTemplate: two fixed caps and a stretched middle.
    local function input(f,height)
        if not f or f.dfSmallInput then return end
        local l,m,r=part(f,"editL"),part(f,"editM"),part(f,"editR")
        if not (l and m and r) then
            if l then l:Hide() end
            if m then m:Hide() end
            if r then r:Hide() end
            return
        end
        regions(f,function(t,p)
            if string.find(p,"ui-inputbox-",1,true) or string.find(p,"ui-chatinputborder-",1,true) then t:Hide() end
        end)
        local h=height or 20
        size(l,8,h) size(r,8,h) m:SetHeight(h)
        l:SetPoint("LEFT",f,"LEFT",0,0) r:SetPoint("RIGHT",f,"RIGHT",0,0)
        m:SetPoint("LEFT",l,"RIGHT",0,0) m:SetPoint("RIGHT",r,"LEFT",0,0)
        f.dfSmallInput=true
        return l,m,r
    end

    local function chatInput(f)
        -- Keep the native edit area and cursor. Only the backing is slimmer.
        local left,middle,right=input(f,24)
        if not left then return end
        local baseHeight=f:GetHeight()
        local header=ChatFrameEditBoxHeader
        -- Give the label its own draw surface outside the edit text's insets.
        -- Keep the native Header intact for ChatEdit_UpdateHeader and other addons.
        local layer=CreateFrame("Frame",nil,f)
        layer:SetAllPoints(f)
        layer:SetFrameLevel(f:GetFrameLevel()+1)
        layer:EnableMouse(false)
        local prefix=layer:CreateFontString(nil,"OVERLAY","ChatFontNormal")
        prefix:SetPoint("LEFT",layer,"LEFT",15,0)
        prefix:SetJustifyH("LEFT")
        prefix:SetJustifyV("MIDDLE")
        f.dfChatPrefix=prefix

        local function span()
            -- FloatingChatFrame.xml starts at width 5 and stretches between anchors.
            local l,r=f:GetLeft(),f:GetRight()
            if l and r and r>l then return r-l end
            return f:GetWidth() or 0
        end
        local function target()
            if f.chatType=="WHISPER" then return f.tellTarget end
            if f.chatType=="CHANNEL" then return f.channelTarget end
        end
        -- Use the same destination as ChatEdit_SendText. A nonempty Header can
        -- still describe the previous whisper or a channel we have just left.
        local function channelText(kind,to,fmt,native)
            if kind=="WHISPER" then
                if not to or to=="" then return "" end
                return fmt and string.format(fmt,to) or to..": "
            elseif kind=="CHANNEL" then
                if not to then return "" end
                local id,name,instance=GetChannelName(to)
                if not name or not id or id==0 then return "["..to.."] ",nil,true end
                if instance and instance>0 then name=name.." "..instance end
                return string.format(fmt or "[%d. %s]: ",id,name),"CHANNEL"..id
            elseif kind=="SAY" or kind=="PARTY" or kind=="RAID" or kind=="GUILD" then
                if fmt then return fmt end
                local label=_G["CHAT_MSG_"..kind]
                return label and label..": " or native or ""
            elseif kind=="EMOTE" and fmt then
                return string.format(fmt,UnitName("player"))
            end
            if native and native~="" then return native end
            return fmt or ""
        end
        local lastText,lastType,lastTarget,lastSpan,inset,retry
        local function syncHeader()
            lastText=header and header:GetText()
            lastType,lastTarget,lastSpan=f.chatType,target(),span()
            local fmt=lastType and _G["CHAT_"..lastType.."_SEND"]
            if fmt and (string.find(fmt,"^%s*:?%s*$") or string.find(fmt,"^%s*：%s*$")) then fmt=nil end
            local text,key,pending=channelText(lastType,lastTarget,fmt,lastText)
            if text=="" then
                retry,inset=false,nil
                prefix:Hide()
                if header then header:SetAlpha((lastType=="WHISPER" or lastType=="CHANNEL") and 0 or 1) end
                f:SetTextInsets(15,13,0,0)
                return
            end
            local path,points,flags=(header or f):GetFont()
            if path and points then prefix:SetFont(path,points,flags or "") end
            local info=ChatTypeInfo and ChatTypeInfo[key or lastType]
            if info and info.r then
                prefix:SetTextColor(info.r,info.g,info.b)
            elseif header and header.GetTextColor then
                local r,g,b=header:GetTextColor()
                prefix:SetTextColor(r,g,b)
            end
            -- Never truncate against a placeholder width. Measure unconstrained
            -- text before assigning explicit bounds to the visible label.
            local limit=lastSpan>15+13 and math.floor(lastSpan/2) or nil
            prefix:SetWidth(0)
            prefix:SetHeight(f:GetHeight())
            prefix:SetText(text)
            prefix:Show()
            local width=prefix:GetStringWidth() or 0
            if width<=0 then width=DFUI.MeasureWidth(text,prefix) end
            if limit and width>limit then
                local tail=""
                if fmt then
                    local _,_,ending=string.find(fmt,"%%s([^%%]*)$")
                    if ending and ending~="" and string.sub(text,-string.len(ending))==ending then
                        tail=ending
                        text=string.sub(text,1,string.len(text)-string.len(tail))
                    end
                end
                local short=DFUI.TruncateToWidth(text,limit-DFUI.MeasureWidth(tail,prefix),prefix)
                if short=="" then text=DFUI.TruncateToWidth(text,limit,prefix)
                else text=short..tail end
                prefix:SetText(text)
                width=DFUI.MeasureWidth(text,prefix)
            end
            retry=pending or not limit or width<=0
            local reserved=width>0 and math.ceil(width)+2 or limit or 0
            prefix:SetWidth(reserved)
            -- If only the native label can be measured, leave it visible until
            -- the replacement is ready. Never reveal a stale recipient.
            if header then
                local native=width<=0 and lastText==text and (header:GetWidth() or 0)>0
                if native then
                    prefix:Hide()
                    reserved=math.ceil(header:GetWidth())+2
                end
                header:SetAlpha(native and 1 or 0)
            end
            inset=15+reserved
            f:SetTextInsets(inset,13,0,0)
        end
        local applied,lastFont,lastHeader,lastPath,lastFlags,lastScale
        local function layout(onlyChanged)
            local _,font=f:GetFont()
            local path,label,flags=(header or f):GetFont()
            local scale=f:GetEffectiveScale()
            if onlyChanged and font==lastFont and label==lastHeader and path==lastPath
                and flags==lastFlags and scale==lastScale then
                local current=f.GetTextInsets and f:GetTextInsets()
                if retry or lastType~=f.chatType or lastTarget~=target() or lastSpan~=span()
                    or lastText~=(header and header:GetText())
                    or (inset and current and math.abs(current-inset)>.5) then syncHeader() end
                return
            end
            lastFont,lastHeader,lastPath,lastFlags,lastScale=font,label,path,flags,scale
            local height=math.max(24,math.ceil(math.max(font or 0,label or 0))+10)
            if applied and f:GetHeight()~=applied then baseHeight=f:GetHeight() end
            applied=math.max(baseHeight or 0,32,height)
            if f:GetHeight()~=applied then f:SetHeight(applied) end
            left:SetHeight(height) middle:SetHeight(height) right:SetHeight(height)
            syncHeader()
        end
        if f.SetClampedToScreen then f:SetClampedToScreen(true) end
        layout()
        HookScript(f,"OnShow",function() layout() end)
        -- Fonts can change while composing. Never write the edit text or focus.
        local elapsed=0
        HookScript(f,"OnUpdate",function()
            elapsed=elapsed+(tonumber(arg1) or 0)
            if elapsed<.1 then return end
            elapsed=0
            layout(true)
        end)
        HookScript(f,"OnSizeChanged",syncHeader)
        HookScript(f,"OnEditFocusGained",syncHeader)
        N:After(_G,"ChatEdit_UpdateHeader",function(edit)
            if edit==f then syncHeader() end
        end)
    end
    function DFUI.StyleSmallURL(f,edit)
        edit=edit or f.editBox
        dialog(f)
        input(edit)
        edit:SetTextInsets(8,8,0,0)
    end
    for i=1,4 do
        local n="StaticPopup"..i
        if _G[n] then
            local popup=_G[n]
            dialog(popup)
            -- The native 64x64 alert can be as tall as the whole prompt.
            -- Its 420-wide layout leaves a 65-unit gutter before the text.
            local alert=_G[n.."AlertIcon"]
            if alert then
                bind(alert,"alert")
                size(alert,32,32)
                alert:ClearAllPoints()
                alert:SetPoint("LEFT",popup,"LEFT",22,-2)
            end
            buttons(n.."Button1 "..n.."Button2 "..n.."Button3")
            for j=1,3 do
                local b=_G[n.."Button"..j]
                if b then
                    -- StaticPopup_Show owns width, including long translated labels.
                    b:SetHeight(21)
                    local label=_G[n.."Button"..j.."Text"]
                    if label then
                        label:ClearAllPoints()
                        label:SetPoint("CENTER",b,"CENTER",0,1)
                    end
                end
            end
            local edit,wide=_G[n.."EditBox"],_G[n.."WideEditBox"]
            if input(edit) then edit:SetTextInsets(8,8,0,0) end
            if input(wide) then
                -- StaticPopup_Resize budgets the normal edit height even for
                -- guild notes. Align the wide hit area with that same row.
                wide:SetTextInsets(8,8,0,0)
                if edit then
                    wide:SetHeight(edit:GetHeight())
                    wide:ClearAllPoints()
                    wide:SetPoint("BOTTOM",popup,"BOTTOM",0,45)
                end
            end
        end
    end
    -- Reuse the native background region below both BACKGROUND font strings.
    -- The native confirmation handler always submits f.split.
    local splitLabels={
        zhCN={"%d 组","总计 %d"},zhTW={"%d 組","總計 %d"},
        enUS={"%d stacks","Total: %d"},deDE={"%d Stapel","Gesamt: %d"},
        frFR={"%d piles","Total : %d"},esES={"%d lotes","Total: %d"},
        ruRU={"Стопки: %d","Всего: %d"},koKR={"%d 묶음","총 %d개"},
    }
    local function arrows(prefix)
        for _,side in ipairs({"Left","Right"}) do
            local b=_G[prefix..side.."Button"]
            if b then
                local key=string.lower(side)
                size(b,16,16)
                bind(b:GetNormalTexture(),key.."Up")
                bind(b:GetPushedTexture(),key.."Down")
                if b.GetDisabledTexture then bind(b:GetDisabledTexture(),key.."Off") end
            end
        end
    end
    local function moneyFrame(f)
        local bg
        regions(f,function(t,p)
            if string.find(p,"ui-moneyframe",1,true) then bg=t end
        end)
        local styled=bind(bg,"split")
        if styled then
            bg:ClearAllPoints()
            cover(bg,f,0,0)
        end
        if f==CoinPickupFrame then
            if not styled then return end
            arrows("CoinPickup")
            size(f,172,96)
            return
        end
        if styled then arrows("StackSplit") end
        local labels=splitLabels[GetLocale()] or splitLabels.enUS
        local function amount()
            if not f.isMultiStack or not f.split or not f.minSplit or f.minSplit<=1 then return end
            -- The legacy backspace handler drops a digit from the total
            -- instead of the group count (65 -> 6). Restore whole groups
            -- before any later click can subtract the group size again.
            local step=f.minSplit
            local limit=math.floor(f.maxStack/step)
            if limit<1 then f:Hide() return end
            local count=math.max(1,math.min(limit,math.floor(f.split/step)))
            f.split=count*step
            if count==1 then StackSplitLeftButton:Disable() else StackSplitLeftButton:Enable() end
            if count==limit then StackSplitRightButton:Disable() else StackSplitRightButton:Enable() end
            if not styled then
                StackSplitText:SetText(f.split)
                StackItemCountText:SetText(string.format("%dx%d",count,step))
                return
            end
            StackSplitText:SetText(string.format(labels[1],count))
            StackItemCountText:SetText(string.format(labels[2],f.split))
            if StackSplitText:GetStringWidth()>108 then StackSplitText:SetText(count) end
            if StackItemCountText:GetStringWidth()>136 then StackItemCountText:SetText(f.split) end
            StackItemCountText:Show()
        end
        if styled then DFUI.Typography.Apply(StackItemCountText,"tab") end
        N:After(_G,"StackSplitFrame_UpdateText",amount)
        N:After(_G,"UpdateStackSplitFrame",function() if f:IsShown() then amount() end end)
        -- Native key handlers set button states again after UpdateText.
        N:After(_G,"StackSplitFrame_OnKeyDown",function()
            if this==f and f:IsShown() and (arg1=="BACKSPACE" or arg1=="DELETE") then amount() end
        end)
        N:After(_G,"StackSplitFrame_OnChar",function()
            if this~=f or not f:IsShown() then return end
            if f.isMultiStack then amount() end
            -- For a new single-stack entry the stock Lua clears split
            -- before rejecting a digit larger than maxStack (e.g. 9/5).
            -- The still-visible number is the last accepted value.
            if not f.isMultiStack and f.split==0 then
                f.split=math.min(f.maxStack,math.max(1,tonumber(StackSplitText:GetText()) or 1))
                f.typing=0
                StackSplitFrame_UpdateText()
                return
            end
            if arg1~="0" then return end
            -- A leading zero resets the pending value but stock skips its
            -- display refresh. Keep the next digit a fresh entry.
            if f.split==f.minSplit then
                f.typing=0
                StackSplitFrame_UpdateText()
                StackSplitLeftButton:Disable()
                if f.split+f.minSplit<=f.maxStack then StackSplitRightButton:Enable() end
            end
        end)
        if not styled then return end
        local function place(t,point,relative,x,y)
            t:ClearAllPoints()
            t:SetPoint(point,f,relative,x,y)
        end
        local function layout()
            local many=f.isMultiStack
            if not bind(bg,many and "splitMany" or "split") then return end
            size(f,172,many and 120 or 96)
            local row=many and 30 or 18
            if many then
                place(StackSplitText,"CENTER","CENTER",5,row)
                StackItemCountText:ClearAllPoints()
                StackItemCountText:SetPoint("BOTTOM",StackSplitText,"BOTTOM",0,-25)
                amount()
            else
                place(StackSplitText,"RIGHT","RIGHT",-50,row)
            end
            -- Both arrow centers stay 30 units below the top in either mode.
            place(StackSplitLeftButton,"RIGHT","CENTER",-59,row)
            place(StackSplitRightButton,"LEFT","CENTER",64,row)
            place(StackSplitOkayButton,"RIGHT","BOTTOM",-3,many and 40 or 32)
            place(StackSplitCancelButton,"LEFT","BOTTOM",5,many and 40 or 32)
            size(StackSplitOkayButton,64,24)
            size(StackSplitCancelButton,64,24)
        end
        N:After(_G,"OpenStackSplitFrame",layout)
        if f:IsShown() then layout() end
    end
    if StackSplitFrame then moneyFrame(StackSplitFrame) end
    if CoinPickupFrame then moneyFrame(CoinPickupFrame) end
    for name in string.gfind([[ColorPickerFrame OpacityFrame
        RaidInfoFrame LFTGroupReadyFrame LFTGroupReadyStatusFrame LFTRoleCheckFrame
        TutorialFrame TicketStatusFrame GuildInfoFrame GuildControlPopupFrame StationeryPopupFrame]],"%S+") do
        dialog(_G[name],true)
    end
    dialog(ScriptErrors)
    -- The stock instance name has only four units on either side.
    if LFTGroupReadyFrame and LFTGroupReadyFrameInstanceName then
        LFTGroupReadyFrameInstanceName:SetWidth(LFTGroupReadyFrame:GetWidth()-20)
    end
    buttons([[StackSplitOkayButton StackSplitCancelButton CoinPickupOkayButton CoinPickupCancelButton
        ColorPickerOkayButton ColorPickerCancelButton ScriptErrorsButton TutorialFrameOkayButton
        GuildInfoSaveButton GuildInfoCancelButton GuildControlPopupFrameCancelButton GuildControlPopupAcceptButton
        StationeryPopupOkayButton StationeryPopupCancelButton
        LFTGroupReadyFrameConfirmButton LFTGroupReadyFrameDeclineButton
        LFTRoleCheckFrameConfirmButton LFTRoleCheckFrameDeclineButton]])
    for _,coin in ipairs({"Gold","Silver","Copper"}) do
        bind(_G["CoinPickup"..coin.."Icon"],string.lower(coin))
    end
    -- Only replace the matching stationery pair. Other stationery IDs are
    -- server-selected, and the attachment layout owns the vertical UV crop.
    local function stationery()
        local l,r=StationeryBackgroundLeft,StationeryBackgroundRight
        if not l or not r then return end
        local a,b=l:GetTexture(),r:GetTexture()
        if type(a)=="string" and type(b)=="string"
            and string.lower(a)=="interface\\stationery\\stationerytest1"
            and string.lower(b)=="interface\\stationery\\stationerytest2" then
            bind(l,"paper",true)
            bind(r,"paperR",true)
        end
    end
    N:After(_G,"StationeryPopupButton_OnClick",stationery)
    stationery()
    bind(RaidInfoDetailHeader,"raidHeader",true)
    -- Keep IDs, order and localized reset strings from RaidInfoFrame_Update.
    local function resets()
        if not RaidInfoFrame or not GetNumSavedInstances or not GetSavedInstanceInfo then return end
        local count=math.min(MAX_RAID_INFOS or 0,GetNumSavedInstances() or 0)
        local soonest,rows=nil,{}
        for i=1,count do
            local _,_,seconds=GetSavedInstanceInfo(i)
            if seconds and seconds>=0 then
                rows[i]=seconds
                if not soonest or seconds<soonest then soonest=seconds end
            end
        end
        for i=1,count do
            local t=_G["RaidInfoInstance"..i.."Reset"]
            if t then
                if soonest and rows[i]==soonest then t:SetTextColor(1,.82,0)
                else t:SetTextColor(1,1,1) end
            end
        end
    end
    N:After(_G,"RaidInfoFrame_Update",resets)
    if RaidInfoFrame and RaidInfoFrame:IsShown() then resets() end
    thumb(OpacitySliderFrame,"slider")
    thumb(OpacityFrameSlider,"slider")
    for _,name in ipairs({"RaidInfoScrollFrame","StationeryPopupScrollFrame","GuildInfoFrameScrollFrame"}) do
        thumb(_G[name.."ScrollBar"],"scroll")
    end
    input(GuildControlPopupFrameEditBox)
    if GuildControlPopupFrameEditBox then GuildControlPopupFrameEditBox:SetTextInsets(8,8,0,0) end
    for i=1,5 do
        local name="StationeryPopupButton"..i
        bind(_G[name.."NameFrame"],"paperName",true)
        highlight(_G[name])
    end
    if ScriptErrors and ScriptErrors_Message and ScriptErrorsButton then
        ScriptErrorsButton:SetHeight(21)
        ScriptErrors_Message:SetWidth(ScriptErrors:GetWidth()-32)
        local scroll,body,detail
        local function restore()
            if scroll and scroll:IsShown() then
                scroll:Hide()
                ScriptErrors_Message:Show()
            end
        end
        HookScript(ScriptErrors,"OnHide",restore)
        HookScript(ScriptErrors,"OnShow",function()
            restore()
            local available=UIParent:GetHeight() or 0
            local need=math.max(128,math.ceil(textHeight(ScriptErrors_Message))+68)
            if available<=160 then return end
            local height=math.min(need,available-32)
            ScriptErrors:SetHeight(height)
            if need<=height then return end
            -- Clip the message, never the native dismiss button. Leave the
            -- client's original message intact when recycling the dialog.
            if not scroll then
                scroll=CreateFrame("ScrollFrame",nil,ScriptErrors)
                scroll:SetPoint("TOPLEFT",ScriptErrors,"TOPLEFT",16,-16)
                scroll:SetPoint("BOTTOMRIGHT",ScriptErrors,"BOTTOMRIGHT",-16,52)
                body=CreateFrame("Frame",nil,scroll)
                detail=DFUI.Typography.Apply(body:CreateFontString(nil,"ARTWORK"),"body")
                detail:SetPoint("TOPLEFT",body,"TOPLEFT",0,0)
                detail:SetJustifyH("LEFT")
                detail:SetTextColor(1,.4,.4)
                if detail.SetNonSpaceWrap then detail:SetNonSpaceWrap(true) end
                scroll:SetScrollChild(body)
                scroll:EnableMouseWheel(true)
                scroll:SetScript("OnMouseWheel",function()
                    local limit=math.max(0,body:GetHeight()-scroll:GetHeight())
                    scroll:SetVerticalScroll(math.max(0,math.min(limit,scroll:GetVerticalScroll()-arg1*36)))
                end)
            end
            local width=math.max(1,ScriptErrors:GetWidth()-32)
            body:SetWidth(width)
            detail:SetWidth(width)
            detail:SetText(ScriptErrors_Message:GetText())
            body:SetHeight(math.max(1,textHeight(detail)))
            scroll:Show()
            scroll:SetVerticalScroll(0)
            ScriptErrors_Message:Hide()
        end)
    end
    if TicketStatusFrame and TicketStatusTitleText and TicketStatusTime then
        -- The ticket icon occupies the rightmost 35 units.
        local width=TicketStatusFrame:GetWidth()-48
        if width>0 then
            TicketStatusTitleText:SetWidth(width)
            TicketStatusTime:SetWidth(width)
        end
    end
    if TutorialFrame and TutorialFrameTitle and TutorialFrameText then
        -- The stock checkbox and OK button sit only 5 and 7 from the edge.
        -- Leave a separate row for translated checkbox labels that wrap.
        local function layoutTutorial()
            local row=24
            if TutorialFrameCheckboxText then
                TutorialFrameCheckboxText:SetWidth(TutorialFrame:GetWidth()-10-24-6-76-10)
                row=math.max(row,math.ceil(textHeight(TutorialFrameCheckboxText)))
            end
            local y=10+math.ceil((row-24)/2)
            if TutorialFrameCheckButton then
                TutorialFrameCheckButton:ClearAllPoints()
                TutorialFrameCheckButton:SetPoint("BOTTOMLEFT",TutorialFrame,"BOTTOMLEFT",10,y)
            end
            if TutorialFrameOkayButton then
                TutorialFrameOkayButton:ClearAllPoints()
                TutorialFrameOkayButton:SetPoint("BOTTOMRIGHT",TutorialFrame,"BOTTOMRIGHT",-10,y+1)
            end
            -- Title at 9, text gap 2, row gap 6, bottom margin 10.
            local height=textHeight(TutorialFrameTitle)+textHeight(TutorialFrameText)+27+row
            if height>TutorialFrame:GetHeight() then TutorialFrame:SetHeight(math.ceil(height)) end
        end
        N:After(_G,"TutorialFrame_Update",layoutTutorial)
        if TutorialFrame:IsShown() then layoutTutorial() end
    end
    checkbox(TutorialFrameCheckButton)
    for i=1,13 do checkbox(_G["GuildControlPopupFrameCheckbox"..i]) end
    for i=1,10 do
        local b=_G["TutorialFrameAlertButton"..i]
        if b then
            bind(b:GetNormalTexture(),"tutorial",true)
            bind(b:GetHighlightTexture(),"tutorial",true)
        end
    end
    for _,n in ipairs({"GameTooltip","ShoppingTooltip1","ShoppingTooltip2","DFUICompareTooltip1","DFUICompareTooltip2","ItemRefTooltip"}) do tooltip(_G[n]) end
    for _,n in ipairs({"ChatMenu","EmoteMenu","LanguageMenu","VoiceMacroMenu"}) do
        menu(_G[n])
        local i=1
        while _G[n.."Button"..i] do
            highlight(_G[n.."Button"..i])
            i=i+1
        end
    end
    -- patch-4 / patch-9 共用双频道 EBC。原生按钮负责选台和声音，皮肤只跟读状态。
    local function radioPanel(f)
        if not f or not f.slider or not f.title or not f.title.text then return end
        if f.dfRadioPanel then return true end
        if not (f.CheckButton1 and f.CheckButton2 and f.RaidoText and f.RaidoText.text
            and f.RaidoText2 and f.RaidoText2.text and f.MuteButton and f.VolText and f.VolText.text) then return end

        local style,skin=DFUI.Typography,DFUI.gui.SettingsSkin
        local labels=({
            zhCN={"音量","加入电台 Discord","按 Ctrl+C 复制网址"},
            zhTW={"音量","加入電臺 Discord","按 Ctrl+C 複製網址"},
            deDE={"Lautstärke","Radio-Discord beitreten"},
            frFR={"Volume","Discord de la radio"},
            esES={"Volumen","Discord de la radio"},
            ruRU={"Громкость","Войти в Discord радио"},
            koKR={"음량","라디오 Discord 참여"},
        })[GetLocale()] or {"Volume","Join the Radio Discord!"}
        local art=DFUI:GetInfoOrCons("tex")
        local profession=art.."panels\\df\\professions\\"
        local function place(t,point,owner,anchor,x,y)
            t:ClearAllPoints()
            t:SetPoint(point,owner,anchor,x,y)
        end
        local height=f.discordBtn and 200 or 164
        size(f,278,height)
        f:SetBackdrop(nil)
        f:EnableMouse(true)
        local bg=DFUI.CreatePaperDollFrame(nil,f,278,height,1,0)
        bg:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
        f.dfRadioPanel=bg
        local d=DFUI.ItemArt.Portrait(bg.portrait,"Interface\\Icons\\INV_Gizmo_GoblinBoomBox_01",56)
        size(bg.portrait,d,d)
        local hero=bg:CreateTexture(nil,"BORDER")
        hero:SetTexture(profession.."bg_engineering.tga")
        hero:SetPoint("TOPLEFT",bg,"TOPLEFT",3,-22)
        hero:SetPoint("BOTTOMRIGHT",bg,"BOTTOMRIGHT",-4,6)
        local crop=337*(height-28)/271
        local top=1+(273-crop)*.53
        hero:SetTexCoord(1/512,338/512,top/512,(top+crop)/512)
        hero:SetAlpha(.94)
        local shade=bg:CreateTexture(nil,"BORDER")
        shade:SetTexture("Interface\\Buttons\\WHITE8X8")
        shade:SetAllPoints(hero)
        shade:SetGradientAlpha("HORIZONTAL",.06,.06,.05,.84,.08,.06,.04,.12)
        local title=f.title.text
        local titleSize=style.Fit(title:GetText(),192,style.face,style.title,"",style.small)
        DFUI.StylePanelTitle(f,title,nil,{leftInset=47,centerY=11.5,size=titleSize})
        title:SetText(DFUI.TruncateToWidth(title:GetText(),192,title))
        bg.close=DFUI.CreateRedButton(f,"close",function() f:Hide() end,f)
        local name=f:GetName()
        if name and UISpecialFrames then
            local found
            for _,key in ipairs(UISpecialFrames) do if key==name then found=true break end end
            if not found then table.insert(UISpecialFrames,name) end
        end

        -- 两个原生 CheckButton 的父级不同。统一相对面板定位，整行仍由原按钮命中。
        local function station(button,label,y)
            checkbox(button)
            size(button,25,25)
            place(button,"TOPLEFT",f,"TOPLEFT",26,-y-3)
            button:SetHitRectInsets(-9,-210,-3,-3)
            local hover=button:CreateTexture(nil,"HIGHLIGHT")
            hover:SetTexture(art.."gui\\settings\\hover")
            hover:SetPoint("CENTER",button,"LEFT",113,0)
            size(hover,244,29)
            local mark=CreateFrame("Frame",nil,f.title)
            mark:SetFrameLevel(f.title:GetFrameLevel())
            mark:SetPoint("CENTER",button,"LEFT",113,0)
            size(mark,244,29)
            local selected=mark:CreateTexture(nil,"BACKGROUND")
            selected:SetTexture(art.."gui\\settings\\selected")
            selected:SetAllPoints(mark)
            for i,h in ipairs({6,11,8,13,5}) do
                local bar=mark:CreateTexture(nil,"ARTWORK")
                size(bar,2,h)
                bar:SetPoint("BOTTOMLEFT",mark,"BOTTOMLEFT",208+4*i,8)
                bar:SetTexture("Interface\\Buttons\\WHITE8X8")
                bar:SetGradientAlpha("VERTICAL",.91,.61,.10,.92,1,.92,.66,.92)
            end
            local text=string.gsub(label:GetText() or "","^|c%x%x%x%x%x%x%x%x","")
            local _,_,prefix,code=string.find(text,"^(.+)%s+(%a%a%d%d)$")
            local fontSize=style.Fit(text,161,style.face,style.section,"",style.small)
            style.Apply(label,"rowMain",nil,nil,fontSize)
            place(label,"LEFT",button,"RIGHT",7,0)
            local available=168
            if code then
                local id=style.Apply(button:CreateFontString(nil,"OVERLAY"),"rowMain",nil,nil,fontSize)
                id:SetTextColor(unpack(style.pale))
                id:SetPoint("LEFT",label,"RIGHT",8,0)
                id:SetText(code)
                available=available-8-DFUI.MeasureWidth(code,id)
            end
            label:SetText(DFUI.TruncateToWidth(prefix or text,available,label))
            return function()
                local checked=button:GetChecked()
                if checked and checked~=0 then
                    mark:Show()
                    label:SetTextColor(unpack(style.gold))
                else
                    mark:Hide()
                    label:SetTextColor(unpack(style.white))
                end
            end
        end
        local first=station(f.CheckButton1,f.RaidoText.text,52)
        local second=station(f.CheckButton2,f.RaidoText2.text,83)
        skin.Divider(bg,17,84):SetAlpha(.42)
        local line=bg:CreateTexture(nil,"ARTWORK")
        line:SetTexture(profession.."divider.tga")
        line:SetTexCoord(0,272/512,0,12/16)
        line:SetPoint("TOP",bg,"TOP",0,-118)
        size(line,244,5)
        line:SetAlpha(.86)

        local slider,value,mute=f.slider,f.VolText.text,f.MuteButton
        local volumeSize=style.Fit(labels[1],76,style.face,style.body,"",style.small)
        local volume=style.Apply(f:CreateFontString(nil,"OVERLAY"),"body",nil,nil,volumeSize)
        volume:SetTextColor(unpack(style.warm))
        volume:SetPoint("LEFT",f,"TOPLEFT",25,-139.5)
        volume:SetText(labels[1])
        local start=32+math.min(76,DFUI.MeasureWidth(labels[1],volume))
        place(slider,"LEFT",f,"TOPLEFT",start,-139.5)
        size(slider,189-start,24)
        skin.Slider(slider)
        style.Apply(value,"value")
        value:SetTextColor(unpack(style.gold))
        place(value,"CENTER",f,"TOPLEFT",213.5,-139.5)
        local function percent() value:SetText(math.floor(slider:GetValue()+.5).."%") end
        HookScript(slider,"OnValueChanged",percent)
        place(mute,"CENTER",f,"TOPLEFT",242,-139.5)
        mute:SetHitRectInsets(-3,-3,-3,-3)
        local slash=style.Apply(mute:CreateFontString(nil,"OVERLAY"),"danger",nil,nil,style.title)
        slash:SetPoint("CENTER",mute,"CENTER",0,0)
        slash:SetText("/")
        local function refresh()
            if GetCVar("EnableMusic")=="1" then slash:Hide() else slash:Show() end
            first()
            second()
            percent()
        end
        HookScript(f.CheckButton1,"OnClick",refresh)
        HookScript(f.CheckButton2,"OnClick",refresh)
        HookScript(mute,"OnMouseDown",refresh)
        HookScript(f,"OnShow",refresh)
        refresh()

        -- patch-4 没有 Discord。较新客户端继续由 EBC_ShowURL 提供地址和选中逻辑。
        if f.discordBtn then
            local b=f.discordBtn
            size(b,178,24)
            place(b,"BOTTOM",f,"BOTTOM",0,15)
            b:SetText(labels[2])
            DFUI.SkinActionButtons(b)
            HookScript(b,"OnClick",function()
                local box,edit=EBCURLFrame,EBCURLEditBox
                if not box or not edit or box.dfSmallMetal then return end
                DFUI.StyleSmallURL(box,edit)
                style.SearchInput(edit,style.face,style.body)
                for _,r in ipairs({box:GetRegions()}) do
                    if r:GetObjectType()=="FontString" then
                        style.Apply(r,"groupTitle")
                        if labels[3] then r:SetText(labels[3]) end
                    end
                end
                for _,child in ipairs({box:GetChildren()}) do
                    if child:GetObjectType()=="Button" then
                        child:SetText(CLOSE or child:GetText())
                        DFUI.SkinActionButtons(child)
                    end
                end
            end)
        end
        return true
    end
    if not radioPanel(EBCMinimapDropdown) then
        menu(EBCMinimapDropdown)
        -- 本机 patch-9 的首个复选框全局名没有数字后缀，面板字段是 CheckButton1。
        checkbox(EBCMinimapDropdownCheckButton or EBCMinimapDropdownCheckButton1)
        checkbox(EBCMinimapDropdownCheckButton2)
    end
    for i=1,3 do
        local n="DropDownList"..i
        menu(_G[n.."Backdrop"]) menu(_G[n.."MenuBackdrop"])
        local j=1
        while _G[n.."Button"..j] do
            local key=n.."Button"..j
            local hi=bind(_G[key.."Highlight"],"hilite")
            if hi then hi:SetBlendMode("ADD") end
            bind(_G[key.."Check"],"check")
            local arrow=_G[key.."ExpandArrow"]
            if arrow then bind(arrow:GetNormalTexture(),"arrow") end
            j=j+1
        end
    end
    targetMenu(DropDownList1,DropDownList1MenuBackdrop)
    if ChatFrameEditBox and not ChatFrameEditBox.dfSmallInput then chatInput(ChatFrameEditBox) end

    local roles={"Tank","Healer","Damage1","Damage2","Damage3"}
    local readyCount
    local function readyIcons()
        local total,done=0,0
        for _,role in ipairs(roles) do
            local icon=_G["LFTGroupReadyStatusFrame"..role.."Check"]
            local path=icon and icon:GetTexture()
            if type(path)=="string" then
                local _,_,state=string.find(string.lower(path),"readycheck%-(%a+)")
                if state=="ready" then bind(icon,"yes")
                elseif state=="waiting" then bind(icon,"wait")
                elseif state=="notready" then bind(icon,"no") end
                total=total+1
                if icon:GetTexture()==file("yes") then done=done+1 end
            end
        end
        if LFTGroupReadyStatusFrame and total==5 then
            if not readyCount then
                readyCount=DFUI.Typography.Apply(LFTGroupReadyStatusFrame:CreateFontString(nil,"OVERLAY"),"barName")
                -- 360-wide status dialog. The native 250x10 timer is
                -- reparented to its bottom center at y=18 after accepting.
                readyCount:SetPoint("RIGHT",LFTGroupReadyStatusFrame,"BOTTOMRIGHT",-9,23)
            end
            readyCount:SetText(done.."/"..total)
        end
    end
    local function roleIcons(f)
        local damage=0
        regions(f,function(t,path)
            for _,k in ipairs({"tank","healer","damage"}) do
                if string.find(path,"\\images\\"..k.."2",1,true) and bind(t,k) then
                    if f==LFTGroupReadyStatusFrame then
                        if k=="damage" then damage=damage+1 end
                        local role=k=="tank" and "Tank" or k=="healer" and "Healer" or "Damage"..damage
                        local check=_G["LFTGroupReadyStatusFrame"..role.."Check"]
                        if check then
                            -- 16px source icons used to be stretched to 64 and overlap the checks.
                            size(t,24,24)
                            t:ClearAllPoints()
                            t:SetPoint("BOTTOM",check,"TOP",0,4)
                        end
                    end
                end
            end
        end)
    end
    roleIcons(LFTGroupReadyStatusFrame)
    readyIcons()
    N:After(_G,"LFT_GroupReadyShow",function() roleIcons(LFTGroupReadyFrame) end)
    N:After(_G,"LFT_GroupReadyClick",readyIcons)
    N:After(_G,"LFT_GroupReadyStatusUpdate",readyIcons)

    -- Leave the native status bar, countdown and safety events intact. Draw
    -- only the visible portion of the original atlas above the native fill.
    local mirrors={}
    local function mirror(i)
        local n="MirrorTimer"..i
        local f,bar,text,border=_G[n],_G[n.."StatusBar"],_G[n.."Text"],_G[n.."Border"]
        if not (f and bar and text and border) then return end
        local bg=part(f,"barbg","BORDER")
        local fill=part(f,"fatigue","ARTWORK")
        local plate=part(f,"bartxt")
        if not (bg and fill and plate and bind(border,"barframe")) then return end
        border:ClearAllPoints()
        cover(border,bar,2,2)
        cover(bg,bar,1,1)
        -- SharedFonts.xml, SystemFont_Shadow_Small. The Chinese font
        -- needs the three spare units below the original 12-unit caption.
        local T=DFUI.Typography
        local locale=GetLocale()
        local caption=(locale=="zhCN" or locale=="zhTW") and 15 or locale=="koKR" and T.secondary or T.small
        plate:SetPoint("TOPLEFT",bar,"TOPLEFT",0,0)
        plate:SetPoint("BOTTOMRIGHT",bar,"BOTTOMRIGHT",0,-math.max(14,caption+2))
        fill:SetPoint("TOPLEFT",bar,"TOPLEFT",0,0)
        fill:SetHeight(13)
        size(f,206,32)
        size(bar,195,13)
        bar:ClearAllPoints()
        bar:SetPoint("TOP",f,"TOP",0,-2)
        text:ClearAllPoints()
        T.Apply(text,"body",nil,nil,caption)
        text:SetJustifyV("MIDDLE")
        text:SetJustifyH("CENTER")
        text:SetPoint("TOPLEFT",bar,"BOTTOMLEFT",0,0)
        -- At 12 and 15 physical pixels the bundled Chinese glyphs can
        -- exceed the nominal em by one pixel. Use the full plate height.
        local inset=caption==15 and 0 or 2
        text:SetPoint("BOTTOMRIGHT",plate,"BOTTOMRIGHT",0,inset)
        local clock=T.Apply(f:CreateFontString(nil,"OVERLAY"),"body",nil,nil,caption)
        clock:SetJustifyV("MIDDLE")
        clock:SetJustifyH("RIGHT")
        clock:SetPoint("TOPRIGHT",bar,"BOTTOMRIGHT",-4,0)
        clock:SetPoint("BOTTOMRIGHT",plate,"BOTTOMRIGHT",-4,inset)
        local lastSecond,lastWidth,lastState
        local function refresh()
            local low,high=bar:GetMinMaxValues()
            local value=bar:GetValue()
            if not value or not high or high<=low then
                fill:Hide() clock:Hide() lastWidth=nil lastSecond=nil
                return
            end
            local ratio=math.max(0,math.min(1,(value-low)/(high-low)))
            local width=math.floor(bar:GetWidth()*ratio+.5)
            local state="fatigue"
            if f.timer=="BREATH" then
                if ratio<.33 then state="critical"
                elseif ratio<.5 then state="low"
                else state="breath" end
            elseif f.timer=="FEIGNDEATH" then state="feign" end
            if lastWidth~=width or lastState~=state then
                local a=A[state] or A.fatigue
                if width>0 then
                    fill:SetWidth(width)
                    fill:SetTexCoord(a[2],a[2]+(a[3]-a[2])*ratio,a[4],a[5])
                    fill:Show()
                else fill:Hide() end
                if state~=lastState then
                    if state=="critical" then fill:SetVertexColor(1,.18,.12)
                    elseif state=="low" then fill:SetVertexColor(1,.55,.18)
                    else fill:SetVertexColor(1,1,1) end
                end
                lastWidth,lastState=width,state
            end
            local second=math.ceil(math.max(0,value))
            if second~=lastSecond then
                clock:SetText(string.format("%d:%02d",math.floor(second/60),math.mod(second,60)))
                if text:GetStringWidth()+2*(clock:GetStringWidth()+7)<=bar:GetWidth() then
                    clock:Show()
                else clock:Hide() end
                lastSecond=second
            end
        end
        mirrors[i]=function() lastSecond=nil refresh() end
        HookScript(f,"OnShow",mirrors[i])
        HookScript(bar,"OnValueChanged",refresh)
        if f:IsShown() then refresh() end
    end
    for i=1,3 do mirror(i) end
    -- Reusing a visible timer with the same value need not fire OnShow or OnValueChanged.
    N:After(_G,"MirrorTimer_Show",function(timer)
        for i=1,3 do
            local f=_G["MirrorTimer"..i]
            if mirrors[i] and f.timer==timer and f:IsShown() then mirrors[i]() end
        end
    end)

    N:SetupQuestTracker()
    if QuestTimerFrame and QuestTimerHeader then
        dialog(QuestTimerFrame,true)
        if bind(QuestTimerHeader,"quest") then
            size(QuestTimerHeader,QuestTimerFrame:GetWidth(),38)
            QuestTimerHeader:ClearAllPoints()
            QuestTimerHeader:SetPoint("TOP",QuestTimerFrame,"TOP",0,7)
        end
        for i=1,(MAX_QUESTS or 20) do
            local b,t=_G["QuestTimer"..i],_G["QuestTimer"..i.."Text"]
            if b and t then
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT",b,"TOPLEFT",0,0)
                t:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",0,0)
                t:SetJustifyV("MIDDLE")
                t:SetJustifyH("CENTER")
            end
        end
    end
    for _,body in ipairs({"Head","Shoulders","Chest","Wrists","Hands","Waist",
        "Legs","Feet","Weapon","Shield","OffWeapon","Ranged"}) do
        bind(_G["Durability"..body],"dur",true)
    end

    -- Use the same visible roster that the social panel uses. No extra
    -- GuildRoster request, no changes to the offline filter or selection.
    if GuildInfoFrame and GetNumGuildMembers and GetGuildRosterInfo then
        local ratio=part(GuildInfoFrame,"feign","ARTWORK")
        if ratio then
            ratio:SetPoint("TOPLEFT",GuildInfoFrame,"TOPLEFT",15,-30)
            ratio:SetHeight(2)
            local function online()
                if not GuildInfoFrame:IsVisible() then return end
                local total=GetNumGuildMembers() or 0
                local count=0
                for i=1,total do
                    local name,rank,idx,level,class,zone,note,officer,on=GetGuildRosterInfo(i)
                    if on then count=count+1 end
                end
                if total>0 and count>0 then
                    ratio:SetWidth(math.max(1,(GuildInfoFrame:GetWidth()-30)*count/total))
                    ratio:Show()
                else ratio:Hide() end
            end
            HookScript(GuildInfoFrame,"OnShow",online)
            local roster=CreateFrame("Frame",nil,GuildInfoFrame)
            roster:RegisterEvent("GUILD_ROSTER_UPDATE")
            roster:SetScript("OnEvent",online)
            online()
        end
    end
    -- Localized slot names, using the client's mapping (including offhands).
    -- Labels share the native parent and never acquire a mouse region.
    if DurabilityFrame and INVENTORY_ALERT_STATUS_SLOTS and GetInventoryAlertStatus then
        local names={Head=HEADSLOT,Shoulders=SHOULDERSLOT,Chest=CHESTSLOT,Waist=WAISTSLOT,
            Legs=LEGSSLOT,Feet=FEETSLOT,Wrists=WRISTSLOT,Hands=HANDSSLOT,
            Weapon=MAINHANDSLOT,Shield=SECONDARYHANDSLOT,Ranged=RANGEDSLOT}
        local labels={}
        local function damage()
            local n,maxWidth,offsetY=0,0,0
            for i,entry in ipairs(INVENTORY_ALERT_STATUS_SLOTS) do
                local color=INVENTORY_ALERT_COLORS[GetInventoryAlertStatus(i)]
                local name=names[entry.slot]
                if color and name then
                    n=n+1
                    if not labels[n] then
                        local label=DFUI.Typography.Apply(DurabilityFrame:CreateFontString(nil,"OVERLAY"),"barValue")
                        labels[n]=label
                    end
                    local label=labels[n]
                    label:SetText(name)
                    label:SetTextColor(color.r,color.g,color.b)
                    local col=math.floor((n-1)/6)
                    local offset=col==0 and 5 or 12+maxWidth
                    if col==0 then maxWidth=math.max(maxWidth,label:GetStringWidth()) end
                    label:ClearAllPoints()
                    if n==7 then offsetY=0 end
                    label:SetPoint("TOPRIGHT",DurabilityFrame,"TOPLEFT",-offset,-offsetY)
                    offsetY=offsetY+math.max(12,math.ceil(textHeight(label))+2)
                    if DurabilityFrame:GetLeft() and DurabilityFrame:GetLeft()>label:GetStringWidth()+offset then
                        label:Show()
                    else label:Hide() end
                end
            end
            for i=n+1,table.getn(labels) do labels[i]:Hide() end
        end
        N:After(_G,"DurabilityFrame_SetAlerts",damage)
        if DurabilityFrame:IsShown() then damage() end
    end

    -- Keep the server-supplied flag icons, value direction, spark position and
    -- native highlight visibility. The faction artwork uses identical 173x26 bounds.
    local function capture(id)
        local name="WorldStateCaptureBar"..id
        local f=_G[name]
        if not f or f.dfSmallCapture then return end
        f.dfSmallCapture=true
        bind(_G[name.."LeftBar"],"captL")
        bind(_G[name.."MiddleBar"],"neutral")
        bind(_G[name.."RightBar"],"captR")
        bind(_G[name.."LeftIconHighlight"],"glowL")
        bind(_G[name.."RightIconHighlight"],"glowR")
        regions(f,function(t,p)
            if string.find(p,"worldstate-capturebar",1,true) then
                if t:GetWidth()==173 then bind(t,"capt")
                elseif t:GetWidth()==3 then bind(t,"separator") end
            end
        end)
        regions(_G[name.."Indicator"],function(t,p)
            if string.find(p,"worldstate-capturebar",1,true) then
                if t:GetWidth()==5 then bind(t,"spark")
                elseif t==_G[name.."IndicatorLeft"] and bind(t,"pointer") then size(t,9,15)
                elseif t==_G[name.."IndicatorRight"] and bind(t,"pointer") then
                    size(t,9,15)
                    local a=A.pointer
                    t:SetTexCoord(a[3],a[2],a[4],a[5])
                end
            end
        end)
    end
    local function scores()
        for i=1,(NUM_ALWAYS_UP_UI_FRAMES or 0) do
            local n="AlwaysUpFrame"..i
            local f,text=_G[n],_G[n.."Text"]
            if f and text and not f.dfSmallScore then
                local bg=part(f,"score")
                if bg then
                    cover(bg,text,7,3)
                    bg:SetAlpha(.7)
                    if text.SetDrawLayer then text:SetDrawLayer("OVERLAY") end
                    f.dfSmallScore=bg
                end
            end
        end
    end
    -- FrameXML stores the factory in ExtendedUI before addons load.
    if ExtendedUI and ExtendedUI.CAPTUREPOINT then
        N:After(ExtendedUI.CAPTUREPOINT,"create",capture)
    else
        N:After(_G,"CaptureBar_Create",capture)
    end
    N:After(_G,"WorldStateAlwaysUpFrame_Update",scores)
    for i=1,(NUM_EXTENDED_UI_FRAMES or 0) do capture(i) end
    scores()

    local rarity={[0]="lootGray",[2]="lootGreen",[3]="lootBlue",[4]="lootPurple",[5]="lootOrange"}
    local function appearance()
        local items=Transmog.newTransmogAlert and Transmog.newTransmogAlert.wonItems
        if not items then return end
        for i,f in ipairs(items) do
            local bg=_G["NewTransmogAlertFrame"..i.."Backdrop"]
            if f.active and bg and not f.dfSmallToast then
                local key=UnitFactionGroup("player")=="Horde" and "horde" or "toast"
                local toast=part(f,key)
                if toast then
                    local a=A[key]
                    size(toast,(a[3]-a[2])*1024,(a[5]-a[4])*512)
                    toast:SetPoint("CENTER",f,"CENTER",0,-6)
                    local name="NewTransmogAlertFrame"..i
                    local icon,label=_G[name.."Icon"],_G[name.."ItemName"]
                    if icon and label then
                        local quality=part(icon,"lootGray","OVERLAY")
                        if quality then
                            size(quality,58,58)
                            quality:SetPoint("CENTER",icon,"CENTER",0,0)
                            quality:Hide()
                            f.dfSmallQuality=quality
                        end
                        label:ClearAllPoints()
                        label:SetPoint("LEFT",icon,"RIGHT",12,0)
                        label:SetJustifyV("MIDDLE")
                    end
                    bg:Hide()
                    f.dfSmallToast=toast
                end
            end
            -- Transmog recycles frames. Do not carry another item's quality
            -- onto a common item or onto an unresolved link.
            if f.active and f.dfSmallQuality then
                local key
                if f.itemLink and GetItemInfo then
                    local _,_,quality=GetItemInfo(f.itemLink)
                    key=rarity[quality]
                end
                if key and bind(f.dfSmallQuality,key) then f.dfSmallQuality:Show()
                else f.dfSmallQuality:Hide() end
            end
        end
    end
    local function late()
        if ReadyCheckFrame and not ReadyCheckFrame.dfSmallReady then
            regions(ReadyCheckFrame,function(t,p)
                if string.find(p,"ui-readycheckframe",1,true) then bind(t,"ready") end
            end)
            buttons("ReadyCheckFrameYesButton ReadyCheckFrameNoButton")
            size(ReadyCheckFrame,323,100)
            if ReadyCheckFrameText then
                ReadyCheckFrameText:SetWidth(240)
                ReadyCheckFrameText:SetJustifyV("MIDDLE")
                ReadyCheckFrameText:ClearAllPoints()
                ReadyCheckFrameText:SetPoint("CENTER",ReadyCheckFrame,"TOP",20,-35)
            end
            for _,key in ipairs({"Yes","No"}) do
                local b=_G["ReadyCheckFrame"..key.."Button"]
                if b then
                    size(b,119,24)
                    b:ClearAllPoints()
                    b:SetPoint(key=="Yes" and "TOPRIGHT" or "TOPLEFT",ReadyCheckFrame,"TOP",key=="Yes" and 13 or 17,-55)
                end
            end
            ReadyCheckFrame.dfSmallReady=true
        end
        if GMSurveyFrame and not GMSurveyFrame.dfSmallMetal then
            dialog(GMSurveyFrame,true)
            buttons("GMSurveyCancelButton GMSurveySubmitButton")
            thumb(GMSurveyScrollFrameScrollBar,"scroll")
            thumb(GMSurveyCommentScrollFrameScrollBar,"scroll")
            for i=1,10 do
                for j=0,5 do
                    local b=_G["GMSurveyQuestion"..i.."RadioButton"..j]
                    if b then
                        bind(b:GetNormalTexture(),"radio",true)
                        bind(b:GetHighlightTexture(),"radio",true)
                        if b.GetCheckedTexture then bind(b:GetCheckedTexture(),"radio",true) end
                    end
                end
            end
        end
        if BattlefieldMinimapBackground and not BattlefieldMinimapBackground.dfSmallEdge then
            BattlefieldMinimapBackground.dfSmallEdge=bind(BattlefieldMinimapBackground,"mapEdge",true)
            bind(BattlefieldMinimapCorner,"mapCorner",true)
        end
        if Transmog and Transmog.AddWonItem and not Transmog.dfSmallHook then
            Transmog.dfSmallHook=true
            N:After(Transmog,"AddWonItem",appearance)
            appearance()
        end
    end
    late()
    local loader=CreateFrame("Frame")
    loader:RegisterEvent("ADDON_LOADED")
    loader:SetScript("OnEvent",late)
end)
