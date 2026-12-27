setfenv(1, DFUI:GetEnv())
local P=DFUI.MapQuestCompat

local TEX = DFUI:GetInfoOrCons("tex")
local N,S,T=DFUI.Tweaks,DFUI.MapStyle,DFUI.Typography
local labels={
    zhCN={"搜索任务","没有匹配的任务","在地图上查看","追踪任务","取消追踪","更多","隐藏此任务标记","任务目标","任务描述","任务奖励","译"},
    zhTW={"搜尋任務","沒有符合的任務","在地圖上查看","追蹤任務","取消追蹤","更多","隱藏此任務標記","任務目標","任務描述","任務獎勵","譯"},
    enUS={"Search quests","No matches","Show on map","Track quest","Untrack","More","Hide quest markers","Objectives","Description","Rewards","Aa"},
    deDE={"Quests suchen","Keine Treffer","Auf Karte zeigen","Verfolgen","Entfernen","Mehr","Questmarker ausblenden","Ziele","Beschreibung","Belohnungen","Aa"},
    frFR={"Rechercher","Aucun résultat","Sur la carte","Suivre","Ne plus suivre","Plus","Masquer les repères","Objectifs","Description","Récompenses","Aa"},
    esES={"Buscar misiones","Sin resultados","Ver en el mapa","Seguir","Dejar de seguir","Más","Ocultar marcadores","Objetivos","Descripción","Recompensas","Aa"},
    ruRU={"Поиск заданий","Нет совпадений","На карте","Следить","Не следить","Ещё","Скрыть метки задания","Цели","Описание","Награды","Aa"},
    koKR={"퀘스트 검색","검색 결과 없음","지도에 표시","추적","추적 해제","더 보기","퀘스트 표시 숨기기","퀘스트 목표","내용","보상","번역"},
}
local L=labels[GetLocale()] or labels.enUS
local function place(f,at,parent,edge,x,y)
    f:ClearAllPoints()
    f:SetPoint(at,parent,edge,x,y)
end

