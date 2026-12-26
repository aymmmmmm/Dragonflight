-- Turtle 1.12. Keep the native menu entries, score rows, queue slots and popup actions.
setfenv(1, DFUI:GetEnv())
DFUI:NewDefaults("Battlegrounds", {enabled={true}})

local T = DFUI.Typography
local tex = DFUI:GetInfoOrCons("tex")
local art = tex.."panels\\df\\battlegrounds\\"
local zh = GetLocale()=="zhCN" or GetLocale()=="zhTW"
local green = T.green
local function point(o, a, parent, b, x, y)
    o:ClearAllPoints()
    o:SetPoint(a,parent,b,x,y)
end
local function size(o,w,h)
    o:SetWidth(w)
    o:SetHeight(h)
end
local function label(parent, role, color)
    local f=T.Apply(parent:CreateFontString(nil,"OVERLAY"),role)
    if color then f:SetTextColor(unpack(color)) end
    return f
end
local function strip(parent,layer,r,g,b,a)
    local t=parent:CreateTexture(nil,layer)
    t:SetTexture(r,g,b,a)
    t:SetAllPoints(parent)
    return t
end
local function panel(parent,width,height,level)
    local f=DFUI.CreatePaperDollFrame(nil,parent,width,height,2,level)
    f.Bg:SetVertexColor(.48,.46,.42)
    return f
end
local function mapKey(name)
    if not name then return end
    if name==MINIMAP_BATTLEGROUND_WARSONG then return "wsg"
    elseif name==MINIMAP_BATTLEGROUND_ARATHI then return "ab"
    elseif name==MINIMAP_BATTLEGROUND_ALTERAC then return "av"
    elseif name==ARENA then return "arena"
    elseif name==MINIMAP_BATTLEGROUND_THORNGORGE then return "tg" end
end
local function banner(t,key)
    if key and key~="tg" then
        t:SetTexture(art..key..".tga")
        t:SetTexCoord(0,1,.29,.58)
    else
        t:SetTexture(tex.."interface\\UI-Background-Rock.blp")
        t:SetTexCoord(0,1,0,1)
    end
    t:SetVertexColor(.52,.5,.46)
end
local function clock(ms,roundUp)
    if not ms then return "--:--" end
    local s=math.max(0,math.floor((ms+(roundUp and 999 or 0))/1000))
    return string.format("%02d:%02d",math.floor(s/60),math.mod(s,60))
end
local function instance(name,id)
    if id and id>0 then return name.." "..id end
    return name
end
local function row(parent,height)
    local r=CreateFrame("Frame",nil,parent)
    r:SetHeight(height)
    r.bg=r:CreateTexture(nil,"BACKGROUND")
    r.bg:SetAllPoints(r)
    r.line=strip(r,"BORDER",1,.74,.26,1)
    r.line:ClearAllPoints()
    r.line:SetPoint("TOPLEFT",r,"TOPLEFT",0,0)
    r.line:SetPoint("BOTTOMLEFT",r,"BOTTOMLEFT",0,0)
    r.line:SetWidth(3)
    r.icon=r:CreateTexture(nil,"ARTWORK")
    size(r.icon,28,28)
    r.icon:SetPoint("LEFT",r,"LEFT",9,0)
    local trim=r:CreateTexture(nil,"OVERLAY")
    trim:SetTexture(tex.."character\\doll-trim.tga")
    size(trim,32,32)
    trim:SetPoint("CENTER",r.icon,"CENTER",0,0)
    r.nameText=label(r,"rowMain")
    r.nameText:SetJustifyH("LEFT")
    r.state=label(r,"rowSub")
    r.state:SetJustifyH("RIGHT")
    return r
end
local function setMap(r,name)
    local key=mapKey(name)
    if r.map~=name then
        r.map=name
        banner(r.bg,key)
        r.icon:SetTexture(key and art..key.."-icon.tga" or "Interface\\BattlefieldFrame\\UI-Battlefield-Icon")
        if key then DFUI.ItemArt.Icon(r.icon)
        else r.icon:SetTexCoord(0,1,0,1) end
    end
