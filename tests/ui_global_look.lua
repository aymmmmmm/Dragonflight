-- Exercise the real V2 navigation, profile storage, lazy controls and callbacks.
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
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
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
local dark,tint,accent,font=unpack(page.groups)
local module="GUI-Dragonflight"
local switches={["PVPIcon.pvpDark"]=true,["Ui.darkFrames"]=true}
local keys={"globalDarkMode","globalFrameTint","globalAccentColor"}
local routes,seen={},{}
local total,linked=0,0
for id,g in pairs(W.routes) do
    routes[id]=g
    total=total+1
    assert(g.object.name~=page.name,id)
end
assert(total==698 and table.getn(page.groups)==4)
for i,g in ipairs(page.groups) do
    assert(table.getn(g.ids)==({13,11,13,7})[i] and g.key==keys[i])
    assert(not g.links or g==font)
    if g==font then assert(g.source==module..".globalFont")
    else assert(not g.source and DFUI.tempDB[module][g.key]==nil) end
    for _,id in ipairs(g.ids) do
        assert(DFUI.gui.SettingTiers[id]=="global" and not seen[id],id)
        seen[id]=true
        linked=linked+1
        local r=S.entries[id]
        local d=DFUI.defaults[r.m][r.k]
        if switches[id] then assert(g==dark and d[2]=="checkbox")
        elseif g.kind=="dark" then assert(d[2]=="slider" and equal(d[3],{0,1,.1}),id)
        elseif g.kind=="font" then
            assert(d[2]=="dropdown" and equal(d[3],DFUI.defaults["GUI-Dragonflight"].globalFont[3]),id)
        else assert(d[2]=="colour" and table.getn(d[1])==3,id) end
    end
end
assert(tint.ids[11]=="Ui.darkTint" and switches[dark.ids[12]] and switches[dark.ids[13]])
for _,id in ipairs(font.links) do
    assert(S.entries[id].field and routes[id].object.name=="完整姓名板")
    assert(not seen[id] and DFUI.gui.SettingTiers[id]=="global",id)
    seen[id]=true
end
for id,tier in pairs(DFUI.gui.SettingTiers) do if tier=="global" then assert(seen[id],id) end end
assert(linked==44 and table.getn(font.links)==8)
print("PASS global tier",linked,"writable",table.getn(font.links),"plate links",total,"original routes")

local function saved()
    return {DFUI.tempDB,DFUI_PROFILES,DFUI_FRAMEPOS,DFUI_CUR_PROFILE,DFUI_SettingsHistory,DFUI_PlatesCharacter}
end
DFUI_CUR_PROFILE.__simple=true
local original=copy(saved())
local function enter()
    click(W.objectButtons["文字与缩放"])
    assert(W.current.name==page.name and W.objectButtons[page.name].marker:IsShown())
    assert(not W.categories:IsShown() and not W.folders[page.name])
    assert(caption(W.objectButtons[page.name].text)==L(page.name) and caption(W.objectTitle)==L(page.name))
