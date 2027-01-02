-- Offline only. Load both real screens into the same Lua state and click
-- the controls players use, including the escape proxy and confirmation UI.
local log=print
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local function click(b)
    assert(b and b:IsShown() and b:GetScript("OnClick"),"unavailable button")
    local parent=b:GetParent()
    while parent and parent~=UIParent do
        assert(parent:IsShown(),"ancestor of clicked control is hidden")
        parent=parent:GetParent()
    end
    fire(b,"OnClick")
end
local I=DFUI.Interaction
local E=I.editor
local create=CreateFrame
function CreateFrame(kind,name,parent)
    local frame=create(kind,name,parent)
    if name=="DFUIInteractionLayer" then
        function frame:EnableKeyboard(on) self.keyboard=on end
        function frame:EnableMouse(on) self.mouse=on end
    end
    return frame
end
local combat=false
function UnitAffectingCombat() return combat end
function GetCursorPosition() return 0,0 end
IsShiftKeyDown=noop IsAltKeyDown=noop IsControlKeyDown=noop
local player=CreateFrame("Frame","PlayerFrame",UIParent)
player:SetWidth(180) player:SetHeight(62)
player:SetPoint("TOPLEFT",UIParent,"TOPLEFT",300,-330)
function player:GetPoint() return self.anchor,self.relative,self.point,self.x,self.y end
-- Commit re-anchors TOPLEFT previews to a screen edge. Resolve both anchors
-- before comparing the actual rectangle, not the raw SetPoint offsets.
local function horizontal(p)
    if string.find(p,"LEFT") then return 0 elseif string.find(p,"RIGHT") then return 1 end
    return .5
end
local function vertical(p)
    if string.find(p,"BOTTOM") then return 0 elseif string.find(p,"TOP") then return 1 end
    return .5
end
function player:GetTop()
    return 768*vertical(self.point)/self:GetScale()+self.y+(1-vertical(self.anchor))*self.h
end
function player:GetLeft()
    return 1366*horizontal(self.point)/self:GetScale()+self.x-horizontal(self.anchor)*self.w
end
function player:GetBottom() return self:GetTop()-self.h end
function player:GetRight() return self:GetLeft()+self.w end
local n=table.getn(frames)
run("Frames")
event="PLAYER_ENTERING_WORLD" fire(frames[n+1],"OnEvent") event=nil
local px,py=player:GetLeft(),player:GetTop()
local function keys(key)
    arg1=key fire(I.root,"OnKeyDown") arg1=nil
end
local function settings(on)
    for _,frame in ipairs({base.mainFrame,base.titleFrame,W.escape}) do
        assert(frame:IsShown()==on,"orphan settings window or escape capture")
    end
    if on then assert(not I.mode and not I.root:IsShown() and not I.root.keyboard and not I.root.mouse) end
end
local function edit()
    click(W.editor)
    settings(false)
    assert(I.mode==E and I.root:IsShown() and E.tools:IsShown())
    assert(I.root.keyboard and I.root.mouse)
    assert(E.tools:GetWidth()==510 and E.layoutRegion:GetWidth()==220)
    assert(E.layoutRegion:GetHeight()==50 and E.layoutRegion.x==20 and E.layoutRegion.y==-35)
    assert(E.back.x==15 and E.saveButton.x==275 and E.saveButton:GetWidth()==220)
    assert(E.back.label:GetText()==DFUI.L("撤销所有变更"))
    assert(E.optionsBorder:IsShown() and E.optionsBorder:GetWidth()==502 and E.optionsBorder:GetHeight()==E.tools:GetHeight()-215)
    assert(E.tools:GetHeight()+E.saveButton.y-E.saveButton:GetHeight()==16)
    local last={}
    for _,b in ipairs(E.choices) do
        if b:IsShown() then
            local top=-b.y
            assert((b.x==20 or b.x==255) and b.areaGlow:GetWidth()==(b==E.choices[4] and 120 or 225))
            assert(top>=160 and b:GetHeight()==32 and top+32<=-E.listToggle.y)
            assert(not last[top] or last[top]~=b.x)
            last[top]=b.x
        end
    end
