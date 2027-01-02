-- Reuse the TOC and widget fixtures, then exercise production events, with no game data.
local log=print
local f=assert(io.open("tests/ui_interaction.lua"))
local src=f:read("*a") f:close()
local start=assert(string.find(src,"local log=print",1,true))
local stop=assert(string.find(src,"local function click(label",1,true))
local prepare=assert(loadstring(string.sub(src,start,stop-1).." return frames,call,run"))
local frames,call,run=prepare()
DFUI:InitTempDB()
local I=DFUI.Interaction
local E,B=I.editor,I.binding
GameTooltip=CreateFrame()
GameTooltip.AddLine=noop
local cursorX,cursorY,combat,shift=0,0,false,false
function GetCursorPosition() return cursorX,cursorY end
function UnitAffectingCombat() return combat end
function IsShiftKeyDown() return shift end
IsAltKeyDown=noop IsControlKeyDown=noop
function GetCVar(k) return k=="gxResolution" and "1280x768" or "1" end
local function fireEvent(frame,name,value)
    event=name call(frame,"OnEvent",value) event=nil
end
local function newFrame(name,x,y,w,h)
    local p=CreateFrame("Frame",name,UIParent)
    p:SetWidth(w) p:SetHeight(h)
    function p:SetPoint(a,parent,c,l,t) self.pt={a,parent,c,l,t} self.x,self.y=l,t end
    function p:GetNumPoints() return 1 end
    function p:GetPoint(i) return unpack(self.pt) end
    function p:GetLeft() return self.x end
    function p:GetRight() return self.x+self.width end
    function p:GetTop() return 768/self:GetScale()+self.y end
    function p:GetBottom() return self:GetTop()-self.height end
    p:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-y)
    return p
end
local previews,exits,polls=0,0,0
function DFUI.ShowFocusPreview() previews=previews+1 end
function DFUI.HideFocusPreview() exits=exits+1 end
local n
function DFUI.ShowRaidPreview(v) n=v end
function DFUI.HideRaidPreview() n=nil end
DFUI_FRAMEPOS={}
local player=newFrame("PlayerFrame",300,330,180,62)
local target=newFrame("TargetFrame",780,330,180,62)
local raid=newFrame("DFUIRaidFrame",200,90,231,52)
local focus=newFrame("DFUIFocusFrame",255,180,130,48)
focus:Hide()
player:SetScript("OnDragStart",noop)
player:SetScript("OnDragStop",noop)
function player:StopMovingOrSizing() polls=polls+1 end
-- A missing editor or an error registering it must never skip login layout restoration.
for _,failure in ipairs({"missing","broken"}) do
    local first=table.getn(frames)
    DFUI_FRAMEPOS={PlayerFrame={point="TOPLEFT",ox=300,oy=-330}}
    player:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
    if failure=="missing" then DFUI.Interaction=nil
    else DFUI.Interaction={editor={Register=function() error("injected registration error") end}} end
    run("Frames")
    local ok,err=pcall(fireEvent,frames[first+1],"PLAYER_ENTERING_WORLD")
    event=nil
    if failure=="missing" then assert(ok,err or "missing editor")
    else assert(not ok and string.find(err,"injected registration error",1,true)) end
    assert(player.x==300 and player.y==-330 and DFUI_FRAMEPOS.PlayerFrame.ox==300)
    DFUI.Interaction=I
    DFUI_FRAMEPOS={}
end
log("PASS: login restores saved anchors before optional editor registration")
local before=table.getn(frames)
run("Frames")
fireEvent(frames[before+1],"PLAYER_ENTERING_WORLD")
for i=before+1,table.getn(frames) do
    if frames[i]:GetScript("OnUpdate") then
        for j=1,10 do call(frames[i],"OnUpdate") end
    end
end
assert(player:GetScript("OnDragStart")==noop and player:GetScript("OnDragStop")==noop and polls==0)
assert(SLASH_DFUIEDIT1=="/dfedit" and SLASH_DFUIBIND1=="/dfbind")
local function checkCloseButtons()
    for _,pair in ipairs({{E.managerClose,E.tools},{E.closeQuick,E.quick},{E.listClose,E.list},
                          {E.extraClose,E.extra}}) do
        local b,p=pair[1],pair[2]
        assert(b:GetParent()==p and b.currentType=="close" and b.normalTex and b.pushedTex)
        assert(b.anchorPoint=="TOPRIGHT" and b.relativePoint=="TOPRIGHT" and b.anchorTarget==p)
        assert(b.width==21 and b.height==21 and b.x==-3 and b.y==-2)
    end
end
-- Exercise the shared entry with both settings windows independently parented.
do
    local oldBase=DFUI.gui.Base
    local main=CreateFrame("Frame","DFUIMainFrame",UIParent)
    local title=CreateFrame("Frame","DFUITitleFrame",UIParent)
    local returns=0
    DFUI.gui.Base={OpenConfig=function() returns=returns+1 main:Show() title:Show() end}
    main:Show() title:Show()
    title.fadeInfo={finishedFunc=title.Hide}
    combat=true
    I:Open("editor")
    assert(not I.mode and main:IsShown() and title:IsShown())
    combat=false
    local probe,checked=DFUI.TrySetTexture,0
    DFUI.TrySetTexture=function(tex,path)
        if string.find(path,"editmodeui",1,true) then checked=checked+1 return true end
        return probe(tex,path)
    end
    -- Capture the actual client backdrop calls rather than trusting a style flag.
    local create=CreateFrame
    function CreateFrame(kind,name,parent,template)
        local b=create(kind,name,parent,template)
        if kind=="Button" or kind=="EditBox" then
            function b:SetBackdrop(style) self.testBackdrop=style end
            function b:SetBackdropColor(r,g,blue,a) self.testFill={r,g,blue,a} end
            function b:SetBackdropBorderColor(r,g,blue,a) self.testEdge={r,g,blue,a} end
        end
        return b
    end
    DFUI.gui.Settings:Jump({action="editor"})
    CreateFrame=create
    DFUI.TrySetTexture=probe
    do
        local previous=assert(E.byId.PlayerFrame)
        local count,get=player.GetNumPoints,player.GetPoint
        function player:GetNumPoints() return 2 end
        for _,mode in ipairs({"nil","throw"}) do
            function player:GetPoint(i)
                if i==1 then return get(self,i) end
                if mode=="throw" then error("incomplete anchor chain") end
            end
            E:Add(player,"incomplete")
            assert(E.byId.PlayerFrame==previous,"partial anchors entered the editor")
        end
        player.GetNumPoints,player.GetPoint=count,get
    end
    assert(checked==4 and E.boxes[player].selection:IsVisible())
    assert(E.boxes[player].selection:GetParent()==E.boxes[player])
    assert(I.mode==E and not main:IsShown() and not title:IsShown() and not title.fadeInfo)
    assert(E.tools:GetWidth()==510 and E.layoutRegion:GetWidth()==220)
    assert(E.layoutButton:GetWidth()==220 and E.layoutButton:GetHeight()==32)
    assert(E.layoutButton.dfMenuArrow:GetWidth()==24 and E.layoutButton.dfMenuArrow:GetHeight()==24)
    local help=assert(E.managerHelp)
    assert(help:IsVisible() and help:GetWidth()==24 and help:GetHeight()==24)
    assert(help.x==3 and help.y==1 and help.body==E.editHelp.body and help.body)
    call(help,"OnClick")
    call(I.root,"OnKeyDown","ESCAPE")
    assert(I.mode==E and not DFUI.tools.CloseHelp(help),"first Escape must only close help")
    assert(E.tools.dfHeading:GetText()==DFUI.L("HUD编辑模式") and E.saveButton.label:GetText()==DFUI.L("保存并退出"))
    for _,panel in ipairs({E.tools,E.list,E.extra,E.quick}) do
        assert(panel.Bg and table.getn(panel.edges)==8 and not panel.portrait)
    end
    assert(E.tools.dfHeading.anchorPoint=="CENTER" and E.tools.dfHeading.y==-DFUI.PANEL_TITLE_HEIGHT/2)
    assert(not E.compactBorder:IsShown() and E.tools.edges[1]:IsShown())
    for _,button in ipairs({E.listToggle,E.stepUndo,E.previewButton,E.expand,E.back,E.saveButton,
                            E.returnBtn,E.resumeMoves,E.dropMoves,E.done,E.accept,E.rows[1],E.sizes[1],
                            E.category,E.only,E.prevPage,E.nextPage,E.raidSize,E.inspector.reset,E.inspector.settings}) do
        local bg=assert(button.testBackdrop)
        assert(bg.edgeFile=="Interface\\Tooltips\\UI-Tooltip-Border" and bg.edgeSize==16)
        assert(bg.bgFile=="Interface\\Buttons\\WHITE8X8" and button.testFill[1]==0 and button.testFill[4]==.5)
        assert(button.testEdge[1]==.5 and not button.dfFace and button.dfHighlight)
    end
    assert(E.stepUndo.dfDisabled and E.stepUndo.dfOff and E.stepUndo.label:GetText()==DFUI.L("撤销"))
    assert(E.previewButton.label:GetText()==DFUI.L("隐藏编辑工具") and E.previewButton.dfRole=="button")
    assert(E.dropMoves.dfRole=="danger" and E.rows[1].dfRole=="rowMain")
    assert(E.raidSize.dfMenuArrow and E.search.testFill[4]==.8 and not E.search.glass)
    assert(E.search.x==60 and E.search.y==-36 and E.search.width==119)
    assert(E.choices[1].label:GetText()==DFUI.L("目标和焦点") and E.choices[6].label:GetText()==DFUI.L("增益效果和负面效果"))
    for _,button in ipairs({E.back,E.previewButton,E.saveButton}) do
        assert(E.tools:GetHeight()+button.y-button:GetHeight()>=15,"footer crosses panel trim")
    end
    I:Open("editor")
    call(I.root,"OnKeyDown","ESCAPE")
    assert(not I.mode and not I.root:IsShown() and main:IsShown() and title:IsShown() and returns==1)
    local original=E.Start
    E.Start=function() error("injected init error") end
    local ok=pcall(I.Open,I,"editor")
    E.Start=original
    assert(not ok and not I.mode and not I.root:IsShown() and main:IsShown() and title:IsShown() and returns==2)
    I:Open("editor")
    combat=true fireEvent(I.root,"PLAYER_REGEN_DISABLED")
    combat=false fireEvent(I.root,"PLAYER_REGEN_ENABLED")
    assert(not I.mode and not I.root:IsShown() and not main:IsShown() and not title:IsShown() and returns==2)
    DFUI.gui.Base=oldBase
    DFUIMainFrame,DFUITitleFrame=nil,nil
    log("PASS: settings handoff, repeated entry, both windows, ESC, start exception and combat")
end
local registered=table.getn(frames)
SlashCmdList.DFUIEDIT()
assert(I.mode==E and not n and E.raid==0 and previews==0 and not E.selected and not E.quick:IsShown())
assert(not E.list:IsShown() and not E.props and E.tools:IsShown())
checkCloseButtons()
assert(E.samples[1] and E.boxes[focus]:IsShown() and not focus:IsShown())
assert(E.snap and E.gridSnap and not E.grid:IsShown() and not DFUI_CUR_PROFILE.__editPreview)
do
    local height=E.tools:GetHeight()
    local function footer()
        local left,mid,right=E.listToggle,E.stepUndo,E.previewButton
        assert(left.y==mid.y and right.y==mid.y and mid.height==32 and left.height==mid.height and right.height==mid.height)
        assert(left.width==right.width and left.x==E.tools.width-right.x-right.width)
        local gap=mid.x-left.x-left.width
        assert(gap>4 and gap==right.x-mid.x-mid.width and -mid.y+mid.height < -E.back.y)
    end
    footer()
    assert(E.advancedCheck.x==255 and E.snapCheck.x==20 and E.snapCheck.y==-120)
    assert(E.gridCheck.y==-85 and E.gridCheck:GetWidth()==32 and E.gridCheck.areaGlow:GetWidth()==130)
    assert(E.gridSlider.x==168 and E.gridSlider:GetWidth()==264 and E.gridSlider:GetValue()==2)
    assert(E.gridLess.dfBlocked and E.gridMore.dfBlocked)
    call(E.advancedCheck,"OnClick")
    assert(height==373 and E.extraChecks[1]:IsShown() and E.tools:GetHeight()==height+96)
    footer()
    call(E.advancedCheck,"OnClick")
    assert(not E.extraChecks[1]:IsShown() and E.tools:GetHeight()==height and not DFUI_CUR_PROFILE.__editPreview)
    call(E.gridCheck,"OnClick")
    for _,n in ipairs({64,32,16,32}) do
        call(n>E.cell and E.gridMore or E.gridLess,"OnClick")
        call(E.gridSlider,"OnValueChanged")
        assert(E.cell==n and DFUI_CUR_PROFILE.__editPreview.cell==n and E.gridValue:GetText()==tostring(n))
        assert(E.gridLess.dfBlocked==(n==16) and E.gridMore.dfBlocked==(n==64))
    end
    call(E.gridCheck,"OnClick")
    assert(not E.grid:IsShown() and E.saveButton.dfDisabled)
    DFUI_CUR_PROFILE.__editPreview=nil