end
enter()
assert(table.getn(W.visible)==14 and W.visible[1].group.name=="全局外观" and page.guide:GetParent()==W.visible[1])
assert(page.guide.body==L("只更改跟随项。点击右侧数量，查看单独设置或恢复跟随。"))
local function counts(g,n,defaults)
    local expected=string.format(L("%d 处跟随 · %d 处单独设置"),n,table.getn(g.ids)-n)
    if defaults and defaults>0 then
        expected=string.format(L("%d 跟随 · %d 模块色 · %d 单独"),n,defaults,13-n-defaults)
    end
    assert(caption(g.row.details.text)==(g.open and "v  " or ">  ")..expected,g.kind.." "..expected)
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
        local scaleInfo=line(string.format(L("客户端界面缩放 %.2f"),scale))
        local windowLabel=caption(W.rows["GUI-Dragonflight.smallerFrame"].label)
        local menu=W.rows["GUI-Dragonflight.smallerFrame"].input
        assert(not scaleInfo.sizes and windowLabel==L("窗口大小"))
        assert(menu.choiceLabel("compact")==L("紧凑").." 85%" and menu.choiceLabel("standard")==L("标准").." 100%")
        assert(caption(menu.text)==menu.choiceLabel(menu.selectedValue))
        if GetLocale()=="zhCN" and tonumber(arg[2])==1 then
            assert(W.listRange==0,"default text and scale page requires scrolling")
        end
        assert(W.rows["Colors.colorScheme"].yTop<W.rows["Colors.statusTextMode"].yTop)
        for i,g in ipairs(page.groups) do
            local row=g.row
            assert(row==W.visible[i+1] and row:IsShown() and caption(row.label)==L(g.title))
            assert(row.toggle.x+row.toggle.w<=(row.slider or row.input).x)
            if row.slider then assert(row.slider.x+row.slider.w<row.input.x and row.slider.dfThumb) end
            assert(row.input.x+row.input.w<=row.w+row.details.x-row.details.w)
            assert(row.input.h<=row.h and row.details.h<=row.h)
            assert(row.details.text.anchor=="RIGHT" and row.details.text.justification=="RIGHT")
            assert(not row.details.text.dfFullCaption and not row.label.dfFullCaption)
            counts(g,({13,9,2,7})[i],g==accent and 11)
        end
        print("VIEW",sw,sh,GetLocale(),arg[2],ui,window,effective)
    end
end
-- The class strip must only navigate, even when the colour fold is closed.
do
    local section=page.sections[2]
    local count=0
    for _,id in ipairs(section.more) do
        local b=page.samples[id]
        if b then
            count=count+1
            assert(b.parent==section.header and b.w<=22 and b.h<=section.header.h)
            assert(b.color:GetTexture()==value(id)[1])
            click(b)
            local row=W.rows[id]
            local scroll=base.scrollFrame:GetVerticalScroll()
            assert(section.open and row:IsShown() and S.glow.parent==row.input,id)
            assert(row.yTop>=scroll and row.yTop+row:GetHeight()<=scroll+W.viewportHeight,id)
        end
    end
    assert(count==9)
    click(line(L(section.fold)).button)
    assert(not section.open and equal(original,saved()))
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
click(tint.row.toggle)
assert(tint.open and tint.row.details.text:GetText()~=nil)
click(tint.row.toggle)
assert(not tint.open)
click(tint.row.input)
for i,b in ipairs(tint.palette) do
    assert(b.check:IsShown()==equal(page.palette[i],tint.row.value))
end
W:Escape()
assert(not page.colors and not tint.palette:IsShown() and base.mainFrame:IsShown())
click(tint.row.input)
W:Open("玩家")
enter()
assert(not page.colors and not tint.palette:IsShown() and equal(original,saved()))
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
    selectItem(win,"standard")
    assert(base.mainFrame:GetScale()==1 and value("GUI-Dragonflight.smallerFrame")==false)
    selectItem(win,"compact")
    assert(base.mainFrame:GetScale()==.85 and value("GUI-Dragonflight.smallerFrame")==true)
    assert(not W.pending["GUI-Dragonflight.smallerFrame"] and value(id)==size)
    selectItem(W.rows["Colors.colorScheme"].input,"Vanilla")
    assert(W.modal:IsShown() and value("Colors.colorScheme")=="Dragonflight")
    W.modal:Hide()
    click(line(L(page.sections[2].fold)).button)
    local slider=W.rows["Colors.colorMage"].input
    for i,rgb in ipairs(page.palette) do
        slider:SetValue(i)
        fire(slider,"OnValueChanged")
        assert(equal(value("Colors.colorMage"),rgb),i)
        assert(page.samples["Colors.colorMage"].color:GetTexture()==rgb[1],i)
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
    local key=string.gsub(id,"%.","_",1).."_changed"
    DFUI.callbacks[key]=DFUI.callbacks[key] or {}
    table.insert(DFUI.callbacks[key],function(v)
        calls[id]=(calls[id] or 0)+1
        heard[id]=v
    end)
end
for id in pairs(seen) do watch(id) end
watch("GUI-Dragonflight.globalFont")
for _,key in ipairs(keys) do watch(module.."."..key) end
local function mark(db,id,on)
    local flags=db[module].globalLookOverrides or {}
    flags[id]=on or nil
    db[module].globalLookOverrides=next(flags) and flags