end
do
    local n=0
    for _,b in pairs(W.objectButtons) do
        n=n+1
        assert(b:GetWidth()==187 and b:GetHeight()==20 and -b.y+20<=W.rail:GetHeight())
    end
    assert(n==16 and W.objectTitle:GetText()==DFUI.Presets.L("首页") and table.getn(W.dashboard.links)==10)
    local buttons=W.objectButtons
    local sw=buttons["SuperWoW"]
    assert(sw.y==buttons["模块开关"].y-22 and buttons.Nampower.y==sw.y-22)
    assert(buttons.UnitXP.y==sw.y-44 and buttons["诊断"].y==sw.y-66)
    local look=buttons["文字与缩放"]
    assert(look.y==buttons["小地图"].y-22 and buttons["通用界面"].y==look.y-22)
    assert(W.buttons["界面与功能"].y>look.y and look.y>W.buttons["其他"].y)
    assert(not W.folders["文字与缩放"] and table.getn(W.folders["通用界面"])==4)
    click(look)
    assert(W.current.name=="文字与缩放" and look.marker:IsShown() and not W.categories:IsShown())
    assert(W.visible[1].group.name=="全局外观" and not buttons["通用界面"].marker:IsShown())
    click(buttons["通用界面"])
    assert(not look.marker:IsShown() and W.categories:IsShown())
    click(buttons["概览"])
    for i,target in ipairs({"玩家","姓名板","团队","施法条","拾取与投骰","配置窗口","动作条","背包","聊天","辅助功能"}) do
        click(W.dashboard.links[i])
        assert(W.objectButtons[target] or W.folders[target])
        assert(W.current.name==target or target=="姓名板" and W.current.name=="完整姓名板",target)
        click(W.objectButtons["概览"])
    end
    click(W.objectButtons["玩家"])
    assert(W.categories:IsShown() and W.categories.menu:IsShown())
    click(W.categories.buttons[3])
    assert(W.current.name=="队伍" and W.objectButtons["玩家"].marker:IsShown())
    W.categories.menu:StepChoice(3)
    assert(W.current.name=="目标的目标" and W.categories.buttons[4].target=="目标的目标")
    local bar=W.categories
    assert(bar.buttons[1].target=="队伍" and bar.buttons[3].target=="宠物")
    click(bar.previous)
    assert(W.current.name=="宠物" and bar.buttons[3].dfSelected)
    click(bar.next)
    assert(W.current.name=="目标的目标" and bar.buttons[4].dfSelected)
    click(W.objectButtons["玩家"])
    assert(W:HUDTarget("Player.frameScale")=="PlayerFrame" and W.hudLinks:IsShown())
    local r=W.rows["Player.classPortrait"]
    assert(r:IsShown() and r:GetWidth()==635 and r.x==10 and r.label.x==37)
    click(r.star)
    click(W.objectButtons["概览"])
    assert(r:IsShown())
    click(r.star)
    assert(not r:IsShown())
    W:Search("Player.")
    assert(S.results[2] and not W.categories:IsShown() and not W.homeFavorites:IsShown())
    fire(S.edit,"OnTabPressed") fire(S.edit,"OnTabPressed")
    assert(W.resultIndex==2 and S.glow:GetParent()==W.visible[2])
    local second=S.results[2]
    fire(S.edit,"OnEnterPressed")
    if W:HUDTarget(second.id) then
        assert(I.mode==E and E.panelOwner.id==W:HUDTarget(second.id))
        I:Close()
        assert(W.searching and S.edit:GetText()=="Player.")
    else
        assert(W.current==W.routes[second.id].object)
        click(W.back)
    end
    click(W.resultBack)
    assert(W.current.name=="概览")
    local oldTime,oldCursor=GetTime,GetCursorPosition
    local tick,x,y=1,300,300
    GetTime=function() return tick end
    GetCursorPosition=function() return x,y end
    local function drag(grip,panel)
        local before=panel:GetScale()
        arg1="LeftButton" fire(grip,"OnMouseDown")
        x=x-100 fire(grip,"OnUpdate") fire(grip,"OnMouseUp")
        assert(panel:GetScale()<before and not grip:GetScript("OnUpdate"))
        arg1=nil
    end
    local function reset(panel)
        tick=tick+2
        arg1="LeftButton"
        for i=1,2 do
            fire(panel,"OnMouseDown") fire(panel,"OnMouseUp") tick=tick+.1
        end
        arg1=nil
    end
    local zoom=base.mainFrame:GetScale()
    drag(W.grip,base.mainFrame)
    assert(base.titleFrame:GetScale()==base.mainFrame:GetScale())
    reset(base.titleFrame)
    assert(base.mainFrame:GetScale()==zoom)
    edit()
    local a=E.byId.PlayerFrame
    local oldX,oldY=a.x,a.y
    assert(E.tools:GetHeight()==373)
    drag(E.sizeGrip,E.tools)
    assert(a.x==oldX and a.y==oldY)
    reset(E.tools)
    assert(E.tools:GetScale()==1)
    click(E.advancedCheck)
    for i,b in ipairs(E.extraChecks) do
        local prev=E[b.optionKey]
        click(b) assert(not E[b.optionKey]~=not prev)
        click(b)
    end
    click(E.advancedCheck)
    E:Select(a)
    E.position.xInput:SetText("340") fire(E.position.xInput,"OnEnterPressed")
    assert(a.x==340 and a.y==oldY and E.tools:GetHeight()==58 and not E.optionsBorder:IsShown())
    keys("RIGHT")
    click(E.inspector.back)
    assert(not E.selected and I.mode==E)
    click(E.back)
    assert(a.x==oldX and a.y==oldY)
    assert(E.back.dfDisabled,"revert all still enabled after restoring the layout")
    E:Undo() assert(a.x==341 and not E.back.dfDisabled)
    E:Undo(true) assert(a.x==oldX)
    E:ClearSelection()
    local oldCVar,oldScale=GetCVar,UIParent.GetEffectiveScale
    local runs=0
    for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        for _,scale in ipairs({1,.8}) do
            GetCVar=function(k)
                if k=="gxResolution" then return res[1].."x"..res[2] end
                if k=="uiScale" then return tostring(scale) end
                return oldCVar(k)
            end
            UIParent.GetEffectiveScale=function() return scale*res[2]/768 end
            E:Viewport()
            local function inside(f)
                local s=f:GetScale()
                assert(f.x>=0 and -f.y>=0 and (f.x+f:GetWidth())*s<=E.sw+.01 and (-f.y+f:GetHeight())*s<=E.sh+.01)
            end
            inside(E.tools)
            click(E.advancedCheck) inside(E.tools)
            assert(E.optionsBorder:IsShown() and E.optionsBorder:GetHeight()==254)
            click(E.advancedCheck)
            assert(E.optionsBorder:GetHeight()==158)
            E:Select(a) inside(E.tools) inside(E.quick)
            click(E.inspector.back)
            runs=runs+1
        end
    end
    GetCVar,UIParent.GetEffectiveScale=oldCVar,oldScale
    E:Viewport()
    keys("ESCAPE") settings(true)
    GetTime,GetCursorPosition=oldTime,oldCursor
    assert(runs==8)
    log("PASS V4.1 navigation, quick links, resize, restore, HUD bounds",runs)