end

-- The first dropdown is shared with every other menu. Only borrow its geometry
-- while Turtle's own level-one menu is open. Level two stays entirely native.
local function quickMenu()
    local list=DropDownList1
    if not list or not ShowTWBGQueueMenu then return end
    local saved,skin
    local function refresh()
        local count=0
        for i=1,MAX_BATTLEFIELD_QUEUES do
            local status=GetBattlefieldStatus(i)
            if status=="queued" or status=="confirm" then count=count+1 end
        end
        skin.count:SetText((zh and "当前队列  " or "Queues  ")..count.." / "..MAX_BATTLEFIELD_QUEUES)
        for i=3,saved.n do
            local r=saved[i].button.dfBGRow
            local state=r.map==ARENA and (zh and "选择模式" or "Mode") or (zh and "加入队列" or "Join queue")
            local busy=false
            for j=1,MAX_BATTLEFIELD_QUEUES do
                local status,name=GetBattlefieldStatus(j)
                if name==r.map and (status=="queued" or status=="confirm") then
                    busy=true
                    if status=="confirm" then
                        state=(zh and "待入场 " or "Ready ")..clock(GetBattlefieldPortExpiration(j),true)
                        break
                    end
                    state=(zh and "排队中 " or "Queued ")..clock(GetBattlefieldTimeWaited(j))
                end
            end
            if busy then r.line:Show() else r.line:Hide() end
            r.state:SetTextColor(unpack(busy and green or T.style.rowSub.color))
            r.state:SetText(state)
        end
    end
    HookScript(list,"OnShow",function()
        if UIDROPDOWNMENU_OPEN_MENU~="TWBGQueueMinimapMenuFrame" or saved then return end
        local n=list.numButtons or 0
        if n<3 or DropDownList1Button1:GetText()~=BATTLEFIELDS or (DropDownList1Button2:GetText() or "")~="" then return end
        for i=3,n do
            if not mapKey(getglobal("DropDownList1Button"..i):GetText()) then return end
        end
        local w=math.max(324,list:GetWidth()+132)
        local h=56+(n-2)*40
        -- UIDropDownMenu positions rows from the list's top left. Snapshot
        -- before changing its size and leave an unresolved list untouched.
        local rows={n=n,w=list:GetWidth(),h=list:GetHeight()}
        for i=1,n do
            local button=getglobal("DropDownList1Button"..i)
            local x,y=DFUI:RelativeOffset(button,list,"TOPLEFT")
            if not x then return end
            rows[i]={button=button,w=button:GetWidth(),h=button:GetHeight(),x=x,y=y}
        end
        saved=rows
        size(list,w,h)
        if not skin then
            skin=panel(list,w,h,0)
            skin:SetAllPoints(list)
            skin.count=label(skin,"note")
            skin.count:SetPoint("BOTTOMRIGHT",skin,"BOTTOMRIGHT",-12,6)
            skin:SetScript("OnUpdate",function()
                if saved and GetTime()>=skin.nextTick then
                    skin.nextTick=GetTime()+.5
                    refresh()
                end
            end)
        end
        skin.nextTick=0
        skin:Show()
        if DropDownList1MenuBackdrop then
            saved.alpha=DropDownList1MenuBackdrop:GetAlpha()
            DropDownList1MenuBackdrop:SetAlpha(0)
        end
        for i=1,n do
            local s=saved[i]
            local b=s.button
            if i<=2 then
                point(b,"TOPLEFT",list,"TOPLEFT",6,i==1 and -3 or -26)
                size(b,w-12,i==1 and 22 or 1)
            else
                point(b,"TOPLEFT",list,"TOPLEFT",7,-29-(i-3)*40)
                size(b,w-14,38)
                local r=b.dfBGRow
                if not r then
                    r=row(b,38)
                    b.dfBGRow=r
                    r:SetPoint("LEFT",b,"LEFT",0,0)
                    r:SetPoint("RIGHT",b,"RIGHT",-20,0)
                    r.nameText:SetPoint("LEFT",r,"LEFT",45,0)
                    r.nameText:SetHeight(18)
                    r.state:SetPoint("RIGHT",r,"RIGHT",-5,0)
                    r.hover=strip(r,"OVERLAY",1,.81,.22,.22)
                    HookScript(b,"OnEnter",function() r.hover:Show() end)
                    HookScript(b,"OnLeave",function() r.hover:Hide() end)
                end
                s.text=getglobal(b:GetName().."NormalText")
                s.alpha=s.text:GetAlpha()
                s.text:SetAlpha(0)
                setMap(r,b:GetText())
                r.nameText:SetWidth(w-192)
                r.nameText:SetText(b:GetText())
                r:Show()
                r.hover:Hide()
            end
        end
        refresh()
    end)
    HookScript(list,"OnHide",function()
        if not saved then return end
        skin:Hide()
        if saved.alpha then DropDownList1MenuBackdrop:SetAlpha(saved.alpha) end
        size(list,saved.w,saved.h)
        for i=1,saved.n do
            local s=saved[i]
            local b=s.button
            if s.text then
                s.text:SetAlpha(s.alpha)
                b.dfBGRow:Hide()
                b.dfBGRow.hover:Hide()
            end
            size(b,s.w,s.h)
            point(b,"TOPLEFT",list,"TOPLEFT",s.x,s.y)
        end
        saved=nil
    end)
