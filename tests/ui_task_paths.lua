-- Exercise real search rows and navigation, without any live player data.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire,viewport=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local K=DFUI.Presets
local copy,equal=DFUI.Tweaks.Clone,W.SameSnapshot
local reloads=0
function ReloadUI() reloads=reloads+1 end
local function saved()
    return {DFUI.tempDB,DFUI_PROFILES,DFUI_CUR_PROFILE,DFUI_FRAMEPOS,DFUI_PlatesCharacter,DFUI_MeterDB}
end
local function click(b)
    assert(b and b:IsShown() and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
DFUI_CUR_PROFILE.__simple=true
W:Open("概览")
-- Cold home with one star must still supply editable starter controls.
S:Favorite("Raid.prediction",true)
W:Open("概览")
for _,key in ipairs(W.homePicks) do
    local row=W.rows[key]
    assert(row and row:IsShown() and row.input and row.input:IsShown(),"cold mixed home "..key)
end
S:Favorite("Raid.prediction",true)
W:Open("概览")
-- Reopen a saved 2.2 layout from the dashboard without replacing it.
local presets,history=DFUI_CUR_PROFILE.__presets,S:HistoryCopy()
local profile=K:Environment().profile
S:RestoreHistory({"Player.textShow","Player.classColor","Target.textShow","Chat.chatTimestamps"})
for key,label in pairs({classic="经典旧世",expedition="巨龙时代",compact="紧凑布局"}) do
    DFUI_CUR_PROFILE.__presets={[profile]={hudLayout=key,selection={layout="classic"}}}
    W:Open("概览")
    assert(W.layoutBanner.name:GetText()==K.L(label))
    local fold
    for _,row in ipairs(W.visible) do
        if row.indicator and row.indicator:IsShown() then fold=row end
    end
    assert(fold and fold.trim and fold.indicator:GetText()=="+")
    click(fold.open)
    assert(W.showAllRecent)
    local close
    for _,row in ipairs(W.visible) do
        if row.indicator and row.indicator:IsShown() then close=row end
    end
    assert(close and close.trim and close.indicator:GetText()=="-")
    click(close.open)
    assert(not W.showAllRecent)
    click(W.layoutBanner.wizard)
    assert(K.options.hudOnly and K.options.layout==key and K.plan.layout==key)
    click(K.frame.cancel)
    assert(K:State().hudLayout==key)
    W:Open("动作条")
    assert(W.restLines.edit.row.indicator:GetText()=="+")
end
DFUI_CUR_PROFILE.__presets=presets
S:RestoreHistory(history)
W:Open("概览")
local before=copy(saved())
-- The home entry and /dfsetup must open the same single-page layout preview.
SlashCmdList.DFUIPRESETS()
assert(K.step=="welcome" and K.options.hudOnly and not K.frame.welcome.roles)
click(K.frame.cancel)
assert(equal(before,saved()) and reloads==0)
for _,pair in ipairs({{W.layoutBanner.wizard,"welcome"},{W.libraryButton,"library"},{W.importButton,"import"}}) do
    click(pair[1])
    assert(K.frame:IsShown() and K.step==pair[2],pair[2])
    if K.step=="welcome" then
        local panel=K.frame.welcome
        assert(table.getn(panel.cards)==3 and not panel.roles and K.options.hudOnly)
        assert(K.frame.scene.background and table.getn(K.frame.scene.guides)==24)
        for i,key in ipairs(K.layouts) do
            click(panel.cards[i])
            assert(K.options.layout==key and K.plan.layout==key and panel.cards[i].check:IsShown(),key)
            assert(panel.cards[i].art.page==3 and K.frame.caption:GetText()==K:Text(key))
        end
        click(panel.import)
        assert(K.step=="import")
        click(K.frame.back)
        assert(K.step=="welcome" and K.options.hudOnly and K.options.layout=="compact")
    end
    click(K.frame.cancel)
    assert(equal(before,saved()) and not K.frame:IsShown() and W.layoutBanner:IsShown(),pair[2])
end
for _,key in ipairs({"GUI-Dragonflight.smallerFrame","GUI-Dragonflight.guiFontScale",
    "Assist.autoAttack","HealPredict.enabled","Raid.dispel","Chat.largeChat","Bars.hotkeyShow"}) do
    W:Search(key)
    assert(S.results[1] and S.results[1].id==key and W.resultRows[1]:IsShown(),key)
    fire(S.edit,"OnEnterPressed")
    assert(W.rows[key]:IsShown() and not W.searching,key)
    W:ExitSearch()
    assert(W.current.name=="概览" and W.layoutBanner:IsShown())
end
assert(equal(before,saved()) and reloads==0)
W:Open("面板皮肤")
assert(W.basicPage and W.rows["Bank.enabled"]:IsShown())
click(W.lines[1].button)
assert(not W.basicPage and W.rows["Bank.enabled"]:IsShown())
-- Favorites can include a starter, a very wide setting and more than eight IDs.
local stars={"Raid.prediction","Player.textShow","Raid.width","Chat.timestampFormat","Chat.chatTimestamps",
    "Target.textShow","Bags.inventoryMode","Shield.shieldTint","Loot.autoloot"}
for i,id in ipairs(stars) do
    S:Favorite(id,true)
    W:Open("概览")
    local seen={}
    assert(table.getn(W.homePicks)==8)
    for j,key in ipairs(W.homePicks) do
        assert(not seen[key] and (not not S:Favorite(key))==(j<=i),key)
        seen[key]=true
    end
    if i==1 then assert(W.homePicks[1]==id and seen["GUI-Dragonflight.guiFontScale"]) end
    if i==2 then viewport(3440,1440,1) end
end
W:Open("我的收藏")
for _,id in ipairs(stars) do
    assert(W.rows[id] and W.rows[id]:IsShown(),id)
    S:Favorite(id,true)
end
W:Open("概览")
assert(W.homeStarter and table.getn(W.homePicks)==8 and equal(before,saved()) and reloads==0)
-- Defaults apply before the welcome page only on an empty account.
DFUI_FRAMEPOS,DFUI_PlatesCharacter,DFUI_MeterDB={},{},{}
DFUI_CUR_PROFILE={}
K:PrepareLogin("player")
assert(DFUI_CUR_PROFILE.__simple==nil)
DFUI_PROFILES={}
DFUI_CUR_PROFILE={__simple=false}
K:PrepareLogin("player")
assert(DFUI_CUR_PROFILE.__simple==false)
DFUI_CUR_PROFILE={}
K:PrepareLogin("player")
assert(K.welcome and DFUI_CUR_PROFILE.__simple==true)
DFUI_CUR_PROFILE.__simple=false
K:PrepareLogin("player")
assert(K.welcome and DFUI_CUR_PROFILE.__simple==false)
print("PASS settings task paths",GetLocale(),arg[2],arg[4])
