-- Real click sequences. No direct-write fallback for a disabled or missing control.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
DFUI_CUR_PROFILE.__simple=true
IsShiftKeyDown=function() return false end
local function val(id) return (S:Values(S.entries[id])) end
local function click(w)
    assert(w and w:IsShown() and not w.disabled and not w.dfParentOff and not w.isDisabled and not w.dfExternal)
    fire(w,"OnClick")
end
local function frame()
    if W.body:GetScript("OnUpdate") then fire(W.body,"OnUpdate") end
end
local function tick(id)
    local row=assert(W.rows[id],id)
    local w=row.input
    assert(row:IsShown() and w,id)
    local before=val(id)
    w:SetChecked(not before)
    click(w)
    assert(val(id)==not before,id)
end
local function selectIt(b,item)
    if not b.popup:IsShown() then click(b) end
    assert(b.popup:IsShown(),item)
    for _,f in ipairs(frames) do
        if f.parent==b.popup and f.itemText==item then click(f) return end
    end
    error("missing "..item)
end
local function menu(id)
    local info=assert(W.sharedRows[id],id)
    assert(info.line:IsShown(),id)
    return info.line.menu
end

W:Open("概览")
do
    local master,child="Chat.chatTimestamps","Chat.timestampFormat"
    local row=assert(W.rows[master])
    assert(S.entries[master].pendingKind and row.partner.dfChoiceDisabled)
    local prior=val(child)
    tick(master)
    assert(not row.partner.dfChoiceDisabled)
    row.partner:StepChoice(1)
    assert(val(child)~=prior and S.entries[child].pendingKind)
    frame()
    local chosen=val(child)
    assert(row.partner.selectedValue==chosen)
    tick(master)
    row.partner:StepChoice(1)
    assert(row.partner.dfChoiceDisabled and val(child)==chosen)
    frame()
    local loot="Loot.autoloot"
    local old=val(loot)
    W.rows[loot].input:StepChoice(1)
    assert(W.modal:IsShown() and val(loot)==old)
    W:Escape()
    assert(not W.modal:IsShown() and val(loot)==old)
    for _,key in ipairs({"Player.textShow","Player.classColor","Nameplates.classColor","TargetCast.showBar"}) do
        tick(key) frame() tick(key) frame()
    end
    for _,key in ipairs({"GUI-Dragonflight.guiFontScale","Bags.inventoryMode"}) do
        local w=W.rows[key].input
        old=val(key)
        if w.dfSettingChoices then w:StepChoice(1) else w:SetValue(old==1.1 and 1 or 1.1) end
        frame()
        assert(val(key)~=old and S.entries[key].pendingKind,key)
        W:Undo()
        assert(val(key)==old,key)
    end
    W:Open(W.routes[master].object.name)
    assert(row.partner.dfChoiceDisabled and row.partner.selectedValue==chosen)
    tick(master)
    assert(not row.partner.dfChoiceDisabled)
    row.partner:StepChoice(1)
    assert(val(child)~=chosen)
    frame()
end
print("PASS eight cold home settings, dependent inline choice, confirmation and return")
for _,key in ipairs({"Chat.chatTimestamps","Orbs.showText","Raid.prediction","Raid.buffs","Assist.uiTargetArrow"}) do
    local r=S.entries[key]
    S:Shortcut(r.m,r.k,false)
    W.expandedPage=nil
    W:Open(W.routes[key].object.name)
    local row=W.rows[key]
    local id=row.paired
    local old=val(id)
    tick(key)
    assert(not row.partner.dfChoiceDisabled,key)
    row.partner:StepChoice(1)
    assert(val(id)~=old,key)
    frame()
    local after=val(id)
    tick(key)
    row.partner:StepChoice(1)
    assert(row.partner.dfChoiceDisabled and val(id)==after,key)
    frame()
    tick(key) frame()
end
print("PASS 5 inline choices in both directions, without a manual refresh")

