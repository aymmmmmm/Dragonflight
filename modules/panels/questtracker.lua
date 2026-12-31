-- Dragonflight 10.1 ObjectiveTracker. 1.12 继续管理追踪顺序、自动到期和日志选中项。
setfenv(1,DFUI:GetEnv())
local N,T,P=DFUI.Tweaks,DFUI.Typography,DFUI.MapQuestCompat
local small=DFUI:GetInfoOrCons("tex").."small\\"
local map=DFUI:GetInfoOrCons("media").."map\\"
local numbers=map.."ui-questpoi-numbericons.blp"
local locale=GetLocale()
local labels={
    zhCN={"任务","失败","可交付","向%s交付任务。"},
    zhTW={"任務","失敗","可交付","向%s交付任務。"},
    enUS={"Quests","Failed","Ready to turn in","Turn in the quest to %s."},
    deDE={"Quests","Fehlgeschlagen","Abgabebereit","Gebt die Quest bei %s ab."},
    frFR={"Quêtes","Échec","À rendre","Rendez la quête à %s."},
    esES={"Misiones","Fallido","Para entregar","Entrega la misión a %s."},
    ruRU={"Задания","Ошибка","Можно сдать","Сдайте задание. Получатель — %s."},
    koKR={"퀘스트","실패","완료 가능","%s에게 퀘스트를 완료하세요."},
}
local L=labels[locale] or labels.enUS
local chinese=locale=="zhCN" or locale=="zhTW"
-- 10.1 SharedFonts.xml 的 SystemFont_Shadow_Med1 / Med2。字体仍由用户设置决定。
local body=chinese and 15 or T.dense
local heading=chinese and T.title or (locale=="koKR" and T.body or T.section)
local width,indent,headerHeight,lineGap,blockGap=248,26,25,2,6
local shield=map.."quest-poi.tga"
local glowPad=8

local function size(f,w,h)
    f:SetWidth(w)
    f:SetHeight(h)
end

local function atlas(t,key)
    local a=DFUI.SmallWindowArt[key]
    t:SetTexture(small..a[1]..".tga")
    t:SetTexCoord(a[2],a[3],a[4],a[5])
end

local function font(parent,points)
    local f=T.Apply(parent:CreateFontString(nil,"OVERLAY"),"body",nil,nil,points)
    f:SetJustifyH("LEFT")
    f:SetJustifyV("TOP")
    if f.SetNonSpaceWrap then f:SetNonSpaceWrap(true) end
    return f
end

local function write(f,text,w)
    f:SetWidth(w)
    f:SetHeight(0)
    f:SetText(text)
    return math.max(body,f:GetHeight() or 0,f.GetStringHeight and f:GetStringHeight() or 0)
end

local function header(frame)
    local bar=CreateFrame("Frame",nil,frame)
    size(bar,235,headerHeight)
    bar:SetPoint("TOPLEFT",frame,"TOPLEFT",indent-10,0)
    local art=bar:CreateTexture(nil,"BACKGROUND")
    atlas(art,"quest")
    size(art,297,86)
    art:SetPoint("TOPLEFT",bar,"TOPLEFT",-29,14)
    local label=font(bar,heading)
    size(label,200,16)
    label:SetJustifyV("MIDDLE")
    label:SetPoint("LEFT",bar,"LEFT",4,-1)
    label:SetTextColor(unpack(T.gold))
    label:SetText(L[1])
    local b=CreateFrame("Button",nil,bar)
    size(b,15,14)
    b:SetPoint("RIGHT",bar,"RIGHT",0,0)
    local mark=b:CreateTexture(nil,"ARTWORK")
    mark:SetAllPoints(b)
    local hi=b:CreateTexture(nil,"HIGHLIGHT")
    hi:SetTexture(small.."3536418.tga")
    hi:SetTexCoord(1/128,33/128,1/64,33/64)
    hi:SetBlendMode("ADD")
    size(hi,32,32)
    hi:SetPoint("CENTER",b,"CENTER",0,0)
    local function paint()
        atlas(mark,frame.folded and "expand" or "collapse")
    end
    b:SetScript("OnMouseDown",function()
        if frame.folded then mark:SetTexCoord(52/128,67/128,1/64,15/64)
        else mark:SetTexCoord(35/128,50/128,1/64,15/64) end
    end)
    b:SetScript("OnMouseUp",paint)
    b:SetScript("OnHide",paint)
    b:SetScript("OnClick",function()
        frame.folded=not frame.folded
        paint()
        frame:Refresh()
    end)
    paint()
    frame.toggle,frame.art,frame.label=b,art,label
