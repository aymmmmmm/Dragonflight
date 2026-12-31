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
local function localized(text)
    assert(text and text~="")
    if GetLocale()~="zhCN" and GetLocale()~="zhTW" then
        assert(not string.find(text,"[\228-\233][\128-\191][\128-\191]"),text)
    end
    return text
end
local function caption(b) return localized(b.text.dfFullCaption or b.text:GetText()) end
local function combos()
    local n=0
    for _,i in ipairs({2,4,5,6,7,8,9,10}) do
        local line=W.visible[i]
        assert(line.button:IsShown() and line.button.text:GetText()=="+")
        localized(line.text:GetText())
        local controls
        if i==2 then
            assert(line.left.popup and line.right.popup and not line.left.isItemChecked and not line.right.isItemChecked)
            controls={line.left,line.right}
        elseif i==5 then
            assert(line.check.kind=="CheckButton" and line.right.popup and not line.right.isItemChecked)
            controls={line.check,line.right}
        else
            assert(line.menu.popup and line.menu.isItemChecked)
            controls={line.menu}
        end
        assert(line.button.x+line.button:GetWidth()<=line.text.x)
        local edge=line.text.x+line.text:GetWidth()
        for _,b in ipairs(controls) do
            assert(b:IsShown() and b.relative==line and b.anchor=="LEFT" and b.y==0)
            assert(b.x>=edge and b:GetHeight()<=line:GetHeight() and b:GetWidth()>0)
            edge=b.x+b:GetWidth()
            if b.popup then caption(b) end
        end
        assert(edge<=line:GetWidth())
        n=n+1
    end
    assert(n==8 and key(W.visible[1])=="plateLayout" and key(W.visible[3])=="friendlyNameOnly")
end