end
log("02 常用设置",W.objectTitle:GetText(),table.getn(W.visible))
edit()
log("07 编辑模式",E.tools:GetWidth())
keys("ESCAPE") settings(true)
DFUI.Interaction=nil
click(W.editor) settings(true)
assert(string.find(W.notice:GetText(),DFUI.L("编辑与绑定模块未加载，请重启游戏后重试。"),1,true))
DFUI.Interaction=I
edit()
E:Select(assert(E.byId.PlayerFrame))
keys("RIGHT") keys("ESCAPE") keys("ESCAPE")
assert(E.page=="exit" and E.exitShade:IsShown() and not E.extra:IsShown())
assert(E.exitDialog.anchor=="CENTER")
keys("ESCAPE") assert(I.mode==E and not E.exitShade:IsShown())
E:Exit() click(E.continueEdit)
assert(I.mode==E and not E.exitShade:IsShown())
E:Exit() click(E.discardEdit)
settings(true)
assert(player:GetLeft()==px and player:GetTop()==py)
log("13 退出编辑，放弃后布局复原")
local function state()
    return DFUI.Tweaks.Clone(DFUI_PlatesCharacter)
end
local baseline=state()
click(W.objectButtons["姓名板"])
assert(A.shown and W.plateTab==1 and W.current.name=="完整姓名板")
assert(table.getn(W.visible)==5 and W.hudLinks:IsShown() and W.tabs[6]:IsShown() and W.rows["full.dfui.plateLayout"]:IsShown())
log("01 姓名板",A.panel:GetWidth(),A.panel:GetHeight(),A.requested)
assert(A.requested==1.7)
local picker=A.pickers.Plate
assert(picker.samplesOnly and table.getn(picker.dfItems)==7)
click(picker)
assert(picker.popup:IsShown())
local picked=0
for _,item in ipairs(frames) do
    if item.parent==picker.popup and item.itemText then
        picked=picked+1
        assert(item:IsShown())
        click(item)
        assert(A.mode==picked and not picker.popup:IsShown() and W.SameSnapshot(baseline,state()))
        click(picker)
    end
