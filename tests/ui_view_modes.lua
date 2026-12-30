-- Exercise the shipping callbacks on a synthetic profile. Switching views
-- must not submit edits, reset a preset, change bindings or request a reload.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local clone,same=DFUI.Tweaks.Clone,W.SameSnapshot
local function click(b)
    assert(b and b:IsShown() and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
local function snapshot()
    local profile=clone(DFUI_CUR_PROFILE)
    profile.__simple=nil
    return {profile,DFUI_PROFILES,DFUI.tempDB,DFUI_FRAMEPOS,DFUI_PlatesCharacter,
        DFUI_MeterDB,DFUI_CharacterDB,DFUI_SettingsHistory,P.active.config,W.pending,S:HistoryCopy()}
end
local function forbidden() error("view invoked a setting handler") end
for _,name in ipairs({"ReloadUI","SetCVar","SetBinding","SaveBindings"}) do setglobal(name,forbidden) end
S.Write,S.Shortcut,S.Reset,S.ResetPlate=forbidden,forbidden,forbidden,forbidden
local index=W:DirectoryIndex()
assert(index.total==698 and index.pages==95 and table.getn(index)==13)
local seen,count={},0
for _,folder in ipairs(index) do
    assert(W.objectButtons[folder.key])
    for _,page in ipairs(folder) do
        assert(W.objects[page.key] and not seen[page.key],page.key)
        seen[page.key]=true
        count=count+page.count
    end
end
assert(count==698)
for name in pairs(W.objects) do assert(seen[name],name) end
for id in pairs(S.entries) do assert(seen[W.routes[id].object.name],id) end
local function checkBar()
    local edge=0
    for _,b in ipairs({S.edit,W.commonTab,W.allTab,W.libraryButton,W.importButton,W.editor,W.binding}) do
        assert(b.x>=edge and b.x+b:GetWidth()<=920)
        edge=b.x+b:GetWidth()
    end
    local top=0
    for _,b in pairs(W.objectButtons) do top=math.max(top,-b.y+b:GetHeight()) end
    for _,b in ipairs({W.settingsTab,S.recentButton,S.changedButton,W.directoryButton}) do
        assert(-b.y>=top and -b.y+b:GetHeight()<=W.rail:GetHeight())
        top=-b.y+b:GetHeight()
    end
end
checkBar()
DFUI.tempDB.HealPredict.enabled=false
DFUI.tempDB.Shield.enabled=true
DFUI.tempDB.Bars.mainBarSpacing=11
DFUI.tempDB.Bars.mainBarScale=.8
DFUI.tempDB.Assist.autoAttack=false
W.pending["HealPredict.enabled"]=true
S:Favorite("HealPredict.enabled",true)
local before=clone(snapshot())
local function switch(simple)
    local current=W.current.name
    click(simple and W.commonTab or W.allTab)
    assert(DFUI_CUR_PROFILE.__simple==simple and W.current.name==current,current)
    assert(same(before,snapshot()),"changed player settings on "..current)
end
switch(true)
assert(table.getn(W.homePicks)==8 and W.homePicks[1]=="HealPredict.enabled")
switch(false)
assert(W.overviewLinks:IsShown() and table.getn(W.overviewLinks.links)==10)
click(W.overviewLinks.links[3])
assert(W.current.name=="动作条")
for n=1,3 do
    switch(true)
    local fold=W.restLines.more
    assert(W.basicPage and fold and not W.rows[fold.first]:IsShown())
    click(fold.row.open)
    assert(W.basicPage and W.rows[fold.first]:IsShown())
    for _,id in ipairs({"Bars.mainBarScale","Bars.mainBarSpacing","Bars.mainBarGrid"}) do
        assert(W.rows[id]:IsShown(),id)
    end
    switch(false)
    assert(not W.basicPage)
    local n=0
    for _,row in ipairs(W.visible) do if row.id then n=n+1 end end
    assert(n==8,n)
end
W:Open("面板皮肤")
switch(true)
assert(table.getn(W.restLines.more.parts)==5 and W.restLines.more.n==22)
for _,group in ipairs(W.restLines.more.parts) do click(group.row.button) end
local n=0
for _,row in ipairs(W.visible) do if row.id then n=n+1 end end
assert(n==27,n)
-- A detour via search must preserve the user's expanded groups.
W:Search("Bars.mainBarSpacing")
W:Locate(S.entries["Bars.mainBarSpacing"])
W:Escape()
W:Escape()
assert(W.current.name=="面板皮肤" and not W.searching)
n=0
for _,row in ipairs(W.visible) do if row.id then n=n+1 end end
assert(n==27,n)
switch(false)
-- Native tabs use a different scroll child. Check the actual list, not just its flag.
for _,key in ipairs({"档案","关于","团队工具","玩家"}) do
    W:Open(key)
    click(W.directoryButton)
    fire(S.edit,"OnTextChanged")
    assert(W.directory and W.content:IsShown() and base.scrollFrame.child==W.content,key)
    assert(W.content:GetWidth()==645 and W.placeholder:IsShown())
    click(W.resultBack)
    assert(not W.searching and W.current.name==key,key)
end
click(W.directoryButton)
assert(W.directory and table.getn(W.visible)==14)
click(W.visible[7].button)
assert(W.directoryGroup=="动作条")
local child=W.visible[8]
base:SyncScrollRange(12)
local offset=base.scrollFrame:GetVerticalScroll()
click(child.open)
assert(not W.searching and W.current.name=="动作条" and not W.binding:IsShown())
click(W.back)
assert(W.directory and W.directoryGroup=="动作条" and base.scrollFrame:GetVerticalScroll()==offset)
click(W.visible[1].button)
assert(not W.directory and table.getn(S.results)==698)
click(W.resultBack)
assert(W.directory and W.directoryGroup=="动作条" and base.scrollFrame:GetVerticalScroll()==offset)
click(W.resultBack)
assert(W.current.name=="玩家" and not W.searching)
-- A migration opened from the list is a destination. A sheet that was
-- already open before a search is the origin and retains the same plan.
for _,escape in ipairs({true,false}) do
    click(W.directoryButton)
    W:OpenFromResults("迁移与恢复")
    assert(W.sheet and W.sheet:IsShown())
    if escape then W:Escape() else click(W.back) end
    assert(W.directory and not W.sheet)
    click(W.resultBack)
    assert(W.current.name=="玩家" and not W.searching)
end
W:Open("迁移与恢复")
local sheet,plan=W.sheet,W.sheet.plan
W:Search("Bars.mainBarSpacing")
W:ExitSearch()
assert(W.sheet==sheet and sheet:IsShown() and sheet.plan==plan)
W:Escape()
assert(W.current.name=="档案" and not W.sheet)
W:Search(DFUI.Presets.L("设置目录"))
assert(S.results[1].action=="directory")
click(W.resultRows[1].button)
assert(W.directory)
click(W.visible[1].button)
assert(not W.directory and table.getn(S.results)==698)
local found={}
for _,r in ipairs(S.results) do
    assert(S.entries[r.id]==r and not found[r.id],r.id)
    found[r.id]=true
end
for id in pairs(S.entries) do assert(found[id],id) end
W:Search("DFUI-no-such-option")
click(W.visible[1].other)
assert(W.directory)
W:ExitSearch()
S.recent=true
W:Search("Bars.mainBarSpacing")
assert(not S.results[1])
click(W.visible[1].button)
assert(not S.recent and S.results[1].id=="Bars.mainBarSpacing")
if GetLocale()=="zhCN" then
    for _,key in ipairs({"主动作条","面板皮肤"}) do
        W:Search(key)
        assert(S.results[1].action=="page",key)
        click(W.resultRows[1].open)
        assert(not W.searching and W.back:IsShown())
        click(W.back)
        assert(W.searching and S.edit:GetText()==key)
    end
    base:SyncScrollRange(245)
    offset=base.scrollFrame:GetVerticalScroll()
    W:Locate(S.entries["Mail.enabled"])
    click(W.back)
    assert(offset>0 and base.scrollFrame:GetVerticalScroll()==offset)
    assert(S:Find("自动攻击")[1].id=="Assist.autoAttack")
    assert(S:Find("治疗预读")[1].id=="HealPredict.enabled")
end
W:Search("Bars.mainBarSpacing")
switch(true)
assert(S.edit:GetText()=="Bars.mainBarSpacing" and S.results[1].id=="Bars.mainBarSpacing")
switch(false)
W:ExitSearch()
for _,name in ipairs({"玩家","团队","辅助功能","模块开关","完整姓名板","概览"}) do
    W:Open(name)
    switch(true)
    switch(false)
end
print("PASS settings directory, in-place folds, view-only switching",GetLocale(),index.total,index.pages)