-- Frozen before the change, including headings, shared timer summary and
-- the four ordinary settings at the end. Check both order and widget reuse.
local original={
    "plateLayout width healthHeight showHostile showFriendly castbar",
    "- plateLayout enemyClassColor friendlyClassColor healthOffset healthTexture healthHeight verticalHealth "..
    "width - unitFont unitFontSize friendlyNameClass fontStyle guildName useUnitFont shortNames - "..
    "attackMarker controlMarker combatBar stateCasting stateOnOther stateNoTarget stateOnMe castingColor onOtherColor "..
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
            assert(row:IsShown() and not row.menu and not row.left and not row.check)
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
click(W.commonTab)
assert(DFUI_CUR_PROFILE.__simple)
-- native.lua stubs GetChildren with a no-op. Give the real popup buttons
-- the same parent enumeration as the client for the disabled-entry checks.
local create=CreateFrame
function CreateFrame(kind,name,parent,template)
    local f=create(kind,name,parent,template)
    function f:GetChildren()
        local children={}
        for _,child in ipairs(frames) do
            if child.parent==self and child.kind=="Button" then table.insert(children,child) end
        end
        return unpack(children)
    end
    return f
end
click(W.objectButtons["姓名板"])
CreateFrame=create
assert(W.plateTab==1 and W.tabs[1].tabAccent:IsShown() and W.current.name=="完整姓名板")
local function firstScreen()
    local n=0
    assert(table.getn(W.visible)==13 and base.scrollFrame:GetVerticalScroll()==0)
    combos()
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
            if arg[5]=="views" then print("VIEW",sw,sh,GetLocale(),arg[2],ui,main:GetScale(),effective) end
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
local records={}
for _,field in ipairs(P.fields) do records[field.def.key]=field.record end
local function entry(b,item)
    if not b.popup:IsShown() then click(b) end
    assert(b.popup:IsShown() and DFUI.tools.DropDownOpen())
    for _,f in ipairs(frames) do
        if f.parent==b.popup and f.itemText==item then
            assert(f:IsShown() and localized(f.text:GetText())==b.choiceLabel(item),item)
            return f
        end
    end
    error("missing menu item "..item)
end
local function pick(b,item)
    local option=entry(b,item)
    click(option)
    if b.isItemChecked then
        assert(b.popup:IsShown() and DFUI.tools.DropDownOpen(),item)
        assert(option.dfMenuCheck:IsShown()==b.isItemChecked(item),item)
    else
        assert(not b.popup:IsShown() and b.selectedValue==item,item)
    end
end
local function toggle(i,name)
    local b,r=W.visible[i].menu,records[name]
    local before=S:Values(r)=="1"
    assert(entry(b,r.id).dfMenuCheck:IsShown()==before,name)
    pick(b,r.id)
    assert(b.isItemChecked(r.id)~=before,name)
end
local function checkDraft(changes)
    assert(W.SameSnapshot(saved,DFUI_PlatesCharacter) and W.SameSnapshot(live,P.active.config))
    local count=0
    for name,value in pairs(changes) do
        count=count+1
        assert(W.draft and W.draft.config[name]==value,name)
    end
    if count==0 then
        assert(not W.draft)
        for name,r in pairs(records) do
            local store=P.active.values
            for _,k in ipairs(r.field.parts) do store=store[k] end
            assert(S:Values(r)==store,name)
        end
        return
    end
    assert(P:SceneCurrent(W.draft) and table.getn(W.draft.rows)==count)
    for _,delta in ipairs(W.draft.rows) do
        local name=delta.field.def.key
        local value=changes[name]
        assert(value~=nil and records[name].field==delta.field,name)
        if value==true or value=="show" then value="1"
        elseif value==false or value=="hide" then value="0" end
        assert(delta.value==value and S:Values(records[name])==value,name)
        local raw=W.draft.source
        for _,k in ipairs(delta.field.parts) do raw=raw[k] end
        assert(raw==value,name)
    end
end
local function discard()
    DFUI.tools.CloseDropDown()
    click(W.bar[2])
    checkDraft({})
end
do
    local multi,picks=0,0
    local basic=DFUI.Tweaks.Clone(DFUI.tempDB.Nameplates)
    for _,i in ipairs({4,6,7,8,9,10}) do
        local line=W.visible[i]
        local b=line.menu
        local initial=caption(b)
        local n=0
        for name in string.gfind(expected[i],"%S+") do
            n=n+1
            local id=records[name].id
            assert(b.dfItems[n]==id,name)
            base:SyncScrollRange(line.yTop)
            toggle(i,name)
            checkDraft({[name]=not live[name]})
            assert(line.mark:IsShown())
            assert((string.find(caption(b),b.choiceLabel(id),1,true)~=nil)==not live[name],name)
            discard()
            assert(b.isItemChecked(id)==live[name] and caption(b)==initial,name)
            assert(not line.mark:IsShown())
            multi=multi+1
        end
        assert(table.getn(b.dfItems)==n)
    end
    local visibility={"inherit","show","hide"}
    local formats={"percent","cur","curperc","curmax","curmaxs","curmaxperc","curmaxpercs","deficit"}
    local health=W.visible[5]
    local pair=W.visible[2]
    assert(live.showHostile=="show" and live.showFriendly=="hide")
    assert(caption(pair.left)~=caption(pair.right))
    for _,spec in ipairs({{"showHostile",pair.left,visibility},{"showFriendly",pair.right,visibility},
                          {"hpFormat",health.right,formats}}) do
        local name,b,items=unpack(spec)
        assert(table.concat(b.dfItems," ")==table.concat(items," "))
        assert(b.selectedValue==live[name])
        local initial=caption(b)
        for _,v in ipairs(items) do
            base:SyncScrollRange(b.parent.yTop)
            if v==live[name] then pick(b,items[1]) end
            assert(entry(b,v).dfMenuCheck:IsShown()==false)
            pick(b,v)
            assert(string.find(caption(b),b.choiceLabel(v),1,true),name)
            if v==live[name] then checkDraft({})
            else checkDraft({[name]=v}) discard() end
            assert(b.selectedValue==live[name] and caption(b)==initial)
            picks=picks+1
        end
    end
    assert(multi==15 and picks==14)
    assert(health.check:GetChecked())
    health.check:SetChecked(false)
    click(health.check)
    checkDraft({showHP=false})
    assert(health.right.disabled and health.right.selectedValue==live.hpFormat)
    health.right:StepChoice(1)
    checkDraft({showHP=false})
    discard()
    assert(health.check:GetChecked() and not health.right.disabled)
    assert(W.SameSnapshot(basic,DFUI.tempDB.Nameplates))
    print("PASS plate combos",GetLocale(),"6 multi + 1 pair + 1 double",multi,"toggles",picks,"choices, HP switch and discard")

    -- A parent refresh must keep the popup usable and a child's stored
    -- preference intact. The second cast row also depends on the first.
    for _,set in ipairs({{7,"castbar","castSpellName"},{9,"showDebuffs","ownDebuffs"}}) do
        local i,parent,child=unpack(set)
        local b,id=W.visible[i].menu,records[child].id
        toggle(i,child)
        toggle(i,parent)
        local option=entry(b,id)
        assert(option.disabled and option.dfMenuCheck:IsShown() and caption(b)==DFUI.L("无"))
        fire(option,"OnClick")
        checkDraft({[child]=true,[parent]=false})
        if i==7 then assert(W.visible[8].menu.disabled) end
        toggle(i,parent)
        assert(not option.disabled and not W.visible[8].menu.disabled)
        checkDraft({[child]=true})
        toggle(i,child)
        checkDraft({})
        DFUI.tools.CloseDropDown()
    end
    DFUI.tempDB.Nameplates.classColor=false
    W:Refresh()
    assert(W.visible[4].menu.disabled)
    checkDraft({})
    DFUI.tempDB.Nameplates.classColor=basic.classColor
    W:Refresh()
    assert(not W.visible[4].menu.disabled)

    -- Edits from expanded widgets and the compact controls stay in sync.
    local line=W.visible[7]
    click(line.button)
    local spell=records.castSpellName
    local w=W.rows[spell.id].input
    assert(w==widgets[spell.id])
    w:SetChecked(true)
    click(w)
    checkDraft({castSpellName=true})
    assert(string.find(caption(line.menu),line.menu.choiceLabel(spell.id),1,true))
    toggle(7,"castSpellName")
    assert(not w:GetChecked())
    checkDraft({})
    DFUI.tools.CloseDropDown()
    click(line.button)
    print("PASS dependent menus, saved child values and expanded controls")

    -- A rejected choice must restore its caption and leave both stores alone.
    DFUI_PlatesCharacter.pendingScene="sceneTank"
    click(entry(health.right,"percent"))
    assert(not W.draft and health.right.selectedValue==live.hpFormat)
    DFUI_PlatesCharacter.pendingScene=nil
    P.active.firstInvalid=records.showHP.field
    P.active.repaired[records.showHP.field]=true
    health.check:SetChecked(false)
    click(health.check)
    assert(health.check:GetChecked())
    P.active.firstInvalid,P.active.repaired[records.showHP.field]=nil,nil
    checkDraft({})
    W:Refresh()
    print("PASS pending plan and invalid profile guards")
end
local seen,total={},0
for i=1,13 do
    local line=W.visible[i]
    local fold=not line.id
    local tier=({[11]="edit",[12]="more",[13]="global"})[i] or "main"
    local count=({[11]=18,[12]=70,[13]=8})[i]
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
assert(total==117 and table.getn(P.fields)==117)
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
do
    saved,live=DFUI.Tweaks.Clone(DFUI_PlatesCharacter),DFUI.Tweaks.Clone(P.active.config)
    click(W.tabs[1])
    local pair,health=W.visible[2],W.visible[5]
    local changes={showHostile="inherit",showFriendly="show",hpFormat="percent",targetHighlight=false}
    pick(pair.left,changes.showHostile)
    pick(pair.right,changes.showFriendly)
    pick(health.right,changes.hpFormat)
    toggle(6,"targetHighlight")
    DFUI.tools.CloseDropDown()
    assert(string.find(caption(pair.left),DFUI.L("敌方"),1,true))
    assert(string.find(caption(pair.right),DFUI.L("友方"),1,true))
    checkDraft(changes)
    click(W.bar[1])
    assert(W.review=="draft" and W.candidate==W.draft and not pair:IsShown() and not health:IsShown())
    checkDraft(changes)
    click(W.bar[2])
    assert(W.modal:IsShown())
    checkDraft(changes)
    click(W.modal.yes)
    assert(not W.draft and not W.review and not W.modal:IsShown())
    for name,value in pairs(changes) do assert(P.active.config[name]==value,name) end
    local plate=DFUI_PlatesCharacter.config.nameplates
    assert(plate.showhostile=="inherit" and plate.showfriendly=="1" and plate.hptextformat=="percent")
    assert(plate.targethighlight=="0" and plate.width=="134" and DFUI_PlatesCharacter.config.unknown.keep==1)
    assert(pair:IsShown() and pair.left.selectedValue=="inherit" and pair.right.selectedValue=="show")
    assert(health.right.selectedValue=="percent" and not health.mark:IsShown())
    print("PASS plate combo diff, confirmation and apply",4)
end
W:Open("概览")
click(W.allTab)
assert(not DFUI_CUR_PROFILE.__simple)
fullView()
print("PASS full view before and after",table.getn(original),"tabs")