end
assert(picked==7)
W.escape:Hide()
assert(not picker.popup:IsShown() and W.escape:IsShown())
settings(true)
click(A.object)
assert(A.mode==1)
click(W.originalSize) assert(A.requested==1)
click(A.resize) assert(A.requested==3)
click(W.originalSize) assert(A.requested==1)
local seen={}
for i=1,7 do seen[A.mode]=true click(A.object) end
for i=1,7 do assert(seen[i]) end
log("11 七种对象切换不写入配置，适配、原尺寸、放大可区分")
local width="full.nameplates.width"
local currentRange=base.scrollFrame.GetVerticalScrollRange
function base.scrollFrame:GetVerticalScrollRange() return 0 end
click(W.tabs[6])
assert(W.plateTab==6 and table.getn(W.visible)>0)
for _,id in ipairs({"Nameplates.castbar","Nameplates.classColor","Ui.showPlates","Nameplates.matchScale"}) do
    local row=assert(W.rows[id],id)
    local box=assert(row.plateToggle,id)
    assert(box:GetParent()==row and row:IsShown() and box:IsShown() and box.dfCheck,id.." visibility")
    assert(box:GetWidth()==30 and box:GetHeight()==29,id.." size")
    assert(box.anchor=="LEFT" and box.relative==row and box.point=="LEFT",id.." anchor")
    local left,right,top,bottom=box:GetHitRectInsets()
    local center=row:GetHeight()/2-box.y
    local first=center-box:GetHeight()/2+top
    local last=center+box:GetHeight()/2-bottom
    assert(first>=0 and last<=row:GetHeight(),id.." hit bounds "..first..".."..last.." / "..row:GetHeight())
    assert(box.x+left>=row.star.x+row.star:GetWidth(),id.." favorite overlap")
    assert(box.x+box:GetWidth()-right<=row:GetWidth()+row.action.x-row.action:GetWidth(),id.." action overlap")
    assert(box~=S.entries[id].widget and (box:GetChecked() and true or false)==S:Values(S.entries[id]),id)
end
local basic=W.rows["Nameplates.castbar"].plateToggle
assert(basic.disabled)
local castBefore=DFUI.tempDB.Nameplates.castbar
basic:SetChecked(not castBefore) click(basic)
assert(DFUI.tempDB.Nameplates.castbar==castBefore and (basic:GetChecked() and true or false)==castBefore)
local toggle=W.rows["Nameplates.matchScale"].plateToggle
local before=DFUI.tempDB.Nameplates.matchScale
for _,v in ipairs({not before,before}) do
    toggle:SetChecked(v) click(toggle)
    assert(DFUI.tempDB.Nameplates.matchScale==v)
    assert((S.entries["Nameplates.matchScale"].widget:GetChecked() and true or false)==v)
end
assert(base.slider:IsShown() and base.scrollRange>0)
base:SetScrollPosition(base.scrollRange)
assert(base.currentScroll+W.viewportHeight>=W.content:GetHeight())
function base.scrollFrame:GetVerticalScrollRange() return 1240 end
log("12 更多设置",table.getn(W.visible))
W:Search("血条")
local w=assert(W.hudRows[width])
assert(S.results[1].id==width and w:IsShown() and not w.input)
click(w.star)
click(w.button)
settings(false)
assert(E.panelOwner.id=="PlateSample")
local slider
for _,row in ipairs(E.inspector.controls) do
    if row:IsShown() and row.keys[1]==width then slider=row.slider end