end

-- QuestPOI.lua 的普通数字有黑字、黄字两套。交付使用项目地图已有的问号图集。
local function sprite(b,layer,w,path)
    local t=b:CreateTexture(nil,layer)
    t:SetTexture(path)
    size(t,w,w)
    t:SetPoint("CENTER",b,"CENTER",0,0)
    return t
end

local function paint(b)
    local q=b.quest
    if not q then return end
    local hot=b.hot
    b.title:SetTextColor(unpack(q.failed and T.red or (hot and T.gold or T.questTitle)))
    local dx,dy=b.down and 1 or 0,b.down and -1 or 0
    if q.failed then b.poi:Hide() else b.poi:Show() end
    if q.failed then
        b.icon:Hide() b.digit:Hide() b.glow:Hide() b.shine:Hide() b.shield:Hide()
    elseif q.ready then
        -- QuestBangTurnIn 只包含问号。QuestNumber 是单独绘制的盾底。
        b.glow:Hide() b.digit:Hide()
        b.shield:Show()
        if b.down then b.shield:SetTexCoord(101/256,133/256,1/128,33/128)
        else b.shield:SetTexCoord(67/256,99/256,69/128,101/128) end
        b.icon:Show()
        b.icon:SetPoint("CENTER",b.poi,"CENTER",dx,dy)
        b.icon:SetTexture(shield)
        b.icon:SetTexCoord(67/256,99/256,35/128,67/128)
        b.shine:SetTexture(shield)
        b.shine:SetTexCoord(1/256,33/256,67/128,99/128)
    else
        b.shield:Hide()
        local y=b.selected and 3/8 or 7/8
        local x=b.down and 3/8 or 4/8
        b.icon:Show()
        b.icon:SetPoint("CENTER",b.poi,"CENTER",0,0)
        b.icon:SetTexture(numbers)
        b.icon:SetTexCoord(x,x+1/8,y,y+1/8)
        local i=b.number-1
        x=math.mod(i,8)/8
        y=(b.selected and 0 or .5)+math.floor(i/8)/8
        b.digit:SetPoint("CENTER",b.poi,"CENTER",dx,dy)
        b.digit:SetTexCoord(x,x+1/8,y,y+1/8)
        b.digit:Show()
        if b.selected then b.glow:Show() else b.glow:Hide() end
        b.shine:SetTexture(numbers)
        b.shine:SetTexCoord(5/8,6/8,3/8,4/8)
    end
    if b.poiHot and not q.failed then b.shine:Show() else b.shine:Hide() end
    for _,line in ipairs(b.lines) do
        if line:IsShown() then
            local color=line.failed and T.red or line.done and T.questDone or hot and T.white or T.light
            line.text:SetTextColor(unpack(color))
            line.dash:SetTextColor(unpack(color))
        end
    end
end