end
local function check(changes,fn,key,base,markers)
    local expected=copy(DFUI.tempDB)
    for id,on in pairs(markers or {}) do mark(expected,id,on) end
    writes,calls,heard={},{},{}
    fn()
    if key then
        local id=module.."."..key
        assert(writes[id]==1 and not calls[id],id)
        writes[id]=nil
        expected[module][key]=copy(base)
    end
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
            local r=S.entries[g.ids[index] or g.links[index-table.getn(g.ids)]]
            local detail=W.visible[i+index]
            assert(string.find(caption(detail.text),S:Title(r),1,true),r.id)
            return detail
        end
    end
end
local function change(g,v)
    local changes,markers={},{}
    if g.source and value(g.source)~=v then changes[g.source]=v end
    for _,id in ipairs(g.ids) do
        local old,new=g.row.value,v
        if switches[id] then old,new=old>0,new>0 end
        if equal(value(id),old) and not S:GlobalLookOverride(id) and not equal(value(id),new) then changes[id]=new end
        if not equal(value(id),old) and equal(value(id),new) then markers[id]=true end
    end
    local key
    if not equal(g.row.value,v) then key=g.key end
    check(changes,function() choose(g,v) end,key,v,markers)
    assert(equal(g.row.value,v))
end
local restored=0
local roundtrip=copy(original[1])
for i,g in ipairs(page.groups) do
    local n=table.getn(g.ids)
    local before=copy(g.row.value)
    local other=({.6,{.6,.6,1},{.6,.6,1},"FRIZQT__.TTF"})[i]
    local custom=({.3,{.11,.22,.33},{.11,.22,.33},"Prototype"})[i]
    -- One individual edit, then a global change with mixed membership.
    edit(g.ids[1],custom)
    W:Refresh()
    counts(g,({12,8,1,6})[i],g==accent and 11)
    change(g,other)
    assert(equal(value(g.ids[1]),custom))
    change(g,other)
    click(g.row.details)
    local first=member(g,1)
    click(first.other)
    assert(W.current==routes[g.ids[1]].object and W.rows[g.ids[1]]:IsShown())
    enter()
    -- Make every item an exception, including the first and last. Restore
    -- them in order, checking all other keys after each button click.
    for _,id in ipairs(g.ids) do
        if switches[id] then edit(id,false) else edit(id,custom) end
    end
    W:Refresh()
    counts(g,0)
    for j,id in ipairs(g.ids) do
        local detail=member(g,j)
        assert(caption(detail.button.text)==L("恢复跟随"))
        assert(string.find(caption(detail.text),L("单独设置"),1,true),id)
        check({[id]=switches[id] or other},function() click(detail.button) end,nil,nil,{[id]=false})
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
        -- Recreate untouched factory colors for the legacy classification
        -- tests. Explicitly picking these colors counts as a personal edit.
        if g==accent then DFUI.tempDB[r.m][r.k]=copy(original[1][r.m][r.k])
        else
            if not equal(value(id),original[1][r.m][r.k]) then mark(roundtrip,id,true) end
            edit(id,original[1][r.m][r.k])
        end
    end
    W:Refresh()
    counts(g,({13,9,2,7})[i],g==accent and 11)
end
for i,key in ipairs(keys) do roundtrip[module][key]=copy(page.groups[i].row.value) end
assert(equal(DFUI.tempDB,roundtrip) and equal(DFUI_PlatesCharacter,original[6]) and not W.draft)
print("PASS global changes, overrides, callbacks, single restores and round trip",restored)

-- The new page also opens in complete view. Edits on original pages stay local.
originalPages()
check({[font.source]="FRIZQT__.TTF"},function() W.rows[font.source].input:StepChoice(1) end)
enter()
counts(font,0)
edit(font.source,"BigNoodleTitling")
W:Refresh()
assert(equal(DFUI.tempDB,roundtrip))
for id,g in pairs(routes) do assert(W.routes[id]==g,id) end
print("PASS full view order and local edits",GetLocale())