end
call(E.listToggle,"OnClick")
assert(E.prevPage.dfRole=="button" and E.nextPage.dfRole=="button")
call(E.prevPage,"OnClick") assert(E.offset==0)
E.search:SetText("___missing___") call(E.search,"OnTextChanged")
call(E.nextPage,"OnClick") assert(not E.rows[1]:IsShown() and E.offset==0)
E.search:SetText("") call(E.search,"OnTextChanged")
assert(E.rows[1]:IsShown())
call(E.listClose,"OnClick")
assert(not E.list:IsShown() and I.mode==E)
E:Select(E.boxes[player].item)
assert(not E.managerHelp:IsShown())
assert(E.compactBorder:IsShown() and not E.tools.edges[1]:IsShown())
assert(E.tools:GetWidth()==416 and E.tools:GetHeight()==58 and E.expand:IsShown() and not E.gridSlider:IsShown())
assert(E.expand.height==28 and E.previewButton.height==28 and E.previewButton.width==106)
assert(E.saveButton.label:GetText()==DFUI.L("保存") and E.boxes[player].selection:IsVisible())
assert(not E.gridCheck:IsShown() and not E.snapCheck:IsShown() and E.position:IsShown())
assert(E.expand.x+E.expand:GetWidth()<=E.previewButton.x)
assert(E.previewButton.x+E.previewButton:GetWidth()<=E.back.x)
assert(E.back.x+E.back:GetWidth()<=E.saveButton.x)
do
    local setLabel=E.back.SetLabel
    local measured
    E.back.SetLabel=function(btn,text,size)
        if text==DFUI.L("撤销所有变更") then measured=btn:GetWidth() end
        return setLabel(btn,text,size)
    end
    call(E.expand,"OnClick")
    E.back.SetLabel=setLabel
    assert(measured==220,"full undo label fitted against compact width")
end
assert(E.managerHelp:IsVisible())
assert(not E.compactBorder:IsShown() and E.tools.edges[1]:IsShown())
assert(E.previewButton.height==32 and E.previewButton.width==166)
assert(E.selected.f==player and E.gridSlider:IsShown() and E.snapCheck.areaGlow:GetWidth()==230)
assert(E.saveButton.label:GetText()==DFUI.L("保存"))
log("PASS: edit manager, non-overlapping compact controls, grid steps and groups")
assert(E.inspector:IsVisible() and not E.propsToggle)
assert(not E.props and E.quick:IsShown())
call(E.closeQuick,"OnClick") assert(not E.selected and I.mode==E)
E:Page("grid") call(E.extraClose,"OnClick")
assert(not E.extra:IsShown() and not E.page)
call(E.choices[1],"OnClick")
call(E.gridCheck,"OnClick") call(E.snapCheck,"OnClick")
assert(not E.samples[1] and E.grid:IsShown() and not E.snap and E.saveButton.dfDisabled)
call(E.previewButton,"OnClick") assert(not E.grid:IsShown() and E.returnBtn:IsVisible())
call(E.returnBtn,"OnClick") assert(E.tools:IsVisible() and not E.returnBtn:IsShown())
call(E.managerClose,"OnClick")
assert(not I.mode and not DFUI_CUR_PROFILE.__layouts)
SlashCmdList.DFUIEDIT()
assert(not E.samples[1] and not E.boxes[focus]:IsShown() and E.grid:IsShown() and not E.snap)
call(E.gridCheck,"OnClick") call(E.snapCheck,"OnClick")
log("PASS: five red close controls, default preview, grid and snap preferences across reopen")
call(E.listToggle,"OnClick")
assert(E.list:IsShown() and not E.props)
call(E.rows[2],"OnEnter")
assert(E.hovered.f==target and not E.selected and string.find(E.status:GetText(),DFUI.L("目标框体"),1,true))
call(E.rows[2],"OnClick")
assert(E.selected.f==target and not E.list:IsShown() and not E.hovered)
assert(E.inspector:IsVisible() and not E.list:IsShown())
E:SetEditTab("锚点")
assert(E.inspector.anchors:IsVisible() and not E.position:IsVisible())
E:SetEditTab("基础")
assert(E.position:IsVisible() and E.quick:IsShown())
E:Select(E.boxes[player].item)
assert(not rawget(E.selected.box,"label") and not E.boxes[focus]:IsShown())
E:Select(E.boxes[focus].item)
assert(previews==1 and E.boxes[focus]:IsShown())
E:Select(E.boxes[player].item)
assert(exits==1 and not E.boxes[focus]:IsShown())
log("PASS: uncluttered entry, one tool panel, list hover and selection without floating labels")
local box=E.selected.box
assert(E.saveButton.dfDisabled and E.inspector.reset.disabled)
E:Change(300,330)
assert(not E.history[1] and E.saveButton.dfDisabled)
call(box,"OnMouseDown","LeftButton")
cursorX,cursorY=73,14
call(E.view,"OnUpdate")
assert(E.saveButton.dfDisabled and (E.status:GetText()==DFUI.L("Esc 取消拖动")
    or E.status:GetText()==DFUI.L("已对齐  ·  Esc 取消拖动")))
cursorX,cursorY=0,0
call(box,"OnMouseUp","LeftButton")
assert(not E.history[1] and E.saveButton.dfDisabled and not E.selected.dirty and player.x==300)
log("PASS: returning a drag to its origin preserves the original anchors and leaves save disabled")
call(box,"OnMouseDown","RightButton") assert(not E.drag)
call(box,"OnMouseDown","LeftButton")
cursorX,cursorY=253,3
call(E.view,"OnUpdate")
assert(player.x==550 and player.y==-330 and not DFUI_FRAMEPOS.PlayerFrame)
call(I.root,"OnKeyDown","ESCAPE")
assert(I.mode==E and player.x==300 and not E.drag)
call(box,"OnMouseDown","LeftButton") cursorX=400
call(box,"OnMouseUp","LeftButton")
assert(player.x~=300 and not E.saveButton.dfDisabled and not E.inspector.reset.disabled)
call(E.expand,"OnClick")
assert(not E.stepUndo.dfDisabled)
call(E.stepUndo,"OnClick")
assert(player.x==300 and E.saveButton.dfDisabled and E.inspector.reset.disabled)
shift=true E:Key("DOWN") shift=false
assert(player.y==-340)
E:Zoom(1) assert(player.scale==1.1 and DFUI.tempDB.Player.frameScale==1)
E:Restore(E.selected) assert(player.scale==1 and player.y==-330)
E:Undo() assert(player.scale==1.1)
E:Raid(40) assert(n==40 and E.selected.f==raid)
assert(previews==1)
call(E.search,"OnEditFocusGained")
local x=raid.x
call(I.root,"OnKeyDown","RIGHT") assert(raid.x==x)
call(E.search,"OnEditFocusLost")
combat=true fireEvent(I.root,"PLAYER_REGEN_DISABLED")
assert(not I.mode and not I.root:IsShown() and player.x==300 and player.y==-330 and player.scale==1)
assert(not next(DFUI_FRAMEPOS) and not n and exits==1)
I:Open("editor") assert(not I.mode)
combat=false
I:Open("editor")
assert(not E.samples[1] and not E.grid:IsShown() and E.snap and E.raid==0)
E:Select(E.byId.PlayerFrame)
E:Change(88,129)
E:Commit()
assert(DFUI_FRAMEPOS.PlayerFrame.point=="TOPLEFT" and DFUI_FRAMEPOS.PlayerFrame.ox==88 and DFUI_FRAMEPOS.PlayerFrame.oy==-129)
assert(not DFUI_FRAMEPOS.TargetFrame and not I.mode)
log("PASS: native drag preservation, idle, snap, drag abort, undo, scale, search focus, raid size, combat rollback and staged anchors")

do
    local function tick()
        for i=before+1,registered do
            if frames[i]:GetScript("OnUpdate") then call(frames[i],"OnUpdate") end
        end
    end
    IsAltKeyDown=function() return true end
    IsControlKeyDown=IsAltKeyDown
    tick() assert(not I.mode)
    local previous=ChatFrameEditBox
    ChatFrameEditBox=CreateFrame()
    shift=true tick() assert(not I.mode)
    ChatFrameEditBox=previous
    tick() assert(not I.mode)
    shift=false tick()
    shift=true
    tick() assert(I.mode==E and E.view:IsVisible())
    call(I.root,"OnKeyDown","ESCAPE")
    tick() assert(not I.mode)
    shift=false IsAltKeyDown=noop IsControlKeyDown=noop
    tick()
    assert(player.x==88 and player.y==-129)