local function block(frame)
    local b=CreateFrame("Button",nil,frame.list)
    b.lines={}
    b.title=font(b,body)
    b.title:SetPoint("TOPLEFT",b,"TOPLEFT",indent,0)
    local poi=CreateFrame("Button",nil,b)
    b.poi=poi
    size(poi,20,20)
    poi:SetPoint("TOPRIGHT",b.title,"TOPLEFT",-6,2)
    b.glow=sprite(poi,"BACKGROUND",50,map.."ui-questpoi-iconglow.blp")
    b.glow:SetBlendMode("ADD")
    b.shield=sprite(poi,"BORDER",32,shield)
    b.icon=sprite(poi,"ARTWORK",32,numbers)
    b.digit=sprite(poi,"OVERLAY",32,numbers)
    b.shine=sprite(poi,"OVERLAY",32,numbers)
    b.shine:SetBlendMode("ADD")
    b:SetScript("OnEnter",function() b.hot=true paint(b) end)
    b:SetScript("OnLeave",function() b.hot=nil paint(b) end)
    poi:SetScript("OnEnter",function() b.poiHot=true paint(b) end)
    poi:SetScript("OnLeave",function() b.poiHot,b.down=nil,nil paint(b) end)
    poi:SetScript("OnMouseDown",function() b.down=true paint(b) end)
    poi:SetScript("OnMouseUp",function() b.down=nil paint(b) end)
    b:SetScript("OnHide",function()
        b.hot,b.down,b.poiHot=nil,nil,nil
        paint(b)
    end)
    local function click()
        local q=b.quest
        if not q then return end
        if arg1=="RightButton" then
            if not N:CurrentJournalWatch(q) then return end
            frame.menu=frame.menu or N:TrackerMenu(frame)
            frame.menu:Open(b,{q})
        elseif IsShiftKeyDown() then
            local chat=ChatFrameEditBox and ChatFrameEditBox:IsVisible()
            N:TrackerAction(chat and "link" or "watch",q)
        else
            if this==poi and not q.ready then
                if not N:CurrentJournalWatch(q) then return end
            elseif not N:TrackerAction("details",q) then return end
            if not q.ready and not q.failed then
                frame.focus=q
                frame:Highlight()
            end
        end
    end
    local function identity()
        local q=b.quest
        if q then return q.index,q.id,q.name,q.level,q.ready,q.failed end
    end
    for _,button in ipairs({b,poi}) do
        button:RegisterForClicks("LeftButtonUp","RightButtonUp")
        button:SetScript("OnClick",click)
        DFUI.GuardPanelPress(button,identity)
    end
    return b
end

local function addLine(b,text,plain,done)
    b.used=b.used+1
    local line=b.lines[b.used]
    if not line then
        line=CreateFrame("Frame",nil,b)
        line.dash=font(line,body)
        line.dash:SetText(QUEST_DASH or "-")
        line.dash:SetPoint("TOPLEFT",line,"TOPLEFT",0,1)
        line.text=font(line,body)
        line.check=line:CreateTexture(nil,"ARTWORK")
        line.check:SetTexture(small..DFUI.SmallWindowArt.quest[1]..".tga")
        line.check:SetTexCoord(300/512,316/512,67/512,83/512)
        size(line.check,16,16)
        line.check:SetPoint("TOPLEFT",line,"TOPLEFT",-10,2)
        b.lines[b.used]=line
    end
    line.done,line.failed=done,b.quest.failed
    if done then line.check:Show() else line.check:Hide() end
    if plain or done then line.dash:Hide() else line.dash:Show() end
    local dash=b.dashWidth
    line.text:SetPoint("TOPLEFT",line,"TOPLEFT",dash,0)
    local h=write(line.text,text,width-12-dash)
    size(line,width-12,h)
    line:SetPoint("TOPLEFT",b,"TOPLEFT",indent,-b.height-lineGap)
    line:Show()
    if DFUI.Motion then DFUI.Motion.quest(line,b.quest,done) end
    b.height=b.height+lineGap+h
end

local function progress(b,text,done)
    local label,ratio=N:JournalProgress(text)
    addLine(b,ratio and (ratio.." "..label) or text,false,done)
end

