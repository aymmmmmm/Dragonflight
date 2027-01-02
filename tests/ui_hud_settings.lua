-- Run in a disposable interface with the real editor and both child and
-- native panels registered. ui_settings_v2 covers the Frames-off fallback.
DFUI_TEST_HUD_SETTINGS=true
local E,I,parts,find,fire,click,screen=dofile("tests/ui_hud_parts.lua")
DFUI_TEST_HUD_SETTINGS=nil
local W,S=DFUI.gui.Workspace,DFUI.gui.Settings
local function present(row) return row and row:IsShown() end
local function contains(keys,id)
    for _,v in ipairs(keys) do if v==id then return true end end
end
local function checkLink(id)
    assert(present(W.hudLinks),id)
    for _,b in ipairs(W.hudLinks.buttons) do
        if present(b) and (b.target==id or b.key==id) then return b end
    end
    error("missing HUD destination "..id.." on "..W.current.name)
end
local baseline=DFUI.Tweaks.Clone(DFUI.tempDB)
local positions=DFUI.Tweaks.Clone(DFUI_FRAMEPOS)
W:Open("玩家")
assert(W:HUDTarget("Player.frameScale")=="PlayerFrame")
local keys,n,plates={},0,0
for key,owner in pairs(W.hudTargets) do
    assert(S.entries[key] and W.routes[key],key)
    table.insert(keys,key)
    if DFUI.gui.SettingTiers[key]=="edit" then n=n+1 end
    if owner=="PlateSample" then plates=plates+1 end
end
table.sort(keys)
assert(n==152 and plates==18,n.." layouts, "..plates.." plate fields")
for _,id in ipairs({"Player.classPortrait","Shield.shieldAlpha","HealPredict.showTarget","HealPredict.predictAlpha",
    "Raid.prediction","Raid.dispel","Auras.partyEnhanced","Loot.autoloot","Assist.autoRepair","Frames.enabled","GUI-Dragonflight.guiFontScale"}) do
    assert(S.entries[id] and not W:HUDTarget(id),id)
end
for id,expected in pairs({["Bars.multiBarOneShow"]="MultiBarBottomLeft",["Bars.multiBarTwoShow"]="MultiBarBottomRight",
    ["Bars.multiBarThreeShow"]="MultiBarLeft",["Bars.multiBarFourShow"]="MultiBarRight",["Bars.hotkeyScale"]="DFUI_MainBar",
    ["Bars.hotkeyColour"]="DFUI_MainBar",["Bars.showGryphoon"]="DFUI_GryphonContainer",
    ["Auras.playerBuffs"]="playerBuffs",["Auras.targetDebuffs"]="targetDebuffs",
    ["Assist.targetArrowStyle"]="TargetArrow",["TargetCast.showBar"]="TargetCast",["full.nameplates.width"]="PlateSample"}) do
    assert(W:HUDTarget(id)==expected,id.." => "..tostring(W:HUDTarget(id)))
end
for _,name in ipairs({"下方动作条","侧边动作条","宠物与姿态","装饰与翻页","快捷键与宏","微型菜单","焦点","目标的目标","队伍","宠物"}) do
    assert(W.hudParent[name] and not W.folders[name],name)
end
for name,parent in pairs({["玩家光环"]="玩家",["目标光环"]="目标",["宠物光环"]="小型框体共用",
    ["颜色与图标"]="动作条",["经验与声望"]="外观与字体",["连击点"]="战斗提示",
    ["缩放与按钮"]="小地图",["背包按钮"]="背包"}) do
    assert(W.hudParent[name]==parent and not W.folders[name],name)
end
local total=0
for _,group in ipairs(W:DirectoryIndex()) do
    for _,item in ipairs(group) do
        assert(not W.hudParent[item.key],item.key)
        total=total+item.count
    end
end
assert(total==695+61 and total==W.catalog.total,total.." / "..W.catalog.total)
assert(table.getn(keys)==268 and W.catalog.pages==74,W.catalog.pages)
print("PASS route ownership",table.getn(keys),n,plates,total)
local function checkPage(name)
    W:Open(name)
    assert(W.current.name==name,name)
    for _,row in ipairs(W.visible) do
        if row.id then assert(not W:HUDTarget(row.id),name.." still edits "..row.id) end
    end
    for _,id in ipairs(W.hudPages[name]) do
        local b=checkLink(id)
        assert(b.x>=0 and b.x+b:GetWidth()<=W.hudLinks:GetWidth()+.01 and -b.y+b:GetHeight()<=W.hudLinks:GetHeight(),id)
    end
end
for _,simple in ipairs({true,false}) do
    DFUI_CUR_PROFILE.__simple=simple
    W.expandedPage=nil
    for name in pairs(W.hudPages) do checkPage(name) end
    for i=1,6 do
        W.plateTab=i
        checkPage("完整姓名板")
    end
    for name,parent in pairs(W.hudParent) do
        W:Open(name)
        assert(not W.hudParent[parent] and W.current.name==parent and present(W.hudLinks),name)
    end
end
assert(W.SameSnapshot(baseline,DFUI.tempDB) and W.SameSnapshot(positions,DFUI_FRAMEPOS))
print("PASS both views and all plate tabs without changing values")
local function checkSelected(key)
    local id=W:HUDTarget(key)
    assert(I.mode==E and E.panelOwner and E.panelOwner.id==id and present(E.inspector),key.." "..tostring(id))
    if key=="Bars.showGryphoon" then assert(present(E.decor)) return end
    for _,c in ipairs(E.inspector.controls) do
        if present(c) and not c.keys[2] and (c.keys[1]==key or E:PanelEntry(c.keys[1]).colorID==key or E:PanelEntry(c.keys[1]).switch==key) then return c end
    end
    error("wrong inspector line "..key)