-- Recreate working data with the real login path, throwing away all UI
-- baselines. The only source left for the next render is the saved profile.
local function reload()
    local name=DFUI_CUR_PROFILE[UnitName("player")]
    DFUI:SaveTempDB()
    DFUI_PROFILES=copy(DFUI_PROFILES)
    local stored=DFUI_PROFILES[name]
    DFUI.tempDB={}
    page.profile,page.values=nil,nil
    for _,g in ipairs(page.groups) do g.row.value=nil end
    DFUI:InitTempDB()
    local snapshot=copy(saved())
    enter()
    assert(equal(snapshot,saved()),"reload display wrote settings")
    for _,key in ipairs(keys) do
        local v=DFUI.tempDB[module][key]
        assert(equal(stored[module][key],v) and (type(v)~="table" or stored[module][key]~=v),key)
    end
end

local function fill(g,n,v)
    for i=1,n do
        local r=S.entries[g.ids[i]]
        DFUI.tempDB[r.m][r.k]=copy(v)
    end
end

DFUI_CUR_PROFILE.__simple=true
do
    -- Six of eleven dark sliders win. Five of ten tint colors tied with
    -- five others must not gain a deciding vote from the new native tint.
    local oldDB=DFUI.tempDB
    DFUI.tempDB=copy(original[1])
    fill(dark,6,.7)
    fill(tint,5,{.3,.3,.3})
    fill(accent,2,{.2,.4,.6})
    check({},function() choose(dark,.5) end) -- stale control from another profile
    reload()
    assert(dark.row.value==.7 and dark.row.input.text:GetText()=="70%")
    assert(equal(tint.row.value,{1,1,1}) and tint.row.input.text:GetText()=="#FFFFFF")
    assert(equal(accent.row.value,{.2,.4,.6}) and accent.row.input.text:GetText()=="#336699")
    assert(font.row.value==original[1][module].globalFont)
    counts(dark,6)
    change(dark,.7)
    click(dark.row.details)
    check({[dark.ids[12]]=true},function() click(member(dark,12).button) end)
    click(dark.row.details)
    for _,key in ipairs(keys) do assert(DFUI.tempDB[module][key]==nil,key) end
    fill(dark,11,.2)
    fill(tint,6,{.4,.4,.4})
    fill(accent,7,{.5,.4,.3})
    W:Refresh()
    assert(dark.row.value==.7 and equal(tint.row.value,{1,1,1}) and equal(accent.row.value,{.2,.4,.6}))
    reload()
    assert(dark.row.value==.2 and equal(tint.row.value,{.4,.4,.4}) and equal(accent.row.value,{.5,.4,.3}))
    for _,key in ipairs(keys) do assert(DFUI.tempDB[module][key]==nil,key) end
    DFUI.tempDB=oldDB
    enter()
    assert(dark.row.value==0 and equal(DFUI.tempDB,roundtrip))
    print("PASS legacy majority, tie, shared defaults, no-op, restore and stale profile")
end

do
    -- Visit the original switches and edit each one independently at zero
    -- and above zero. Verify the dependent native color input is refreshed.
    click(dark.row.details)
    for i=12,13 do
        local id=dark.ids[i]
        click(member(dark,i).button)
        local input=W.rows[id].input
        assert(W.current==routes[id].object and value(id)==false)
        check({[id]=true},function() input:SetChecked(true) click(input) end,nil,nil,{[id]=true})
        enter()
        counts(dark,12)
        assert(string.find(caption(member(dark,i).text),L("单独设置"),1,true))
        check({[id]=false},function() click(member(dark,i).button) end,nil,nil,{[id]=false})
        counts(dark,13)
    end
    assert(S.entries["Ui.darkTint"].widget.isDisabled)
    change(dark,.1)
    assert(not S.entries["Ui.darkTint"].widget.isDisabled)
    for i=12,13 do
        local id=dark.ids[i]
        click(member(dark,i).button)
        local input=W.rows[id].input
        check({[id]=false},function() input:SetChecked(false) click(input) end,nil,nil,{[id]=true})
        enter()
        change(dark,i==12 and .6 or 1)
        assert(value(id)==false)
        counts(dark,12)
        check({[id]=true},function() click(member(dark,i).button) end,nil,nil,{[id]=false})
    end
    change(dark,0)
    assert(S.entries["Ui.darkTint"].widget.isDisabled)
    click(dark.row.details)
    click(tint.row.details)
    local native=member(tint,11)
    assert(equal(value("Ui.darkTint"),{.3,.3,.3}))
    check({["Ui.darkTint"]={1,1,1}},function() click(native.button) end,nil,nil,{["Ui.darkTint"]=false})
    change(tint,{0,1,1})
    assert(equal(value("Ui.darkTint"),{0,1,1}) and not value("Ui.darkFrames"))
    click(member(tint,11).button)
    assert(W.current.name=="通用界面" and W.rows["Ui.darkTint"]:IsShown())
    enter()
    click(tint.row.details)
    print("PASS both dark switches, native tint, dependencies and individual controls")
