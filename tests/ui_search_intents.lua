-- Exercise the search box and the real destinations, including keyboard routing.
DFUI_TEST_HUD_SETTINGS=true
local E,I,parts,find,fire,click=dofile("tests/ui_hud_parts.lua")
DFUI_TEST_HUD_SETTINGS=nil
local W,S,A,K=DFUI.gui.Workspace,DFUI.gui.Settings,DFUI.gui.Samples,DFUI.Presets
local function search(q,first)
    W:Search(q)
    local r=S.results[1]
    assert(r and r.id==first,q.." -> "..(r and r.id or "none"))
    assert(W.resultRows[1]:IsShown(),q)
end
local function enter() fire(S.edit,"OnEnterPressed") end
local function hud(q,key,id)
    search(q,key)
    enter()
    assert(I.mode==E and E.panelOwner and E.panelOwner.id==id,q.." -> "..tostring(E.panelOwner and E.panelOwner.id))
    I:Close()
    assert(W.searching and S.edit:GetText()==q)
    W:ExitSearch()
end
local function saved()
    return {DFUI.tempDB,DFUI_FRAMEPOS,DFUI_PlatesCharacter,DFUI_PROFILES,DFUI_CUR_PROFILE.__presets}
end
local clone=DFUI.Tweaks.Clone
for _,simple in ipairs({true,false}) do
    DFUI_CUR_PROFILE.__simple=simple
    W:Open("概览")
    local before=clone(saved())
    search("怪物读条","full.nameplates.showcastbar")
    assert(table.getn(S.results)==3 and S.results[3].id=="TargetCast.showBar")
    if simple then assert(A.shown and A.kind=="Plate" and W.castResults) end
    search("怪物读条太小","full.nameplates.heightcast")
    assert(S.results[2].id=="TargetCast.showBar")
    if simple then assert(A.shown and A.kind=="Plate" and W.castResults) end
    click(W.resultRows[2].button)
    assert(I.mode==E and E.panelOwner.id=="TargetCast")
    I:Close()
    hud("怪物读条太小","full.nameplates.heightcast","PlateSample")
    hud("队友血条太小","Mini.partyFrameScale","PartyMemberFrame1")
    local count=GetNumRaidMembers
    GetNumRaidMembers=function() return 10 end
    search("队友血条太小","Raid.width")
    assert(W:HUDTarget(S.results[1].id)=="DFUIRaidFrame")
    assert(S.results[2].id=="Raid.height" and S.results[3].id=="Raid.scale")
    GetNumRaidMembers=count
    search("字太小","GUI-Dragonflight.guiFontScale")
    assert(S.results[2].id=="Chat.largeChat" and S.results[3].id=="Player.healthSize" and S.results[4].id=="Target.healthSize")
    enter()
    assert(W.rows["GUI-Dragonflight.guiFontScale"]:IsShown())
    search("聊天字体","Chat.largeChat")
    enter()
    assert(W.current.name=="聊天" and W.rows["Chat.largeChat"]:IsShown())
    search("自动攻击","Assist.autoAttack")
    assert(S.results[2].id=="full.dfui.rightAttack")
    enter()
    assert(W.rows["Assist.autoAttack"]:IsShown())
    search(K.L("安装向导"),"open.setup")
    if simple then enter() else click(W.resultRows[1].button) end
    assert(K.step=="welcome" and K.frame:IsShown() and K.options.hudOnly)
    click(K.frame.cancel)
    assert(W.SameSnapshot(before,saved()),"navigation changed the profile")
    print("PASS settings, cast preview, party/raid, HUD and setup",GetLocale(),simple)

    S:RestoreHistory({})
    search(K.L("撤销"),"open.recent")
    assert(not S.results[2])
    enter()
    assert(W.current.name=="概览" and not W.searching and not S:HistoryCopy()[1])
    assert(W.base.scrollFrame:GetVerticalScroll()==math.min(W.recentTop,W.listRange))
    local key="Player.textShow"
    local old=DFUI.tempDB.Player.textShow
    W:Search(key)
    local input=W.rows[key].input
    input:SetChecked(not old)
    click(input)
    fire(W.body,"OnUpdate")
    search("撤销","open.recent")
    click(W.resultRows[1].button)
    assert(DFUI.tempDB.Player.textShow~=old and W.undo.record.id==key)
    local undo
    for _,row in ipairs(W.visible) do
        if row.other and row.other:IsShown() and row.other.text:GetText()==K.L("撤销") then undo=row.other end
    end
    click(assert(undo))
    assert(DFUI.tempDB.Player.textShow==old)
    print("PASS empty and populated history, explicit undo only",simple)