end

local function queueTip()
    local icon=MiniMapBattlefieldFrame
    if not icon then return end
    local tip=panel(icon,338,90)
    tip:Hide()
    tip:SetFrameStrata("TOOLTIP")
    tip:SetClampedToScreen(true)
    tip:SetPoint("TOPRIGHT",icon,"TOPLEFT",-6,0)
    local title=label(tip,"groupTitle")
    title:SetPoint("TOP",tip,"TOP",0,-6)
    local hint=label(tip,"note")
    hint:SetPoint("BOTTOM",tip,"BOTTOM",0,7)
    hint:SetText(zh and "右键查看队列选项" or "Right-click for queue options")
    local rows={}
    local function update()
        local n,pending=0,0
        for i=1,MAX_BATTLEFIELD_QUEUES do
            local status,name,id=GetBattlefieldStatus(i)
            if name and (status=="queued" or status=="confirm" or status=="active") then
                n=n+1
                if not rows[n] then
                    local r=row(tip,53)
                    rows[n]=r
                    r:SetPoint("TOPLEFT",tip,"TOPLEFT",8,-28-(n-1)*56)
                    r:SetWidth(322)
                    r.nameText:SetPoint("TOPLEFT",r,"TOPLEFT",46,-7)
                    size(r.nameText,190,18)
                    r.state:SetPoint("TOPRIGHT",r,"TOPRIGHT",-8,-7)
                    r.state:SetTextColor(unpack(green))
                    r.average=label(r,"rowSub")
                    r.average:SetPoint("BOTTOMLEFT",r,"BOTTOMLEFT",46,7)
                    r.elapsed=label(r,"rowSub")
                    r.elapsed:SetPoint("BOTTOMRIGHT",r,"BOTTOMRIGHT",-8,7)
                end
                local r=rows[n]
                setMap(r,name)
                r.nameText:SetText(instance(name,id))
                r.average:SetText("")
                r.elapsed:SetText("")
                if status=="queued" then
                    local avg=GetBattlefieldEstimatedWaitTime(i)
                    r.average:SetText((zh and "平均等待  " or "Avg. wait  ")..(avg and avg>0 and clock(avg) or (zh and "暂无估计" or "N/A")))
                    r.elapsed:SetText((zh and "已等  " or "Waited  ")..clock(GetBattlefieldTimeWaited(i)))
                    r.state:SetText(zh and "排队中" or "Queued")
                elseif status=="confirm" then
                    r.state:SetText(zh and "待入场" or "Ready")
                    r.elapsed:SetText((zh and "剩余  " or "Expires in  ")..clock(GetBattlefieldPortExpiration(i),true))
                else
                    r.state:SetText(zh and "进行中" or "Active")
                end
                if status=="active" then r.line:Hide() else r.line:Show(); pending=pending+1 end
                r:Show()
            end
        end
        for j=n+1,table.getn(rows) do rows[j]:Hide() end
        if pending==0 then tip:Hide(); return end
        title:SetText((zh and "战场队列  " or "Queues  ")..pending.." / "..MAX_BATTLEFIELD_QUEUES)
        tip:SetHeight(55+n*56)
        if GameTooltip:IsOwned(icon) then GameTooltip:Hide() end
        tip:Show()
    end
    local function hide() tip:Hide() end
    HookScript(icon,"OnEnter",update)
    HookScript(icon,"OnLeave",hide)
    HookScript(icon,"OnClick",hide)
    HookScript(icon,"OnHide",hide)
    local nextTick=0
    tip:SetScript("OnUpdate",function()
        if GetTime()>=nextTick then nextTick=GetTime()+.25; update() end
    end)
