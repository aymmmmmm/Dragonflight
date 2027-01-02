local N=DFUI.Tweaks
local C={ready=false}
N.Chat=C

-- Only transform plain spans. Existing links are atomic even when their
-- display text contains another URL. Leave already-coloured spans intact.
function C:Spans(text,fn,onLink)
    local chunks={}
    local pos=1
    while true do
        local a,b=string.find(text,"|H[^|]-|h.-|h",pos)
        local x,y=string.find(text,"|c%x%x%x%x%x%x%x%x.-|r",pos)
        if x and (not a or x<a) then a,b=x,y end
        if not a then table.insert(chunks,(fn(string.sub(text,pos)))) break end
        if a>pos then table.insert(chunks,(fn(string.sub(text,pos,a-1)))) end
        local chunk=string.sub(text,a,b)
        table.insert(chunks,onLink and onLink(chunk) or chunk)
        pos=b+1
    end
    return table.concat(chunks)
end
local function clink(raw)
    local _,_,kind,hex,fields,title=string.find(raw,"^{CLINK:(%a+):(%x+):([%d:%-]+):([^|{}]+)}$")
    if not kind then
        _,_,hex,fields,title=string.find(raw,"^{CLINK:(%x+):([%d:%-]+):([^|{}]+)}$")
        kind="item"
    end
    if not hex or string.len(hex)~=8 then return raw end
    local count=0
    for s in string.gfind(fields..":","([^:]*):") do
        if not string.find(s,"^%-?%d+$") then return raw end
        count=count+1
    end
    if not ((kind=="item" and (count==4 or count==8)) or (kind=="quest" and count==2)
        or ((kind=="spell" or kind=="enchant") and count==1)) then return raw end
    return "|c"..hex.."|H"..kind..":"..fields.."|h["..title.."]|h|r"
end

function C:Transform(text,filters,when,skipURLs)
    if N:On(20) and string.find(text,"{CLINK:",1,true) then
        text=self:Spans(text,function(s) return (string.gsub(s,"({CLINK:[^}]+})",clink)) end)
    end
    local levels=DFUI.tempDB.Chat.showLevels and not (SCCN_SHOWLEVEL==1 and SCCN_colornicks==1)
    if not Prat and (levels or N:On(18)) and string.find(text,"|Hplayer:",1,true) then
        text=self:Spans(text,function(s) return s end,function(link)
            local _,_,name=string.find(link,"^|Hplayer:([^:|]+)")
            if not name then return link end
            local units=DFUI_Libs.libunitscan
            local c=N:On(18) and units:Color(name)
            if c then link=string.format("|cff%02x%02x%02x",255*c.r,255*c.g,255*c.b)..link.."|r" end
            local fact=levels and units:Unique(name) and units.facts[name]
            if fact and fact.player and fact.level>0 and GetTime()-fact.time<600 then
                return "|cffaaaaaa["..fact.level.."]|r"..link
            end
            return link
        end)
    end
    if filters.urls and not skipURLs then text=self:Spans(text,filters.urls) end
    if filters.timestamp then text=filters.timestamp(text,when) end
    return text
end
function C:Stamp(text,when)
    local db=DFUI.tempDB.Chat
    local c=db.chatTimestampColor
    local fmt=db.timestampFormat=="十二小时" and "%I:%M:%S %p" or db.timestampFormat=="时分秒" and "%H:%M:%S" or "%H:%M"
    local brackets=db.timestampBrackets=="无" and "" or db.timestampBrackets
    local stamp=when and date(fmt,when) or date(fmt)
    return string.format("|cff%02x%02x%02x%s%s%s|r ",255*c[1],255*c[2],255*c[3],
        string.sub(brackets,1,1),stamp,string.sub(brackets,2,2))..text
end

-- Links and name colours stop at five combat groups. History allows
-- exactly five. Timestamps apply to all chat windows, including combat.
local function combatGroups(frame)
    if frame==CombatLog then return 6 end
    local groups=frame.messageTypeList
    if type(groups)~="table" then return frame==ChatFrame2 and 6 or 0 end
    local count=0
    for _,msg in pairs(groups) do
        if type(msg)=="string" and (string.find(msg,"SPELL",1,true) or string.find(msg,"COMBAT",1,true)) then
            count=count+1
            if count>5 then break end
        end
    end
    return count
end