end

do
    click(accent.row.details)
    local function status(i,label)
        local row=member(accent,i)
        local text=caption(row.text)
        for _,mark in ipairs({"模块自定色","单独设置"}) do
            local present=string.find(text,L(mark),1,true)~=nil
            assert(present==(label==mark),text)
        end
        assert(caption(row.button.text)==L(label and "恢复跟随" or "定位"))
    end
    status(1) status(2)
    for i=3,13 do status(i,"模块自定色") end
    local factory=copy(value(accent.ids[3]))
    edit(accent.ids[3],{.01,.02,.03})
    edit(accent.ids[3],factory)
    W:Refresh()
    status(3,"单独设置")
    edit(accent.ids[3],{.01,.02,.03})
    W:Refresh()
    counts(accent,2,10)
    status(3,"单独设置")
    change(accent,{.4,.8,.8})
    status(3,"单独设置") status(4,"模块自定色")
    check({[accent.ids[4]]={.4,.8,.8}},function() click(member(accent,4).button) end,nil,nil,{[accent.ids[4]]=false})
    counts(accent,3,9)
    status(4)
    click(accent.row.details)
    print("PASS accent defaults, custom color and relink")
end

do
    -- Keep a real font-related plate draft open while following all links.
    local id="full.global.font_size"
    W:Locate(S.entries[id])
    local input=W.rows[id].input
    local before=value(id)
    input:SetText(tostring(tonumber(before)+1))
    fire(input,"OnEnterPressed")
    local draft=assert(W.draft)
    local values,live=copy(draft.values),copy(P.active.values)
    enter()
    click(font.row.details)
    change(font,"FRIZQT__.TTF")
    counts(font,7)
    for i,key in ipairs(font.links) do
        local row=member(font,7+i)
        assert(string.find(caption(row.text),L("在姓名板页修改"),1,true),key)
        assert(caption(row.button.text)==L("定位") and not row.other:IsShown())
        click(row.button)
        assert(W.current==routes[key].object and W.rows[key]:IsShown() and W.rows[key].input,key)
        assert(W.draft==draft and equal(draft.values,values) and equal(P.active.values,live),key)
        assert(equal(DFUI_PlatesCharacter,original[6]),key)
        enter()
    end
    click(member(font,10).button)
    click(W.bar[2])
    assert(not W.draft and value(id)==before and equal(P.active.values,live))
    enter()
    click(font.row.details)
    print("PASS eight nameplate destinations, draft isolation and discard")
end

do
    local expected={.4,{0,1,1},{.4,.8,.8},"FRIZQT__.TTF"}
    local overrides={.9,{.17,.27,.37},{.18,.28,.38},"Prototype"}
    change(dark,expected[1])
    for i,g in ipairs(page.groups) do
        assert(equal(g.row.value,expected[i]))
        local n=math.floor(table.getn(g.ids)/2)+1
        for j=1,n do edit(g.ids[j],overrides[i]) end
    end
    W:Refresh()
    for i,g in ipairs(page.groups) do assert(equal(g.row.value,expected[i])) end
    reload()
    for i,g in ipairs(page.groups) do
        assert(equal(g.row.value,expected[i]),g.kind)
        for j=1,math.floor(table.getn(g.ids)/2)+1 do assert(equal(value(g.ids[j]),overrides[i])) end
    end
    -- Even with zero followers, the global setting is independently editable.
    counts(accent,0,6)
    change(accent,{1,.6,.6})
    change(dark,0)
    reload()
    assert(dark.row.value==0 and equal(accent.row.value,{1,.6,.6}))
    assert(equal(value(accent.ids[1]),overrides[3]) and value(dark.ids[1])==.9)
    print("PASS saved baselines after majority overrides, zero followers and reload",GetLocale())