end
log("PASS: /dfedit and Ctrl+Shift+Alt, holding modifiers after Escape keeps the editor closed")
do
    local orig,pet,cast,cls,exists=DFUI_CUR_PROFILE,PetFrame,DFUI.castbar,UnitClass,UnitExists
    local test={__editPreview={cell=0,distance="bad",raidSize=12}}
    DFUI_CUR_PROFILE=test
    local oldAttack,oldQuest,oldTimer,oldTot=DFUIAssistAttackBar,DFUI.questframe,QuestTimerFrame,TargetofTargetFrame
    local attack=newFrame("DFUIAssistAttackBar",375,217,200,16)
    local task=newFrame("DFUI_questframe",955,245,170,5)
    local timer=newFrame("QuestTimerFrame",760,207,120,40)
    local tot=newFrame("TargetofTargetFrame",790,310,115,42)
    DFUI.questframe=task
    attack:Hide() timer:Hide() tot:Hide()
    local petFrame=newFrame("PetFrame",230,210,72,32)
    local bar=newFrame("DFUICastbar",375,260,170,22)
    petFrame:Hide() bar:Hide() DFUI.castbar=bar
    UnitClass=function() return "Hunter","HUNTER" end
    UnitExists=function(unit) if unit~="pet" then return exists(unit) end end
    I:Open("editor")
    assert(E.cell==32 and E.dist==7 and E.lastRaidSize==20)
    do
        local p=E.byId.PlayerFrame
        local function near(a,b) assert(math.abs(a-b)<.01,tostring(a).." vs "..tostring(b)) end
        local saved=DFUI_PlayerAuras
        local x,y,w,h=p.x,p.y,p.w,p.h
        local icon=newFrame(nil,x+20,y+h-4,16,16)
        DFUI_PlayerAuras={GetChildren=function() return icon end}
        E:Draw(p)
        near(p.box:GetHeight(),h+14)
        near(p.box:GetWidth(),w)
        assert(p.x==x and p.y==y and p.w==w and p.h==h and not p.dirty)
        icon:Hide()
        call(E.view,"OnUpdate",.55)
        near(p.box:GetHeight(),h)
        DFUI_PlayerAuras=saved
        log("PASS player aura overflow, expiry and stable layout")
    end
    assert(E.samples[1] and E.samples[2] and E.samples[5] and E.byId.PetFrame.box:IsShown())
    assert(E.byId.DFUICastbar.box.fill:IsShown() and not bar:IsShown() and not petFrame:IsShown())
    for _,f in ipairs({attack,bar,petFrame,tot,task,timer,focus}) do
        local s=assert(E.boxes[f].example,f:GetName())
        assert(s:IsVisible() and s.art.used>=1 and s.labels.used>=1)
        assert(f==task or not f:IsShown())
    end
    for _,pair in ipairs({{tot,"totFrameScale"},{petFrame,"petFrameScale"}}) do
        local a=E.byId[pair[1]:GetName()]
        E:Select(a)
        local slider=E.sliders[1]
        assert(a.scale and a.scale[2]==pair[2] and slider:IsShown() and slider.def[1]=="zoom")
        assert(slider.def[3]==70 and slider.def[4]==130)
        assert(slider.def[2]=="框体尺寸" and E.resetOne.text:GetText()==DFUI.L("撤销变更"))
        local before=a.value
        E:Zoom(1)
        assert(a.value>before and DFUI.tempDB.Mini[pair[2]]==before)
        E:Undo()
        assert(a.value==before and not pair[1]:IsShown())
        E:ClearSelection()
    end
    do
        local labels=E.boxes[tot].example.labels
        assert(labels[1]:GetText()==DFUI.L("目标的目标") and labels[1]:GetWidth()>labels[2]:GetWidth()*1.2)
        local a=E.byId.QuestTimerFrame
        assert(a.box:GetHeight()==18 and timer:GetHeight()==40)
        local oldTimers=GetQuestTimers
        timer:Show()
        GetQuestTimers=function() return 30 end
        E:Draw(a)
        assert(not a.box.example:IsShown() and a.box:GetHeight()==a.h)
        GetQuestTimers=function() end
        E:Draw(a)
        assert(a.box.example:IsShown() and a.box:GetHeight()==18)
        timer:Hide()
        GetQuestTimers=oldTimers
    end
    assert(E.boxes[task]:GetHeight()==52 and task:GetHeight()==5)
    assert(E.choices[8]:IsShown() and E.choices[9]:IsShown())
    E:Preview(true)
    assert(not E.shade:IsShown() and not E.boxes[attack].example:IsVisible())
    E:Preview(false)
    assert(E.shade:IsShown() and E.boxes[attack].example:IsVisible())
    local clock,tracker=E.byId.QuestTimerFrame,E.byId.DFUI_questframe
    local tx,ty=tracker.x,tracker.y
    E:Select(clock)
    assert(clock.box:GetHeight()==clock.h)
    E:Change(tx,ty)
    assert(E.obstacle==tracker and E.suggest:IsShown() and E.keepHere:IsShown())
    call(E.suggest,"OnClick")
    assert((clock.x~=tx or clock.y~=ty) and tracker.x==tx and tracker.y==ty)
    E:Undo()
    assert(clock.x==tx and clock.y==ty and E.keepHere:IsShown())
    call(E.keepHere,"OnClick")
    assert(not E.keepHere:IsShown() and tracker.x==tx and tracker.y==ty)
    E:Undo()
    assert(not clock.dirty and not tracker.dirty)
    log("PASS V4.1 overlap suggestion, keep, undo and stationary target")
    E:Select(E.byId.QuestTimerFrame) call(E.expand,"OnClick")
    call(E.choices[8],"OnClick")
    assert(E.selected==E.byId.QuestTimerFrame)
    call(E.choices[9],"OnClick")
    assert(not E.selected)
    assert(not E.boxes[attack]:IsShown() and not E.boxes[task].example:IsShown() and not E.boxes[timer]:IsShown())
    assert(E.saveButton.dfDisabled and not test.__layouts)
    E:Select(E.byId.DFUICastbar) call(E.expand,"OnClick")
    call(E.choices[2],"OnClick")
    assert(not E.selected and not E.boxes[bar]:IsShown() and not bar:IsShown())
    call(E.advancedCheck,"OnClick")
    assert(E.choices[5]:IsShown())
    call(E.choices[5],"OnClick")
    E:Page("grid")
    -- 网格未显示或贴附关闭时，对齐网格标为未生效。
    do
        local shown=E.grid:IsShown()
        local text=function() return E.actions[4].btn.text:GetText() end
        local prefix=DFUI.L("框体中心对齐网格").." · "
        assert(E.snap and E.gridSnap)
        E:SetGrid(false) E:Options() assert(text()==prefix..DFUI.L("未生效"),text())
        assert(E.info:GetText()==DFUI.L("对齐网格需要先显示网格并开启贴附。"))
        E:SetGrid(true) E:Options() assert(text()==prefix..DFUI.L("开"),text())
        E:SetGrid(shown) E:Options()
    end
    call(E.actions[2].inc,"OnClick") call(E.actions[3].btn,"OnClick")
    call(E.actions[4].btn,"OnClick") call(E.actions[5].inc,"OnClick")
    I:Close()
    UnitClass=function() return "Mage","MAGE" end
    I:Open("editor")
    assert(not E.byId.PetFrame and E.choices[5].disabled and test.__editPreview.pet==false)
    assert(not E.samples[2] and not E.byId.DFUICastbar.box:IsShown())
    assert(E.cell==64 and E.dist==8 and E.grid:IsShown() and not E.snap and not E.gridSnap)
    I:Close()
    DFUIAssistAttackBar,DFUI.questframe,DFUI_questframe,QuestTimerFrame,TargetofTargetFrame=oldAttack,oldQuest,oldQuest,oldTimer,oldTot
    DFUI_CUR_PROFILE,PetFrame,DFUI.castbar,DFUICastbar,UnitClass,UnitExists=orig,pet,cast,cast,cls,exists
    I:Open("editor")
    assert(not E.samples[1] and E.cell==32 and E.dist==7 and not E.grid:IsShown() and E.snap and E.gridSnap)
    I:Close()
    log("PASS: class eligibility, cast bar, per-character grid and previews, invalid values and combat cleanup")
end
DFUI.mainBar=newFrame("DFUI_MainBar",300,610,400,36)
local left=newFrame("MultiBarBottomLeft",300,550,400,36)
I:Open("editor")
E:Select(E.boxes[DFUI.mainBar].item)
E.linked=true
E:Change(330,645)
assert(left.x==330 and left.y==-585 and DFUI.mainBar.y==-645)
E:Undo()
assert(left.x==300 and left.y==-550 and DFUI.mainBar.y==-610)
E:Change(1200,750)
assert(left.x==880 and left.y==-672 and DFUI.mainBar.y==-732)
I:Close()
assert(left.x==300 and not DFUI_FRAMEPOS.MultiBarBottomLeft)
log("PASS: linked bars clamp as one group, preserve offsets and undo in a single step")
-- Layout editor. Keep actual saved variables out of these tests.
do
    local pos,orig=DFUI_FRAMEPOS,DFUI_CUR_PROFILE
    DFUI_FRAMEPOS={PlayerFrame={point="TOPLEFT",ox=88,oy=-129},Other={point="RIGHT",ox=-13,oy=-10}}
    DFUI_CUR_PROFILE={}
    local before=DFUI_FRAMEPOS.PlayerFrame
    local extra=DFUI_FRAMEPOS.Other
    local function start()
        I:Open("editor")
        assert(I.mode==E)
        E:Select(E.byId.PlayerFrame)
    end
    start()
    for _,k in ipairs({"more","anchor","grid","group","members","mirror","raid","limit","library","pins","save","exit"}) do
        E:Page(k)
        if k=="anchor" or k=="pins" then
            assert(E.inspector.tab=="锚点" and E.inspector.anchors:IsVisible() and not E.extra:IsShown())
        else
            assert(E.page==k and (k=="exit" and E.exitShade:IsShown() or k~="exit" and E.extra:IsShown()))
        end
    end
    E:Panel(nil)
    E:Page("grid")
    call(E.actions[1].btn,"OnClick")
    assert(E.grid:IsShown())
    E:Panel(nil)
    local a=E.byId.PlayerFrame
    E:BeginDrag(a)
    local dx,dy=cursorX,cursorY
    cursorX=dx+47
    E:Drag()
    assert(player.x==134 and E.gx:IsShown())
    cursorX=dx+54 E:Drag() assert(player.x==134)
    IsAltKeyDown=function() return true end
    E:Drag() assert(player.x==142)
    IsAltKeyDown=noop
    E:EndDrag(true) assert(player.x==88)
    E.grid:Hide()
    E:BeginDrag(a)
    cursorX=cursorX+689
    E:Drag() assert(player.x==777,"far target must not snap")
    E:EndDrag(true)
    E:BeginDrag(a) cursorX=cursorX+691 cursorY=cursorY-201
    E:Drag() assert(player.x==779,"snap must not stack identical frames")
    E:EndDrag(true)
    E:Preview(true) assert(not E.tools:IsShown() and not a.box:IsShown())
    E:Key("ESCAPE") assert(I.mode==E and E.tools:IsShown())
    E:Change(337,129)
    E:Undo() E:Undo(true) assert(player.x==337)
    E:Commit()
    assert(DFUI_FRAMEPOS.PlayerFrame.point=="TOPLEFT" and DFUI_FRAMEPOS.PlayerFrame.ox==337)
    assert(extra==DFUI_FRAMEPOS.Other and before.ox==88)
    start()
    E:Load(E.lib.previous)
    assert(player.x==88)
    E:Commit()
    assert(DFUI_FRAMEPOS.PlayerFrame.ox==88)
    start()
    E:Pin(5) assert(player.x==88 and E.selected.pin=="CENTER")
    E:Undo()
    E:Page("pins") call(E.inspector.anchors.pins[9],"OnClick")
    assert(E.selected.pin=="BOTTOMRIGHT")
    E:Exit() assert(E.page=="exit")
    I:Close()
    assert(DFUI_FRAMEPOS.PlayerFrame.point=="TOPLEFT" and player.x==88)
    log("PASS layout: grid capture, hysteresis, Alt, near-only, no stacking, redo, pin stability, recovery")
    start()
    local p,f=E.byId.PlayerFrame,E.byId.DFUIFocusFrame
    E:Link(f,p,1,14)
    assert(f.x==88 and f.y==67)
    E:Link(p,f,1,5)
    assert(not E.meta.links.PlayerFrame)
    E:Change(126,231)
    assert(f.x==126 and f.y==169)
    E:Unlink(f)
    E:Change(131,220)
    assert(f.x==126 and f.y==169)
    E:Mirror(true,440)
    assert(p.x==240 and target.x==860 and target.y==-220)
    E:Change(250,235)
    assert(target.x==850 and target.y==-235)
    call(E.inspector.lock,"OnClick")
    E:Change(260,270) assert(p.x==250)
    E:Undo()
    E:Change(260,270) assert(p.x==260)
    I:Close()
    assert(player.x==88 and target.x==780 and focus.x==255)
    start()
    E:Group("stack")
    assert(left.y==-566)
    E:GroupScale(1)
    local m,l=E.byId.DFUI_MainBar,E.byId.MultiBarBottomLeft
    assert(math.abs(m.y+m.h-646)<.001 and math.abs(m.y-l.y-l.h-8)<.001)
    E:Undo() assert(m.value==1)
    E:Group(nil)
    assert(not E.linked and left.y==-566)
    I:Close()
    assert(left.y==-550 and DFUI.mainBar.y==-610)
    log("PASS layout: follow, cycle rejection, detach, mirror, lock, grouped scale, fixed gap and cancel")
    start()
    E:Change(176,237)
    combat=true fireEvent(I.root,"PLAYER_REGEN_DISABLED")
    assert(E.paused and not I.mode and player.x==88)
    combat=false fireEvent(I.root,"PLAYER_REGEN_ENABLED")
    start()
    assert(player.x==88)
    E:Page("library")
    call(E.actions[1].btn,"OnClick")
    assert(not E.paused and player.x==176 and player.y==-237)
    I:Close()
    start()
    E:Group("stack")
    local main=E.byId.DFUI_MainBar
    local scaleBefore=main.value
    main.range={.5,1.02,.1}
    E:GroupScale(1)
    assert(main.value<=1.02)
    E:GroupScale(-1)
    assert(math.abs(main.value-scaleBefore)<.0001,"clamped scale drift")
    I:Close()
    log("PASS layout: bounded group scale is reversible")
    start()
    E:Duplicate() assert(E.pending)
    I:Close()
    start() assert(not E.lib.slots)
    E:Duplicate() E:Commit()
    start()
    assert(table.getn(E.lib.slots)==1)
    local valid=E.lib.slots[1]
    valid.items.PlayerFrame.pin="BadPoint"
    assert(not E:Load(valid) and not E.selected.dirty and player.x==88)
    I:Close()
    start()
    assert(E.lib.slots[1].items.PlayerFrame.pin=="TOPLEFT")
    E:Change(1090,330)
    E:Zoom(1)
    local count,bad=E:Check()
    assert(bad and count==1)
    E:Commit() assert(I.mode==E and E.page=="limit")
    E:Repair()
    local _,err=E:Check() assert(not err)
    local prior=DFUI_FRAMEPOS.PlayerFrame
    local apply=DFUI.ApplyFramePos
    E:Select(E.byId.TargetFrame)
    E:Change(800,340)
    local writes=0
    DFUI.ApplyFramePos=function(self,f,position)
        writes=writes+1
        if writes==2 then error("intentional failure after first write") end
        return apply(self,f,position)
    end
    E:Commit()
    DFUI.ApplyFramePos=apply
    assert(writes==2 and not DFUI_FRAMEPOS.TargetFrame and target.x==780 and target.y==-330)
    assert(not I.mode and prior==DFUI_FRAMEPOS.PlayerFrame and player.scale==1 and player.x==88)
    assert(DFUI.tempDB.Player.frameScale==1)
    start()
    E:Change(107,100)
    DFUI_FRAMEPOS.PlayerFrame={point="CENTER",ox=111,oy=0}
    E:Commit()
    assert(I.mode==E and DFUI_FRAMEPOS.PlayerFrame.ox==111)
    I:Close()
    DFUI_FRAMEPOS,DFUI_CUR_PROFILE=pos,orig
    log("PASS layout: copies, cancel, bounds, callback rollback and external position protection")