for _,id in ipairs({"Player.textColoringHealth","Player.textMaxShow","Ui.darkFrames"}) do
    W:Open("概览")
    W:Search(id)
    assert(S.results[1].id==id)
    fire(S.edit,"OnTabPressed") fire(S.edit,"OnEnterPressed")
    local page=W.routes[id].object
    assert(W.current==page and not W.searching and W.rows[id]:IsShown())
    local pos=base.scrollFrame:GetVerticalScroll()
    tick(id) frame()
    assert(W.current==page and W.rows[id]:IsShown() and not W.basicPage,id)
    assert(math.abs(pos-base.scrollFrame:GetVerticalScroll())<1,id)
    click(W.back) click(W.resultBack)
    assert(W.current.name=="概览" and not W.expandedPage)
end
if GetLocale()=="zhCN" then
    for _,page in ipairs({"概览","玩家"}) do
        W:Open(page)
        W:Search("怪物读条")
        assert(A.shown and A.kind=="Plate" and W.castResults)
        assert(W.resultRows[3].id=="TargetCast.showBar")
        W:ExitSearch()
        assert(W.current.name==page)
    end
end
print("PASS keyboard edits preserve page and scroll, search returns to origin")

do
    local lead="Player.combatGlow"
    local r=S.entries[lead]
    W:Open("战斗与休息")
    S:Shortcut("Player","glowSpeed",.8)
    S:Shortcut("Player","restingAlpha",.4)
    frame()
    local spec=DFUI.gui.SettingCombos[lead]
    local before={}
    for _,id in ipairs(spec.ids) do before[id]=val(id) end
    local function check()
        for _,id in ipairs(spec.ids) do assert(val(id)==before[id],id) end
    end
    selectIt(menu(lead),"柔和")
    assert(val("Player.glowSpeed")==.7 and val("Player.restingAlpha")==.5)
    local change,allowed=W:RecentChange(r)
    assert(change and allowed and W.undo==change and S:HistoryCopy()[1]==lead)
    W:Open("概览")
    local found
    for _,row in ipairs(W.visible) do
        if row.text and row.other and string.find(row.text:GetText(),DFUI.gui.ComboLabel(spec.title),1,true) then
            found=true click(row.other) break
        end
    end
    assert(found and not W:RecentChange(r))
    check()
    W:Open("战斗与休息")
    selectIt(menu(lead),"柔和")
    W:Undo()
    check()
    selectIt(menu(lead),"柔和")
    change=W.undo
    -- Changing an unchanged member or the profile must invalidate the group.
    local char=UnitName("player")
    local original=DFUI_CUR_PROFILE[char]
    DFUI_CUR_PROFILE[char]="other"
    assert(not W:RecentChange(r))
    DFUI_CUR_PROFILE[char]=original
    DFUI.tempDB.Player.restingGlow=false
    W:Undo(change)
    assert(val("Player.glowSpeed")==.7 and val("Player.restingAlpha")==.5 and not val("Player.restingGlow"))
    W:Open("玩家")
    local b=menu("Player.textShow")
    selectIt(b,"全不选")
    assert(not val("Player.textMaxShow") and not val("Player.noPercent"))
    selectIt(b,"全选")
    assert(val("Player.textMaxShow") and val("Player.noPercent"))
    DFUI.tools.CloseDropDown()
    W:Undo()
    assert(not val("Player.textMaxShow") and not val("Player.noPercent"))
    b=menu("Player.textShow")
    selectIt(b,"全选")
    selectIt(b,"Player.textMaxShow")
    selectIt(b,"Player.textMaxShow")
    assert(not W:RecentChange(S.entries["Player.textShow"]))
    DFUI.tools.CloseDropDown()
end
print("PASS atomic tier, home history, stale state, profile and multi-select undo")