end

do
    local name=DFUI_CUR_PROFILE[UnitName("player")]
    local main=copy(DFUI_PROFILES[name])
    DFUI_PROFILES.Other=copy(original[1])
    assert(DFUI:SwitchProfile("Other",true))
    enter()
    assert(dark.row.value==0 and equal(tint.row.value,{1,1,1}) and equal(accent.row.value,{1,.82,0}))
    change(tint,{1,0,1})
    assert(DFUI:SwitchProfile(name,true))
    enter()
    assert(equal(tint.row.value,{0,1,1}) and equal(accent.row.value,{1,.6,.6}))
    assert(equal(DFUI_PROFILES[name],main))
    local other=DFUI_PROFILES.Other[module]
    assert(equal(other.globalFrameTint,{1,0,1}) and not other.globalDarkMode and not other.globalAccentColor)
    print("PASS profile switch and independent first write")
end

-- A multi-tick drag must undo to the original membership, not to the
-- intermediate tick which has already marked this setting as personal.
do
    DFUI_PROFILES.Collision=copy(original[1])
    assert(DFUI:SwitchProfile("Collision",true))
    enter()
    local id=dark.ids[1]
    local function drag(a,b)
        W:Locate(S.entries[id])
        local input=W.rows[id].input
        fire(input,"OnMouseDown")
        input:SetValue(a)
        input:SetValue(b)
        fire(input,"OnMouseUp")
        assert(value(id)==b and S:GlobalLookOverride(id))
    end
    change(dark,.6)
    drag(.3,.4)
    W:Undo()
    assert(value(id)==.6 and not S:GlobalLookOverride(id))
    enter()
    change(dark,.8)
    assert(value(id)==.8)
    change(dark,.6)
    drag(.3,.4)
    local stale=assert(W:RecentChange(S.entries[id]))
    enter()
    change(dark,.8)
    assert(not W:RecentChange(S.entries[id]))
    W:Undo(stale)
    assert(value(id)==.4 and S:GlobalLookOverride(id))
    click(dark.row.details)
    click(member(dark,1).button)
    click(dark.row.details)
    change(dark,.6)
    drag(.5,.4)
    drag(.7,.9)
    W:Undo()
    assert(value(id)==.4 and S:GlobalLookOverride(id))
    enter()
    change(dark,.4)
    counts(dark,12)
    print("PASS linked and personal multi-tick slider undo")
end

do
    local a={.4,{1,0,0},{0,1,1},"FRIZQT__.TTF"}
    local b={.8,{0,1,1},{1,0,0},"BigNoodleTitling"}
    for i,g in ipairs(page.groups) do
        if i>1 then edit(g.ids[1],a[i]) end
        change(g,a[i])
        assert(S:GlobalLookOverride(g.ids[1]))
    end
    reload()
    local name=DFUI_CUR_PROFILE[UnitName("player")]
    local code=DFUI:SerializeProfile(name)
    local decoded,err,info=DFUI:DeserializeProfile(code)
    assert(decoded and info.verified,err)
    local gui=decoded[module]
    assert(gui.globalDarkMode==.4 and equal(gui.globalFrameTint,a[2]) and equal(gui.globalAccentColor,a[3]))
    local K=DFUI.Presets
    local full=assert(K:Import(K:Export())).profile
    local visual=DFUI:ImportCandidate(K:VisualProfile(decoded),false)
    local replacement=DFUI:ImportCandidate(decoded,true)
    for _,db in ipairs({full,visual,replacement}) do
        assert(equal(db[module].globalLookOverrides,gui.globalLookOverrides))
        assert(db[module].globalLookOverrides~=gui.globalLookOverrides)
        for _,key in ipairs(keys) do assert(equal(db[module][key],gui[key])) end
    end
    local narrow=assert(K:Import(K:Export({fonts=true}))).profile[module]
    assert(not narrow.globalDarkMode and not narrow.globalFrameTint and not narrow.globalAccentColor)
    assert(equal(narrow.globalLookOverrides,{[font.ids[1]]=true}))
    local legacy=assert(DFUI:DeserializeProfile(DFUI:SerializeProfile(nil,{Player={playerDarkMode=.4}})))
    local merged=DFUI:ImportCandidate(legacy,false)[module]
    assert(not merged.globalLookOverrides[dark.ids[1]] and merged.globalLookOverrides[font.ids[1]])
    assert(not DFUI:ImportCandidate(legacy,true)[module].globalLookOverrides)
    assert(DFUI:SwitchProfile("Other",true))
    enter()
    assert(not S:GlobalLookOverride(dark.ids[1]))
    assert(DFUI:SwitchProfile(name,true))
    enter()
    for i,g in ipairs(page.groups) do
        local id=g.ids[1]
        assert(equal(value(id),a[i]) and equal(g.row.value,a[i]) and S:GlobalLookOverride(id))
        change(g,b[i])
        assert(equal(value(id),a[i]) and not equal(value(id),g.row.value))
        change(g,a[i])
        click(g.row.details)
        check({},function() click(member(g,1).button) end,nil,nil,{[id]=false})
        assert(not S:GlobalLookOverride(id))
        click(g.row.details)
        change(g,b[i])
        assert(equal(value(id),b[i]))
    end
    print("PASS four equal-value collisions, save, switch, relink, full, visual and scoped share")