end

-- Popup slots are reused for unrelated actions. The native text, both buttons,
-- data index and their handlers remain untouched, including "Hide".
local function invitations()
    hooksecurefunc("StaticPopup_Resize",function(dialog,which)
        if which~="CONFIRM_BATTLEFIELD_ENTRY" or not dialog.data or not dialog.maxHeightSoFar then
            if dialog.dfBGTimer then dialog.dfBGTimer:Hide() end
            return
        end
        local timer=dialog.dfBGTimer
        if not timer then
            timer=CreateFrame("Frame",nil,dialog)
            dialog.dfBGTimer=timer
            -- Match the native popup's 16-unit inset, clear of the metal shadow.
            timer:SetPoint("BOTTOMLEFT",dialog,"BOTTOMLEFT",16,42)
            timer:SetPoint("BOTTOMRIGHT",dialog,"BOTTOMRIGHT",-16,42)
            timer:SetHeight(30)
            timer.bg=timer:CreateTexture(nil,"BACKGROUND")
            timer.bg:SetAllPoints(timer)
            timer.label=label(timer,"groupTitle")
            timer.label:SetPoint("CENTER",timer,"CENTER",0,0)
            function timer:Refresh()
                local index=dialog.data
                if dialog.which~="CONFIRM_BATTLEFIELD_ENTRY" or not index then self:Hide(); return end
                local status,name=GetBattlefieldStatus(index)
                if status~="confirm" then self:Hide(); return end
                if name~=self.map then self.map=name; banner(self.bg,mapKey(name)) end
                self.label:SetText((zh and "剩余入场时间  " or "Time to enter  ")..clock(GetBattlefieldPortExpiration(index),true))
                self.nextTick=GetTime()+.2
            end
            timer:SetScript("OnUpdate",function()
                if GetTime()>=timer.nextTick then timer:Refresh() end
            end)
            HookScript(dialog,"OnHide",function() timer:Hide() end)
        end
        dialog:SetHeight(dialog.maxHeightSoFar+34)
        timer:Show()
        timer:Refresh()
    end,true)
end

local function scrollbar(scroll)
    if DFUI.SkinScrollbar then
        DFUI.HidePanelTextures(scroll,{match="UI%-Character%-ScrollBar"})
        DFUI.SkinScrollbar(getglobal(scroll:GetName().."ScrollBar"))
    end
end
-- Clamp before FrameXML assigns names, selection and clicks to recycled rows.
-- A filter can shorten the list without firing the slider's OnValueChanged.
local function syncOffset(list,limit,step)
    local slider=getglobal(list:GetName().."ScrollBar")
    if not slider or not FauxScrollFrame_SetOffset then return end
    local offset=FauxScrollFrame_GetOffset(list) or 0
    local requested=offset
    if this==list then requested=math.floor(slider:GetValue()/step+.5) end
    local row=math.max(0,math.min(limit,requested))
    if row~=offset then FauxScrollFrame_SetOffset(list,row) end
    if row~=requested then slider:SetValue(row*step) end