end
for name,key in pairs({["战斗与休息"]="Player.combatGlow",["外观与字体"]="Xprep.showXpBar"}) do
    W:Open(name)
    click(checkLink(key))
    checkSelected(key)
    I:Close()
    assert(W.current.name==name)
end
W:Open("动作条")
for _,id in ipairs({"Bars.hotkeyShow","Bars.macroShow","Bars.pagingShow"}) do
    click(checkLink(id))
    checkSelected(id)
    I:Close()
    assert(not I.mode and W.current.name=="动作条")
end
click(checkLink("MultiBarBottomRight"))
assert(E.panelOwner.id=="MultiBarBottomRight")
click(E.inspector.settings)
assert(not I.mode and W.current.name=="动作条")
-- A favorite from a removed tab opens the RGB channel and restores its origin.
local tint="Micro.microColor"
W:Search(tint)
local saved=S:Favorite(tint)
local result=assert(W.hudRows[tint])
if not saved then click(result.star) end
W:ExitSearch()
W:Open("我的收藏")
assert(present(W.hudRows[tint]))
click(W.hudRows[tint].button)
checkSelected(tint)
I:Close()
assert(W.current.name=="我的收藏")
if not saved then click(W.hudRows[tint].star) end
local key="Bars.multiBarTwoSpacing"
W:Search(key)
local row=assert(W.hudRows[key])
assert(present(row) and not row.input)
local starred=S:Favorite(key)
if not starred then click(row.star) end
assert(S:Favorite(key))
click(row.button)
local c=checkSelected(key)
local old=DFUI.tempDB.Bars.multiBarTwoSpacing
click(c.more.disabled and c.less or c.more)
assert(E:PanelValue(E.panelOwner,key)~=old and DFUI.tempDB.Bars.multiBarTwoSpacing==old)
E:Undo()
assert(E:PanelValue(E.panelOwner,key)==old)
I:Close()
assert(W.searching and S.edit:GetText()==key and present(W.hudRows[key]))
W:ExitSearch()
W:Open("我的收藏")
assert(present(W.hudRows[key]))
click(W.hudRows[key].button)
checkSelected(key)
I:Close()
assert(W.current.name=="我的收藏" and present(W.hudRows[key]))
if not starred then click(W.hudRows[key].star) end
assert(not not S:Favorite(key)==not not starred)
assert(W.SameSnapshot(baseline,DFUI.tempDB) and W.SameSnapshot(positions,DFUI_FRAMEPOS))
print("PASS launch, search, favorite, cancel, undo and return")
-- A real save from a keyboard search must restore the search window.
W:Search(key)
fire(S.edit,"OnEnterPressed")
c=checkSelected(key)
click(c.more.disabled and c.less or c.more)
local changed=E:PanelValue(E.panelOwner,key)
click(E.saveButton)
assert(not I.mode and W.searching and S.edit:GetText()==key and present(W.hudRows[key]))
assert(changed~=old and DFUI.tempDB.Bars.multiBarTwoSpacing==changed)
click(W.hudRows[key].button)
c=checkSelected(key)
assert(E:PanelValue(E.panelOwner,key)==changed)
click(changed>old and c.less or c.more)
click(E.saveButton)
assert(not I.mode and DFUI.tempDB.Bars.multiBarTwoSpacing==old)
W:ExitSearch()
-- Opening a setting during combat must not dismiss the window or write.
W:Open("动作条")
local combat=UnitAffectingCombat
UnitAffectingCombat=function() return true end
click(checkLink("MultiBarBottomRight"))
assert(not I.mode and W.current.name=="动作条" and W.base.mainFrame:IsShown())
UnitAffectingCombat=combat
print("PASS search save, reopen, restore and combat guard")
if arg[1]=="zhCN" and arg[2]=="1.0" then
    for _,id in ipairs(keys) do
        S:Jump(S.entries[id])
        checkSelected(id)
        I:Close()
        assert(not I.mode,id)
    end
    print("PASS all exact search destinations",table.getn(keys))
end
for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,z in ipairs({.8,1}) do
        screen(res[1],res[2],z)
        W:Clamp(4,4)
        checkPage("动作条")
        checkPage("玩家")
        checkPage("小型框体共用")
        checkPage("小地图")
        checkPage("背包")
        checkPage("外观与字体")
        checkPage("战斗提示")
        checkPage("完整姓名板")
    end
end
print("PASS HUD launch rows, 4 sizes x 2 UI scales",GetLocale(),arg[2])
-- A lost frame must not strand settings behind a dead link. Use the
-- registered frame collector, with only one component omitted after load.
local collect=E.collect
E.collect=function()
    local frames,labels=collect()
    labels[MultiBarBottomRight]=nil
    return frames,labels
end
W.hudSource=E.collect
W:Locate(S.entries[key])
assert(not I.mode and not W:HUDTarget(key) and present(W.rows[key]),"missing bar fallback")
assert(W:HUDTarget("Bars.multiBarOneSpacing")=="MultiBarBottomLeft")
E.collect=collect
print("PASS component unavailable, native setting remains editable")