local function history(i)
    if type(DFUI_ChatHistory)~="table" then DFUI_ChatHistory={} end
    local rows=DFUI_ChatHistory[i]
    if type(rows)~="table" then
        rows={}
        DFUI_ChatHistory[i]=rows
    end
    -- Lua 5.0 accepts a saved 'n' as the array size. Never shift unbounded
    -- numbers of slots based on that field when a new chat line arrives.
    if rows.n~=nil then rows.n=nil end
    local n=table.getn(rows)
    if n>30 then
        local recent={}
        for j=n-29,n do if rows[j] then table.insert(recent,rows[j]) end end
        rows=recent
        DFUI_ChatHistory[i]=recent
    end
    return rows
end
function C:Display(original,i,frame,filters,text,r,g,b,id,hold,when)
    if type(text)=="string" and self.ready then
        local groups=combatGroups(frame)
        if not when and N:On(47) and groups<=5 then
            local rows=history(i)
            table.insert(rows,{text=text,r=r,g=g,b=b,when=time()})
            if table.getn(rows)>30 then table.remove(rows,1) end
        end
        if groups>=5 then
            if filters.timestamp then text=filters.timestamp(text,when) end
            DFUI.ChatDock:Remember(i,text)
            return original(frame,text,r,g,b,id,hold)
        end
        -- ChatMOD scans inside existing links. Defer URLs only when its live
        -- chat handler is the next receiver. The reverse order is covered by Spans.
        local chatModURLs = filters.urls and original == _G.S_AddMessage
            and _G.SCCN_hyperlinker == 1 and type(event) == "string"
            and string.find(event, "CHAT_MSG", 1, true)
        text=self:Transform(text,filters,when,chatModURLs)
        DFUI.ChatDock:Remember(i,text)
    end
    return original(frame,text,r,g,b,id,hold)
end
function C:Click(link,text)
    if not N:On(20) or not link then return end
    local _,_,name=string.find(link,"^player:([^:|]+)")
    if name and IsShiftKeyDown() and ChatFrameEditBox:IsVisible() then
        local _,_,player=string.find(name,"([^%s%[%]]+)%s*$")
        if not player then return end
        -- 命令参数需要纯名字，普通聊天保留可点击的玩家链接。
        local input=ChatFrameEditBox:GetText()
        if type(input)=="string" and string.find(input,"^%s*/") then
            ChatFrameEditBox:Insert(player)
        else
            ChatFrameEditBox:Insert("|cffffffff|Hplayer:"..player.."|h["..player.."]|h|r")
        end
        return true
    end
    local _,_,id=string.find(link,"^quest:(%d+):")
    if id and not (pfQuest or Questie or ShaguQuest) then
        local _,_,title=string.find(text or "","%[(.-)%]")
        if not title then return end
        ItemRefTooltip:SetOwner(UIParent,"ANCHOR_PRESERVE")
        ItemRefTooltip:ClearLines()
        ItemRefTooltip:AddLine(title,1,.83,0)
        ItemRefTooltip:AddDoubleLine(DFUI.L("任务 ID"),id)
        ItemRefTooltip:Show()
        return true
    end
end
local function wheel()
    if arg1>0 then
        if IsShiftKeyDown() then this:ScrollToTop() else this:ScrollUp() end
    elseif arg1<0 then
        if IsShiftKeyDown() then this:ScrollToBottom() else this:ScrollDown() end
    end
end
-- Both FrameXML and ChatMOD stretch the input between the two chat edges.
-- Capture only on first use, before centering changes the input's width.
local function inputLayout(edit)
    local chat=ChatFrame1
    local x,y=DFUI:RelativeOffset(edit,chat,"TOPLEFT","BOTTOMLEFT")
    local layout={width=edit:GetWidth()}
    if not x then return layout end
    local above=y>edit:GetHeight()
    local edge=above and "BOTTOM" or "TOP"
    local ref=above and "TOP" or "BOTTOM"
    local l,b=DFUI:RelativeOffset(edit,chat,edge.."LEFT",ref.."LEFT")
    local r=DFUI:RelativeOffset(edit,chat,edge.."RIGHT",ref.."RIGHT")
    if l and r then
        layout.left={edge.."LEFT",chat,ref.."LEFT",l,b}
        if edit:GetNumPoints()>1 then layout.right={edge.."RIGHT",chat,ref.."RIGHT",r,b} end
    end
    return layout