end
-- Exercise SetPoint with a scaled, full nine-anchor mock and a movable child footprint.
do
    local savedPositions,savedProfile=DFUI_FRAMEPOS,DFUI_CUR_PROFILE
    local oldGet=GetCVar
    local mode,value="1280x768",1
    GetCVar=function(k) if k=="gxResolution" then return mode end if k=="uiScale" then return tostring(value) end return "1" end
    DFUI_FRAMEPOS,DFUI_CUR_PROFILE={},{}
    local function spatial(f)
        local function fraction(p,neg,pos)
            if string.find(p,neg) then return 0 end
            if string.find(p,pos) then return 1 end
            return .5
        end
        function f:GetLeft()
            local w=DFUI:GetScreenSizeFor(self)
            return self.x+fraction(self.pt[1],"LEFT","RIGHT")*(w-self.width)
        end
        function f:GetTop()
            local _,h=DFUI:GetScreenSizeFor(self)
            return self.y+h-fraction(self.pt[1],"TOP","BOTTOM")*(h-self.height)
        end
        function f:GetRight() return self:GetLeft()+self.width end
        return f
    end
    local function near(u,v) assert(math.abs(u-v)<.001,tostring(u).." ~= "..tostring(v)) end
    spatial(player) spatial(target) spatial(focus)
    local function start()
        I:Open("editor") E:Select(E.byId.PlayerFrame)
    end
    for i=1,9 do
        start()
        E:Pin(i)
        E:Change(100+i,220)
        E:Commit()
        assert(not I.mode and DFUI_FRAMEPOS.PlayerFrame)
        near(player:GetLeft(),100+i) near(player:GetTop(),548)
        player:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
        DFUI:RestoreFramePositions()
        near(player:GetLeft(),100+i) near(player:GetTop(),548)
    end
    start()
    E:Pin(4)
    E:Link(E.byId.DFUIFocusFrame,E.byId.PlayerFrame,1,14)
    E:Mirror(true,400)
    E:Commit() assert(not I.mode and DFUI_FRAMEPOS.TargetFrame and DFUI_FRAMEPOS.DFUIFocusFrame)
    local before=DFUI_FRAMEPOS.TargetFrame
    start()
    local savedCopy=E:CopyLayout()
    I:Close()
    mode,value="1920x1080",.8
    DFUI:RestoreFramePositions()
    start()
    assert(E:Load(savedCopy))
    near(player:GetRight()+target:GetLeft(),E.sw)
    near(focus:GetBottom()-player:GetTop(),14*E.pixel)
    I:Close()
    mode,value="1280x768",1
    DFUI:RestoreFramePositions()
    local positionsBefore=DFUI_FRAMEPOS
    DFUI_FRAMEPOS={PlayerFrame={point="TOPLEFT",ox=300,oy=-245},
        TargetFrame={point="TOPLEFT",ox=901,oy=-315}}
    DFUI:RestoreFramePositions()
    start()
    E:Change(334,260)
    near(target:GetLeft(),901)
    assert(not E.byId.TargetFrame.dirty and not E.byId.DFUIFocusFrame.dirty)
    I:Close()
    DFUI_FRAMEPOS=positionsBefore
    DFUI:RestoreFramePositions()
    local lib=DFUI_CUR_PROFILE.__layouts[DFUI_CUR_PROFILE[UnitName("player")] or "Default"]
    local metadata=lib.meta
    lib.meta={links={DFUIFocusFrame={parent="PlayerFrame",side=1,gap="bad"}},
        cols={DFUI_PetBar=-4}, percent="110%",space="?",group={DFUI_MainBar=true},stack=true}
    DFUI:RestoreFramePositions()
    start()
    assert(not E.meta.links.DFUIFocusFrame and not E.meta.cols.DFUI_PetBar)
    assert(not E.meta.percent and not E.meta.space)
    I:Close()
    lib.meta=metadata
    DFUI:RestoreFramePositions()
    log("PASS layout: saved copy adapts to current resolution, external positions override stale links, bad rules isolated")
    for _,v in ipairs({{"1280x768",1},{"1920x1080",.8},{"2560x1440",.87},{"3440x1440",.64}}) do
        mode,value=v[1],v[2]
        DFUI:RestoreFramePositions()
        local w,h=DFUI:GetScreenSizeFor(UIParent)
        local _,_,height=string.find(mode,"x(%d+)")
        near(player:GetRight()+target:GetLeft(),w)
        near(player:GetTop(),target:GetTop())
        near(focus:GetLeft(),player:GetLeft())
        near(focus:GetBottom()-player:GetTop(),14*h/tonumber(height))
        assert(DFUI_FRAMEPOS.TargetFrame==before)
        start() E:Key("RIGHT") I:Close()
        near(player:GetRight()+target:GetLeft(),w)
    end
    -- Keep physical, UI and settings-font scales separate in the offline fixture.
    do
        local ui=DFUI.tempDB["GUI-Dragonflight"]
        local oldFont=ui.guiFontScale
        local count=0
        for _,r in ipairs({{"1366x768",1},{"1920x1080",.8},{"2560x1440",.87},{"3440x1440",.64}}) do
            mode,value=r[1],r[2]
            for step=7,15 do
                ui.guiFontScale=step/10
                local saved=DFUI_FRAMEPOS.PlayerFrame
                DFUI:RestoreFramePositions()
                start()
                local p=E.selected
                local x,y=p.x,p.y
                local panel=E.quick
                assert(panel:IsShown() and panel.x>=0 and panel.x+panel.width<=E.sw and -panel.y>=0 and -panel.y+panel.height<=E.sh)
                assert(panel.x+panel.width<=x or panel.x>=x+p.w or -panel.y+panel.height<=y or -panel.y>=y+p.h)
                E:Key("RIGHT") near(p.x,x+E.pixel)
                E:Undo() near(p.x,x)
                E:Undo(true) near(p.x,x+E.pixel)
                E:Preview(true) assert(not E.quick:IsShown())
                E:Preview(false) assert(E.quick:IsShown())
                I:Close()
                assert(saved==DFUI_FRAMEPOS.PlayerFrame and ui.guiFontScale==step/10)
                count=count+1
            end
        end
        ui.guiFontScale=oldFont
        log("PASS simplified geometry",GetLocale(),count,"4 resolutions, 9 settings font values, dock, 1px, undo, redo, preview and cancel")
    end
    mode,value="1280x768",1
    DFUI_CUR_PROFILE={} DFUI_FRAMEPOS={}
    -- Context controls use actual mouse scripts and physical-pixel values.
    do
        local bar=spatial(DFUI.mainBar)
        local data=DFUI.tempDB.Bars
        local db={data.mainBarScale,data.mainBarGrid,data.mainBarSpacing}
        data.mainBarScale,data.mainBarGrid,data.mainBarSpacing=1,1,4
        local oldPreview=DFUI.PreviewBarLayout
        DFUI.PreviewBarLayout={}
        local function simulate(f,key,x,y)
            DFUI.PreviewBarLayout[f]=function(s,g,k)
                local n=DFUI.BarLayouts[k].cols
                f:SetScale(s) f:SetWidth((36+g)*n-g) f:SetHeight((36+g)*12/n-g)
            end
            DFUI.PreviewBarLayout[f](data[key.."Scale"],data[key.."Spacing"],data[key.."Grid"])
            f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-y)
        end
        simulate(bar,"mainBar",370,640)
        I:Open("editor")
        assert(not E.selected and not E.quick:IsShown() and not E.grid:IsShown())
        local a=E.byId.DFUI_MainBar
        call(a.box,"OnMouseDown","LeftButton") call(a.box,"OnMouseUp","LeftButton")
        assert(E.quick:IsShown() and E.grip:IsShown() and not E.props)
        assert(E.sliders[1].def[1]=="icon" and E.sliders[3].def[6]==12)
        local function slide(i,n,abort)
            local f=E.sliders[i]
            function f:GetLeft() return 0 end
            local d=f.def
            cursorX=4+(f:GetWidth()-8)*(n-d[3])/(d[4]-d[3])
            call(f,"OnMouseDown","LeftButton")
            if abort then E:Key("ESCAPE") else call(f,"OnMouseUp","LeftButton") end
        end
        local center,bottom=a.x+a.w/2,a.y+a.h
        slide(1,44)
        near(a.value,44/36) near(a.value*a.gap,4)
        near(a.x+a.w/2,center) near(a.y+a.h,bottom)
        assert(data.mainBarScale==1 and data.mainBarSpacing==4)
        slide(2,9,true) near(a.gap*a.value,4)
        slide(3,5) near(a.grid,2) near(a.h,92)
        E:Undo() near(a.grid,1)
        E:Undo() near(a.value,1) assert(not E.history[1])
        cursorX=100
        call(E.grip,"OnMouseDown","LeftButton")
        for k=1,4 do cursorX=100+12*k call(E.view,"OnUpdate") end
        call(E.grip,"OnMouseUp","LeftButton")
        near(a.value,40/36) near(a.value*a.gap,4)
        assert(table.getn(E.history)==1)
        E:Undo() near(a.value,1)
        call(E.major,"OnClick")
        assert(E.trial and not E.trial.link and E.shield:IsShown())
        slide(1,12) near(a.y-E.byId.MultiBarBottomLeft.y-36,12)
        call(E.decline,"OnClick")
        assert(not E.trial and not E.linked and not E.history[1] and left.y==-550)
        call(E.major,"OnClick") call(E.accept,"OnClick")
        assert(not E.linked and not E.meta.stack and table.getn(E.history)==1)
        local ly=left.y
        E:Key("UP") near(left.y,ly)
        E:Undo() E:Undo()
        call(E.major,"OnClick") call(E.option,"OnClick") call(E.accept,"OnClick")
        assert(E.linked and E.meta.stack)
        ly=left.y E:Key("UP") near(left.y,ly+1)
        E:Undo() E:Undo()
        assert(not E.linked and not E.meta.stack)
        call(E.inspector.lock,"OnClick")
        assert(not E.grip:IsShown())
        E:Arrange() assert(not E.trial)
        E:Undo()
        call(I.root,"OnMouseDown","LeftButton")
        assert(not E.selected and not E.quick:IsShown())
        E:Select(E.byId.PlayerFrame)
        shift=true
        call(E.byId.TargetFrame.box,"OnMouseDown","LeftButton")
        call(a.box,"OnMouseDown","LeftButton")
        shift=false
        assert(E.multi and E.multi[a] and E.multi[E.byId.TargetFrame])
        call(E.major,"OnClick")
        near(E.byId.TargetFrame.y-E.byId.PlayerFrame.y-62,a.y-E.byId.TargetFrame.y-62)
        E:Undo() assert(not E.multi)
        E:Select(a) slide(1,40)
        call(E.saveButton,"OnClick")
        assert(not I.mode and DFUI_FRAMEPOS.DFUI_MainBar)
        near(data.mainBarScale,40/36) near(data.mainBarScale*data.mainBarSpacing,4)
        I:Open("editor") call(E.layoutButton,"OnClick")
        call(E.actions[2].btn,"OnClick")
        assert(E.trial and E.trial.kind=="load")
        near(bar:GetScale(),1)
        E:Key("ESCAPE") near(bar:GetScale(),40/36)
        assert(not E.history[1])
        I:Close()
        DFUI_CUR_PROFILE={} DFUI_FRAMEPOS={}
        data.mainBarScale,data.mainBarGrid,data.mainBarSpacing=unpack(db)
        simulate(bar,"mainBar",300,610)
        local one=spatial(newFrame("MultiBarLeft",1150,140,36,500))
        local two=spatial(newFrame("MultiBarRight",1194,140,36,500))
        simulate(one,"multiBarThree",1150,140) simulate(two,"multiBarFour",1194,140)
        I:Open("editor")
        for _,id in ipairs({"MultiBarLeft","MultiBarRight"}) do
            E:Select(E.byId[id])
            for _,control in ipairs({E.sliders[1],E.sliders[2],E.minor,E.quickBind,E.position,E.pick[1][1]}) do
                assert(control.anchorTarget==E.quick and control:IsShown(),id.." context anchor")
                assert(-control.y+control:GetHeight()<=E.quick:GetHeight(),id.." control below panel")
            end
            for _,row in ipairs(E.sliders) do
                assert(row.fill.anchorTarget==row and row.thumb.anchorTarget==row,id.." track and thumb")
            end
            assert(E.grip.anchorTarget==UIParent and E.quick.anchorTarget==UIParent)
        end
        call(E.minor,"OnClick")
        assert(E.trial and E.trial.pair and not E.trial.invalid)
        assert(E.byId.MultiBarLeft.grid==4 and E.byId.MultiBarRight.grid==4)
        near(E.byId.MultiBarLeft.x,E.byId.MultiBarRight.x)
        call(E.major,"OnClick")
        assert(not E.trial.invalid and E.byId.MultiBarLeft.grid==6)
        call(E.decline,"OnClick")
        near(one:GetLeft(),1150) near(two:GetLeft(),1194)
        assert(not E.history[1])
        call(E.minor,"OnClick") call(E.accept,"OnClick")
        assert(E.history[1] and not E.history[2])
        E:Undo() near(one:GetLeft(),1150) near(two:GetLeft(),1194)
        E:Change(1194,0) slide(1,60)
        assert(E.trial and E.trial.kind=="side")
        E:Key("ESCAPE") near(E.selected.y,0)
        I:Close()
        assert(not next(DFUI_FRAMEPOS) and not next(DFUI_CUR_PROFILE))
        -- Default-only fit is runtime-only. A saved entry anywhere protects older layouts.
        local map=Minimap
        Minimap=spatial(newFrame("Minimap",1080,0,200,410))
        one:Hide()
        two:SetPoint("RIGHT",UIParent,"RIGHT",-15,-50)
        local guard={point="TOPLEFT",ox=0,oy=-3100}
        local getPoint=two.GetPoint
        function two:GetPoint() error("unexpected login side bar anchor read") end
        DFUI_FRAMEPOS.PlayerFrame=guard
        E:FitDefaultSide()
        near(two.y,-50)
        DFUI:RestoreFramePositions()
        assert(DFUI_FRAMEPOS.PlayerFrame==guard and guard.oy==-3100)
        player:SetPoint("TOPLEFT",UIParent,"TOPLEFT",88,-129)
        DFUI_FRAMEPOS={}
        E:FitDefaultSide()
        two.GetPoint=getPoint
        assert(E.defaultShape and E.defaultShape.grid==5 and data.multiBarFourGrid==6)
        I:Open("editor")
        E:Select(E.byId.MultiBarRight) assert(E.selected.grid==5)
        I:Close()
        assert(not next(DFUI_FRAMEPOS) and data.multiBarFourGrid==6)
        E.defaultShape=nil Minimap=map
        MultiBarRight,MultiBarLeft=nil,nil
        DFUI.PreviewBarLayout=oldPreview
        log("PASS simplified: click, sliders, grip, multi-select, stack preview, opt-in follow, single-step save, restore and 24-slot side trials")
    end
    -- Auras own the child anchors. The anonymous meter windows use character coordinates.
    do
        local m=DFUI.Meter
        local windows,db,free,current,overall=m.windows,m.db,m.free,m.current,m.overall
        m.windows,m.db,m.free={},{},{}
        m:Reset()
        local oldBuff=BuffButton0
        BuffButton0=spatial(newFrame("BuffButton0",20,25,25,25))
        local buff=spatial(newFrame("DFUI_BuffBar_Buffs",690,20,235,55))
        buff.toggle=CreateFrame("Button",nil,buff) buff.toggle:SetWidth(16)
        local function child(name,w,h,dy)
            local f=newFrame(name,0,0,w,h)
            function f:GetLeft() return buff:GetRight()-w end
            function f:GetRight() return buff:GetRight() end
            function f:GetTop() return buff:GetTop()-dy end
            return f
        end
        local debuff=child("DFUI_BuffBar_Debuffs",235,55,70)
        local weapon=child("DFUI_BuffBar_Weapons",55,25,140)
        for i=1,3 do
            local cfg=m:Config(i,{width=200,height=104,x=-44,y=-120*i,visibility=i==2 and 4 or 1})
            local w=m:Add(cfg)
            local f=spatial(w.frame)
            local base=newFrame(nil,0,0,1,1)
            f.SetPoint,f.GetPoint,f.GetNumPoints,f.GetBottom=base.SetPoint,base.GetPoint,base.GetNumPoints,base.GetBottom
            m:Place(w)
        end
        local cfg=m.windows[1].cfg
        I:Open("editor")
        local a=assert(E.byId.DFUI_BuffBar_Buffs)
        local meter=assert(E.byId.DFUI_MeterWindow1)
        local hidden=assert(E.byId.DFUI_MeterWindow2)
        assert(E.byId.DFUI_MeterWindow3 and not E.byId.BuffButton0)
        assert(meter.box:IsShown() and a.box:IsShown() and hidden.box:IsShown() and not hidden.f:IsShown())
        near(a.w,251) near(a.h,165)
        do
            local sample=a.box.example
            assert(sample.borders.used==3 and sample.art.used==11)
            local slot=CreateFrame("Button",nil,debuff)
            debuff.buttons={slot}
            E:Draw(a)
            assert(sample.borders.used==2 and not sample.borders[3]:IsShown() and sample.art.used==10)
            slot:Hide()
            E:Draw(a)
            assert(sample.borders.used==3 and sample.borders[3]:IsShown())
            debuff.buttons=nil
        end
        E:Select(a)
        assert(E.grip:IsVisible() and E.sliders[1].def[1]=="zoom")
        call(meter.box,"OnMouseWheel",1)
        near(meter.f:GetScale(),1)
        call(a.box,"OnMouseWheel",1)
        near(buff:GetScale(),1.05) near(debuff:GetScale(),1.05) near(weapon:GetScale(),1.05)
        near(a.box.example.art[1]:GetWidth(),25*1.05)
        E:Undo()
        near(buff:GetScale(),1) near(weapon:GetScale(),1)
        E:Select(meter)
        call(E.sliders[1],"OnMouseWheel",-1)
        near(meter.f:GetScale(),.95)
        E:Undo()
        near(meter.f:GetScale(),1)
        E:ClearSelection()
        assert(E.choices[7]:IsShown() and -E.choices[7].y+22<=-E.back.y)
        assert(a.box.placeholder:IsShown() and E.samples[6] and E.samples[7])
        assert(a.box.example.art.used>=4 and meter.box.example.art.used>=1)
        assert(meter.box.example.labels.used>=2 and not hidden.f:IsShown())
        E:PreviewChoice(6)
        assert(not a.box.placeholder:IsShown())
        E:PreviewChoice(6)
        assert(meter.box.placeholder:IsShown() and hidden.box.placeholder:IsShown())
        E:Hover(meter)
        assert(meter.box.placeholder:GetText()==DFUI.L(meter.name).." · "..DFUI.L("示例") and not E.tip:IsShown())
        E:Hover(nil)
        E.meta.locks[meter.id]=true
        E:Hover(meter)
        assert(meter.box.placeholder:GetText()==DFUI.L("示例") and E.tip:IsShown() and E.status:GetText()==DFUI.L(meter.name).." · "..DFUI.L("已锁定"))
        E.meta.locks[meter.id]=nil
        E:Hover(nil)
        log("PASS single hover title for empty meter")
        assert(hidden.box:IsShown() and not hidden.f:IsShown() and hidden.w==200 and hidden.h==104)
        E:PreviewChoice(7)
        assert(not hidden.box:IsShown() and not hidden.f:IsShown())
        E:Select(a) E:Change(460,80)
        near(debuff:GetLeft(),460) near(weapon:GetTop(),548)
        E:Select(meter)
        assert(not E.inspector.sections["锚点"])
        local alt=IsAltKeyDown
        IsAltKeyDown=function() return true end
        E:BeginDrag(meter)
        cursorX,cursorY=cursorX-296,cursorY-230
        E:Drag() E:EndDrag(false)
        IsAltKeyDown=alt
        near(meter.f:GetTop(),418)
        near(meter.f:GetLeft(),740) near(cfg.x,-44)
        E:Undo() near(meter.f:GetLeft(),1036)
        E:Undo(true) near(meter.f:GetLeft(),740)
        I:Close()
        near(buff:GetLeft(),690) near(meter.f:GetLeft(),1036)
        assert(not DFUI_FRAMEPOS.DFUI_BuffBar_Buffs and cfg.x==-44 and cfg.y==-120)
        I:Open("editor")
        assert(E.samples[6] and not E.samples[7] and not E.byId.DFUI_MeterWindow2.box:IsShown())
        call(E.choices[7],"OnClick")
        E:Select(E.byId.DFUI_BuffBar_Buffs) E:Change(460,80)
        E:Select(E.byId.DFUI_MeterWindow1) E:Change(740,350)
        local apply=DFUI.ApplyFramePos
        DFUI.ApplyFramePos=function(self,f,pos)
            if f==buff then return false end
            return apply(self,f,pos)
        end
        E:Commit()
        DFUI.ApplyFramePos=apply
        assert(not I.mode and cfg.x==-44 and cfg.y==-120 and not DFUI_FRAMEPOS.DFUI_BuffBar_Buffs)
        near(buff:GetLeft(),690) near(meter.f:GetLeft(),1036)
        I:Open("editor")
        E:Select(E.byId.DFUI_BuffBar_Buffs) E:Change(460,80)
        E:Select(E.byId.DFUI_MeterWindow1) E:Change(740,350)
        E:Commit()
        assert(not I.mode and DFUI_FRAMEPOS.DFUI_BuffBar_Buffs and not DFUI_FRAMEPOS.DFUI_MeterWindow1)
        assert(cfg.x==-340 and cfg.y==-350 and cfg.width==200 and cfg.height==104)
        assert(m.windows[2].cfg.y==-240 and m.windows[2].cfg.visibility==4 and m.windows[3].cfg.y==-360)
        buff:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
        DFUI:RestoreFramePositions() m:Place(m.windows[1])
        near(buff:GetLeft(),460) near(debuff:GetTop(),618) near(weapon:GetTop(),548)
        near(m.windows[1].frame:GetLeft(),740) near(m.windows[1].frame:GetTop(),418)
        local ui=DFUI.tempDB["GUI-Dragonflight"]
        local oldFont=ui.guiFontScale
        local count=0
        local side=spatial(newFrame("MultiBarLeft",1140,145,36,450))
        local oldLayouts=DFUI.PreviewBarLayout
        DFUI.PreviewBarLayout={[side]=noop}
        for _,res in ipairs({"1366x768","1920x1080","2560x1440","3440x1440"}) do
            mode=res
            for _,scale in ipairs({1,.8}) do
                value=scale
                for step=7,15 do
                    ui.guiFontScale=step/10
                    DFUI:RestoreFramePositions()
                    for _,win in ipairs(m.windows) do m:Place(win) end
                    I:Open("editor")
                    checkCloseButtons()
                    assert(E.samples[6] and E.samples[7])
                    E:Select(E.byId.MultiBarLeft)
                    local slider=E.sliders[1]
                    assert(slider.anchorTarget==E.quick and E.inspector.lock.anchorTarget==E.inspector and slider.thumb.anchorTarget==slider)
                    assert(E.quick.x>=0 and E.quick.x+E.quick.width<=E.sw and -E.quick.y+E.quick.height<=E.sh)
                    local bar=E.byId.DFUI_BuffBar_Buffs
                    local win=E.byId.DFUI_MeterWindow1
                    near(win.x+win.w,E.sw+cfg.x)
                    for _,item in ipairs({bar,win}) do
                        assert(item.box:IsShown() and item.box.anchorTarget==UIParent)
                        local x=item.x
                        E:Select(item) E:Key("LEFT") near(item.x,x-E.pixel)
                        E:Undo() near(item.x,x)
                    end
                    E:Preview(true) assert(not win.box:IsShown() and not bar.box:IsShown())
                    E:Preview(false) assert(win.box:IsShown() and bar.box:IsShown())
                    I:Close()
                    assert(cfg.x==-340 and cfg.y==-350 and cfg.width==200 and cfg.height==104)
                    count=count+1
                end
            end
        end
        mode,value="1280x768",1
        DFUI:RestoreFramePositions() m:Place(m.windows[1])
        I:Open("editor")
        local group=E.byId.DFUI_BuffBar_Buffs
        E:Select(group)
        call(group.box,"OnMouseWheel",-1)
        near(buff:GetScale(),.95)
        local stats=E.byId.DFUI_MeterWindow1
        E:Select(stats)
        call(stats.box,"OnMouseWheel",-1)
        near(stats.f:GetScale(),.95)
        E:Commit()
        assert(not I.mode)
        near(cfg.hudScale,.95)
        buff:SetScale(1) weapon:SetScale(1) debuff:SetScale(1) stats.f:SetScale(1)
        DFUI:RestoreFramePositions() m:Place(m.windows[1])
        near(buff:GetScale(),.95) near(weapon:GetScale(),.95) near(debuff:GetScale(),.95)
        near(stats.f:GetScale(),.95)
        log("PASS editor controls + buff + meter",GetLocale(),count)
        ui.guiFontScale=oldFont
        MultiBarLeft,DFUI.PreviewBarLayout=nil,oldLayouts
        mode,value="1280x768",1
        m.windows,m.db,m.free,m.current,m.overall=windows,db,free,current,overall
        BuffButton0=oldBuff
        DFUI_BuffBar_Buffs,DFUI_BuffBar_Debuffs,DFUI_BuffBar_Weapons=nil,nil,nil
        DFUI_FRAMEPOS,DFUI_CUR_PROFILE={},{}
        log("PASS editor: side controls, aura group, three anonymous meters, hidden preview, undo, cancel, commit and restore")
    end
    local bar=spatial(newFrame("DFUI_ShapeshiftBar",360,512,360,36))
    DFUI.newShapeshiftBar=bar
    local oldForms=GetNumShapeshiftForms
    local oldBar=DFUI.PreviewBarLayout
    GetNumShapeshiftForms=function() return 3 end
    DFUI.PreviewBarLayout={}
    local positions={}
    for i=1,3 do
        local b=newFrame("ShapeshiftButton"..i,0,0,32,32)
        local j=i
        function b:GetScale() return bar:GetScale() end
        b.GetEffectiveScale=b.GetScale
        function b:GetLeft() return bar:GetLeft()+positions[j].x end
        function b:GetRight() return self:GetLeft()+32 end
        function b:GetTop() return bar:GetTop()-positions[j].y end
    end
    DFUI.PreviewBarLayout[bar]=function(scale,gap,grid,cols)
        bar:SetScale(scale)
        for i=1,3 do positions[i]={x=115+math.mod(i-1,cols)*(32+gap),y=2+math.floor((i-1)/cols)*(32+gap)} end
    end
    local db=DFUI.tempDB.Bars
    local scale,gap=db.shapeshiftScale,db.shapeshiftSpacing
    db.shapeshiftScale=1 db.shapeshiftSpacing=6
    DFUI.PreviewBarLayout[bar](1,6,nil,10)
    start()
    local a=E.byId.DFUI_ShapeshiftBar
    E:Select(a)
    near(a.w,108) near(a.h,32) near(a.x,475)
    call(E.major,"OnClick") near(a.x+a.w/2,E.sw/2)
    E:Undo() near(a.x,475)
    call(E.sliders[1].more,"OnClick")
    near(a.w,111) near(a.gap*a.value,6)
    E:Undo()
    E:Adjust("cols",1)
    near(a.w,32) near(a.h,108)
    E:Change(570,411)
    E:Commit()
    assert(not I.mode and DFUI_FRAMEPOS.DFUI_ShapeshiftBar.ox==455)
    DFUI.PreviewBarLayout[bar](1,6,nil,10)
    DFUI:RestoreFramePositions()
    start() a=E.byId.DFUI_ShapeshiftBar
    near(a.w,32) near(a.h,108) near(a.x,570) near(a.y,411)
    E:Select(a)
    E:Adjust("gap",12) I:Close()
    near(positions[3].y,78) near(bar:GetLeft(),455)
    db.shapeshiftScale,db.shapeshiftSpacing=scale,gap
    DFUI.newShapeshiftBar=nil GetNumShapeshiftForms=oldForms
    DFUI.PreviewBarLayout=oldBar
    for i=1,3 do _G["ShapeshiftButton"..i]=nil end
    DFUI_FRAMEPOS,DFUI_CUR_PROFILE=savedPositions,savedProfile
    GetCVar=oldGet
    log("PASS layout: nine saved pins, four resolutions, three stance buttons, scale, spacing, column reload and child offset")
