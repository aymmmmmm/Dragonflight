-- 在原生行上分栏。保留按钮的完整文本、鼠标脚本、Shift 链接及队伍提示。
setfenv(1,DFUI:GetEnv())
local T,S=DFUI.Typography,DFUI.MapStyle
local N=DFUI.Tweaks
local rows,pitch,width=19,19,302

local function setupRow(b,i)
    local key=b:GetName()
    b:SetHeight(pitch)
    b:SetWidth(width)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT",QuestLogListScrollFrame,"TOPLEFT",0,-(i-1)*pitch)
    local function label(role)
        local f=T.Apply(b:CreateFontString(nil,"OVERLAY"),role)
        f:SetJustifyH("LEFT")
        return f
    end
    local r={button=b,name=label("rowMain"),reward=label("rowSub"),status=label("rowSub"),
        check=_G[key.."Check"],party=_G[key.."GroupMates"],plus=_G[key.."Highlight"]}
    -- 1.12 选中、悬停及 QuestLog_Update 都会重写文字颜色和透明度。
    -- 隐藏原生文字区域，保留按钮文本供任务链接和原生回调读取。
    r.nativeName,r.nativeTag=_G[key.."NormalText"],_G[key.."Tag"]
    r.party:ClearAllPoints()
    r.party:SetPoint("LEFT",b,"LEFT",0,0)
    r.check:ClearAllPoints()
    r.check:SetPoint("LEFT",b,"LEFT",16,0)
    r.complete=b:CreateTexture(nil,"OVERLAY")
    r.complete:SetTexture(DFUI:GetInfoOrCons("tex").."panels\\df\\professions\\recipe\\checkbox-check.tga")
    r.complete:SetWidth(16) r.complete:SetHeight(16)
    r.complete:SetPoint("RIGHT",r.status,"LEFT",-1,0)
    r.complete:SetVertexColor(.4,1,.28)
    r.rule=b:CreateTexture(nil,"ARTWORK")
    r.rule:SetHeight(1)
    r.rule:SetTexture(.75,.55,.23,.48)
    r.selected=S.Image(b,"selected","BACKGROUND")
    r.selected:SetPoint("TOPLEFT",b,"TOPLEFT",15,0)
    r.selected:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",0,0)
    r.hover=S.Image(b,"shine","HIGHLIGHT")
    r.hover:SetAllPoints(b)
    r.hover:SetAlpha(.24)
    HookScript(b,"OnEnter",function()
        if r.full and not GameTooltip:IsOwned(b) then
            DFUI.tools.ShowPanelTip(b,"ANCHOR_RIGHT",r.full)
        end
    end)
    HookScript(b,"OnLeave",DFUI.tools.LeavePanelTip)
    -- 1.12 的 Shift 取消追踪会把日志索引当成计时数组下标。
    -- 仅接管普通任务的取消操作，保留聊天链接、特殊任务与原生添加提示。
    local click=b:GetScript("OnClick")
    if click then
        b:SetScript("OnClick",function(...)
            -- The log can change before QUEST_LOG_UPDATE redraws the visible row.
            local index=b:GetID()+FauxScrollFrame_GetOffset(QuestLogListScrollFrame)
            local title,level,_,header=N.JournalTitle(index)
            if not r.index or r.index~=index or title~=r.title or tonumber(level)~=r.level
                or header~=b.isHeader or N.JournalID(index,title)~=r.id then return end
            if IsShiftKeyDown() and not b.isHeader and r.index and IsQuestWatched(r.index)
                and not (ChatFrameEditBox and ChatFrameEditBox:IsVisible())
                and not N:SkipMapObjectives(r.id,r.title) then
                local q={index=r.index,name=r.title,id=r.id,level=r.level}
                if N:ToggleJournalWatch(q) and GetQuestLogSelection()~=q.index then
                    QuestLog_SetSelection(q.index)
                    QuestLog_Update()
                    if WorldMapFrame and WorldMapFrame:IsShown() and N.journalSidebar then
                        N.journalSidebar:FollowSelection(q)
                    end
                end
                return
            end
            return click(unpack(arg))
        end)
    end
    DFUI.GuardPanelPress(b,function()
        return r.index,r.title,r.level,b.isHeader,r.id
    end)
    return r
end