end
local function center()
    local top=12
    for _,f in pairs({MainMenuBar,MultiBarBottomLeft,MultiBarBottomRight,PetActionBarFrame,ShapeshiftBarFrame,BonusActionBarFrame,ActionButton1}) do
        if f:IsVisible() and f:GetTop() then
            local y=f:GetTop()*f:GetEffectiveScale()/UIParent:GetEffectiveScale()
            if y<UIParent:GetHeight()*.6 then top=math.max(top,y+8) end
        end
    end
    ChatFrameEditBox:ClearAllPoints()
    ChatFrameEditBox:SetWidth(340)
    ChatFrameEditBox:SetPoint("BOTTOM",UIParent,"BOTTOM",0,top)
end
-- Turtle 的 SpellChatLinks 会在 SetItemRef 之前截走 spell: 链接。
-- 只改点击时的任务标识，保留原文供 Shift 转发和 pfQuest 再次点击关闭。
local function installQuestLinks()
    local original=ChatFrame_OnHyperlinkShow
    if type(original)~="function" then return end
    _G.ChatFrame_OnHyperlinkShow=function(link,text,button,...)
        if type(link)=="string" then
            local _,_,id=string.find(link,"^spell:([1-9]%d*):fquest:[^:|]+:%d+:?$")
            -- pfQuest 独立处理任务，不依赖 DFUI 的聊天超链接开关。
            if id and (pfQuest or N:On(20)) and not (IsShiftKeyDown() and ChatFrameEditBox:IsVisible()) then
                local quests=pfDB and pfDB.quests
                local row=quests and quests.data and quests.data[tonumber(id)]
                local level=type(row)=="table" and tonumber(row.lvl) or 0
                link="quest:"..id..":"..level
            end
        end
        return original(link,text,button,unpack(arg))
    end
end
local persistent={SAY=true,YELL=true,WHISPER=true,GUILD=true,OFFICER=true,PARTY=true,RAID=true,RAID_WARNING=true,CHANNEL=true}

-- ChatEdit_SendText resolves /r, /w and numbered channels before returning.
-- Pin the resolved destination before OnEnterPressed closes the input, even
-- if a later addon has cleared ChatTypeInfo's sticky flag. Never resend text.
local function channelMemory(edit)
    local enabled,kind,recipient,channel,name,instance
    local original={}
    local function clear()
        kind,recipient,channel,name,instance=nil,nil,nil,nil,nil
    end
    N:After(_G,"ChatEdit_SendText",function(box,history)
        if not enabled or box~=edit or history~=1 or not string.find(box:GetText(),"%S") then return end
        local mode=box.chatType
        if not persistent[mode] then return end
        clear()
        if mode=="WHISPER" then
            recipient=box.tellTarget
        elseif mode=="CHANNEL" then
            channel,name,instance=GetChannelName(box.channelTarget)
        end
        kind=mode
        box.stickyType=mode
    end)
    -- Escape cancels a draft, including an unsent change of recipient.
    N:After(_G,"ChatEdit_OnEscapePressed",function(box)
        if not enabled or box~=edit or box.chatType~=kind then return end
        if recipient then box.tellTarget=recipient end
        if channel then box.channelTarget=channel end
    end)
    -- Check membership only when opening the input. Never redirect a draft
    -- to public chat if the player leaves a group while typing.
    N:Before(_G,"ChatEdit_OnShow",function()
        if not enabled or this~=edit or edit.chatType~=edit.stickyType then return end
        local mode=edit.chatType
        local lost
        if mode=="PARTY" then lost=GetNumPartyMembers()==0
        elseif mode=="RAID" or mode=="RAID_WARNING" then lost=GetNumRaidMembers()==0
        elseif mode=="GUILD" or mode=="OFFICER" then lost=not IsInGuild()
        elseif mode=="CHANNEL" then
            local id,current,zone=GetChannelName(edit.channelTarget)
            -- A vacated number can now belong to a different channel.
            if kind==mode and edit.channelTarget==channel and name and current~=name then
                id,current,zone=GetChannelName(name)
            end
            lost=not id or id<=0 or not current
            if kind==mode and edit.channelTarget==channel then
                lost=lost or current~=name or zone~=instance
                if not lost then channel=id end
            end
            if not lost then edit.channelTarget=id end
        end
        if lost then
            clear()
            edit.chatType,edit.stickyType="SAY","SAY"
        end
    end)
    return function()
        local on=N:Own(27) and DFUI.tempDB.Chat.enabled~=false and DFUI.tempDB.Chat.rememberChannel
        if not on and not enabled then return end
        for key in pairs(persistent) do
            local info=ChatTypeInfo[key]
            if info then
                if not enabled then original[key]=info.sticky end
                if on then info.sticky=1 else info.sticky=original[key] end
            end
        end
        enabled=on
        if not enabled then clear() end
    end