local function footer(frame,state)
    for i,b in ipairs({QuestLogFrameAbandonButton,QuestFramePushQuestButton,QuestFrameExitButton}) do
        b:SetWidth(({106,106,82})[i]) b:SetHeight(23)
        place(b,"BOTTOMLEFT",frame,"BOTTOMLEFT",({24,135,246})[i],56)
    end
    local function active()
        local q=N:JournalSelection()
        if q and q.index==state.index and q.name==state.name and q.id==state.id and q.level==state.level then return q end
    end
    -- 地图可能刚换过选中项。保留原来的确认框和插件回调，只阻止过期操作。
    local function guard(button,share)
        local click=button:GetScript("OnClick")
        if not click then return end
        button:SetScript("OnClick",function(...)
            local q=active()
            if not q then return end
            if share and (N:SkipMapObjectives(q.id,q.name) or GetNumPartyMembers()==0 or not GetQuestLogPushable()) then return end
            return click(unpack(arg))
        end)
    end
    guard(QuestLogFrameAbandonButton)
    guard(QuestFramePushQuestButton,true)
    local locate=DFUI.CreateActionButton(frame,144,L[3],function()
        local q=active()
        if not q or not N:LocateJournalQuest(q) then return end
        -- 地图在日志打开时处于 LOW 层。仅在已打开地图时让出阅读区。
        if WorldMapFrame and WorldMapFrame:IsShown() and frame:IsShown() then HideUIPanel(frame) end
    end,23)
    locate:SetPoint("BOTTOMLEFT",frame,"BOTTOMLEFT",341,56)
    local icon=locate:CreateTexture(nil,"ARTWORK")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
    icon:SetWidth(16) icon:SetHeight(16)
    icon:SetPoint("LEFT",locate,"LEFT",8,0)
    locate.label:SetPoint("CENTER",locate,"CENTER",9,0)
    local watch=S.Button(frame,94,L[4],function() N:ToggleJournalWatch(active()) end)
    watch:SetPoint("LEFT",locate,"RIGHT",6,0)
    local more,cover,menu=S.Filter(frame,72,L[6],186)
    more:SetPoint("LEFT",watch,"RIGHT",6,0)
    place(menu,"BOTTOMRIGHT",more,"TOPRIGHT",0,3)
    menu:SetHeight(39)
    local hide=S.Button(menu,170,L[7],function()
        local q=active()
        cover:Hide()
        if q then P.Click("buttonHide") end
    end,"menu")
    hide:SetPoint("TOPLEFT",menu,"TOPLEFT",8,-8)
    function cover:BeforeOpen()
        hide:SetEnabledDF(active() and P.Enabled("buttonHide"))
    end
    HookScript(frame,"OnHide",function() cover:Hide() end)
    state.locate,state.watch,state.more,state.hide=locate,watch,more,hide
    local function selectedKey() return state.index,state.id,state.name,state.level end
    for _,button in ipairs({locate,watch,more,hide,QuestLogFrameAbandonButton,QuestFramePushQuestButton}) do
        DFUI.GuardPanelPress(button,selectedKey)
    end
    function state:Actions()
        local q=N:JournalSelection(self.lookup,"actions")
        if not q or self.index~=q.index or self.name~=q.name or self.id~=q.id or self.level~=q.level then cover:Hide() end
        self.index,self.name,self.id,self.level=q and q.index,q and q.name,q and q.id,q and q.level
        local show=q and P.Enabled("buttonShow") and not q.protected or false
        locate:SetEnabledDF(show)
        icon:SetAlpha(show and 1 or .4)
        if self.canLocate~=show then
            self.canLocate=show
            locate.label:SetFont(T.face,T.Fit(L[3],108,T.face,T.section,"OUTLINE",10),"OUTLINE")
        end
        local text=q and IsQuestWatched(q.index) and L[5] or L[4]
        if self.watchText~=text then
            self.watchText=text
            watch:SetLabel(text)
            watch.label:SetFont(T.face,T.Fit(text,86,T.face,T.body,"OUTLINE",10),"OUTLINE")
        end
        watch:SetEnabledDF(q and q.watchable)
        if q and P.Enabled("buttonHide") then more:Show() else more:Hide() cover:Hide() end
        if not q then
            QuestLogFrameAbandonButton:Disable()
            QuestFramePushQuestButton:Disable()
        elseif q.protected then
            -- pfQuest 对特殊任务跳过原生 Update，不能沿用空列表的禁用状态。
            QuestLogFrameAbandonButton:Enable()
            QuestFramePushQuestButton:Disable()
        end
    end
end

-- 沿用原生按钮、编号和同组的两列锚点。每组从上一行左格下方开始，
-- 避免偶数个可选奖励把后续法术和固定奖励推到右列。
local function layoutRewards()
    local anchor=QuestLogRewardTitleText
    if not anchor:IsShown() then return end
    anchor:SetTextColor(T.Color("inkSection"))
    local index=1
    local function section(text,kind,info)
        if not text or not text:IsShown() then return end
        place(text,"TOPLEFT",anchor,"BOTTOMLEFT",0,-7)
        text:SetTextColor(T.Color("inkBody"))
        text:SetWidth(283)
        anchor=text
        local money=QuestLogMoneyFrame
        if kind=="reward" and money:IsShown() then
            -- MoneyFrame_Update 已按实际币种计算宽度。长译文容不下时另起一行。
            local x=DFUI.MeasureWidth(text:GetText(),text)+6
            if x+money:GetWidth()<=283 then
                place(money,"LEFT",text,"LEFT",x,0)
            else
                place(money,"TOPLEFT",text,"BOTTOMLEFT",0,-2)
                anchor=money
            end
        end
        local first=index
        while index<=(MAX_NUM_ITEMS or 10) do
            local item=_G["QuestLogItem"..index]
            if not item or not item:IsShown() or (item.type or item.rewardType)~=kind then break end
            if index==first then place(item,"TOPLEFT",anchor,"BOTTOMLEFT",0,-9) end
            if math.mod(index-first,2)==0 then anchor=item end
            local quality=1
            if info then
                local _,_,_,q=info(item:GetID())
                if type(q)=="number" and q>=0 then quality=q end
            end
            if item.dfQuestRim then DFUI.ItemArt.Border(item.dfQuestRim,quality) end
            local name=_G[item:GetName().."Name"]
            if name then name:SetTextColor(DFUI.ItemInfo:Color(quality)) end
            index=index+1
        end
    end
    section(QuestLogItemChooseText,"choice",GetQuestLogChoiceInfo)
    section(QuestLogSpellLearnText,"spell")
    section(QuestLogItemReceiveText,"reward",GetQuestLogRewardInfo)
    place(QuestLogSpacerFrame,"TOP",anchor,"BOTTOM",0,0)