local function draw(r,index,offset,selected,lookup)
    local b=r.button
    local title,level,tag,header,folded,done=N.JournalTitle(index)
    if not title then b:Hide() return end
    -- 1.12、pfQuest 和聊天链接均以 GetID()+FauxScrollFrame_GetOffset 取实际索引。
    b:SetID(index-offset)
    r.index,r.title,r.level,r.id=index,title,tonumber(level),N.JournalID(index,title,lookup)
    b.isHeader=header
    b:UnlockHighlight()
    b:SetNormalTexture(header and (folded and "Interface\\Buttons\\UI-PlusButton-Up" or "Interface\\Buttons\\UI-MinusButton-Up") or "")
    r.plus:SetTexture(header and "Interface\\Buttons\\UI-PlusButton-Hilight" or "")
    r.selected:Hide()
    r.check:Hide()
    r.complete:Hide()
    r.rule:Hide()
    r.party:SetText("")
    r.status:SetText("")
    r.reward:SetText("")
    local x,right=header and 21 or 32,width-4
    local text=title
    if header then
        b.r,b.g,b.b=1,.81,.43
        T.Apply(r.name,"groupTitle")
    else
        if DFUI.MapQuestCompat.LogLevels() then
            text="["..(level or "??")..(tag and "+" or "").."] "..title
        end
        local c=GetDifficultyColor(level or 0,true)
        b.r,b.g,b.b=c.r,c.g,c.b
        T.Apply(r.name,"rowMain")
        r.name:SetTextColor(c.r,c.g,c.b)
        if selected==index then
            r.selected:Show()
            r.name:SetTextColor(1, 1, 1)
        end
        if IsQuestWatched(index) then r.check:Show() end
        local n=0
        for j=1,GetNumPartyMembers() do
            if IsUnitOnQuest(index,"party"..j) then n=n+1 end
        end
        if n>0 then r.party:SetText("["..n.."]") end
        if N.JournalComplete(done) then
            tag=COMPLETE
            r.status:SetTextColor(.4, 1, .4)
            r.complete:Show()
        elseif done==-1 then
            tag=FAILED
            r.status:SetTextColor(1, .4, .4)
        else r.status:SetTextColor(T.Color("rowSub")) end
        local reward=DFUI.QuestRewardText and DFUI.QuestRewardText(index,title,level,lookup)
        local tagWidth=0
        if tag and tag~="" then
            r.status:SetText(DFUI.TruncateToWidth(tag,86,r.status))
            r.status:SetPoint("RIGHT",b,"RIGHT",-4,0)
            tagWidth=r.status:GetStringWidth()+9+(r.complete:IsShown() and 16 or 0)
            right=right-tagWidth
        end
        if reward then
            r.reward:SetText(reward)
            local edge=width-4-math.max(60,tagWidth)
            r.reward:SetPoint("RIGHT",b,"LEFT",edge,0)
            right=edge-r.reward:GetStringWidth()-8
        end
    end
    local short=DFUI.TruncateToWidth(text,right-x,r.name)
    r.full=short~=text and text or nil
    r.name:SetPoint("LEFT",b,"LEFT",x,0)
    r.name:SetText(short)
    if header and x+r.name:GetStringWidth()+12<right then
        r.rule:SetPoint("LEFT",r.name,"RIGHT",8,0)
        r.rule:SetPoint("RIGHT",b,"RIGHT",-4,0)
        r.rule:Show()
    end
    b:SetText(text)
    b:Show()
    r.nativeName:Hide()
    r.nativeTag:Hide()
end

-- 仅建立可见行到日志的映射，搜索不会展开折叠分组或更改当前任务。
local function filter(needle,total)
    if needle=="" then return end
    local out,zone,header={},false,nil
    for i=1,total do
        local name,_,_,group=N.JournalTitle(i)
        local hit=name and string.find(string.lower(name),needle,1,true)
        if group then
            zone,header=hit,i
            if hit then table.insert(out,i) header=nil end
        elseif name and (zone or hit) then
            if header then table.insert(out,header) header=nil end
            table.insert(out,i)
        end
    end
    return out
end