-- 保护任务不额外调用目标接口。只取原生追踪栏已生成、标题完全匹配的行。
local function nativeProgress(b)
    local active=false
    for i=1,MAX_QUESTWATCH_LINES or 30 do
        local line=_G["QuestWatchLine"..i]
        if not line or not line:IsShown() then break end
        local text=line:GetText() or ""
        if active then
            if string.sub(text,1,3)~=" - " then break end
            progress(b,string.sub(text,4))
        elseif text==b.quest.name then active=true end
    end
end

local function layout(b,q,y,number,dash)
    b.quest,b.number,b.used=q,number,0
    b.dashWidth=dash
    local titleHeight=write(b.title,q.name,width-12-dash)
    b.height=titleHeight
    if q.failed then
        addLine(b,L[2],true)
    elseif q.ready then
        local who=P.TurnIn(q.id)
        addLine(b,who and string.format(L[4],who) or L[3],true,true)
    elseif q.protected then
        nativeProgress(b)
    else
        for _,goal in ipairs(q.goals) do progress(b,goal.text,goal.done) end
    end
    for i=b.used+1,table.getn(b.lines) do b.lines[i]:Hide() end
    b.height=math.max(b.height,24)
    size(b,indent+width-12,b.height)
    -- 只有图标和标题可点击。长目标和标题右侧的空白仍可点选场景。
    local right=math.max(0,width-12-b.title:GetStringWidth()-3)
    b:SetHitRectInsets(indent,right,0,b.height-titleHeight)
    b:SetPoint("TOPLEFT",b:GetParent(),"TOPLEFT",16,-y)
    b:Show()
    return y+b.height+blockGap
end