end

local function details(state)
    local sf,page=QuestLogDetailScrollFrame,QuestLogDetailScrollChildFrame
    sf:SetHeight(355) page:SetHeight(355)
    place(sf,"TOPLEFT",QuestLogFrame,"TOPLEFT",348,-69)
    local title,summary,body=QuestLogQuestTitle,QuestLogObjectivesText,QuestLogQuestDescription
    local desc,rewards=QuestLogDescriptionTitle,QuestLogRewardTitleText
    local goals=page:CreateFontString(nil,"OVERLAY")
    local function heading(f,text)
        DFUI.StyleQuestInk(f,"inkSection")
        f:SetText(text)
        f:SetWidth(0) f:SetHeight(18)
        local line=page:CreateTexture(nil,"ARTWORK")
        line:SetTexture(.36,.17,.05,.52)
        line:SetHeight(1)
        line:SetPoint("LEFT",f,"RIGHT",7,0)
        line:SetWidth(math.max(1,276-f:GetStringWidth()))
        return line
    end
    local goalLine=heading(goals,L[8])
    heading(desc,L[9])
    local rewardLine=heading(rewards,L[10])
    DFUI.StyleQuestInk(title,"inkTitle")
    -- 原生模板的字号随汉化包变化，同页的计时、金钱和奖励说明一并固定。
    for _,key in ipairs({"TimerText","RequiredMoneyText","ItemChooseText","ItemReceiveText","SpellLearnText"}) do
        DFUI.StyleQuestInk(_G["QuestLog"..key])
    end
    for _,f in ipairs({summary,body}) do
        f:SetWidth(283)
        DFUI.StyleQuestInk(f)
        if f.SetSpacing then f:SetSpacing(3) end
    end
    -- pfQuest 的四个按钮原先向描述标题借了 30 高度。保留实例供两边调用。
    local show=P.Button("buttonShow")
    if show and type(show.GetParent)=="function" and show:GetParent()==page then
        for _,key in ipairs({"buttonShow","buttonHide","buttonClean","buttonReset"}) do
            local b=P.Button(key)
            if b and type(b.Hide)=="function" then b:Hide() end
        end
        local lang=P.Button("buttonLanguage")
        if lang and type(lang.txt)=="table" and type(lang.txt.Hide)=="function"
            and type(lang.SetWidth)=="function" and type(lang.SetHeight)=="function" then
            lang:SetWidth(21) lang:SetHeight(19)
            lang.txt:Hide()
            local face=S.Button(page,23,L[11])
            face:SetPoint("CENTER",lang,"CENTER",0,0)
            face:EnableMouse(false)
            face:SetHeight(20)
        end
    end
    local marks={}
    for i=1,MAX_OBJECTIVES do
        local row=_G["QuestLogObjective"..i]
        local mark=page:CreateTexture(nil,"OVERLAY")
        mark:SetWidth(16) mark:SetHeight(16)
        mark:SetPoint("TOPRIGHT",row,"TOPLEFT",-2,1)
        local value=page:CreateFontString(nil,"OVERLAY")
        DFUI.StyleQuestInk(value,"inkState")
        DFUI.StyleQuestInk(row,"inkState")
        -- 原生 FontString 保留排版，按钮从勾选区覆盖到计数，随换行自动增高。
        local hit=N:JournalGoalButton(page)
        hit:SetPoint("TOPLEFT",row,"TOPLEFT",-18,2)
        hit:SetPoint("BOTTOMRIGHT",row,"BOTTOMLEFT",264,-2)
        marks[i]={row=row,mark=mark,value=value,hit=hit}
    end
    state.goalRows=marks
    local function clear()
        for _,m in ipairs(marks) do m.hit:Bind() end
    end
    HookScript(QuestLogFrame,"OnHide",clear)
    local function update()
        if not QuestLogFrame:IsVisible() then return end
        local q=N:JournalSelection(nil,"goals")
        state.detailUpdated=true
        if not q then clear() sf:Hide() return end
        local side=N.journalSidebar
        if side and side.detail and side.detail.quest and side.detail.language~=P.Language() then
            side:Schedule()
        end
        sf:Show()
        local protected=q.protected
        local width=P.OnlineWidth()
        title:SetWidth(width and (248-width) or 283)
        local anchor=summary
        if protected then
            -- pfQuest 特殊任务只提供正文，不能沿用上一次选择的物品和计时器。
            QuestLogFrame.hasTimer=nil
            for _,key in ipairs({"TimerText","RequiredMoneyFrame","RequiredMoneyText","RewardTitleText",
                "ItemChooseText","ItemReceiveText","MoneyFrame","SpellLearnText","SpellButton"}) do
                local f=_G["QuestLog"..key]
                if f then f:Hide() end
            end
            for i=1,10 do _G["QuestLogItem"..i]:Hide() end
        elseif QuestLogTimerText:IsShown() then anchor=QuestLogTimerText end
        if table.getn(q.goals)>0 then
            place(goals,"TOPLEFT",anchor,"BOTTOMLEFT",0,-10)
            goals:Show() goalLine:Show()
            anchor=goals
        else goals:Hide() goalLine:Hide() end
        for i,m in ipairs(marks) do
            local g=q.goals[i]
            local row=m.row
            if g then
                local name,ratio=N:JournalProgress(g.text)
                row:SetText(name)
                row:SetWidth(ratio and 258-DFUI.MeasureWidth(ratio,m.value) or 264)
                place(row,"TOPLEFT",anchor,"BOTTOMLEFT",i==1 and 18 or 0,-4)
                m.mark:SetTexture(g.done and "Interface\\Buttons\\UI-CheckBox-Check" or "Interface\\Buttons\\UI-CheckBox-Up")
                m.mark:Show()
                m.value:SetText(ratio or "")
                place(m.value,"TOPRIGHT",row,"TOPLEFT",264,0)
                for _,f in ipairs({row,m.value}) do
                    f:SetTextColor(unpack(g.done and T.moss or T.style.inkState.color))
                    f:Show()
                end
                m.hit:Bind(q,g)
                anchor=row
            else row:Hide() m.value:Hide() m.mark:Hide() m.hit:Bind() end
        end
        local indent=table.getn(q.goals)>0 and -18 or 0
        if QuestLogRequiredMoneyText:IsShown() then
            place(QuestLogRequiredMoneyText,"TOPLEFT",anchor,"BOTTOMLEFT",indent,-5)
            anchor,indent=QuestLogRequiredMoneyText,0
        end
        place(desc,"TOPLEFT",anchor,"BOTTOMLEFT",indent,-11)
        if rewards:IsShown() then rewardLine:Show() else rewardLine:Hide() end
        sf:UpdateScrollChildRect()
    end
    hooksecurefunc("QuestLog_UpdateQuestDetails",update,true)
    return update