end

local function officer()
    local f=BattlefieldFrame
    if not f or not BattlefieldFrame_Update or not BattlefieldZone1 then return end
    DFUI.HidePanelTextures(f,{match="BattlefieldFrame"})
    local bg=panel(f,350,445,-1)
    bg:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
    DFUI.StylePanelTitle(bg,BattlefieldFrameFrameLabel)
    point(BattlefieldFrameCloseButton,"TOPRIGHT",bg,"TOPRIGHT",2,3)
    DFUI.CreateParchment(bg,{10,-30,-10,299})
    local desc=BattlefieldFrameZoneDescription
    point(desc,"TOPLEFT",bg,"TOPLEFT",18,-35)
    size(desc,314,106)
    DFUI.StyleQuestInk(desc)
    point(BattlefieldFrameNameHeader,"LEFT",bg,"TOPLEFT",18,-159)
    T.Apply(BattlefieldFrameNameHeader,"groupTitle")
    local scroll=BattlefieldListScrollFrame
    point(scroll,"TOPRIGHT",bg,"TOPRIGHT",-38,-171)
    size(scroll,296,216)
    scrollbar(scroll)
    for i=1,BATTLEFIELD_ZONES_DISPLAYED do
        local b=getglobal("BattlefieldZone"..i)
        point(b,"TOPLEFT",bg,"TOPLEFT",15,-171-(i-1)*18)
        b:SetHeight(18)
        strip(b,"BACKGROUND",0,0,0,.35)
        b.dfSelected=strip(b,"BORDER",1,.75,.15,.36)
        b.dfSelected:Hide()
        local status=getglobal(b:GetName().."Status")
        status:SetDrawLayer("OVERLAY")
        T.Apply(status,"rowSub")
        status:SetTextColor(unpack(green))
        DFUI.SetRoleFont(b.GetFontString and b:GetFontString(),"rowMain")
        getglobal(b:GetName().."Highlight"):SetAlpha(.28)
    end
    local hint=label(f,"note")
    hint:SetPoint("CENTER",bg,"TOP",0,-400)
    local group,join,cancel=BattlefieldFrameGroupJoinButton,BattlefieldFrameJoinButton,BattlefieldFrameCancelButton
    point(cancel,"BOTTOMRIGHT",bg,"BOTTOMRIGHT",-9,8)
    size(cancel,78,25)
    point(join,"RIGHT",cancel,"LEFT",-2,0)
    size(join,114,25)
    point(group,"RIGHT",join,"LEFT",-2,0)
    size(group,136,25)
    DFUI.SkinActionButtons(group,join,cancel)
    hooksecurefunc("BattlefieldFrame_Update",function()
        if f:IsShown() then
            syncOffset(scroll,GetNumBattlefields()+1-BATTLEFIELD_ZONES_DISPLAYED,BATTLEFIELD_ZONES_HEIGHT)
        end
    end)
    hooksecurefunc("BattlefieldFrame_Update",function()
        if not f:IsShown() then return end
        local offset=FauxScrollFrame_GetOffset(scroll)
        local selected=GetSelectedBattlefield()
        for i=1,BATTLEFIELD_ZONES_DISPLAYED do
            local b=getglobal("BattlefieldZone"..i)
            if b:IsShown() and offset+i-1==selected then b.dfSelected:Show() else b.dfSelected:Hide() end
        end
        local enabled=group:IsEnabled()
        if group:IsShown() and (not enabled or enabled==0) then
            if GetNumPartyMembers()>0 or GetNumRaidMembers()>0 then
                hint:SetText(zh and "仅队长可替小队报名" or "Only the leader can queue the group")
            else
                hint:SetText(zh and "组队后可由队长报名" or "Form a group to queue as leader")
            end
        else hint:SetText("") end
    end,true)