end

local keys={ACTIONBUTTON1={"1","CTRL-1"},ASSISTTARGET={"F"},TOGGLEWORLDMAP={"M"}}
local saves,writes,scope,fail=0,0,1
function GetCurrentBindingSet() return scope end
function GetBindingKey(cmd) return unpack(keys[cmd] or {}) end
function GetBindingAction(key)
    for cmd,ks in pairs(keys) do for _,k in ipairs(ks) do if k==key then return cmd end end end
    return ""
end
function GetNumBindings() return 2 end
function GetBinding(i) return i==1 and "ASSISTTARGET" or "TOGGLEWORLDMAP" end
function SetBinding(key,cmd)
    writes=writes+1
    if fail==key then return false end
    local old=keys[GetBindingAction(key)]
    if old then table.remove(old,old[1]==key and 1 or 2) end
    if cmd then keys[cmd]=keys[cmd] or {} table.insert(keys[cmd],key) end
    return true
end
local function copyKeys(src)
    local dst={}
    for cmd,values in pairs(src) do dst[cmd]={unpack(values)} end
    return dst
end
local savedKeys={[1]=copyKeys(keys)}
local failSave,failLoad
function LoadBindings(which)
    if which==failLoad then return false end
    if which==0 then keys={ACTIONBUTTON1={"1"},TOGGLEWORLDMAP={"M"}}
    else keys=copyKeys(savedKeys[which] or savedKeys[1]) end
