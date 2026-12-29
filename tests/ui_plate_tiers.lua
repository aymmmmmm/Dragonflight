-- Real V2 controls with a disposable character. Enable parents so the test
-- exercises the input handlers, including those normally disabled on login.
DFUI_TEST_V2_FIXTURE=true
function DFUI_TEST_V2_LOAD()
    DFUI_PlatesCharacter={config={
        nameplates={width="112",showhp="1",targetzoom="1",targethighlight="1",ccombatcasting="1"},
        dfui={friendlyNameOnly="1",useSharedTimers="1"},unknown={keep=1}}}
end
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE,DFUI_TEST_V2_LOAD=nil,nil
local function click(b)
    assert(b and b:IsShown() and not b.disabled and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
local function key(row)
    local r=row.id and S.entries[row.id]
    return r and (r.field and r.field.def.key or r.id) or "-"
end

-- Frozen before the change, including headings, shared timer summary and
-- the four ordinary settings at the end. Check both order and widget reuse.
local original={
    "plateLayout width healthHeight showHostile showFriendly castbar",
    "- plateLayout enemyClassColor friendlyClassColor healthOffset healthTexture healthHeight verticalHealth "..
    "width - unitFont unitFontSize friendlyNameClass fontStyle guildName useUnitFont shortNames - "..
    "attackMarker combatBar stateCasting stateOnOther stateNoTarget stateOnMe castingColor onOtherColor "..
    "noTargetColor onMeColor combatBorder - estimateHP minDamageFraction minImprovements hpFormat hpAlign "..
    "combatName showHP shortNumbers - glowColor highlightColor inactiveAlpha targetGlow targetHighlight "..
    "targetZoom zoomBonus - backgroundColor borderColor blizzardBorder hiDPI borderSize pixelPerfect "..
    "borderEnemy borderFriendly borderFriendlyNPC borderNeutral",
    "- importantCasts castHeight castbar castSpellName castTargetOnly",
    "- timerDays debuffTimers dynamicTimer timerFont timerSize timerHours timerLow timerTenths timerMinutes "..
    "timerSeconds - prioritizeDebuffs debuffOffset debuffBlacklist debuffFilter debuffPosition debuffStacks "..
    "debuffWhitelist debuffSize debuffSpacing estimateDebuffs ownDebuffs showDebuffs - raidX raidY raidAnchor "..
    "raidSize totemIcons - comboPoints",
    "- showFriendly showHostile - nameOnlyThrough rightAttack rightThreshold clickThrough overlap rightLook "..
    "verticalOffset - friendlyNameOnly hideCritter hideEnemyNPC hideEnemyPlayer hideFriendlyNPC "..
    "hideFriendlyPlayer keepInjured hideNeutral keepTarget hideTotem",
    "- menuFont menuFontSize regionFont settingsLanguage reloadMarker showUnsupported - blizzardText "..
    "blizzardSize foreignSize foreignText hideForeignSwipe totalThreshold - useSharedTimers "..
    "Nameplates.castbar Nameplates.classColor Ui.showPlates Nameplates.matchScale",
}
local widgets={}
local function fullView()
    W:Open("姓名板")
    for i,expected in ipairs(original) do
        click(W.tabs[i])
        local actual={}
        for _,row in ipairs(W.visible) do
            assert(row:IsShown())
            table.insert(actual,key(row))
            if row.id then
                local r=S.entries[row.id]
                if r.field then
                    assert(row.input and (not widgets[r.id] or widgets[r.id]==row.input),r.id)
                    widgets[r.id]=row.input
                    local label=DFUI.PlateSettings:Label(GetLocale(),r.field.def)
                    assert(string.sub(row.fullLabel,1,string.len(label))==label,r.id)
                end
            end
        end
        assert(table.concat(actual," ")==expected,"tab "..i)
    end
end
fullView()
local saved=DFUI.Tweaks.Clone(DFUI_PlatesCharacter)
local live=DFUI.Tweaks.Clone(P.active.config)
W:Open("概览")
click(W.lines[2].other)
assert(DFUI_CUR_PROFILE.__simple)
click(W.objectButtons["姓名板"])
assert(W.plateTab==1 and W.tabs[1].tabAccent:IsShown() and W.current.name=="完整姓名板")
local function firstScreen()
    local n=0
    assert(table.getn(W.visible)==13 and base.scrollFrame:GetVerticalScroll()==0)
    local bottom=0
    for _,row in ipairs(W.visible) do
        assert(row:IsShown() and row.yTop>=bottom)
        bottom=row.yTop+row:GetHeight()
        if row.yTop<W.viewportHeight then n=n+1 end
    end
    assert(n>0 and n<=12,n)
    return n
end
do
    local cvar,scale,width,height=GetCVar,UIParent.GetEffectiveScale,UIParent.GetWidth,UIParent.GetHeight
    local sw,sh,ui,normal,hidden=1366,768,1,0,0
    function GetCVar(k)
        if k=="gxResolution" then return sw.."x"..sh end
        if k=="uiScale" then return tostring(ui) end
        return cvar(k)
    end
    function UIParent:GetEffectiveScale() return ui*sh/768 end
    function UIParent:GetWidth() return sw end
    function UIParent:GetHeight() return sh end
    for _,factor in ipairs({1,.8}) do
        ui=factor
        for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
            sw,sh=size[1],size[2]
            W:Clamp(99999,99999)
            W:Refresh()
            local main=base.mainFrame
            local effective=UIParent:GetEffectiveScale()*main:GetScale()
            assert((main.x+920)*effective<sw and (main.y+724)*effective<sh)
            assert(A.shown)
            normal=math.max(normal,firstScreen())
            click(A.toggle)
            assert(not A.shown)
            hidden=math.max(hidden,firstScreen())
            click(A.toggle)
        end
    end
    GetCVar,UIParent.GetEffectiveScale,UIParent.GetWidth,UIParent.GetHeight=cvar,scale,width,height
    W:Clamp(0,0)
    W:Refresh()
    print("PASS first screen max",GetLocale(),arg[2],normal,hidden,"4 sizes x 2 UI scales, 10 common + 3 folds")
end

-- Only a registered editor sample is selectable. Recheck it at click time.
local I=DFUI.Interaction
local collect,openAt=I.editor.collect,I.OpenAt
local sample,opened=CreateFrame("Frame")
local function editorButton() return W.visible[11].other end
-- With the editor panels loaded, the page offers the editor's own sample.
local panels=DFUI.gui.EditPanels
local own=panels and panels.PlateSample
if own then
    local seen
    I.OpenAt=function(_,f) seen=f end
    W:Refresh()
    assert(editorButton():IsShown())
    click(editorButton())
    assert(seen==own)
    I.OpenAt=openAt
    panels.PlateSample=nil
    W:Refresh()
end
assert(not editorButton():IsShown())
I.editor.collect=function() return {sample},{[sample]="姓名板样例"} end
I.OpenAt=function(_,f) opened=f end
W:Refresh()
click(editorButton())
assert(opened==sample)
opened=nil
I.editor.collect=collect
click(editorButton())
assert(not opened)
I.OpenAt=openAt
W:Refresh()
assert(not editorButton():IsShown())
if own then panels.PlateSample=own W:Refresh() end
print("PASS editor sample present, removed and absent")

local function edit(row)
    local r=S.entries[row.id]
    local w,d=row.input,r.field.def
    local before=S:Values(r)
    assert(widgets[r.id]==w and row:IsShown() and w:IsShown() and not w.dfParentOff and not w.disabled,r.id)
    base:SyncScrollRange(row.yTop)
    local pos=base.scrollFrame:GetVerticalScroll()
    assert(row.yTop>=pos and row.yTop+row:GetHeight()<=pos+W.viewportHeight,r.id)
    if r.kind=="checkbox" then
        w:SetChecked(before~="1")
        click(w)
    elseif r.kind=="dropdown" then
        w:StepChoice(1)
    else
        local value
        if r.kind=="color" then value="0.31,0.22,0.13,0.65"
        elseif r.kind=="list" then value="frostbolt"
        else
            assert(row.slide and d.kind=="number",r.id)
            local step=d.spec[3] or 1
            local v=tonumber(before)
            value=tostring(v+step<=d.spec[2] and v+step or v-step)
        end
        w:SetText(value)
        fire(w,"OnEnterPressed")
    end
    assert(W.draft and P:SceneCurrent(W.draft) and S:Values(r)~=before,r.id.." not staged")
    local got
    for _,delta in ipairs(W.draft.rows) do
        if delta.field==r.field then got=delta.value end
    end
    assert(got==S:Values(r),r.id.." missing diff")
    assert(W.SameSnapshot(saved,DFUI_PlatesCharacter) and W.SameSnapshot(live,P.active.config),r.id.." applied early")
    click(W.bar[2])
    assert(not W.draft and S:Values(r)==before and row:IsShown(),r.id.." discard")
end
local expected={
    "plateLayout","showHostile showFriendly","friendlyNameOnly","enemyClassColor friendlyClassColor",
    "showHP hpFormat","targetGlow targetHighlight targetZoom","castbar castSpellName",
    "castTargetOnly importantCasts","showDebuffs prioritizeDebuffs ownDebuffs","combatBar attackMarker combatBorder",
}
local seen,total={},0
for i=1,13 do
    local line=W.visible[i]
    local fold=not line.id
    local tier=({[11]="edit",[12]="more",[13]="global"})[i] or "main"
    local count=({[11]=18,[12]=69,[13]=8})[i]
    if fold then
        local text=line.text:GetText()
        if GetLocale()~="zhCN" and GetLocale()~="zhTW" then assert(not string.find(text,"[\228-\233][\128-\191][\128-\191]"),text) end
        base:SyncScrollRange(line.yTop+line:GetHeight()-W.viewportHeight)
        click(line.button)
        local first=W.visible[i+1]
        assert(first.yTop+first:GetHeight()<=base.scrollFrame:GetVerticalScroll()+W.viewportHeight,text)
    end
    local rows,keys={},{}
    local n=fold and table.getn(W.visible)-13 or 1
    for j=1,n do
        local row=W.visible[fold and i+j or i]
        assert(row.id and not seen[row.id] and DFUI.gui.SettingTiers[row.id]==tier,row.id or tier)
        seen[row.id],total=true,total+1
        table.insert(rows,row)
        table.insert(keys,key(row))
    end
    if count then assert(n==count,tier) else assert(table.concat(keys," ")==expected[i],i) end
    for _,row in ipairs(rows) do edit(row) end
    if fold then
        click(line.button)
        for _,row in ipairs(rows) do assert(not row:IsShown(),row.id) end
    end
end
assert(total==116 and table.getn(P.fields)==116)
for _,field in ipairs(P.fields) do assert(seen[field.record.id],field.path) end
print("PASS original inputs, draft and discard",total,"21 + 18 + 69 + 8")

-- Preview and confirmation stay in the original flow even across a fold.
local width=S.entries["full.nameplates.width"]
click(W.visible[11].button)
local input=W.rows[width.id].input
input:SetText("134")
fire(input,"OnEnterPressed")
click(W.visible[11].button)
assert(not W.rows[width.id]:IsShown() and W.draft.config.width==134)
assert(string.find(W.visible[11].text:GetText(),"* ",1,true))
click(W.bar[1])
assert(W.review=="draft" and W.candidate==W.draft and table.getn(W.candidate.rows)==1)
assert(W.candidate.rows[1].field==width.field and W.candidate.rows[1].value=="134")
click(W.bar[2])
assert(W.modal:IsShown() and W.SameSnapshot(saved,DFUI_PlatesCharacter) and P.active.config.width==112)
click(W.modal.yes)
assert(not W.review and not W.draft and P.active.config.width==134)
assert(not string.find(W.visible[11].text:GetText(),"* ",1,true))
assert(DFUI_PlatesCharacter.config.nameplates.width=="134" and DFUI_PlatesCharacter.config.unknown.keep==1)
W:Locate(width)
assert(W.rows[width.id]:IsShown() and W.rows[width.id].input==input)
print("PASS review, confirm, apply and direct jump")
W:Open("概览")
click(W.lines[2].other)
assert(not DFUI_CUR_PROFILE.__simple)
fullView()
print("PASS full view before and after",table.getn(original),"tabs")
