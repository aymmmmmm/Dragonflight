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
assert(index.total==703+61 and index.pages==92 and table.getn(index)==16)
local seen,count={},0
for _,folder in ipairs(index) do
    assert(W.objectButtons[folder.key])
    for _,page in ipairs(folder) do
        assert(W.objects[page.key] and not seen[page.key],page.key)
        seen[page.key]=true
        count=count+page.count
    end
end
assert(count==703+61)
for name in pairs(W.objects) do assert(seen[name],name) end
for id in pairs(S.entries) do assert(seen[W.routes[id].object.name],id) end
local function sharedWindow()
    for _,fill in ipairs({base.titleFill,base.leftTex}) do
        local c=fill.rgb
        assert(c[1]==32/255 and c[2]==29/255 and c[3]==30/255 and c[4]==.86)
    end
    assert(not W.binding)
    for _,item in ipairs({{W.settingsTab,32,27,72,37},{S.recentButton,110,27,88,37},
        {S.changedButton,204,27,134,37},{W.editor,350,34,96,22},
        {W.back,451,34,94,22},{S.edit,552,34,350,22}}) do
        local b=item[1]
        assert(b:GetParent()==base.titleFrame and b.x==item[2] and -b.y==item[3])
        assert(b:GetWidth()==item[4] and b:GetHeight()==item[5])
    end
end
local function checkBar()
    sharedWindow()
    local edge=W.objectTitle.x+86
    for _,b in ipairs({W.commonTab,W.allTab,W.libraryButton,W.importButton,W.directoryButton,W.homeFavorites}) do
        assert(b:IsShown() and b:GetParent()==W.body)
        assert(b.x>=edge and b.x+b:GetWidth()<=645 and -b.y==10 and -b.y+b:GetHeight()<50)
        edge=b.x+b:GetWidth()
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
assert(W.overviewLinks:IsShown() and table.getn(W.overviewLinks.links)==13)
click(W.overviewLinks.links[10])
assert(W.current.name=="SuperWoW" and W.objectButtons.SuperWoW.marker:IsShown())
W:Open("概览")
click(W.overviewLinks.links[3])
assert(W.current.name=="动作条")
local function classic()
    sharedWindow()
    assert(not W.homeToolbar and not W.layoutBanner:IsShown())
    for _,b in ipairs(W.homeActions) do assert(not b:IsShown()) end
end
local function home()
    W:Open("概览")
    assert(W.homeToolbar and W.layoutBanner:IsShown())
    checkBar()
end
classic()
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,scale in ipairs({.8,1}) do
        home()
        viewport(size[1],size[2],scale)
        switch(true)
        checkBar()
        W:Open("动作条")
        classic()
        local fold=assert(W.restLines.edit)
        assert(W.basicPage and (not W.rows[fold.first] or not W.rows[fold.first]:IsShown()))
        click(fold.row.open)
        assert(not W.basicPage and W.rows[fold.first]:IsShown())
        W:Search("Bars.mainBarSpacing")
        classic()
        W:ExitSearch()
        assert(W.current.name=="动作条" and not W.basicPage and not W.searching)
        home()
        switch(false)
    end
end
-- Native tabs swap the scroll child; a return to the dashboard must
-- restore the dashboard buttons and the directory's own scroll child.
for _,key in ipairs({"档案","关于","团队工具","玩家","辅助功能","模块开关","完整姓名板","我的收藏"}) do
    W:Open(key)
    classic()
    W:Search("Bars.mainBarSpacing")
    assert(W.content:IsShown() and base.scrollFrame.child==W.content,key)
    click(W.resultBack)
    assert(not W.searching and W.current.name==key,key)
    classic()
    home()
end
click(W.directoryButton)
fire(S.edit,"OnTextChanged")
assert(W.directory and table.getn(W.visible)==17)
click(W.visible[14].button)
assert(W.current.name=="SuperWoW" and not W.categories:IsShown())
click(W.back)
assert(W.directory and not W.directoryGroup)
classic()
click(W.visible[7].button)
assert(W.directoryGroup=="动作条")
local child=W.visible[8]
base:SyncScrollRange(12)
local offset=base.scrollFrame:GetVerticalScroll()
click(child.open)
assert(not W.searching and W.current.name=="动作条" and not W.binding and W.bindingActions:IsShown())
click(W.back)
assert(W.directory and W.directoryGroup=="动作条" and base.scrollFrame:GetVerticalScroll()==offset)
click(W.visible[1].button)
assert(not W.directory and table.getn(S.results)==index.total)
click(W.resultBack)
assert(W.directory and W.directoryGroup=="动作条" and base.scrollFrame:GetVerticalScroll()==offset)
click(W.resultBack)
assert(W.current.name=="概览" and not W.searching)
checkBar()
-- A migration opened from the list is a destination. A sheet that was
-- already open before a search is the origin and retains the same plan.
for _,escape in ipairs({true,false}) do
    click(W.directoryButton)
    W:OpenFromResults("迁移与恢复")
    assert(W.sheet and W.sheet:IsShown())
    if escape then W:Escape() else click(W.back) end
    assert(W.directory and not W.sheet)
    click(W.resultBack)
    assert(W.current.name=="概览" and not W.searching)