end
function SaveBindings(which)
    assert(which==1 or which==2)
    if which==failSave then return false end
    if scope==2 and which==1 then savedKeys[2]=nil end
    scope=which savedKeys[which]=copyKeys(keys) saves=saves+1
end
local a1=newFrame("ActionButton1",82,560,36,36)
local a2=newFrame("ActionButton2",122,560,36,36)
for _,button in ipairs({a1,a2}) do
    button.DFUI_KeybindText=button:CreateFontString(nil,"OVERLAY","GameFontNormal")
end
local slots={[1]="寒冰箭"}
function ActionButton_GetPagedID(b) return b==a1 and 1 or 2 end
function HasAction(i) return slots[i]~=nil end
function GetActionText(i) return slots[i] end
function GetActionTexture(i) return "icon" end
a1:Hide() a2:Hide()
SlashCmdList.DFUIBIND()
assert(not I.mode and writes==0 and keys.ASSISTTARGET[1]=="F")
a1:Show() a2:Show()
SlashCmdList.DFUIBIND()
assert(I.mode==B and not B.current and not B.search and not B.rows and not B.columns and not B.full)
assert(B.panel.width==450 and B.panel.height==250 and B.panel.x==0 and B.panel.y==150)
assert(B.save.x==-134 and B.defaults.x==0 and B.cancel.x==134)
assert(B.save.width==108 and B.defaults.width==136 and B.cancel.width==108 and B.save.height==24)
assert(B.guide:IsVisible() and B.step==1 and not B.instruction:IsShown())
assert(B.steps[1]:GetText()==DFUI.L("指向技能、背包、微型菜单或翻页按钮。"))
assert(string.find(B.steps[2]:GetText(),"+F",1,true))
assert(B.steps[3]:GetText()==DFUI.L("可连续改键，最后点「确定」保存。"))
assert(B.escape:GetText()==DFUI.L("指向图标按 Esc 清除主键，移开后按 Esc 取消更改。"))
assert(not B.output:IsShown() and B.divider:IsShown() and B.divider.y==B.output.y)
assert(B.header.text.anchorPoint=="CENTER" and B.header.text.fontSize==DFUI.Typography.section)
assert(B.header:GetScript("OnDragStart")==B.panel:GetScript("OnDragStart"))
assert(B.header:GetScript("OnDragStop")==B.panel:GetScript("OnDragStop"))
assert(string.find(B.escape:GetText(),GetLocale()=="frFR" and "Échap" or "Esc",1,true))
do
    local focus
    function GetMouseFocus() return focus end
    function B.character:GetChecked() return self.checked end
    function B.character:SetChecked(value) self.checked=value end
    do
        local owner,description
        local savedOwner,savedOwned,savedLine=GameTooltip.SetOwner,GameTooltip.IsOwned,GameTooltip.AddLine
        function GameTooltip:SetOwner(button) owner=button end
        function GameTooltip:IsOwned(button) return owner==button end
        function GameTooltip:AddLine(text) description=text end
        call(B.header,"OnEnter")
        assert(GameTooltip:IsShown() and owner==B.header and description==DFUI.L("拖动标题栏可移动窗口。"))
        call(B.header,"OnLeave")
        assert(not GameTooltip:IsShown())
        call(B.character,"OnEnter")
        assert(GameTooltip:IsShown() and description==DFUI.L("勾选后只修改本角色的按键。取消勾选则使用账号共用按键。"))
        call(B.character,"OnLeave")
        assert(not GameTooltip:IsShown())
        GameTooltip.SetOwner,GameTooltip.IsOwned,GameTooltip.AddLine=savedOwner,savedOwned,savedLine
    end
    local ui=DFUI.tempDB["GUI-Dragonflight"]
    local oldFont,oldCVar=ui.guiFontScale,GetCVar
    local count=0
    for _,res in ipairs({{"1366x768",1},{"1920x1080",.8},{"2560x1440",.87},{"3440x1440",.64}}) do
        GetCVar=function(k)
            if k=="gxResolution" then return res[1] end
            if k=="uiScale" then return tostring(res[2]) end
            return "1"
        end
        for step=7,15 do
            ui.guiFontScale=step/10
            I:Close() I:Open("binding")
            local w,h=DFUI:GetScreenSizeFor(UIParent)
            assert(B.panel.anchorPoint=="CENTER" and B.panel.width<=w and h/2-B.panel.y-B.panel.height/2>=11)
            assert(B.save.x+B.save.width/2+12==-B.defaults.width/2 and B.cancel.x-B.cancel.width/2-12==B.defaults.width/2)
            for _,button in ipairs({B.save,B.defaults,B.cancel}) do
                assert(button.y==B.save.y and button.height==24 and button.label.fontSize<=DFUI.Typography.body)
                assert(B.panel.height/2+button.y-button.height/2>=32)
                assert(B.panel.width/2-math.abs(button.x)-button.width/2>=32)
            end
            local c=B.character
            local left,right=c.x-c.width/2,c.x+c.width/2+c.label.x+c.label:GetStringWidth()
            assert(math.abs(left+right)<=1 and left>=-200 and right<=200)
            assert(c.y-c.height/2>=B.save.y+B.save.height/2+5)
            for i,row in ipairs(B.steps) do
                local n=B.numbers[i]
                assert(n:IsVisible() and n:GetText()==i.."." and n.y==row.y)
                assert(row.x==B.steps[1].x and row.width==B.steps[1].width)
                assert(row.x-row.width/2-(n.x+n.width/2)==8)
                assert(n.x-n.width/2==-(row.x+row.width/2) and row.x+row.width/2<=200)
            end
            local edge=28
            assert(B.divider:IsShown() and not B.output:IsShown())
            for _,row in ipairs({B.steps[1],B.steps[2],B.steps[3],B.output,B.escape}) do
                assert((row==B.output or row:IsVisible()) and row.width<=400 and -row.y-row.height/2>=edge)
                edge=-row.y+row.height/2
            end
            assert(edge<=125-B.character.y-16 and B.step==1)
            call(B.defaults,"OnClick")
            assert(B.prompt and not B.defaults:IsShown() and not B.output:IsShown())
            assert(B.save.x==-B.cancel.x and B.cancel.x-B.save.x-B.save.width==12)
            call(B.cancel,"OnClick")
            assert(not B.prompt and B.defaults:IsShown() and B.save.x==-134 and B.cancel.x==134)
            focus=B.boxes[a1] call(I.root,"OnKeyDown","P")
            assert(B.output:IsVisible() and not B.divider:IsShown() and B.output.y==B.divider.y)
            assert(a1.DFUI_KeybindText:GetText()=="P" and GetBindingAction("P")=="ACTIONBUTTON1" and savedKeys[1].ACTIONBUTTON1[1]=="1")
            assert(B.step==3 and string.find(B.output:GetText(),"1 → P",1,true))
            local result=B.output:GetText()
            focus=B.save call(B.view,"OnUpdate")
            assert(not B.current and B.step==3 and B.output:GetText()==result)
            focus=nil call(B.cancel,"OnClick")
            assert(a1.DFUI_KeybindText:GetText()=="1" and not I.mode and saves==0 and GetBindingAction("P")=="")
            count=count+1
        end
    end
    ui.guiFontScale,GetCVar=oldFont,oldCVar
    log("PASS quick binding bounds and HUD preview",GetLocale(),count)
    I:Open("binding")
    call(I.root,"OnKeyDown","Z")
    assert(not B.current and B.pending.ACTIONBUTTON1[1]=="1")
    assert(B.step==1 and B.output:GetText()==DFUI.L("请先指向一个可绑定的按钮，等它亮起。"))
    -- The dialog appeared under the cursor. No OnEnter was dispatched.
    focus=B.boxes[a1]
    call(B.view,"OnUpdate")
    assert(B.hover.button==a1 and B.hover.name==slots[1] and GameTooltip:IsShown())
    assert(B.step==2 and string.find(B.output:GetText(),slots[1],1,true))
    assert(B.output.fontSize==DFUI.Typography.body)
    assert(string.find(B.output:GetText(),DFUI.L("当前按键"),1,true))
    -- Move before the next update. Bind the new slot, not the previous one.
    focus=a2
    call(I.root,"OnKeyDown","Z")
    assert(B.pending.ACTIONBUTTON1[1]=="1" and B.pending.ACTIONBUTTON2[1]=="Z")
    assert(a2.DFUI_KeybindText:GetText()=="Z" and GetBindingAction("Z")=="ACTIONBUTTON2")
    assert(string.find(B.output:GetText(),"Z",1,true) and not B.prompt)
    call(I.root,"OnKeyDown","ESCAPE")
    assert(I.mode==B and B.pending.ACTIONBUTTON2[1]=="")
    a2:Hide() call(I.root,"OnKeyDown","P") a2:Show()
    assert(not B.hover and B.pending.ACTIONBUTTON2[1]=="")
    focus=B.boxes[a1]
    call(focus,"OnEnter")
    focus=B.panel
    call(I.root,"OnKeyDown","Z")
    assert(not B.current and B.pending.ACTIONBUTTON1[1]=="1" and not GameTooltip:IsShown())
    local oldOver=MouseIsOver
    function MouseIsOver(b) return b==a2 end
    focus=I.root
    call(I.root,"OnKeyDown","U")
    assert(B.hover.button==a2 and B.pending.ACTIONBUTTON2[1]=="U")
    MouseIsOver=oldOver
    focus=B.boxes[a2]
    call(focus,"OnMouseWheel",-1)
    assert(B.pending.ACTIONBUTTON2[1]=="MOUSEWHEELDOWN")
    call(focus,"OnMouseDown","Button4")
    assert(B.pending.ACTIONBUTTON2[1]=="BUTTON4" and a2.DFUI_KeybindText:GetText()=="M4")
    focus=nil
    call(I.root,"OnKeyDown","ESCAPE")
    assert(not I.mode and saves==0 and GetBindingAction("BUTTON4")=="" and not GameTooltip:IsShown())
    -- Cancel a native grid revealed for an empty slot and restore its counter.
    local sg,hg=ActionButton_ShowGrid,ActionButton_HideGrid
    a2.showgrid=0 a2:Hide()
    function ActionButton_ShowGrid(b) b.showgrid=b.showgrid+1 b:Show() end
    function ActionButton_HideGrid(b) b.showgrid=b.showgrid-1 b:Hide() end
    I:Open("binding")
    assert(a2:IsShown() and a2.showgrid==1 and B.hit[a2])
    I:Close()
    assert(not a2:IsShown() and a2.showgrid==0)
    a2.showgrid=nil a2:Show()
    ActionButton_ShowGrid,ActionButton_HideGrid=sg,hg
    log("PASS quick binding: single dialog, grid, stationary cursor, rapid switch, hidden/covered HUD, wheel and mouse")
    keys.JUMP={"SPACE"}
    I:Open("binding",a1)
    slots[1]="冰霜新星"
    B:Capture("SPACE")
    assert(B.prompt and string.find(B.cancelHint:GetText(),slots[1],1,true))
    assert(not B.guide:IsVisible() and B.instruction:IsVisible())
    assert(B.output:IsVisible() and -B.output.y-B.output.height/2>=-B.cancelHint.y+B.cancelHint.height/2)
    assert(B.save.x==-60 and B.cancel.x==60 and not B.character:IsShown())
    slots[1]="寒冰箭"
    B:Confirm(true)
    assert(not B.prompt and B.pending.ACTIONBUTTON1[1]=="1" and B.pending.JUMP[1]=="SPACE")
    assert(B.guide:IsVisible() and not B.instruction:IsShown())
    B:Capture("SPACE") B:Confirm(false)
    assert(not B.prompt and B.pending.JUMP[1]=="SPACE")
    B:Capture("SPACE") B:Confirm(true)
    assert(B.pending.ACTIONBUTTON1[1]=="SPACE" and B.pending.JUMP[1]=="")
    I:Close()
    assert(GetBindingAction("SPACE")=="JUMP")
    I:Open("binding",a2)
    assert(B.current.button==a2)
    call(I.root,"OnKeyDown","F")
    assert(B.pending.ACTIONBUTTON2[1]=="F" and B.pending.ASSISTTARGET[1]=="" and GetBindingAction("F")=="ACTIONBUTTON2")
    B:Key("ESCAPE") assert(not I.mode and saves==0 and GetBindingAction("F")=="ASSISTTARGET")
    I:Open("binding",a2)
    I.editing=B.character
    call(I.root,"OnKeyDown","P")
    I.editing=nil
    assert(B.pending.ACTIONBUTTON2[1]=="")
    shift=true B:Key("Z") shift=false
    assert(B.pending.ACTIONBUTTON2[1]=="SHIFT-Z")
    B:Key("F")
    B:Commit()
    assert(GetBindingAction("F")=="ACTIONBUTTON2" and GetBindingAction("SHIFT-Z")=="")
    assert(GetBindingAction("M")=="TOGGLEWORLDMAP" and not keys.ASSISTTARGET[1] and saves==1 and not I.mode)
    I:Open("binding",a1)
    fail="P" B:Capture("P")
    assert(I.mode==B and saves==1 and keys.ACTIONBUTTON1[1]=="1" and keys.ACTIONBUTTON1[2]=="CTRL-1")
    fail=nil B:Capture("P")
    scope=2 B:Commit() assert(saves==1)
    scope=1 focus=a2 B:Key("G") focus=nil
    SetBinding("P","UNRELATED") B:Commit()
    assert(saves==1 and GetBindingAction("P")=="UNRELATED")
    fireEvent(I.root,"PLAYER_REGEN_DISABLED") assert(not I.mode)
    assert(GetBindingAction("P")=="UNRELATED" and GetBindingAction("F")=="ACTIONBUTTON2" and GetBindingAction("G")=="")
    LoadBindings(1)
    I:Open("binding")
    focus=B.boxes[a1] call(I.root,"OnKeyDown","F")
    assert(a1.DFUI_KeybindText:GetText()=="F" and a2.DFUI_KeybindText:GetText()=="")
    focus=B.save call(B.view,"OnUpdate")
    assert(not B.current)
    call(B.save,"OnClick")
    assert(saves==2 and keys.ACTIONBUTTON1[1]=="F" and keys.ACTIONBUTTON1[2]=="CTRL-1" and not keys.ACTIONBUTTON2[1])
    I:Open("binding")
    focus=B.boxes[a1] call(I.root,"OnKeyDown","ESCAPE")
    assert(B.pending.ACTIONBUTTON1[1]=="CTRL-1" and B.pending.ACTIONBUTTON1[2]=="")
    I:Close() assert(GetBindingAction("F")=="ACTIONBUTTON1")
    focus=nil
    log("PASS: primary slot, retained secondary, conflicts, scope guard, rollback, foreign changes, save after leaving HUD")
    I:Open("binding")
    call(B.defaults,"OnClick")
    assert(B.prompt and GetBindingAction("F")=="ACTIONBUTTON1")
    call(B.cancel,"OnClick")
    assert(not B.prompt and saves==2 and GetBindingAction("F")=="ACTIONBUTTON1")
    -- The account map is saved before the character set is loaded.
    B.character:SetChecked(true) call(B.character,"OnClick")
    assert(not B.prompt and scope==2 and saves==4 and savedKeys[2].ACTIONBUTTON1[1]=="F")
    focus=a1 B:Key("K") focus=nil
    call(B.save,"OnClick")
    assert(not I.mode and scope==2 and saves==5 and savedKeys[2].ACTIONBUTTON1[1]=="K")
    I:Open("binding")
    assert(B.character:GetChecked())
    B.character:SetChecked(false) call(B.character,"OnClick")
    assert(B.prompt and B.character:GetChecked() and scope==2 and saves==5)
    call(B.cancel,"OnClick")
    assert(B.character:GetChecked() and GetBindingAction("K")=="ACTIONBUTTON1")
    failLoad=1
    B.character:SetChecked(false) call(B.character,"OnClick") call(B.save,"OnClick")
    assert(B.character:GetChecked() and scope==2 and saves==5 and savedKeys[1].ACTIONBUTTON1[1]=="F")
    failLoad=nil
    B.character:SetChecked(false) call(B.character,"OnClick") call(B.save,"OnClick")
    assert(I.mode==B and scope==1 and saves==6 and not B.character:GetChecked() and not savedKeys[2])
    assert(GetBindingAction("F")=="ACTIONBUTTON1" and GetBindingAction("K")=="")
    -- Failed writes do not change the persistent map.
    failSave=1
    call(B.defaults,"OnClick") call(B.save,"OnClick")
    assert(GetBindingAction("F")=="ACTIONBUTTON1" and saves==6)
    focus=a1 B:Key("P") focus=nil B:Commit()
    assert(I.mode==B and savedKeys[1].ACTIONBUTTON1[1]=="F")
    failSave=nil
    B.character:SetChecked(true) call(B.character,"OnClick")
    assert(B.prompt and not B.character:GetChecked() and saves==6)
    B:Confirm(false)
    assert(GetBindingAction("P")=="ACTIONBUTTON1" and scope==1)
    B.character:SetChecked(true) call(B.character,"OnClick") B:Confirm(true)
    assert(saves==8 and scope==2 and savedKeys[1].ACTIONBUTTON1[1]=="P" and savedKeys[2].ACTIONBUTTON1[1]=="P")
    call(B.defaults,"OnClick") call(B.save,"OnClick")
    assert(I.mode==B and saves==9 and savedKeys[2].ACTIONBUTTON1[1]=="1" and not B.lastChange)
    focus=a1 B:Key("R") focus=nil
    call(B.cancel,"OnClick")
    assert(not I.mode and saves==9 and GetBindingAction("1")=="ACTIONBUTTON1" and GetBindingAction("R")=="")
    I:Open("binding")
    B.character:SetChecked(false) call(B.character,"OnClick") B:Confirm(true)
    assert(GetBindingAction("P")=="ACTIONBUTTON1")
    call(B.defaults,"OnClick") call(B.save,"OnClick")
    focus=a1 B:Key("X") focus=nil
    fireEvent(I.root,"PLAYER_REGEN_DISABLED")
    assert(not I.mode and scope==1 and saves==11 and GetBindingAction("1")=="ACTIONBUTTON1" and GetBindingAction("X")=="")
    log("PASS: immediate scope/default confirmations, distinct account and character sets, failures, cancel and combat")
    do
        local targets={
            {"MainMenuBarBackpackButton","TOGGLEBACKPACK"},{"CharacterBag0Slot","TOGGLEBAG4"},
            {"CharacterBag1Slot","TOGGLEBAG3"},{"CharacterBag2Slot","TOGGLEBAG2"},
            {"CharacterBag3Slot","TOGGLEBAG1"},{"KeyRingButton","TOGGLEKEYRING"},
            {"CharacterMicroButton","TOGGLECHARACTER0"},{"SpellbookMicroButton","TOGGLESPELLBOOK"},
            {"TalentMicroButton","TOGGLETALENTS"},{"QuestLogMicroButton","TOGGLEQUESTLOG"},
            {"SocialsMicroButton","TOGGLESOCIAL"},{"WorldMapMicroButton","TOGGLEWORLDMAP"},
            {"MainMenuMicroButton","TOGGLEGAMEMENU"},{"HelpMicroButton","DFUI_MICRO_HELP"},
            {"DFUIPvPMicroButton","DFUI_MICRO_PVP"},{"DFUILFTMicroButton","DFUI_MICRO_LFT"},
            {"DFUIEBCMicroButton","DFUI_MICRO_RADIO"},
            {"ActionBarUpButton","NEXTACTIONPAGE"},{"ActionBarDownButton","PREVIOUSACTIONPAGE"},
        }
        local count,get,available,help,runBinding=GetNumBindings,GetBinding,DFUI.MicroButtonAvailable,ToggleHelpFrame,RunBinding
        local num,old=table.getn(targets),{}
        GetNumBindings=function() return num end
        GetBinding=function(i) return targets[i][2] end
        ToggleHelpFrame=noop
        DFUI.MicroButtonAvailable=function() return true end
        for i,t in ipairs(targets) do
            old[i]=_G[t[1]]
            local b=newFrame(t[1],i*32,620,26,26)
            function b:IsEnabled() return not self.disabled and 1 or 0 end
            function b:GetCenter() return self.x+13,620 end
            t.button=b
        end
        local shots=0
        RunBinding=function(cmd) assert(cmd=="SCREENSHOT") shots=shots+1 end
        keys.SCREENSHOT={"PRINTSCREEN"}
        keys.TOGGLEGAMEMENU={"ESCAPE","F12"}
        keys.OPENCHAT={"ENTER"}
        keys.MOVEFORWARD={"W"}
        local startSaves=saves
        a1:Hide() a2:Hide()
        local attempts=0
        for _,res in ipairs({{"1366x768",1},{"1920x1080",.8},{"2560x1440",.87},{"3440x1440",.64}}) do
            GetCVar=function(k)
                if k=="gxResolution" then return res[1] end
                if k=="uiScale" then return tostring(res[2]) end
                return "1"
            end
            for step=7,15 do
                ui.guiFontScale=step/10
                I:Open("binding")
                assert(I.mode==B and table.getn(B.actions)==19 and table.getn(I:Actions())==2)
                for i,t in ipairs(targets) do
                    local a=B.hit[t.button]
                    assert(a and a.control and a.command==t[2] and not a.slot and a.box:IsVisible(),t[1])
                    if i==1 then assert(a.art=="backpack") elseif i<=6 then assert(a.art=="bag") end
                    focus=a.box
                    call(B.view,"OnUpdate")
                    assert(B.hover==a and B:Describe(t[2])==a.name and B.step==2)
                    shift=true call(I.root,"OnKeyDown","F"..i) shift=false
                    if t[2]=="TOGGLEGAMEMENU" then assert(B.prompt) B:Confirm(true) end
                    assert(GetBindingAction("SHIFT-F"..i)==t[2] and saves==startSaves,t[1])
                end
                focus=nil B:Key("F12")
                assert(not I.mode and GetBindingAction("ESCAPE")=="TOGGLEGAMEMENU" and saves==startSaves)
                for i,t in ipairs(targets) do assert(GetBindingAction("SHIFT-F"..i)=="" and not B.boxes[t.button]:IsShown()) end
                attempts=attempts+1
            end
        end
        ui.guiFontScale,GetCVar=oldFont,oldCVar
        assert(attempts==36)
        log("PASS: HUD target matrix",GetLocale(),attempts,num)
        I:Open("binding")
        focus=B.boxes[MainMenuBarBackpackButton]
        call(focus,"OnMouseDown","LeftButton") call(focus,"OnMouseDown","RightButton")
        B:Key("LMETA") B:Key("BUTTON1") B:Key("BUTTON2") B:Key("UNKNOWN")
        B:Key("PRINTSCREEN")
        assert(shots==1 and GetBindingAction("PRINTSCREEN")=="SCREENSHOT" and not GetBindingKey("TOGGLEBACKPACK"))
        call(focus,"OnMouseDown","Button31")
        assert(GetBindingAction("BUTTON31")=="TOGGLEBACKPACK")
        B:Key("ENTER") assert(B.prompt and GetBindingAction("ENTER")=="OPENCHAT") B:Key("ESCAPE")
        focus=ActionBarUpButton B:Key("W")
        assert(B.prompt and GetBindingAction("W")=="MOVEFORWARD") B:Confirm(false)
        focus=MainMenuMicroButton B:Key("ESCAPE")
        assert(B.prompt and GetBindingAction("ESCAPE")=="TOGGLEGAMEMENU") B:Confirm(false)
        focus=CharacterBag0Slot B:Key("B")
        focus=B.boxes[WorldMapMicroButton] call(focus,"OnMouseWheel",1)
        focus=ActionBarUpButton B:Key("PAGEUP")
        focus=ActionBarDownButton B:Key("PAGEDOWN")
        B:Commit()
        assert(saves==startSaves+1 and not I.mode)
        LoadBindings(1)
        assert(GetBindingAction("B")=="TOGGLEBAG4" and GetBindingAction("BUTTON31")=="TOGGLEBACKPACK")
        assert(GetBindingAction("MOUSEWHEELUP")=="TOGGLEWORLDMAP" and GetBindingAction("W")=="MOVEFORWARD")
        assert(GetBindingAction("PAGEUP")=="NEXTACTIONPAGE" and GetBindingAction("PAGEDOWN")=="PREVIOUSACTIONPAGE")
        num=18
        DFUI.MicroButtonAvailable=function(i) return i~=7 end
        CharacterBag3Slot:Hide() TalentMicroButton:Disable()
        I:Open("binding")
        assert(not B.hit[ActionBarDownButton] and not B.hit[CharacterBag3Slot] and not B.hit[TalentMicroButton])
        assert(not B.hit[DFUILFTMicroButton] and B.hit[DFUIPvPMicroButton])
        focus=ActionBarUpButton B:Key("P")
        focus=CharacterBag0Slot B:Key("X")
        focus=nil fireEvent(I.root,"PLAYER_REGEN_DISABLED")
        assert(GetBindingAction("PAGEUP")=="NEXTACTIONPAGE" and GetBindingAction("B")=="TOGGLEBAG4")
        assert(GetBindingAction("P")=="" and GetBindingAction("X")=="" and not I.mode)
        for i,t in ipairs(targets) do _G[t[1]]=old[i] end
        GetNumBindings,GetBinding,DFUI.MicroButtonAvailable,ToggleHelpFrame,RunBinding=count,get,available,help,runBinding
        a1:Show() a2:Show()
        log("PASS: 19 HUD targets, hidden, disabled, unavailable, reversed bags, page directions, screenshot, mouse 31, menu and critical prompts")
    end