function DFUI.BuildQuestList(frame,strings)
    -- 1.12 全部折叠时会返回最后一个标题。自动选中标题会再次展开该组。
    -- 只校正自动选择，保留手动点击标题时的原生展开/折叠行为。
    local first=_G.QuestLog_GetFirstSelectableQuest
    if type(first)=="function" then
        _G.QuestLog_GetFirstSelectableQuest=function()
            local index=first()
            if index and index>0 then
                local _,_,_,header=GetQuestLogTitle(index)
                if header then return 0 end
            end
            return index
        end
    end
    local list,slider=QuestLogListScrollFrame,QuestLogListScrollFrameScrollBar
    local pool={}
    for i=1,QUESTS_DISPLAYED do
        local b=_G["QuestLogTitle"..i]
        if i<=rows then pool[i]=setupRow(b,i) else b:Hide() end
    end
    -- 原生 FauxScrollFrame 与滚轮共用这两个常量，避免隐藏行仍占一页。
    _G.QUESTS_DISPLAYED,_G.QUESTLOG_QUEST_HEIGHT=rows,pitch
    list:SetHeight(rows*pitch)
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT",frame,"TOPLEFT",19,-66)
    QuestLogHighlightFrame:SetAlpha(0)
    QuestLogTrack:Hide()
    QuestLogExpandButtonFrame:ClearAllPoints()
    QuestLogExpandButtonFrame:SetPoint("TOPLEFT",frame,"TOPLEFT",71,-41)
    QuestLogCountRight:ClearAllPoints()
    QuestLogCountRight:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-105,-41)
    local search=CreateFrame("EditBox",nil,frame)
    search:SetAutoFocus(false)
    search:SetMaxLetters(64)
    search:SetWidth(180) search:SetHeight(21)
    search:SetPoint("TOPLEFT",frame,"TOPLEFT",140,-41)
    local hint,clear=DFUI.StylePanelSearch(search,T.body)
    hint:SetText(strings.search)
    local empty=T.Apply(frame:CreateFontString(nil,"OVERLAY"),"note")
    empty:SetPoint("TOP",list,"TOP",0,-28)
    empty:SetText(strings.empty)
    empty:Hide()
    local state={search=search,total=0}
    function state:Refresh(lookup)
        -- 修正滚动条数值可能同步进入 QuestLog_Update。外层在归位后统一绘制。
        if self.refreshing then return end
        local count=GetNumQuestLogEntries()
        local filtered=filter(string.lower(search:GetText() or ""),count)
        local total=filtered and table.getn(filtered) or count
        local offset=FauxScrollFrame_GetOffset(list)
        local limit=math.max(0,total-rows)
        if offset>limit then
            self.refreshing=true
            local ok,err=pcall(slider.SetValue,slider,limit*pitch)
            self.refreshing=nil
            -- 原生滚动条或其同步回调报错时，下次更新仍可按最新任务重绘。
            if not ok then error(err,0) end
            offset=FauxScrollFrame_GetOffset(list)
        end
        self.total=total
        if filtered and self.total==0 and count>0 then empty:Show() else empty:Hide() end
        local selected=GetQuestLogSelection()
        self.lookup=lookup or N:JournalIDs()
        self.filtered=filtered
        for i,r in ipairs(pool) do
            local slot=i+offset
            if slot<=self.total then draw(r,filtered and filtered[slot] or slot,offset,selected,self.lookup)
            else r.index=nil r.button:SetID(i) r.button:Hide() end
        end
        self.revision=(self.revision or 0)+1
    end
    function state:RefreshIDs()
        local old=self.lookup
        if not old or self.refreshing then return end
        local lookup=N:ChangedJournalIDs(old)
        if not lookup then return end
        self:Refresh(lookup)
        return true
    end
    function state:RefreshWatch(index)
        for _,r in ipairs(pool) do
            if r.index==index then
                if IsQuestWatched(index) then r.check:Show() else r.check:Hide() end
                break
            end
        end
        if self.index==index then self:Actions() end
    end
    function state:Scroll(value)
        local target=math.max(0,math.min(value,self.total-rows))
        if target~=FauxScrollFrame_GetOffset(list) then slider:SetValue(target*pitch) end
    end
    function state:Reveal(index)
        local slot=index
        if self.filtered then
            slot=nil
            for i,key in ipairs(self.filtered) do if key==index then slot=i break end end
        end
        local offset=FauxScrollFrame_GetOffset(list)
        if slot and (slot<=offset or slot>offset+rows) then self:Scroll(slot-1) end
    end
    search:SetScript("OnTextChanged",function()
        if (search:GetText() or "")=="" then hint:Show() clear:Hide()
        else hint:Hide() clear:Show() end
        local before=state.revision
        state:Scroll(0)
        if before==state.revision then state:Refresh() end
    end)
    local function reset() search:SetText("") search:ClearFocus() end
    clear:SetScript("OnClick",reset)
    search:SetScript("OnEscapePressed",reset)
    search:SetScript("OnEnterPressed",function() search:ClearFocus() end)
    HookScript(frame,"OnHide",function() search:ClearFocus() end)
    return state
end
