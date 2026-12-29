-- Use the real V2 shell, lazy settings and callbacks. Until the TOCs merge,
-- load the package before the fixture builds its navigation.
DFUI_TEST_V2_FIXTURE=true
-- Approximate UI units only, as in ui_locales.lua.
function DFUI_TEST_STRING_WIDTH(fs)
    local _,size=fs:GetFont()
    local width=0
    for ch in string.gfind(fs.text or "","[%z\1-\127\194-\244][\128-\191]*") do
        local n=string.byte(ch)
        width=width+(n>=224 and 1 or n>=192 and .66 or n==32 and .32 or .56)
    end
    return width*(size or 13)
end
function DFUI_TEST_V2_LOAD()
    if not DFUI.gui.GlobalLook then
        dofile("data/global_look_locale.lua")
        dofile("data/global_look.lua")
        dofile("modules/gui/global_look.lua")
    end
    DFUI_PlatesCharacter={config={nameplates={width="112",heighthealth="8"},unknown={keep=1}}}
end
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE,DFUI_TEST_V2_LOAD=nil,nil
local page,L=DFUI.gui.GlobalLook,DFUI.L
local copy,equal=DFUI.Tweaks.Clone,W.SameSnapshot
local function click(b)
    assert(b and b:IsShown() and not b.disabled and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
local function selectItem(b,item)
    click(b)
    assert(b.popup:IsShown())
    for _,entry in ipairs(frames) do
        if entry.parent==b.popup and entry.itemText==item then
            click(entry)
            assert(not b.popup:IsShown())
            return
        end
    end
    error("missing item "..item)
end
local function caption(fs)
    local text=fs.dfFullCaption or fs:GetText()
    assert(text and text~="")
    if GetLocale()~="zhCN" and GetLocale()~="zhTW" then
        assert(not string.find(text,"[\228-\233][\128-\191][\128-\191]"),text)
    end
    return text
end
local function line(text)
    for _,row in ipairs(W.visible) do
        if row.text and row.text:GetText()==text then return row end
    end
    error("missing line "..text)
end
local function value(id)
    return (S:Values(assert(S.entries[id],id)))
end
local function edit(id,v)
    local r=S.entries[id]
    S:Shortcut(r.m,r.k,copy(v))
end
local function fullPage(name,order)
    W:Open(name)
    local ids={}
    for _,row in ipairs(W.visible) do if row.id then table.insert(ids,row.id) end end
    assert(table.concat(ids," ")==order,table.concat(ids," "))
end
local function originalPages()
    DFUI_CUR_PROFILE.__simple=nil
    fullPage("配置窗口","GUI-Dragonflight.globalFont GUI-Dragonflight.smallerFrame GUI-Dragonflight.sideView GUI-Dragonflight.homeMinMaxColor GUI-Dragonflight.homeTimeColor GUI-Dragonflight.guiFontScale")
    fullPage("共用配色","Colors.colorMana Colors.colorRage Colors.colorFocus Colors.colorEnergy Colors.colorScheme Colors.colorWarrior Colors.colorMage Colors.colorRogue Colors.colorDruid Colors.colorHunter Colors.colorShaman Colors.colorPriest Colors.colorWarlock Colors.colorPaladin Colors.statusTextMode Colors.unitNameClass")
end
originalPages()
local routes,seen={},{}
local total,linked=0,0
for id,g in pairs(W.routes) do
    routes[id]=g
    total=total+1
    assert(g.object.name~=page.name,id)
end
assert(total==699 and table.getn(page.groups)==4)
for i,g in ipairs(page.groups) do
    assert(table.getn(g.ids)==({11,10,13,7})[i])
    for _,id in ipairs(g.ids) do
        assert(DFUI.gui.SettingTiers[id]=="global" and not seen[id],id)
        seen[id]=true
        linked=linked+1
        local r=S.entries[id]
        local d=DFUI.defaults[r.m][r.k]
        if g.kind=="dark" then assert(d[2]=="slider" and equal(d[3],{0,1,.1}),id)
        elseif g.kind=="font" then
            assert(d[2]=="dropdown" and equal(d[3],DFUI.defaults["GUI-Dragonflight"].globalFont[3]),id)
        else assert(d[2]=="colour" and table.getn(d[1])==3,id) end
    end
end
for _,id in ipairs(page.excluded) do
    assert(not seen[id] and DFUI.gui.SettingTiers[id]=="global",id)
    seen[id]=true
end
for id,tier in pairs(DFUI.gui.SettingTiers) do if tier=="global" then assert(seen[id],id) end end
assert(linked==41 and table.getn(page.excluded)==11)
print("PASS global tier",linked,"compatible",table.getn(page.excluded),"excluded",total,"original routes")

local function saved()
    return {DFUI.tempDB,DFUI_PROFILES,DFUI_FRAMEPOS,DFUI_CUR_PROFILE,DFUI_SettingsHistory,DFUI_PlatesCharacter}
end
DFUI_CUR_PROFILE.__simple=true
local original=copy(saved())
click(W.objectButtons["通用界面"])
-- With five direct tabs in the common view the page is a tab of its own;
-- with four it stays in the category menu.
local direct
for _,b in ipairs(W.categories.buttons) do
    if b:IsShown() and b.target==page.name then direct=b end
end
if direct then click(direct) else selectItem(W.categories.menu,L(page.name)) end
assert(W.current.name==page.name and W.objectButtons["通用界面"].marker:IsShown())
assert(caption((direct or W.categories.buttons[4]).text)==L(page.name))
assert(table.getn(W.visible)==14 and W.visible[1].group.name=="全局外观")
local function counts(g,n)
    local expected=string.format(L("%d 处跟随 · %d 处单独设置"),n,table.getn(g.ids)-n)
    assert(caption(g.row.details.text)==(g.open and "-  " or "+  ")..expected,g.kind.." "..expected)
end
local sw,sh,scale
function GetCVar(key)
    if key=="gxResolution" then return sw.."x"..sh end
    if key=="uiScale" then return tostring(scale) end
    return "1"
end
function UIParent:GetEffectiveScale() return scale*sh/768 end
function UIParent:GetWidth() return sw end
function UIParent:GetHeight() return sh end
for _,ui in ipairs({1,.8}) do
    for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
        sw,sh,scale=size[1],size[2],ui
        W:SizeWindow()
        W:Refresh()
        local window=base.mainFrame:GetScale()
        local effective=window*UIParent:GetEffectiveScale()
        assert(920*effective<=sw and 724*effective<=sh)
        assert(value("GUI-Dragonflight.guiFontScale")==tonumber(arg[2]))
        line(string.format(L("客户端界面缩放 %.2f"),scale))
        for i,g in ipairs(page.groups) do
            local row=g.row
            assert(row==W.visible[i+1] and row:IsShown() and caption(row.label)==L(g.title))
            assert(row.input.x+row.input.w<=row.w+row.details.x-row.details.w)
            assert(row.input.h<=row.h and row.details.h<=row.h)
            assert(not row.details.text.dfFullCaption and not row.label.dfFullCaption)
            counts(g,({11,9,2,7})[i])
        end
        print("VIEW",sw,sh,GetLocale(),arg[2],ui,window,effective)
    end
end
for _,section in ipairs(page.sections) do
    for _,id in ipairs(section.ids) do assert(W.rows[id]:IsShown() and W.rows[id].input,id) end
    local function toggle() click(line(L(section.fold)).button) end
    toggle()
    for _,id in ipairs(section.more) do assert(W.rows[id]:IsShown() and W.rows[id].input,id) end
    local first=W.rows[section.more[1]]
    assert(first.yTop+first:GetHeight()<=base.scrollFrame:GetVerticalScroll()+W.viewportHeight)
    toggle()
    for _,id in ipairs(section.more) do assert(not W.rows[id]:IsShown(),id) end
end
assert(equal(original,saved()),"opening or expanding wrote settings")
print("PASS navigation, read-only opening, window and color controls")

-- Borrowed controls use the normal pending/reload and warning paths.
do
    local id="GUI-Dragonflight.guiFontScale"
    local size=value(id)
    W.rows[id].input:SetValue(size==1 and 1.2 or 1)
    assert(W.pending[id] and value(id)~=size)
    W.rows[id].input:SetValue(size)
    assert(not W.pending[id] and value(id)==size)
    local win=W.rows["GUI-Dragonflight.smallerFrame"].input
    win:SetChecked(false) click(win)
    assert(base.mainFrame:GetScale()==1)
    win:SetChecked(true) click(win)
    assert(base.mainFrame:GetScale()==.85)
    selectItem(W.rows["Colors.colorScheme"].input,"Vanilla")
    assert(W.modal:IsShown() and value("Colors.colorScheme")=="Dragonflight")
    W.modal:Hide()
    click(line(L(page.sections[2].fold)).button)
    local slider=W.rows["Colors.colorMage"].input
    for i,rgb in ipairs(page.palette) do
        slider:SetValue(i)
        fire(slider,"OnValueChanged")
        assert(equal(value("Colors.colorMage"),rgb),i)
    end
    edit("Colors.colorMage",original[1].Colors.colorMage)
    click(line(L(page.sections[2].fold)).button)
    assert(equal(original[1],DFUI.tempDB))
    print("PASS font size, window scale, color scheme warning and palette",table.getn(page.palette))
end

-- Observe even redundant writes. Validate the callback argument separately
-- from the stored value because callbacks run under pcall.
local writes,calls,heard={},{},{}
local set=DFUI.SetTempDBNoCallback
function DFUI:SetTempDBNoCallback(m,k,v)
    local id=m.."."..k
    writes[id]=(writes[id] or 0)+1
    set(self,m,k,v)
end
local function watch(id)
    local r=S.entries[id]
    local key=r.m.."_"..r.k.."_changed"
    DFUI.callbacks[key]=DFUI.callbacks[key] or {}
    table.insert(DFUI.callbacks[key],function(v)
        calls[id]=(calls[id] or 0)+1
        heard[id]=v
    end)
end
for id in pairs(seen) do watch(id) end
watch("GUI-Dragonflight.globalFont")
local function check(changes,fn)
    local expected=copy(DFUI.tempDB)
    writes,calls,heard={},{},{}
    fn()
    for id,v in pairs(changes) do
        local r=S.entries[id]
        expected[r.m][r.k]=v
        assert(writes[id]==1 and calls[id]==1 and equal(heard[id],v),id.." callback")
        assert(equal(value(id),v),id.." value")
        writes[id],calls[id]=nil,nil
    end
    assert(not next(writes) and not next(calls),"unexpected edit "..tostring(next(writes) or next(calls)))
    assert(equal(expected,DFUI.tempDB) and not W.batch and not W.modal:IsShown())
end
local function choose(g,v)
    local b=g.row.input
    if g.kind=="dark" then selectItem(b,string.format("%.0f%%",v*100))
    elseif g.source then selectItem(b,v)
    else
        click(b)
        assert(g.palette:IsShown())
        for i,c in ipairs(page.palette) do
            if equal(v,c) then
                click(g.palette[i])
                assert(not g.palette:IsShown())
                return
            end
        end
        error("missing color")
    end
end
local function member(g,index)
    for i,row in ipairs(W.visible) do
        if row==g.row then
            local r=S.entries[g.ids[index]]
            local detail=W.visible[i+index]
            assert(string.find(caption(detail.text),S:Title(r),1,true),r.id)
            return detail
        end
    end
end
local function change(g,v)
    local changes={}
    if g.source and value(g.source)~=v then changes[g.source]=v end
    for _,id in ipairs(g.ids) do
        if equal(value(id),g.row.value) and not equal(value(id),v) then changes[id]=v end
    end
    check(changes,function() choose(g,v) end)
    assert(equal(g.row.value,v))
end
local restored=0
for i,g in ipairs(page.groups) do
    local n=table.getn(g.ids)
    local before=copy(g.row.value)
    local other=({.6,{.6,.6,1},{.6,.6,1},"FRIZQT__.TTF"})[i]
    local custom=({.3,{.11,.22,.33},{.11,.22,.33},"Prototype"})[i]
    -- One individual edit, then a global change with mixed membership.
    edit(g.ids[1],custom)
    W:Refresh()
    counts(g,({10,8,1,6})[i])
    change(g,other)
    assert(equal(value(g.ids[1]),custom))
    change(g,other)
    click(g.row.details)
    local first=member(g,1)
    click(first.other)
    assert(W.current==routes[g.ids[1]].object and W.rows[g.ids[1]]:IsShown())
    W:Open(page.name)
    -- Make every item an exception, including the first and last. Restore
    -- them in order, checking all other keys after each button click.
    for _,id in ipairs(g.ids) do edit(id,custom) end
    W:Refresh()
    counts(g,0)
    for j,id in ipairs(g.ids) do
        local detail=member(g,j)
        assert(caption(detail.button.text)==L("恢复跟随"))
        check({[id]=other},function() click(detail.button) end)
        counts(g,j)
        assert(caption(member(g,j).button.text)==L("定位") and not member(g,j).other:IsShown())
        restored=restored+1
    end
    change(g,before)
    counts(g,n)
    if type(before)=="table" then
        assert(value(g.ids[1])~=value(g.ids[2]) and value(g.ids[1])~=g.row.value)
    end
    click(g.row.details)
    for _,id in ipairs(g.ids) do
        local r=S.entries[id]
        edit(id,original[1][r.m][r.k])
    end
    W:Refresh()
    counts(g,({11,9,2,7})[i])
end
assert(equal(DFUI.tempDB,original[1]) and equal(DFUI_PlatesCharacter,original[6]) and not W.draft)
print("PASS global changes, overrides, callbacks, single restores and round trip",restored)

-- The new page also opens in complete view. Edits on original pages stay local.
originalPages()
local font=page.groups[4]
check({[font.source]="FRIZQT__.TTF"},function() W.rows[font.source].input:StepChoice(1) end)
W:Open(page.name)
counts(font,0)
edit(font.source,"BigNoodleTitling")
W:Refresh()
local oldDB=DFUI.tempDB
local dark=page.groups[1]
DFUI.tempDB=copy(oldDB)
for i,id in ipairs(dark.ids) do
    local r=S.entries[id]
    if i>1 then DFUI.tempDB[r.m][r.k]=.7 end
end
check({},function() choose(dark,.5) end)
W:Refresh()
assert(dark.row.value==.7)
counts(dark,10)
DFUI.tempDB=oldDB
W:Refresh()
counts(dark,11)
for id,g in pairs(routes) do assert(W.routes[id]==g,id) end
assert(equal(DFUI.tempDB,original[1]))
print("PASS full view order, local edits and profile isolation",GetLocale())