end

local book=CreateFrame("Frame")
local host=CreateFrame("Frame",nil,book)
local hovered,carrying,picks=nil,false,0
function GetMouseFocus() return hovered end
function CursorHasSpell() return carrying end
function PickupSpell() picks=picks+1 carrying=true end
local spell=CreateFrame("Frame")
spell.spellIndex,spell.bindingID,spell.bookType=1,"寒冰箭1","spell"
spell.highlight=CreateFrame("Frame") spell.highlight:Hide()
function spell:UpdateFeedback() self.highlight:Hide() end
book.spellButtons={spell} book.actionButtons={[a1]=spell.bindingID}
local workerIndex=table.getn(frames)+1
I:Book(book,host)
local worker=frames[workerIndex]
call(worker,"OnShow")
hovered=a1 call(worker,"OnUpdate")
assert(spell.highlight:IsShown())
hovered=nil worker.tick=nil call(worker,"OnUpdate")
assert(not spell.highlight:IsShown())
hovered=a1 worker.tick=nil call(worker,"OnUpdate")
assert(spell.highlight:IsShown())
fireEvent(worker,"UPDATE_BONUS_ACTIONBAR")
assert(not spell.highlight:IsShown())
hovered=nil
LOCK_ACTIONBAR="1" book:PickupAction(spell) assert(picks==0)
LOCK_ACTIONBAR="0" book:PickupAction(spell) assert(picks==1)
hovered=a2 call(worker,"OnUpdate")
slots[2]="寒冰箭" fireEvent(worker,"ACTIONBAR_SLOT_CHANGED",2)
assert(worker.flash and not a2:GetScript("OnReceiveDrag"))
carrying=false
fireEvent(worker,"PLAYER_REGEN_DISABLED")
assert(not worker.flash and not spell.highlight:IsShown())
worker.tick=nil hovered=a2 call(worker,"OnUpdate")
assert(not spell.highlight:IsShown())
book:BindAction(spell)
assert(B.current.button==a1) I:Close()
book.actionButtons[a2]=spell.bindingID
book:BindAction(spell) assert(not B.current) B:Capture("X") assert(GetBindingAction("X")=="")
I:Close()
log("PASS: spellbook reverse highlight, lock, native pickup, placement flash, single and multiple binding targets")
-- A settings page can open the editor on its own frame.
do
    local a=I:OpenAt(target)
    assert(I.mode==E and a and E.selected==a and a.f==target)
    I:Close()
    assert(not I.mode)
    assert(not I:OpenAt(CreateFrame("Frame")) and I.mode==E and not E.selected)
    I:Close()
    assert(not I.mode)