end
W:Open("迁移与恢复")
local sheet,plan=W.sheet,W.sheet.plan
W:Search("Bars.mainBarSpacing")
W:ExitSearch()
assert(W.sheet==sheet and sheet:IsShown() and sheet.plan==plan)
W:Escape()
assert(W.current.name=="档案" and not W.sheet)
home()
click(W.directoryButton)
assert(W.directory)
click(W.visible[1].button)
assert(not W.directory and table.getn(S.results)==index.total)
local found={}
for _,r in ipairs(S.results) do
    assert(S.entries[r.id]==r and not found[r.id],r.id)
    found[r.id]=true
end
for id in pairs(S.entries) do assert(found[id],id) end
W:ExitSearch()
W:Search("DFUI-no-such-option")
click(W.visible[1].other)
assert(not W.searching and W.homeToolbar)
W:Search("Bars.mainBarSpacing")
assert(S.edit:GetText()=="Bars.mainBarSpacing" and S.results[1].id=="Bars.mainBarSpacing")
W:ExitSearch()
checkBar()
assert(same(before,snapshot()))
-- All extension settings share one destination, even before detection.
local sw=DFUI.gui.SuperWoW
local function checkExtension(ready)
    click(W.objectButtons.SuperWoW)
    assert(W.current.name=="SuperWoW" and W.objectTitle:GetText()=="SuperWoW")
    assert(W.objectButtons.SuperWoW.marker:IsShown() and not W.objectButtons["模块开关"].marker:IsShown())
    assert(not W.categories:IsShown() and not W.folders.SuperWoW and base.selectedTab==6)
    assert(W.visible[1].text:GetText()==sw.status:GetText())
    assert(table.getn(W.current.groups)==4)
    local n=0
    for id,r in pairs(S.entries) do
        if r.m=="SuperWoW" then
            n=n+1
            if W.current.part~=W.routes[id] then W:Open("SuperWoW",id) end
            assert(W.routes[id].object==W.current and W.rows[id]:IsShown(),id)
            if ready then
                local row=W.rows[id]
                if r.workspaceControl and type(S:Values(r))=="boolean" then
                    -- When V2 owns the checkbox the legacy widget stays on its own page.
                    assert(r.widget and row.input==r.workspaceControl and row.input~=r.widget,id)
                    assert(row.input:GetParent()==row and row.input:IsShown(),id)
                    assert((not not row.input:GetChecked())==S:Values(r),id)
                else
                    assert(r.widget and row.input==r.widget,id)
                end
            else
                assert(not W.rows[id].input and not W.rows[id].action:IsShown(),id)
                assert(W.rows[id].hint:GetText()=="",id)
            end
        end
    end
    assert(n==13)
    local bottom=0
    for _,row in ipairs(W.visible) do
        assert(row.yTop>=bottom and row.x+row:GetWidth()<=W.listWidth)
        bottom=row.yTop+row:GetHeight()
    end
    assert(bottom<=W.content:GetHeight())
    click(W.visible[1].button)
    assert(W.current==W.routes["Loot.autoloot"].object)
end
for _,ready in ipairs({false,true}) do
    if ready then SUPERWOW_VERSION="1.5" end
    for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        for _,scale in ipairs({.8,.87,1}) do
            viewport(size[1],size[2],scale)
            checkExtension(ready)
            local z=base.mainFrame:GetScale()
            print("EXT",size[1],size[2],GetLocale(),arg[2],scale,z,z*UIParent:GetEffectiveScale(),ready and "enhanced" or "normal")
        end
    end
    if ready then
        assert(sw.init and not sw.warning:IsShown() and string.find(sw.status:GetText(),"1.5",1,true))
    else assert(not sw.init and sw.warning) end
end
home()
switch(true)
checkExtension(true)
W:Search("SuperWoW.fov")
S:Jump(S.entries["SuperWoW.fov"])
assert(W.current.name=="SuperWoW" and W.rows["SuperWoW.fov"]:IsShown() and S.selected.id=="SuperWoW.fov")
assert(same(before,snapshot()))
print("PASS home, classic tabs, directory, advanced pages and view switching",GetLocale(),index.total,index.pages)