end
assert(slider and slider:IsShown())
arg1="LeftButton" fire(slider,"OnMouseDown")
slider:SetValue(131)
arg1="LeftButton" fire(slider,"OnMouseUp")
assert(E:PanelValue(E.panelOwner,width)==131 and P.active.config.width==112)
click(E.saveButton)
settings(true)
assert(W.review=="draft" and W.draft.config.width==131 and P.active.config.width==112)
click(W.reviewBack)
click(W.tabs[6])
assert(W.plateTab==6 and not W.searching and W.draft.config.width==131)
log("03 从搜索跳转到 HUD，保存后进入姓名板草稿确认")
click(W.objectButtons["我的收藏"])
assert(not base.slider:IsShown() and base.scrollRange==0)
base.scrollFrame.GetVerticalScrollRange=currentRange
assert(w:IsShown() and w.button:IsShown() and W.draft.config.width==131)
click(w.star)
assert(not w:IsShown() and W.draft.config.width==131)
log("09 取消收藏不会还原值")
click(W.bar[1])
assert(W.review=="draft" and W.differences[2][2]:GetText()=="112" and W.differences[2][3]:GetText()=="131")
click(W.bar[3])
assert(not W.draft and W.SameSnapshot(baseline,state()))
log("10 核对改动明细并放弃")
click(W.tabs[1])
click(A.object)
local mode,zoom=A.mode,A.requested
click(W.styles)
assert(W.candidate.scene=="dragonflight" and W.library:IsShown() and W.listWidth==457)
assert(W.candidate.label==DFUI.PlateSettings:SceneText("dragonflight"))
assert(DFUI.PlateSettings:Text("zhCN","dragonflight")=="通用")
assert(DFUI.PlateSettings:Text("zhCN","layoutOnly")=="紧凑布局")
for _,key in ipairs(DFUI.PlateSettings.sceneOrder) do
    click(W.choices[key])
    assert(W.choices[key].marker:IsShown() and W.candidate.scene==key)
    assert(W.SameSnapshot(baseline,state()) and W.candidate.config.width==112 and W.candidate.config.plateLayout=="legacyLayout")
    click(W.singleButton) assert(W.single)
    click(W.singleButton) assert(not W.single)
end
click(A.object) click(A.resize)
click(W.reviewBack)
assert(A.mode==mode and A.requested==zoom and W.listWidth==645 and not W.library:IsShown())
log("04 五种预设连续对比、单独预览、退出恢复对象和倍率")
click(W.historyButton)
assert(not W.candidate and W.historyRail.rows[1].disabled)
click(W.historyRail.rows[2])
assert(W.candidate.historyKey=="default" and W.SameSnapshot(baseline,state()))
click(W.styles)
local review=W.candidate
click(W.saveCurrent)
assert(W.saveShade:IsShown() and W.review=="styles" and W.candidate==review)
W.saveBox:SetText("取消") W.escape:Hide()
assert(not W.saveShade:IsShown() and W.candidate==review and not DFUI_PlatesAccount.profiles["取消"])
click(W.saveCurrent)
W.saveBox:SetText("已过期")
DFUI_PlatesCharacter.config.unknown.keep=2
click(W.saveConfirm)
assert(W.saveShade:IsShown() and not DFUI_PlatesAccount.profiles["已过期"])
DFUI_PlatesCharacter.config.unknown.keep=1
click(W.saveCancel)
click(W.saveCurrent)
W.saveBox:SetText("  ") click(W.saveConfirm) assert(W.saveShade:IsShown())
W.saveBox:SetText(" 副本 ") fire(W.saveBox,"OnEnterPressed")
assert(W.review=="styles" and not W.candidate and DFUI_PlatesAccount.profiles["副本"])
click(W.saveCurrent)
W.saveBox:SetText("副本") click(W.saveConfirm)
assert(W.saveShade:IsShown())
click(W.saveCancel)
W.escape:Hide()
assert(not W.review and W.SameSnapshot(baseline,state()))
log("08 账号样式另存、空名、重名及 Esc 返回")
local function save()
    click(W.bar[2]) assert(W.modal:IsShown()) click(W.modal.yes)
    assert(DFUI_PlatesCharacter.pendingStyle)
