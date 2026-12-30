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
local function hit(text,id)
    W:Search(text)
    local r=assert(S.results[1],text)
    assert(r.id==id,text.." -> "..r.id)
    assert(W.resultRows[1] and W.resultRows[1]:IsShown(),id)
    return r
end
local function enter() fire(S.edit,"OnEnterPressed") end
local function click()
    local b=W.resultRows[1].button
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
local before=copy(saved())
for _,pair in ipairs({{"安装向导","welcome"},{"选择布局","welcome"},{"我的预设","library"},
    {"切换预设","library"},{"导入配置","import"},{"导出配置","export"},{"恢复配置","restore"},{"兼容检查","compat"}}) do
    hit(K.L(pair[1]),"open."..pair[2])
    assert(not K.frame or not K.frame:IsShown())
    click()
    assert(K.frame:IsShown() and K.step==pair[2],pair[1])
    K.frame:Hide()
    W:ExitSearch()
    assert(equal(before,saved()),pair[1])
end
for _,key in ipairs(K.layouts) do
    hit(K:Text(key),"open."..key)
    enter()
    assert(K.frame:IsShown() and K.step=="welcome" and K.options.layout==key and K.plan,key)
    K.frame:Hide()
    W:ExitSearch()
    assert(equal(before,saved()),key)
end
for _,pair in ipairs({{"窗口大小","GUI-Dragonflight.smallerFrame"},{"字体大小","GUI-Dragonflight.guiFontScale"}}) do
    hit(K.L(pair[1]),pair[2])
    enter()
    assert(W.rows[pair[2]]:IsShown() and not W.searching)
    W:ExitSearch()
end
hit(K.L("快捷绑定"),"open.binding")
W:ExitSearch()
hit(K.L("重载界面"),"open.reload")
click()
assert(W.modal:IsShown() and reloads==0)
W:Escape()
assert(not W.modal:IsShown())
W:ExitSearch()
local pending=W.pending
W.pending={["Chat.enabled"]=true}
hit(K.L("重载界面"),"open.reload")
enter()
assert(S.pendingOnly and table.getn(S.results)==1 and S.results[1].id=="Chat.enabled")
W:ExitSearch()
W.pending=pending
for _,filter in ipairs({"pendingOnly","recent","changed"}) do
    S[filter]=true
    for _,r in ipairs(S:Find(K.L("导入配置"))) do assert(not r.action) end
    S[filter]=nil
end
for _,pair in ipairs({{"自动攻击","Assist.autoAttack"},{"治疗预测","HealPredict.enabled"},
    {"团队驱散","Raid.dispel"},{"聊天字号","Chat.largeChat"},{"显示快捷键","Bars.hotkeyShow"}}) do
    hit(pair[1],pair[2])
    W:ExitSearch()
end
for _,key in ipairs({"Cooldowns.enabled","Orbs.enabled","MacroTools.enabled","ItemCompare.enabled"}) do
    local present
    for _,r in ipairs(S:Find(S:Title(S.entries[key]))) do if r.id==key then present=true end end
    assert(present,key)
end
for _,key in ipairs({"撤销","只看常用","显示全部","UI缩放"}) do
    W:Search(key)
    enter()
    assert(W.current.name=="概览" and not W.searching,key)
end
assert(equal(before,saved()) and reloads==0)
-- A contextual skin exists only while the actual panel is visible.
local original=BankFrame
BankFrame=CreateFrame("Frame",nil,UIParent)
function BankFrame:IsVisible() return self:IsShown() end
BankFrame:Show()
W:Open("面板皮肤")
assert(W.rows["Bank.enabled"]:IsShown() and W.restLines.more.n==21)
BankFrame:Hide()
W:Open("面板皮肤")
assert(not W.rows["Bank.enabled"]:IsShown() and W.restLines.more.n==22)
W:Locate(S.entries["Bank.enabled"])
assert(W.rows["Bank.enabled"]:IsShown() and not W.basicPage)
BankFrame=original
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