end

local mode=DFUI_Libs.libnameplate.Mode
DFUI_Libs.libnameplate.Mode=function() return "external" end
search("怪物读条太小","TargetCast.showBar")
assert(not W:HUDTarget("full.nameplates.heightcast"))
W:ExitSearch()
DFUI_Libs.libnameplate.Mode=mode
local targets=W.hudTargets
W.hudTargets=nil
local height=S:Find("怪物读条太小")
assert(height[1].id=="full.nameplates.heightcast" and not height[2])
W.hudTargets=targets
print("PASS external plates and settings-only size lookup")

-- The raid-style party can have its own saved dimensions. Opening its
-- team controls must not select the independent raid frame.
local grid=CreateFrame("Frame","DFUIPartyGrid",UIParent)
for _,method in ipairs({"GetPoint","GetEffectiveScale","GetTop","GetBottom","GetRight","IsVisible"}) do
    grid[method]=DFUIRaidFrame[method]
end
grid:SetWidth(150) grid:SetHeight(48)
grid:SetPoint("TOPLEFT",UIParent,"TOPLEFT",40,-60)
grid:Hide()
DFUI.Raid.partyRoot=grid
local db=DFUI.tempDB.Raid
local original=db.partyMode
db.partyMode=true
local before=clone(saved())
search("队友血条太小","open.partyGrid")
enter()
assert(I.mode==E and E.party and E.selected.id=="DFUIPartyGrid")
I:Close()
assert(W.searching and W.SameSnapshot(before,saved()))
db.partyMode=original
W:ExitSearch()
print("PASS separate raid-style party")

for _,filter in ipairs({"recent","changed","pendingOnly"}) do
    S[filter]=true
    for _,q in ipairs({"安装向导","撤销","界面缩放"}) do
        for _,r in ipairs(S:Find(q)) do assert(not r.action,filter.." / "..q) end
    end
    S[filter]=nil
end
assert(S:Find("Raid.clickOnDown")[1].id=="Raid.clickOnDown")
assert(S:Find("Player.combatGlow")[1].id=="Player.combatGlow")
assert(not S:Find("怪物读条太小 no_such_option")[1])
print("PASS filters, direct IDs and unrelated searches")

-- Like the client, the option index belongs to a category and is not fixed.
local opened,focused=0,0
OptionsFrame=CreateFrame("Frame")
OptionsFrame:Hide()
GameOptions={{name="Video"},{options={{name="USE_UISCALE"},{name="UI_SCALE"}}}}
OptionsFrameCategoryListScrollFrame=CreateFrame("ScrollFrame")
OptionsFrameContentScrollFrame=CreateFrame("ScrollFrame")
OptionsFrameCategoryListScrollFrame:SetVerticalScroll(48)
OptionsFrameContentScrollFrame:SetVerticalScroll(120)
function ShowUIPanel(frame)
    assert(frame==OptionsFrame)
    frame:Show()
    opened=opened+1
end
function OptionsListButton_OnClick(category,index)
    assert(category==2 and index==2)
    assert(OptionsFrameCategoryListScrollFrame:GetVerticalScroll()==0)
    assert(OptionsFrameContentScrollFrame:GetVerticalScroll()==0)
    focused=focused+1
end
function SetCVar() error("search must not change client settings") end
search("界面缩放","open.uiScale")
assert(S.results[2].id=="Nameplates.matchScale" and opened==0)
local combat=UnitAffectingCombat
UnitAffectingCombat=function() return true end
enter()
assert(opened==0 and W.base.mainFrame:IsShown())
UnitAffectingCombat=combat
enter()
assert(opened==1 and focused==1)
GameOptions=nil
W.base:OpenConfig()
search("界面缩放","open.uiScale")
click(W.resultRows[1].button)
assert(opened==2 and focused==1)
print("PASS client scale destination and combat guard")