end
log("PASS: editor opens on a named frame")
do
    local bar=I:OpenAt(DFUI.mainBar)
    assert(bar and E.quickBind:IsVisible() and E.quickBind.text:GetText()==DFUI.L("快捷绑定"))
    E:Select(E.byId.PlayerFrame)
    assert(not E.quickBind:IsShown())
    E:Select(bar)
    call(E.inspector.lock,"OnClick")
    assert(E.meta.locks[bar.id] and E.quickBind:IsVisible() and -E.quickBind.y+E.quickBind:GetHeight()<=-E.freeze.y)
    call(E.quickBind,"OnClick")
    assert(I.mode==B)
    call(B.cancel,"OnClick")
    assert(I.mode==E and not I.editing and E.selected==bar and E.meta.locks[bar.id])
    E:Undo()
    assert(not E.meta.locks[bar.id])
    local origin={frameID=bar.id}
    I.settingsOrigin=origin
    local x=bar.x
    E:Key("RIGHT")
    local draft,history=bar.x,E.history
    assert(draft~=x and history[1])
    local old=saves
    combat=true call(E.quickBind,"OnClick") combat=false
    assert(I.mode==E and E.view:IsShown())
    a1:Hide() a2:Hide()
    call(E.quickBind,"OnClick")
    assert(I.mode==E and E.view:IsShown() and E.selected==bar)
    a1:Show() a2:Show()
    call(E.position.xInput,"OnEditFocusGained")
    call(E.quickBind,"OnClick")
    assert(I.mode==B and not E.view:IsShown() and not B.current and not I.editing)
    hovered=nil
    call(I.root,"OnKeyDown","ESCAPE")
    assert(I.mode==E and E.view:IsShown() and I.settingsOrigin==origin and saves==old)
    call(E.quickBind,"OnClick")
    hovered=B.boxes[a2] call(I.root,"OnKeyDown","F10")
    hovered=B.save call(B.view,"OnUpdate") call(B.save,"OnClick")
    hovered=nil
    assert(saves==old+1 and GetBindingAction("F10")=="ACTIONBUTTON2")
    assert(I.mode==E and E.selected==bar and E.history==history and bar.x==draft and I.settingsOrigin==origin)
    E:Undo() assert(bar.x==x)
    I.settingsOrigin=nil
    E:Key("RIGHT")
    call(E.quickBind,"OnClick")
    hovered=a2 call(I.root,"OnKeyDown","F11")
    hovered=nil
    combat=true fireEvent(I.root,"PLAYER_REGEN_DISABLED") combat=false
    assert(not I.mode and not I.root:IsShown() and not I.bindingFromEditor and not E.items and E.paused)
    assert(GetBindingAction("F11")=="" and saves==old+1)
    I:Open("editor") E:ResumeMoves()
    assert(not E.paused and E.byId.DFUI_MainBar.x==draft)
    I:Close()
    I:Open("binding") assert(B.panel:IsVisible() and not B.current) I:Close()
    log("PASS: bar quick binding restores selection, undo, origin and combat draft")
end