do
    local key="Player.classColor"
    local name=DFUI_CUR_PROFILE[UnitName("player")] or "Default"
    local previous=DFUI_CUR_PROFILE.__presets
    DFUI_CUR_PROFILE.__presets={[name]={owned={Player={classColor={applied=false},textShow={applied=true}}}}}
    W:Open("玩家")
    if not val(key) then tick(key) frame() end
    W:Open("概览")
    local shown=false
    for _,row in ipairs(W.visible) do
        if row.text and row.text:GetText()==DFUI.gui.HomeLabel("方案内个人改动").."  ·  1" then
            click(row.button) shown=true break
        end
    end
    assert(shown and table.getn(S.results)==1 and S.results[1].id==key)
    W:ExitSearch()
    DFUI_CUR_PROFILE.__presets=previous
    W:Open("玩家")
    local snapshot=DFUI.Tweaks.Clone(DFUI.tempDB)
    local reset=W.visible[1].other
    click(reset)
    assert(W.modal:IsShown())
    W:Escape()
    assert(W.SameSnapshot(snapshot,DFUI.tempDB))
    click(reset) click(W.modal.yes)
    assert(not val(key) and W.undo and W.undo.members)
    W:Undo()
    assert(W.SameSnapshot(snapshot,DFUI.tempDB))
    print("PASS personal preset filter, page reset, cancel and undo")
end

do
    W:Open("姓名板")
    local right=0
    for i,tab in ipairs(W.tabs) do
        click(tab)
        assert(W.plateTab==i and tab.x>=right and tab.tabAccent:IsShown())
        right=tab.x+tab:GetWidth()
        local _,size=tab.text:GetFont()
        assert(size+3<=23)
    end
    assert(right==W.tabStrip:GetWidth())
    local profiles=DFUI_PlatesAccount.profiles
    local initial=DFUI.Tweaks.Clone(DFUI_PlatesCharacter.config)
    click(W.styles)
    click(W.choices.sceneTank)
    assert(W.differences[1]:IsShown() and W.differences[2]:IsShown())
    for _,row in ipairs(W.differences) do
        if row:IsShown() then
            local x=0
            for i=1,3 do
                local col=row[i]
                assert(col.x>=x and not col.dfClipped)
                x=col.x+col:GetWidth()
                assert(x<=row:GetWidth() and W:TextHeight(col,col:GetWidth())+14<=row:GetHeight())
            end
        end
    end
    click(W.choices.saved)
    click(W.saveCurrent)
    W.saveBox:SetText("Review")
    click(W.saveConfirm)
    local row=W.visible[table.getn(W.visible)]
    assert(profiles.Review and row.other.dfRole=="danger")
    click(row.other)
    local changed=DFUI.Tweaks.Clone(profiles)
    DFUI_PlatesAccount.profiles=changed
    click(W.modal.yes)
    assert(changed.Review and profiles.Review)
    DFUI_PlatesAccount.profiles=profiles
    W:Refresh()
    click(W.visible[table.getn(W.visible)].other)
    click(W.modal.yes)
    assert(not profiles.Review and W.SameSnapshot(initial,DFUI_PlatesCharacter.config))
    click(W.reviewBack)
    W:Open("概览")
    print("PASS plate tabs, comparison bounds, stale and confirmed account style deletion")
end

UIErrorsFrame,QuestTimerFrame=CreateFrame(),CreateFrame()
UIParent_ManageFramePositions,SetCVar=noop,noop
DFUI_Libs.libnameplate.WatchVisibility=noop
local hp,now=100,1
UnitHealth=function(u) return hp end
UnitHealthMax=function(u) return 100 end
UnitIsDeadOrGhost=function(u) return false end
GetTime=function() return now end
run("Ui")
local function glow(h)
 hp=h now=now+1 arg1=.016
 fire(DFUI.healthCheckFrame,"OnUpdate")
 arg1=nil
 return DFUI.lowHpWarnFrame:IsShown()
end
local id="Ui.lowHpWarn"
W:Open(W.routes[id].object.name)
for _,v in ipairs({"血量 ≤ 35%","血量 ≤ 50%","血量 ≤ 70%","关"}) do
 local menu=W.sharedRows[id].line.menu
 selectIt(menu,v)
 local p=val("Ui.lowHpThreshold")
 assert(not glow(p+1))
 assert((glow(p) and true or false)==val(id))
 assert((glow(p-1) and true or false)==val(id))
end
print("PASS actual low-health warning at, above, below and disabled")