end

do
    -- Legacy exceptions are initially inferred. Both scalar and converted
    -- boolean values must remain independent after crossing the baseline.
    local old=copy(original[1])
    old.Player.playerDarkMode=.4
    old.Ui.darkFrames=true
    DFUI_PROFILES.Legacy=old
    assert(DFUI:SwitchProfile("Legacy",true))
    enter()
    assert(not DFUI.tempDB[module].globalLookOverrides)
    counts(dark,11)
    change(dark,.4)
    counts(dark,11)
    reload()
    change(dark,0)
    assert(DFUI.tempDB.Player.playerDarkMode==.4 and DFUI.tempDB.Ui.darkFrames)
    print("PASS legacy slider and checkbox collision, reload and global off")
end

do
    local slider=dark.row.slider
    local before=copy(saved())
    local id=module.."."..dark.key
    writes={}
    fire(slider,"OnMouseDown")
    slider:SetValue(4) slider:SetValue(6)
    assert(dark.row.input.text:GetText()=="60%" and equal(before,saved()))
    fire(slider,"OnMouseUp")
    assert(writes[id]==1 and dark.row.value==.6 and slider:GetValue()==6)
    assert(DFUI.tempDB.Player.playerDarkMode==.4 and DFUI.tempDB.Target.targetDarkMode==.6)
    -- Native click ordering can deliver a single value before mouse-down.
    slider:SetValue(7)
    fire(slider,"OnMouseDown")
    assert(dark.row.input.text:GetText()=="70%" and writes[id]==1)
    fire(slider,"OnMouseUp")
    assert(writes[id]==2 and dark.row.value==.7 and DFUI.tempDB.Target.targetDarkMode==.7)
    assert(DFUI.tempDB.Player.playerDarkMode==.4)
    fire(slider,"OnMouseDown")
    fire(slider,"OnMouseUp")
    assert(writes[id]==2)
    print("PASS native darkness slider previews and commits once")
end

do
    local function encoded(settings)
        local body=module..":"..settings
        local checksum=0
        for i=1,string.len(body) do checksum=checksum+string.byte(body,i) end
        return "DFUI1#"..math.mod(checksum,65536).."~"..body
    end
    local before=copy(saved())
    for _,bad in ipairs({"globalDarkMode=1.5","globalFrameTint={0;0}","globalAccentColor={0;0;0;0}",
        "globalFrameTint={0;0;0;extra=T}","globalAccentColor={0;1;1.2}","globalLookOverrides={Assist.autoSell=T}",
        "globalLookOverrides={Player.playerDarkMode=1}","globalLookOverrides=F"}) do
        assert(not DFUI:DeserializeProfile(encoded("enabled=T,"..bad)),bad)
    end
    assert(equal(before,saved()))
    print("PASS malformed global metadata rejected before profile changes")
end