end

local function scoreBoard()
    local f=WorldStateScoreFrame
    if not f or not WorldStateScoreFrame_Update or not WorldStateScoreButton1 then return end
    local scroll=WorldStateScoreScrollFrame
    DFUI.HidePanelTextures(f,{match="WorldStateFinalScoreFrame"})
    local bg=panel(f,500,508,-1)
    bg:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
    bg:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-30,4)
    f:SetHitRectInsets(0,30,0,4)
    point(WorldStateScoreFrameCloseButton,"TOPRIGHT",bg,"TOPRIGHT",2,3)
    local title=label(f,"windowTitle")
    title:SetPoint("TOP",bg,"TOP",0,-10)
    title:SetWidth(225)
    title:SetHeight(17)
    local runtime=WorldStateScoreBattlegroundRunTime
    local counts=WorldStateScorePlayerCount
    local function flank(side,key,team,dir,color)
        local t=bg:CreateTexture(nil,"BORDER")
        t:SetTexture(art..key..".tga")
        t:SetTexCoord(0,.63,.08,.4)
        t:SetVertexColor(.52,.5,.5)
        t:SetPoint("TOP"..side,bg,"TOP"..side,dir*7,-6)
        t:SetPoint("BOTTOM"..(dir==1 and "RIGHT" or "LEFT"),bg,"TOP",0,-45)
        local badge=f:CreateTexture(nil,"ARTWORK")
        badge:SetTexture(art..key.."-icon.tga")
        size(badge,28,28)
        badge:SetPoint("CENTER",bg,"TOP"..side,dir*38,-25)
        local text=label(f,"body",color)
        text:SetPoint(side,badge,dir==1 and "RIGHT" or "LEFT",dir*4,0)
        text:SetText(team)
        return {text=text,badge=badge,bg=t,team=team}
    end
    local blue=flank("LEFT","alliance",FACTION_ALLIANCE,1,{.61,.83,1})
    local red=flank("RIGHT","horde",FACTION_HORDE,-1,{1,.59,.49})
    local function side(info,n,arena)
        if arena then
            info.text:Hide(); info.badge:Hide(); info.bg:Hide()
        else
            info.text:SetText(info.team..(n>0 and "  "..n or ""))
            info.text:Show(); info.badge:Show(); info.bg:Show()
        end
    end
    WorldStateScoreFrameLabel:Hide()
    -- 22 行列表结束于 y=-405。页签占用下方 42，之后为胜负栏和退出区。
    local scoreTabs={}
    local function tabs()
        for i,tab in ipairs(scoreTabs) do
            tab:SetSelected((f.selectedTab or 1)==i)
        end
    end
    for i=1,3 do
        local tab=getglobal("WorldStateScoreFrameTab"..i)
        scoreTabs[i]=tab
        for _,suffix in ipairs({"Left","Middle","Right","LeftDisabled","MiddleDisabled","RightDisabled","HighlightTexture"}) do
            local t=getglobal(tab:GetName()..suffix)
            if t then t:SetAlpha(0) end
        end
        local text=getglobal(tab:GetName().."Text")
        local function align()
            local width=tab:GetID()==1 and 72 or 122
            size(tab,width,32)
            point(tab,"TOPLEFT",bg,"TOPLEFT",tab:GetID()==1 and 10 or 85+(tab:GetID()-2)*125,-405)
            text:SetWidth(width-10)
        end
        align()
        DFUI.ApplyPanelTabSkin(tab,text)
        HookScript(tab,"OnShow",align)
    end
    hooksecurefunc("WorldStateScoreFrameTab_OnClick",tabs,true)
    local winner=WorldStateScoreWinnerFrame
    point(winner,"TOPLEFT",bg,"BOTTOMLEFT",10,59)
    winner:SetPoint("TOPRIGHT",bg,"BOTTOMRIGHT",-10,59)
    winner:SetHeight(22)
    local leave=WorldStateScoreFrameLeaveButton
    size(leave,158,25)
    DFUI.SkinActionButtons(leave)
    point(WorldStateScoreFrameTimerLabel,"LEFT",bg,"BOTTOMLEFT",22,20)
    -- BattlefieldFrame_OnUpdate owns the original abbreviated timer. Never alternate
    -- writes to it with the score refresh, which runs on a different cadence.
    local timer=CreateFrame("Frame",nil,f)
    timer:Hide()
    size(timer,72,19)
    timer:SetPoint("LEFT",WorldStateScoreFrameTimerLabel,"RIGHT",5,0)
    local remaining=label(timer,"body")
    remaining:SetPoint("LEFT",timer,"LEFT",0,0)
    local function tick()
        local ms=GetBattlefieldInstanceExpiration()
        if not ms or ms<=0 then
            timer:Hide()
            WorldStateScoreFrameTimer:SetAlpha(1)
            return
        end
        remaining:SetText(clock(ms,true))
        WorldStateScoreFrameTimer:SetAlpha(0)
        timer.nextTick=GetTime()+.25
    end
    timer:SetScript("OnUpdate",function()
        if GetTime()>=timer.nextTick then tick() end
    end)
    point(WorldStateScoreFrameName,"LEFT",bg,"TOPLEFT",22,-60)
    point(scroll,"TOPRIGHT",bg,"TOPRIGHT",-34,-75)
    scroll:SetHeight(330)
    scrollbar(scroll)
    local cols={"WorldStateScoreFrameKB","WorldStateScoreFrameDeaths","WorldStateScoreFrameHK"}
    local fields={"KillingBlows","Deaths","HonorableKills"}
    local function column(name,x)
        local c=getglobal(name)
        point(c,"CENTER",bg,"TOPLEFT",x,-60)
        size(c,70,30)
        local text=getglobal(name.."Text")
        size(text,69,29)
        -- 列宽 69，分组标题降到 12 才放得下长列名
        T.Apply(text,"groupTitle",nil,nil,T.dense)
    end
    for i=1,3 do column(cols[i],209+71*(i-1)) end
    for j=1,MAX_NUM_STAT_COLUMNS do column("WorldStateScoreColumn"..j,351+77*j) end
    -- FrameXML recalculates cell anchors on resize and on every objective update.
    -- Keep the original 22 row pool, name/rank hover targets and scroll offset.
    local rows={}
    for i=1,MAX_WORLDSTATE_SCORE_BUTTONS do
        local key="WorldStateScoreButton"..i
        local b=getglobal(key)
        point(b,"TOPLEFT",bg,"TOPLEFT",12,-75-(i-1)*15)
        local r={button=b,cells={},stats={},icons={}}
        rows[i]=r
        for j=1,3 do r.cells[j]=getglobal(key..fields[j]) end
        r.honor=getglobal(key.."HonorGained")
        for j=1,MAX_NUM_STAT_COLUMNS do
            r.stats[j]=getglobal(key.."Column"..j.."Text")
            r.icons[j]=getglobal(key.."Column"..j.."Icon")
        end
        getglobal(key.."FactionLeft"):SetAlpha(.56)
        getglobal(key.."FactionRight"):SetAlpha(.56)
        r.gold=strip(b,"BORDER",1,.65,.1,.32)
        r.mark=label(b,"rowSub")
        r.mark:SetPoint("RIGHT",b,"LEFT",158,0)
        r.mark:SetText(zh and "我" or "Me")
        r.name=getglobal(key.."NameButtonName")
        r.name:SetWidth(119)
        DFUI.SetRoleFont(r.name,"rowMain")
        for j=1,3 do DFUI.SetRoleFont(r.cells[j],"rowMain") end
        DFUI.SetRoleFont(r.honor,"rowMain")
        for j=1,MAX_NUM_STAT_COLUMNS do T.Apply(r.stats[j],"rowMain") end
        r.gold:Hide(); r.mark:Hide()
    end
    local function refresh()
        if not f:IsShown() then return end
        local arena=f.arenaData
        local num=GetNumBattlefieldScores()
        local offset=FauxScrollFrame_GetOffset(scroll)
        local objectives=math.min(MAX_NUM_STAT_COLUMNS,GetNumBattlefieldStats())
        local width=f:GetWidth()-54-(scroll:IsShown() and 23 or 0)
        local last=351+77*objectives+72
        column("WorldStateScoreFrameHonorGained",last)
        scroll:SetWidth(f:GetWidth()-76)
        local player=UnitName("player")
        local a,h=0,0
        for index=1,num do
            local name,k,hk,d,honor,faction=GetBattlefieldScore(index)
            if faction==0 then h=h+1 elseif faction==1 then a=a+1 end
            local r=rows[index-offset]
            if r then
                local b=r.button
                b:SetWidth(width)
                if name==player then r.gold:Show(); r.mark:Show() else r.gold:Hide(); r.mark:Hide() end
                for j=1,3 do point(r.cells[j],"CENTER",b,"LEFT",197+71*(j-1),0) end
                point(r.honor,"CENTER",b,"LEFT",last-12,0)
                for j=1,objectives do
                    local text=r.stats[j]
                    point(text,"CENTER",b,"LEFT",339+77*j,0)
                    if not arena then
                        local value=GetBattlefieldStatData(index,j)
                        r.icons[j]:Hide()
                        text:SetText(value or "")
                        text:SetTextColor(T.Color("rowMain",value==0 and "disabled" or nil))
                    else text:SetTextColor(T.Color("rowMain")) end
                end
            end
        end
        -- 筛选后只返回当前阵营，不能把未显示的一方标成零人。
        if not arena then
            local all=(f.selectedTab or 1)==1
            scoreTabs[2]:SetText(FACTION_ALLIANCE..((all or a>0) and " ("..a..")" or ""))
            scoreTabs[3]:SetText(FACTION_HORDE..((all or h>0) and " ("..h..")" or ""))
        end
        tabs()
        side(blue,a,arena); side(red,h,arena)
        local map
        for i=1,MAX_BATTLEFIELD_QUEUES do
            local status,name=GetBattlefieldStatus(i)
            if status=="active" then map=name; break end
        end
        title:SetText(arena and ARENA or map or GetZoneText() or BATTLEFIELDS)
        point(counts,"RIGHT",bg,"TOPRIGHT",-13,-422)
        if not arena then counts:SetText(num.." "..(zh and "名玩家" or PLAYERS_COUNT or "players")) end
        point(runtime,"TOP",bg,"TOP",0,-28)
        local done=winner:IsShown()
        runtime:SetText((done and (zh and "已结束" or "Finished") or (zh and "进行中" or TIME_ELAPSED or "Elapsed")).."  "..clock(GetBattlefieldInstanceRunTime()))
        point(leave,"BOTTOMRIGHT",bg,"BOTTOMRIGHT",-18,8)
        if done and not arena then
            timer:Show()
            tick()
        else
            timer:Hide()
            WorldStateScoreFrameTimer:SetAlpha(1)
        end
    end
    -- Patch 9 sets the score slider's logical step to 16 but its XML divides
    -- by the skill list's 15. Correct only this list, keeping native handlers.
    hooksecurefunc("WorldStateScoreFrame_Update",function()
        syncOffset(scroll,GetNumBattlefieldScores()-MAX_WORLDSTATE_SCORE_BUTTONS,16)
    end)
    hooksecurefunc("WorldStateScoreFrame_Update",refresh,true)
end

DFUI:NewMod("Battlegrounds",5,function()
    if not GetBattlefieldStatus or not MAX_BATTLEFIELD_QUEUES then return end
    quickMenu()
    queueTip()
    invitations()
    officer()
    scoreBoard()
end)
