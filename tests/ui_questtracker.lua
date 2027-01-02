-- Runs inside ui_smallwindows against the 1.12 QuestWatch_Update and both TOCs.
return function(log,call)
    local frame=assert(QuestWatchFrame.dfTracker)
    local b=frame.blocks[1]
    local lang=GetLocale()
    local states={
        zhCN={"可交付","失败"}, zhTW={"可交付","失敗"},
        enUS={"Ready to turn in","Failed"}, deDE={"Abgabebereit","Fehlgeschlagen"},
        frFR={"À rendre","Échec"}, esES={"Para entregar","Fallido"},
        ruRU={"Можно сдать","Ошибка"}, koKR={"완료 가능","실패"},
    }
    local expected=states[lang] or states.enUS
    local cn=lang=="zhCN" or lang=="zhTW"
    assert(frame.label.fontSize==(cn and 16 or lang=="koKR" and 13 or 14))
    assert(frame.label:GetWidth()==200 and frame.label:GetHeight()==16 and frame.label.jv=="MIDDLE")
    assert(b.title.fontSize==(cn and 15 or 12) and b.title:GetWidth()==229)
    assert(b.poi:GetWidth()==20 and b.poi:GetHeight()==20 and b.poi.x==-6 and b.poi.y==2)
    local function insets(self,l,r,t,bottom) self.hit={l,r,t,bottom} end
    b.SetHitRectInsets=insets
    local function onlyDFUI(count)
        assert(frame:IsVisible())
        for i=1,count do
            local line=_G["QuestWatchLine"..i]
            -- 特殊任务靠原生行读取进度，保留文本与显示标志，只隐藏绘制。
            assert(line:IsShown() and line:GetText()~="" and line:GetAlpha()==0,"native watch line "..i)
        end
    end
    do
        local title,goal,count=GetQuestLogTitle,GetQuestLogLeaderBoard,GetNumQuestLeaderBoards
        local progress=0
        GetQuestLogTitle=function() return "安瑟之息",54 end
        GetNumQuestLeaderBoards=function() return 3 end
        GetQuestLogLeaderBoard=function(i)
            if i==1 then return "已杀死影行者唤骨法师："..progress.."/12","monster",progress==12 end
            return (i==2 and "已杀死影行者蛮兵" or "已杀死影行者狙击手").."：0/8","monster",false
        end
        HIGHLIGHT_FONT_COLOR={r=1,g=1,b=1}
        for i=0,12 do
            progress=i
            QuestWatch_Update()
            onlyDFUI(4)
            assert(b.lines[1].text:GetText()==i.."/12 已杀死影行者唤骨法师")
        end
        QuestWatchLine1:SetAlpha(1)
        QuestWatchLine4:SetAlpha(.5)
        frame:Refresh()
        onlyDFUI(4)
        call(frame.toggle,"OnClick")
        QuestWatch_Update()
        onlyDFUI(4)
        assert(not frame.view:IsShown())
        call(frame.toggle,"OnClick")
        onlyDFUI(4)
        assert(frame.view:IsShown())
        GetQuestLogTitle,GetQuestLogLeaderBoard,GetNumQuestLeaderBoards=title,goal,count
        log("PASS: no duplicate native lines during progress, recolor, external alpha changes and fold")
    end
    local title="人头落地"
    local complete,reads,watched,selected=nil,0,true,1
    local oldTracker=CreateFrame("Frame","pfQuestMapTracker",UIParent)
    oldTracker:Hide()
    pfQuest={tracker=oldTracker,questlog={[42065]={title=title,qlogid=3}}}
    pfDB={quests={data={[42065]={["end"]={U={63122}}}}},units={loc={[63122]="莱斯·晨风"}}}
    GetNumQuestLogEntries=function() return 3,1 end
    GetQuestLogTitle=function(i) return title,54,nil,nil,nil,complete end
    GetNumQuestLeaderBoards=function() reads=reads+1 return 1 end
    GetQuestLogLeaderBoard=function() reads=reads+1 return "堕落者头颅：39/40","item",false end
    GetNumQuestWatches=function() return watched and 1 or 0 end
    GetQuestIndexForWatch=function() return watched and 3 end
    GetQuestLogSelection=function() return selected end
    SelectQuestLogEntry=function(i) selected=i end
    IsQuestWatched=function(i) return i==3 and watched end
    RemoveQuestWatch=function(i) assert(i==3) watched=false end
    AddQuestWatch=function() error("unexpected new watch") end
    QuestLogFrame=CreateFrame("Frame")
    QuestLogFrame:Hide()
    ShowUIPanel=function(f) f:Show() end
    IsShiftKeyDown=function() return false end
    QuestWatch_Update()
    assert(reads==2 and selected==1 and b.quest.protected and not b.quest.ready)
    onlyDFUI(2)
    assert(b.lines[1].text:GetText()=="39/40 堕落者头颅" and b.digit:IsShown())
    complete=1
    QuestWatch_Update()
    assert(reads==4 and selected==1 and b.quest.ready and not b.digit:IsShown())
    assert(string.find(b.icon.path,"quest-poi.tga",1,true) and b.icon.uv[3]==35/128)
    assert(b.shield:IsVisible() and b.shield.layer=="BORDER" and b.icon.layer=="ARTWORK")
    assert(b.shield.uv[1]==67/256 and b.shield.uv[3]==69/128)
    assert(b.lines[1].text.x==7 and b.hit[1]==26 and b.hit[4]==b.height-b.title.fontSize)
    call(b.poi,"OnEnter")
    assert(b.shine:IsShown() and b.shine.uv[3]==67/128)
    call(b.poi,"OnMouseDown","LeftButton")
    assert(b.shield.uv[1]==101/256 and b.shield.uv[3]==1/128 and b.icon.x==1 and b.icon.y==-1)
    call(b.poi,"OnMouseUp","LeftButton")
    call(b.poi,"OnLeave")
    assert(not b.shine:IsShown() and b.icon.x==0 and b.icon.y==0 and b.shield.uv[3]==69/128)
    assert(string.find(b.lines[1].text:GetText(),"莱斯·晨风",1,true) and not b.lines[1].dash:IsShown())
    pfDB.quests.data[42065]["end"].U[2]=777
    frame:Refresh()
    assert(b.lines[1].text:GetText()==expected[1] and reads==4)
    complete=-1
    frame:Refresh()
    assert(b.quest.failed and not b.quest.ready and not b.poi:IsShown() and not b.icon:IsVisible())
    assert(b.lines[1].text:GetText()==expected[2] and reads==4)
    complete=nil
    oldTracker:Show()
    call(oldTracker,"OnShow")
    assert(not frame:IsShown() and QuestWatchLine1:GetAlpha()==1)
    assert(QuestWatchLine2:GetAlpha()==1 and QuestWatchLine4:GetAlpha()==1)
    QuestWatchLine1:SetAlpha(.65)
    QuestWatchLine2:SetAlpha(0)
    QuestWatchFrame:Hide()
    oldTracker:Hide()
    assert(QuestWatchFrame:IsShown() and frame:IsShown() and QuestWatchLine1:GetAlpha()==0)
    QuestWatchLine1:SetAlpha(1)
    QuestWatchLine2:SetAlpha(1)
    frame:Refresh()
    onlyDFUI(2)
    oldTracker:Show()
    call(oldTracker,"OnShow")
    assert(QuestWatchLine1:GetAlpha()==.65 and QuestWatchLine2:GetAlpha()==0)
    QuestWatchLine1:SetAlpha(1)
    QuestWatchLine2:SetAlpha(1)
    oldTracker:Hide()
    onlyDFUI(2)
    assert(reads==4)
    do
        local first=oldTracker:GetScript("OnShow")
        local other=CreateFrame("Frame","pfQuestMapTracker",UIParent)
        pfQuest.tracker=other
        other:Show()
        local ev=event
        event="ADDON_LOADED"
        if rawget(frame,"ADDON_LOADED") then call(frame,"OnEvent","pfQuest") end
        event=ev
        local handed=not frame:IsShown() and QuestWatchLine1:GetAlpha()==1
        other:Hide()
        for i=1,3 do
            pfQuest.tracker,pfQuestMapTracker=other,other
            frame:Refresh()
            pfQuest.tracker,pfQuestMapTracker=oldTracker,oldTracker
            frame:Refresh()
        end
        local calls,refresh=0,frame.Refresh
        frame.Refresh=function(self) calls=calls+1 return refresh(self) end
        call(other,"OnHide")
        local retired=calls
        call(oldTracker,"OnHide")
        frame.Refresh=refresh
        local partial={}
        for _,k in ipairs({"IsVisible","GetFrameStrata","SetFrameStrata","GetEffectiveScale",
            "GetLeft","GetRight","GetTop","GetBottom"}) do partial[k]=function() end end
        pfQuest.tracker,pfQuestMapTracker=partial,partial
        local safe=pcall(refresh,frame)
        assert(handed and first==oldTracker:GetScript("OnShow") and retired==0 and calls==1 and safe,
            "tracker handover="..tostring(handed).." retired="..retired.." calls="..calls.." partial="..tostring(safe))
        assert(frame:IsVisible() and QuestWatchLine1:GetAlpha()==0)
    end
    pfQuest,pfDB,pfQuestMapTracker=nil,nil,nil
    title="Watch"
    GetNumQuestLeaderBoards=function() return 0 end
    QuestWatch_Update()
    assert(frame:IsVisible() and b.quest.ready and b.lines[1].text:GetText()==expected[1])
    local goals=4
    HIGHLIGHT_FONT_COLOR={r=1,g=1,b=1}
    GetNumQuestLeaderBoards=function() return goals end
    GetQuestLogLeaderBoard=function(i) return "Target "..i..": "..i.."/8","monster",i==1 end
    QuestWatch_Update()
    assert(not b.quest.ready and b.used==4 and b.lines[1].check:IsShown() and b.lines[2].dash:IsShown())
    local mark=b.lines[1].check
    assert(string.find(mark.path,"959719.tga",1,true) and mark.x==-10 and mark.y==2)
    assert(mark.uv[1]==300/512 and mark.uv[2]==316/512 and mark.uv[3]==67/512 and mark.uv[4]==83/512)
    assert(b.shield:IsShown() and not b.icon:IsShown() and b.poi:IsShown() and b.lines[2].text.x==b.lines[1].text.x)
    assert(b.lines[4].text:GetText()=="4/8 Target 4")
    call(b,"OnMouseDown","LeftButton")
    title="Recycled" QuestWatch_Update()
    call(b,"OnClick","LeftButton")
    assert(selected==1 and not QuestLogFrame:IsShown())
    call(b,"OnClick","LeftButton")
    assert(selected==3 and QuestLogFrame:IsShown())
    QuestLogFrame:Hide()
    GetCursorPosition=function() return 500,500 end
    call(b,"OnClick","RightButton")
    assert(frame.menu and frame.menu.cover:IsShown() and frame.menu.choices[1].index==3)
    frame.menu.cover:Hide()
    title="Watch"
    local second="A second quest"
    GetNumQuestWatches=function() return 2 end
    GetQuestIndexForWatch=function(i) return i+1 end
    GetQuestLogTitle=function(i) return i==2 and title or second,54 end
    local top=560
    function QuestWatchFrame:GetTop() return top end
    QuestWatch_Update()
    local other=frame.blocks[2]
    assert(other.number==2 and other.digit.uv[1]==1/8 and b.selected and not other.selected)
    selected=1
    call(other.poi,"OnMouseDown","LeftButton")
    assert(other.shield.uv[1]==101/256 and other.shield.uv[3]==1/128 and other.digit.x==1 and other.digit.y==-1)
    call(other.poi,"OnMouseUp","LeftButton")
    call(other.poi,"OnClick","LeftButton")
    assert(selected==1 and other.selected and not b.selected and not QuestLogFrame:IsShown())
    assert(other.shield.uv[1]==101/256 and other.shield.uv[3]==69/128 and other.digit.x==0 and other.digit.y==0)
    assert(other.digit.uv[3]==0 and b.digit.uv[3]==.5 and b.shield.uv[1]==67/256)
    call(other,"OnClick","LeftButton")
    assert(other.selected and not b.selected and selected==3 and QuestLogFrame:IsShown())
    QuestLogFrame:Hide()
    local line=b.lines[1]
    -- 10.1 zhCN 205818，2307×1201，缩放约 0.8。只核对两个图标和行间的相对坐标。
    if lang=="zhCN" then
        local nativeTitle,nativeGoal=GetQuestLogTitle,GetQuestLogLeaderBoard
        goals=1
        GetQuestLogTitle=function(i)
            return i==2 and "击退敌人！" or "暗影国度：冷冽的召唤",54,nil,nil,nil,i==3 and 1 or nil
        end
        GetQuestLogLeaderBoard=function() return "消灭黑石战狼：0/6","monster",nil end
        QuestWatch_Update()
        local pixel=1201/768*.8
        assert(b.selected and b.digit:IsShown() and other.shield:IsVisible())
        assert(line.text:GetText()=="0/6 消灭黑石战狼" and line.text.x==other.lines[1].text.x)
        assert(math.abs((b.y-other.y)*pixel-48)<=1 and math.abs(-line.y*pixel-21)<=1)
        assert(math.abs(line.text.x*pixel-9)<=1)
        assert(b.poi.x==other.poi.x and b.poi.y==other.poi.y)
        log("PASS: 205818 relative layout (offline UI units)",b.y-other.y,-line.y,line.text.x)
        GetQuestLogTitle,GetQuestLogLeaderBoard=nativeTitle,nativeGoal
        goals=4
        QuestWatch_Update()
    end
    local rawHeight=b.title.GetStringHeight
    function b.title:GetStringHeight() return self.fontSize*2 end
    function line.text:GetStringWidth() return 260 end
    function line.text:GetStringHeight() return self.fontSize*3 end
    dofile("tests/panel_matrix.lua")(log,"quest-tracker",function(w,h,pixels)
        top=h*.68
        QuestWatch_Update()
        assert(frame:GetWidth()<w and frame:GetHeight()<top and frame:GetHeight()>25)
        assert(b.x==16 and frame.view.y+b.y==-35 and other.y==b.y-b.height-6)
        assert(line.y==-2*b.title.fontSize-2 and b.hit[4]==b.height-2*b.title.fontSize)
        assert(-b.y+8>=b.glow:GetHeight()/2 and frame.view.y==-17)
        assert(line:GetHeight()==line.text.fontSize*3 and b.lines[2].y==line.y-line:GetHeight()-2)
        assert(line.text.x+line.text:GetWidth()==236 and b:GetWidth()==262)
        assert(frame.art.x==-29 and frame.art.y==14 and frame.toggle:GetWidth()==15)
    end)
    b.title.GetStringHeight=rawHeight
    top=140
    frame:Refresh()
    assert(frame.limit>0)
    call(frame.view,"OnMouseWheel",-1)
    assert(frame.offset>0 and frame.offset<=frame.limit)
    assert(frame.view.y==-25 and frame.view:GetVerticalScroll()==frame.offset+8)
    call(frame.view,"OnMouseWheel",1)
    assert(frame.offset==0 and frame.view.y==-17 and frame.view:GetVerticalScroll()==0)
    goals=1
    top=560
    GetNumQuestWatches=function() return watched and 1 or 0 end
    GetQuestIndexForWatch=function() return 3 end
    QuestWatch_Update()
    assert(frame.offset==0 and not other:IsShown() and not b.lines[2]:IsShown())
    IsShiftKeyDown=function() return true end
    ChatFrameEditBox=CreateFrame("EditBox")
    call(b,"OnClick","LeftButton")
    assert(watched and ChatFrameEditBox:GetText()=="["..second.."]")
    ChatFrameEditBox:Hide()
    call(b,"OnClick","LeftButton")
    assert(not watched and not frame:IsShown() and QuestWatchLine1:GetAlpha()==1)
    log("PASS: 42065, protected reads, completion, failure, turn-in fallback, pfQuest handover, delivery, wrapping, recycled clicks, menu and untrack")
end