end
local function login()
    DFUI_PlatesCharacter=state()
    P.active=nil P:Login()
    assert(not DFUI_PlatesCharacter.pendingStyle)
    W:Refresh()
end
click(W.styles) click(W.choices.sceneTank) save()
click(W.bar[3])
assert(W.review=="pending" and W.candidate.config.width==112 and W.candidate.config.plateLayout=="legacyLayout" and P.active.config.width==112)
click(A.object)
click(W.bar[2])
assert(W.SameSnapshot(baseline,state()))
log("05 查看待重载再取消，配置及历史不变")
for _,key in ipairs({"sceneDamage","sceneTank"}) do
    click(W.styles) click(W.choices[key]) save() login()
    assert(P.active.config.width==112 and P.active.config.plateLayout=="legacyLayout" and DFUI_PlatesCharacter.selectedScene==key)
end
click(W.historyButton)
assert(W.review=="history" and table.getn(DFUI_PlatesCharacter.styleHistory)==2)
assert(W.historyRail:IsShown() and W.historyRail.rows[1].marker:IsShown())
click(W.historyRail.rows[3])
assert(W.candidate.historyKey==DFUI_PlatesCharacter.styleHistory[1] and W.historyRail:IsShown())
click(W.historyRail.rows[1])
assert(W.candidate.config.width==112)
save() login()
assert(W.SameSnapshot(baseline.config,DFUI_PlatesCharacter.config))
assert(table.getn(DFUI_PlatesCharacter.styleHistory)==3)
log("06 输出 → 坦克 → 首次调整前，完整配置一致，保留 3 条恢复记录")
W:Search("血条")
for i=1,20 do
    edit() keys("ESCAPE") settings(true)
    assert(W.searching and S.edit:GetText()=="血条" and w:IsShown())
end
click(W.resultBack)
-- A failed handoff must not strand a title-only or invisible settings window.
local close=base.mainFrame:GetScript("OnHide")
base.mainFrame:SetScript("OnHide",function()
    close()
    error("fault during teardown")
end)
local ok,err=pcall(click,W.editor)
base.mainFrame:SetScript("OnHide",close)
assert(not ok and string.find(err,"fault during teardown",1,true))
settings(true)
local start=E.Start
E.Start=function() error("fault during startup") end
ok,err=pcall(click,W.editor)
E.Start=start
assert(not ok and string.find(err,"fault during startup",1,true))
settings(true)
log("PASS settings teardown and editor start faults")
click(W.styles) click(W.choices.sceneHeal) click(W.singleButton)
edit() keys("ESCAPE") settings(true)
assert(W.review=="styles" and W.candidate.scene=="sceneHeal" and W.single,"lost scene on editor return")
click(W.reviewBack)
W.pending["Nameplates.renderMode"]=true
W:Footer() click(W.bar[2])
assert(S.pendingOnly)
edit() keys("ESCAPE") settings(true)
assert(W.searching and S.pendingOnly,"lost pending filter")
click(W.resultBack)
W.pending["Nameplates.renderMode"]=nil
log("PASS return to scene, preview and pending filter")
local function regen(on)
    combat=on
    event=on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED"
    fire(I.root,"OnEvent") event=nil
end
edit()
E:Select(E.byId.PlayerFrame) keys("RIGHT")
local moved=player:GetLeft()
assert(moved~=px)
regen(true) settings(false)
assert(not I.mode and not I.root:IsShown() and E.paused and player:GetLeft()==px)
assert(not I.root.keyboard and not I.root.mouse)
regen(false) settings(false)
base:OpenConfig() settings(true)
edit()
assert(player:GetLeft()==px and E.resumeMoves:IsShown() and E.dropMoves:IsShown())
click(E.layoutButton)
assert(E.actions[1].btn.text:GetText()==DFUI.L("继续战斗前的调整"))
click(E.actions[1].btn)
assert(not E.paused and player:GetLeft()==moved)
keys("ESCAPE")
E:Exit() click(E.saveEdit)
settings(true)
local pos=DFUI_FRAMEPOS.PlayerFrame
assert(pos and math.abs(player:GetLeft()-moved)<.01 and math.abs(player:GetTop()-py)<.01)
log("PASS repeated edits x20, keyboard/mouse release, combat, manual resume and save")
log("PASS journey")