function N:SetupQuestTracker()
    local owner=QuestWatchFrame
    if not owner or owner.dfTracker or not QuestWatchQuestName or (QuestWatchQuestName:GetText() or "")~=""
        or not GetNumQuestWatches or not GetQuestIndexForWatch or not QuestWatch_Update then return end
    local frame=CreateFrame("Frame",nil,owner)
    owner.dfTracker=frame
    frame.blocks={}
    frame:SetPoint("TOPRIGHT",owner,"TOPRIGHT",0,0)
    size(frame,indent+width-12,headerHeight)
    frame:SetClampedToScreen(true)
    header(frame)
    -- 跟原版一样，标题和目标共用列宽。交付行隐藏短横时也保留相同缩进。
    local measure=font(frame,body)
    measure:SetText(QUEST_DASH or "-")
    measure:Hide()
    local view=CreateFrame("ScrollFrame",nil,frame)
    view:SetPoint("TOPLEFT",frame,"TOPLEFT",-16,-headerHeight+glowPad)
    view:SetWidth(frame:GetWidth()+16)
    local list=CreateFrame("Frame",nil,view)
    list:SetWidth(view:GetWidth())
    view:SetScrollChild(list)
    frame.list,frame.view=list,view
    local function scroll(offset)
        frame.offset=math.max(0,math.min(offset,frame.limit or 0))
        -- 第一枚图标的 50×50 光晕上沿超出正文 7 单位。滚动后收回留白，避免遮住栏头。
        local clip=frame.offset>0 and glowPad or 0
        view:SetPoint("TOPLEFT",frame,"TOPLEFT",-16,-headerHeight+glowPad-clip)
        view:SetHeight(frame.viewport-clip)
        view:SetVerticalScroll(frame.offset+clip)
    end
    view:SetScript("OnMouseWheel",function() scroll((frame.offset or 0)-arg1*48) end)
    local original={}
    local function suppress(hide)
        for i=1,MAX_QUESTWATCH_LINES or 30 do
            local line=_G["QuestWatchLine"..i]
            if not line then break end
            -- 原生 QuestWatch_Update 每次都会重新着色。只缓存接管前的透明度，
            -- 每次重绘后都隐藏可见行，保留 IsShown 和文本供保护任务读取。
            if hide and line:IsShown() then
                if original[line]==nil then original[line]=line:GetAlpha() end
                line:SetAlpha(0)
            elseif not hide and original[line]~=nil then
                line:SetAlpha(original[line])
                original[line]=nil
            end
        end
    end
    local bound
    local watched=setmetatable({},{__mode="k"})
    local function activeTracker()
        local t=P.Tracker()
        -- A partial map adapter can expose geometry without a scriptable frame.
        if t and type(t.IsShown)=="function" and type(t.GetScript)=="function"
            and type(t.SetScript)=="function" then return t end
    end
    -- 1.12 无超级追踪 API。只记本次会话选中的任务，不改变日志选择或 pfQuest 路线。
    function frame:Highlight()
        local focus,first,chosen=self.focus
        for _,b in ipairs(self.blocks) do
            local q=b.quest
            if q and not q.ready and not q.failed then
                first=first or b
                if focus and focus.name==q.name and ((q.id and q.id==focus.id)
                    or (not q.id and not focus.id and q.index==focus.index)) then chosen=b end
            end
        end
        if not chosen then self.focus=nil end
        for _,b in ipairs(self.blocks) do
            b.selected=b==(chosen or first)
            paint(b)
        end
    end
    local function refresh() frame:Refresh() end
    local function fit()
        local content=list:GetHeight()
        local available=(owner:GetTop() or 0)-headerHeight-12
        local h=math.min(content,math.max(96,available)+glowPad)
        frame.viewport=h
        frame.limit=content-h
        view:EnableMouseWheel(frame.limit>0)
        scroll(frame.offset or 0)
        frame:SetHeight(headerHeight+(frame.folded and 0 or h-glowPad))
        if DFUI.WearLayoutChanged then DFUI.WearLayoutChanged() end
    end
    function frame:Refresh()
        local tracker=activeTracker()
        bound=tracker
        if tracker and not watched[tracker] then
            -- A provider may reuse a former tracker. Hook each frame once,
            -- and let only its current instance affect the native quest lines.
            local function changed()
                if tracker==activeTracker() then refresh() end
            end
            HookScript(tracker,"OnShow",changed)
            HookScript(tracker,"OnHide",changed)
            watched[tracker]=true
        end
        local n=GetNumQuestWatches()
        if n==0 or (tracker and tracker:IsShown()) then
            self:Hide()
            self.offset=0
            suppress(false)
            return
        end
        local used,y,number=0,10+glowPad,0
        if not self.folded then
            local lookup=N:JournalIDs()
            local dash=math.max(5,measure:GetStringWidth())
            for slot=1,n do
                local index=GetQuestIndexForWatch(slot)
                local q=N:JournalEntry(index,lookup,"watch")
                if q then
                    used=used+1
                    if not q.failed and not q.ready then number=number+1 end
                    local b=self.blocks[used] or block(self)
                    self.blocks[used]=b
                    y=layout(b,q,y,number,dash)
                end
            end
        end
        for i=used+1,table.getn(self.blocks) do
            local b=self.blocks[i]
            b.quest=nil
            b:Hide()
        end
        if used==0 and not self.folded then self:Hide() suppress(false) return end
        if used>0 then self:Highlight() end
        list:SetHeight(math.max(1,y-blockGap+3))
        fit()
        if self.folded then view:Hide() else view:Show() end
        suppress(true)
        -- 原生栏会隐藏没有目标行的送信任务，保留交付提示。
        if not owner:IsShown() then owner:Show() end
        self:Show()
    end
    frame:SetScript("OnHide",function()
        if frame.menu then frame.menu.cover:Hide() end
    end)
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("ADDON_LOADED")
    frame:SetScript("OnEvent",function()
        if event~="ADDON_LOADED" or activeTracker()~=bound then refresh() end
    end)
    self:After(_G,"QuestWatch_Update",refresh)
    HookScript(owner,"OnDragStop",fit)
    HookScript(UIParent,"OnSizeChanged",fit)
    refresh()
end