end
function C:Setup(originals,filters)
    if not self.ready then installQuestLinks() end
    local edit=ChatFrameEditBox
    local old={fonts={},buttons={}}
    old.alt=true
    if edit.GetAltArrowKeyMode then old.alt=edit:GetAltArrowKeyMode() end
    local function shortcuts()
        if not N:Own(27) then return end
        local enabled=N:On(27)
        if not enabled and not old.changed then return end
        for f in pairs(originals) do
            if enabled and not old.buttons[f] then
                local prev={script=f:GetScript("OnMouseWheel")}
                if f.IsMouseWheelEnabled then prev.enabled=f:IsMouseWheelEnabled() end
                old.buttons[f]=prev
                f:EnableMouseWheel(true)
                f:SetScript("OnMouseWheel",wheel)
            elseif not enabled and old.buttons[f] then
                if f:GetScript("OnMouseWheel")==wheel then
                    f:SetScript("OnMouseWheel",old.buttons[f].script)
                    f:EnableMouseWheel(old.buttons[f].enabled or false)
                end
                old.buttons[f]=nil
            end
        end
        if enabled then edit:SetAltArrowKeyMode(false) else edit:SetAltArrowKeyMode(old.alt) end
        old.changed=enabled
    end
    local function applyFonts()
        local large,outline=DFUI.tempDB.Chat.largeChat,N:On(48)
        for f in pairs(originals) do
            local path,size,flags=f:GetFont()
            local base=old.fonts[f]
            if path and size and (base or outline or large) then
                -- 区分玩家改字号和客户端回读尾差，避免把放大后的字号当成原值。
                if not base or path~=base.appliedPath or math.abs(size-base.appliedSize)>.001 then
                    base={path=path,size=size,flags=flags}
                end
                f:SetFont(base.path,base.size+(large and 2 or 0),outline and "OUTLINE" or base.flags)
                if outline or large then
                    base.appliedPath,base.appliedSize=f:GetFont()
                    old.fonts[f]=base
                else
                    old.fonts[f]=nil
                end
            end
        end
    end
    local function input()
        if N:On(46) then
            old.center=old.center or inputLayout(edit)
            center()
        elseif old.center then
            local layout=old.center
            edit:ClearAllPoints()
            edit:SetWidth(layout.width)
            if layout.left then
                edit:SetPoint(unpack(layout.left))
                if layout.right then edit:SetPoint(unpack(layout.right)) end
            else
                edit:SetPoint("TOPLEFT",ChatFrame1,"BOTTOMLEFT",-5,-2)
                edit:SetPoint("TOPRIGHT",ChatFrame1,"BOTTOMRIGHT",5,-2)
            end
            old.center=nil
        end
    end
    DFUI.env.HookScript(edit,"OnShow",input)
    DFUI:NewCallbacks("Chat",{centerInput=input,shortcuts=shortcuts,rememberChannel=channelMemory(edit),
        outline=applyFonts,largeChat=applyFonts,history=function()
        if not N:On(47) or type(DFUI_ChatHistory)~="table" then DFUI_ChatHistory={} end
    end})
    self.ready=true
    if N:On(47) then
        for i,rows in pairs(DFUI_ChatHistory) do
            local f=type(i)=="number" and _G["ChatFrame"..i]
            if f and originals[f] and type(rows)=="table" and combatGroups(f)<=5 then
                rows=history(i)
                for j=1,table.getn(rows) do
                    local row=rows[j]
                    if type(row)=="table" and type(row.text)=="string" and type(row.when)=="number" then
                        self:Display(originals[f],i,f,filters,row.text,row.r,row.g,row.b,nil,nil,row.when)
                    end
                end
            end
        end
    end
end
N:Login(function() if DFUI.tempDB.Chat.enabled and not N:On(47) then DFUI_ChatHistory={} end end)