end

DFUI:NewDefaults("QuestLog", {
    enabled = {true},
})

DFUI:NewMod("QuestLog", 5, function()
    DFUI.KeepPanelOrder(QuestLogFrame)
    -- 部分 1.12 客户端 /reload 不重读 TOC。脚本缺失时保留整套原生面板。
    if not DFUI.BuildQuestList or not S or not N.JournalSelection then return end
    local regions = {QuestLogFrame:GetRegions()}
    for i = 1, table.getn(regions) do
        local region = regions[i]
        if region:GetObjectType() == "Texture" then
            local texture = region:GetTexture()
            if texture and string.find(texture, "QuestLog") and not string.find(texture, "Highlight") and not string.find(texture, "Check") then
                region:Hide()
            end
        end
    end

    QuestLogFrameCloseButton:Hide()

    local customBg = DFUI.CreatePaperDollFrame("DFUI_QuestLogBg", QuestLogFrame, 384, 400, 1, -1)
    customBg:SetPoint("TOPLEFT", QuestLogFrame, "TOPLEFT", 12, -12)
    customBg:SetPoint("BOTTOMRIGHT", QuestLogFrame, "BOTTOMRIGHT", -91, 50)
    DFUI.StylePanelTitle(customBg, QuestLogTitleText)

    DFUI.SetButtonRole(QuestLogFrameAbandonButton, "danger")
    DFUI.SkinActionButtons(QuestLogFrameAbandonButton, QuestFramePushQuestButton, QuestFrameExitButton)
    -- 只让标题栏接收拖动，列表、搜索、关闭按钮仍由原控件处理。
    local drag=CreateFrame("Frame",nil,QuestLogFrame)
    drag:SetPoint("TOPLEFT",customBg,"TOPLEFT",56,0)
    drag:SetPoint("TOPRIGHT",customBg,"TOPRIGHT",-28,0)
    drag:SetHeight(20)
    drag:SetFrameLevel(QuestLogFrame:GetFrameLevel()+5)
    drag:EnableMouse(true)
    QuestLogFrame:SetMovable(true)
    QuestLogFrame:SetClampedToScreen(true)
    -- 原生面板管理器会在开关其他窗口时重排日志。仅本次登录记住手动落点。
    local left,top,moving
    local function restore()
        if not left or moving or not QuestLogFrame:IsShown() then return end
        QuestLogFrame:ClearAllPoints()
        QuestLogFrame:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left,top)
    end
    DFUI.SetPanelDrag(QuestLogFrame,drag,function(frame,x,y)
        moving=nil
        if not x or not y then x,y=frame:GetLeft(),frame:GetTop() end
        frame:SetUserPlaced(false)
        if x and y then left,top=x,y end
        restore()
    end)
    HookScript(drag,"OnDragStart",function() moving=true end)
    DFUI.AfterPanelLayout(restore)
    HookScript(QuestLogFrame, "OnShow", function()
        customBg:Show()
        restore()
    end)

    -- 顶部木纹已移除：外层统一用 customBg 的岩石底(UI-Background-Rock,同制造面板)

    DFUI.SetQuestBookIcon(customBg.portrait)

    local leftBg = customBg:CreateTexture(nil, "ARTWORK")
    leftBg:SetTexture(TEX .. "panels\\questlog_left_bg.blp")
    leftBg:SetTexCoord(0,1,0,.52)
    leftBg:SetPoint("TOPLEFT", customBg, "TOPLEFT", 1, -53)
    leftBg:SetPoint("BOTTOM", customBg, "BOTTOM", 0, 33)
    leftBg:SetPoint("RIGHT", customBg, "CENTER", 0, 0)

    DFUI.CreateParchment(customBg,{333,-53,-25,33})

    -- 两栏共用凹槽，下方 33 个 UI 单位留给固定操作栏。
    local contentInset = DFUI.CreateRetailInset(customBg, {
        name        = "DFUI_QuestLogInset",
        anchors     = {1, -53, -25, 33},
        followFrame = QuestLogFrame,
    })
    contentInset.bg:Hide()

    local bookmark = customBg:CreateTexture(nil, "OVERLAY")
    S.Set(bookmark,"insetSide")
    bookmark:SetPoint("TOP",customBg,"TOP",0,-54)
    bookmark:SetPoint("BOTTOM",customBg,"BOTTOM",0,34)
    bookmark:SetWidth(3)

    local closeButton = DFUI.CreateRedButton(customBg, "close", function() HideUIPanel(QuestLogFrame) end)
    closeButton:SetPoint("TOPRIGHT", customBg, "TOPRIGHT", 0, -1)
    closeButton:SetWidth(20)
    closeButton:SetHeight(20)
    closeButton:SetFrameLevel(customBg:GetFrameLevel() + 3)

    if not QuestLogTitle1 or not QuestLogDetailScrollChildFrame then return end
    local state=DFUI.BuildQuestList(QuestLogFrame,{search=L[1],empty=L[2]})
    QuestLogFrame.dfJournal=state
    footer(QuestLogFrame,state)
    local updateDetails=details(state)
    local function refresh()
        if not QuestLogFrame:IsVisible() or state.refreshing then return end
        state:Refresh()
        state:Actions()
        state.listUpdated=true
    end
    hooksecurefunc("QuestLog_Update",refresh,true)
    P.BindJournal(function()
        if not QuestLogFrame:IsVisible() or not state:RefreshIDs() then return end
        -- 不改变原生选中项。同步当前详情的目标按钮，防止旧 ID 留在点击回调里。
        local current=N:JournalSelection(state.lookup)
        if current and current.index==state.index and current.name==state.name
            and current.level==state.level and current.id~=state.id then
            state:Actions()
            updateDetails()
        end
    end)
    HookScript(QuestLogFrame,"OnShow",function()
        -- 原生 OnShow 通常已调用两项 Update。仅为没有走完整原生路径的客户端补绘。
        if not state.listUpdated then refresh() end
        if state.index then state:Reveal(state.index) end
        if not state.detailUpdated then updateDetails() end
    end)
    HookScript(QuestLogFrame,"OnHide",function()
        state.listUpdated,state.detailUpdated=nil,nil
        state.lookup,state.filtered=nil,nil
    end)

    hooksecurefunc("QuestFrameItems_Update", function(state)
        if state ~= "QuestLog" then return end
        DFUI.ResetQuestSpellArt(state)
        layoutRewards()
    end, true)

    -- 物品栏 hover：retail 极简思路，hover 时不显示任何高亮（Hide 原生 layer=HIGHLIGHT region）
    for i = 1, 10 do
        local item = getglobal("QuestLogItem" .. i)
        if item then
            DFUI.StyleQuestItem(item)
            for _, region in ipairs({item:GetRegions()}) do
                if region.GetDrawLayer and region:GetDrawLayer() == "HIGHLIGHT" then
                    region:SetTexture(nil)
                    region:Hide()
                end
            end
        end
    end

    -- ============================================================
    -- DF minimal 滚动条：左页任务列表(FauxScrollFrame) + 右页任务详情(ScrollFrame)
    -- 范式同 character.lua 接管 vanilla scroll：隐藏原生箭头/轨道，自建 minimal sb 驱动 vanilla offset
    -- ============================================================
    local function KeepArrowsHideTrack(sbName)
        local sbar = getglobal(sbName)
        if not sbar then return end
        sbar._dfScrollSkinned = true   -- 抢占，挡 scrollbar.lua 青铜换肤
        sbar:Show(); sbar:SetAlpha(1)
        local top = getglobal(sbName .. "Top")
        local mid = getglobal(sbName .. "Middle")
        local bot = getglobal(sbName .. "Bottom")
        if top and top.SetTexture then top:SetTexture(nil); top:Hide() end
        if mid and mid.SetTexture then mid:SetTexture(nil); mid:Hide() end
        if bot and bot.SetTexture then bot:SetTexture(nil); bot:Hide() end
        local thumb = sbar.GetThumbTexture and sbar:GetThumbTexture()
        if thumb then thumb:SetTexture(nil) end
        local function hideArrow(btn)
            if not btn then return end
            btn._dfScrollSkinned = true
            btn:SetAlpha(0); btn:EnableMouse(false)
        end
        hideArrow(getglobal(sbName .. "ScrollUpButton"))
        hideArrow(getglobal(sbName .. "ScrollDownButton"))
    end

    local listSB, detailSB

    if QuestLogListScrollFrame and QuestLogListScrollFrameScrollBar then
        KeepArrowsHideTrack("QuestLogListScrollFrameScrollBar")
        HookScript(QuestLogListScrollFrameScrollBar, "OnShow", function()
            KeepArrowsHideTrack("QuestLogListScrollFrameScrollBar")
        end)
        listSB = DFUI.CreateMinimalScrollbar(QuestLogListScrollFrame, QuestLogListScrollFrameScrollBar, {
            xOffset = -3, scale = 0.8, arrowTopPad = 0, arrowBotPad = 0, topInset = 8, botInset = 8, gap = 7,
            onScrollDelta = function(d)
                state:Scroll(FauxScrollFrame_GetOffset(QuestLogListScrollFrame)+d)
            end,
            onScrollAbs = function(r)
                state:Scroll(math.floor(r*(state.total-QUESTS_DISPLAYED)+.5))
            end,
        })
    end

    -- 右页详情（普通 ScrollFrame）：直接驱动 SetVerticalScroll
    if QuestLogDetailScrollFrame and QuestLogDetailScrollFrameScrollBar then
        KeepArrowsHideTrack("QuestLogDetailScrollFrameScrollBar")
        HookScript(QuestLogDetailScrollFrameScrollBar, "OnShow", function()
            KeepArrowsHideTrack("QuestLogDetailScrollFrameScrollBar")
        end)
        local function setDetailScroll(v)
            local sf = QuestLogDetailScrollFrame
            local range = sf:GetVerticalScrollRange()
            if v < 0 then v = 0 elseif v > range then v = range end
            sf:SetVerticalScroll(v)
        end
        detailSB = DFUI.CreateMinimalScrollbar(QuestLogDetailScrollFrame, QuestLogDetailScrollFrameScrollBar, {
            xOffset = 2, scale = 0.8, arrowTopPad = 0, arrowBotPad = 0, topInset = 8, botInset = 8, gap = 7,  -- 右移对齐木质槽（原 -3）
            onScrollDelta = function(d)
                setDetailScroll(QuestLogDetailScrollFrame:GetVerticalScroll() + d * 24)
            end,
            onScrollAbs = function(r)
                setDetailScroll(r * QuestLogDetailScrollFrame:GetVerticalScrollRange())
            end,
        })
    end

    -- thumb 同步：独立节流 OnUpdate(0.1s)，读 vanilla 状态反推，不碰任何 update 链路
    if listSB or detailSB then
        local syncT = 0
        -- 1.12 可在下一帧才完成滚动区布局。继续轮询，但只在尺寸或偏移变化时重设锚点。
        local function syncThumb(sb,offset,limit,visible,total)
            if limit<=0 then
                if sb:IsShown() then sb:Hide() end
                sb.journalTrackHeight=nil
                return
            end
            if not sb:IsShown() then sb:Show() end
            local top,bottom=sb.track:GetTop(),sb.track:GetBottom()
            local height=top and bottom and top-bottom
            if not height or height<=0 then sb.journalTrackHeight=nil return end
            if sb.lastOffset==offset and sb.lastMaxOffset==limit
                and sb.journalTrackHeight==height and sb.journalVisible==visible then return end
            sb.UpdateThumb(offset,limit,visible,total)
            sb.journalTrackHeight,sb.journalVisible=height,visible
        end
        CreateFrame("Frame",nil,QuestLogFrame):SetScript("OnUpdate", function()
            syncT = syncT + (arg1 or 0)
            if syncT < 0.1 then return end
            syncT = 0
            if not QuestLogFrame:IsVisible() then return end
            if listSB then
                local total = state.total
                local m = math.max(0, total - QUESTS_DISPLAYED)
                syncThumb(listSB,FauxScrollFrame_GetOffset(QuestLogListScrollFrame),m,QUESTS_DISPLAYED,total)
            end
            if detailSB then
                local sf = QuestLogDetailScrollFrame
                local range = sf:GetVerticalScrollRange()
                if range <= 0 then        -- 详情内容不足一屏：无需滚动，整条隐藏（消除右侧"灰蒙蒙"的满格滑块）
                    syncThumb(detailSB,0,0)
                else
                    local t, b = sf:GetTop(), sf:GetBottom()
                    local vis = (t and b and (t - b) > 0) and (t - b) or sf:GetHeight()
                    syncThumb(detailSB,sf:GetVerticalScroll(),range,vis,vis+range)
                end
            end
        end)
    end

    if QuestLogFrame:IsVisible() then refresh() updateDetails() end
    local callbacks = {}
    DFUI:NewCallbacks("QuestLog", callbacks)
end)
