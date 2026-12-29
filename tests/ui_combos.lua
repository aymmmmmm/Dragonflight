-- Run with Lua 5.0.3 from the addon root. The two files may still be
-- waiting for the shared TOC merge in a work-package checkout.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
if not DFUI.gui.ComboLabel then dofile("data/combo_locale.lua") end
if not DFUI.gui.SettingCombos then dofile("data/settings_combos.lua") end
local L,specs=DFUI.gui.ComboLabel,DFUI.gui.SettingCombos
DFUI_CUR_PROFILE.__simple=true

local function click(b) fire(b,"OnClick") end
local function caption(b) return b.text.dfFullCaption or b.text:GetText() end
local function localized(text)
    assert(text and text~="")
    if GetLocale()~="zhCN" and GetLocale()~="zhTW" then
        assert(not string.find(text,"[\228-\233][\128-\191][\128-\191]"),text)
    end
    return text
end
local function value(id) return (S:Values(S.entries[id])) end
local function read(spec)
    local t={}
    for _,id in ipairs(spec.ids) do t[id]=value(id) end
    return t
end
local function check(spec,expected)
    for _,id in ipairs(spec.ids) do
        assert(expected[id]~=nil and value(id)==expected[id],id.." expected "..tostring(expected[id]).." got "..tostring(value(id)))
    end
end
local function menu(spec)
    local id=spec.ids[1]
    local info=assert(W.sharedRows[id],id)
    local row=W.rows[id]
    assert(info.combo==spec and info.line:IsShown() and not info.open,id)
    assert(row:IsShown() and row.label:GetText()==localized(L(spec.title)),id)
    local b=info.line.menu
    assert(b.x+b:GetWidth()<=row:GetWidth() and b:GetHeight()<=row:GetHeight(),id)
    return b
end
local function entry(b,item)
    if not b.popup:IsShown() then click(b) end
    assert(b.popup:IsShown(),item)
    for _,f in ipairs(frames) do
        if f.parent==b.popup and f.itemText==item then
            assert(f:IsShown() and localized(f.text:GetText())==b.choiceLabel(item),item)
            return f
        end
    end
    error("missing menu item "..item)
end
local function watch(id,calls)
    local r=S.entries[id]
    local name=r.m.."_"..r.k.."_changed"
    local old=DFUI.callbacks[name]
    local list={}
    for _,fn in ipairs(old or {}) do table.insert(list,fn) end
    table.insert(list,function(v)
        calls[id]=(calls[id] or 0)+1
        calls[id.."Value"]=v
    end)
    DFUI.callbacks[name]=list
    return function() DFUI.callbacks[name]=old end
end
local changes,picks,confirmed=0,0,0
local function operate(spec,expected,fn)
    local before,calls,restore=read(spec),{},{}
    for _,id in ipairs(spec.ids) do table.insert(restore,watch(id,calls)) end
    fn()
    if W.modal:IsShown() then
        assert(spec.ids[1]=="Assist.autoQuestAccept")
        check(spec,before)
        click(W.modal.yes)
        confirmed=confirmed+1
    end
    fire(W.body,"OnUpdate")
    check(spec,expected)
    for _,id in ipairs(spec.ids) do
        if expected[id]~=before[id] then
            assert(calls[id]==1 and calls[id.."Value"]==expected[id],"callback "..id)
            changes=changes+1
        else assert(not calls[id],"redundant write "..id) end
    end
    for _,fn in ipairs(restore) do fn() end
end

local function pick(spec,item)
    local b=menu(spec)
    local f=entry(b,item)
    local multi=spec.kind=="multi"
    local expected
    if multi then
        expected=read(spec)
        assert(f.dfMenuCheck:IsShown()==expected[item],item)
        expected[item]=not expected[item]
    else expected=spec.values[item] end
    local guard=string.find(item,"^Assist%.auto") and expected[item]
    operate(spec,expected,function() click(f) end)
    if multi then
        if not guard then
            assert(b.popup:IsShown() and DFUI.tools.DropDownOpen(),"closed "..item)
            assert(f.dfMenuCheck:IsShown()==expected[item],item)
        end
        local names={}
        for _,id in ipairs(spec.items) do
            if value(id) then table.insert(names,L(spec.labels[id])) end
        end
        local n=table.getn(names)
        local summary=n>3 and string.format(L("已选 %d 项"),n) or n==0 and L("无") or table.concat(names,", ")
        assert(localized(caption(menu(spec)))==summary,item)
    else
        assert(not b.popup:IsShown() and menu(spec).selectedValue==item,item)
        assert(caption(b)==localized(L(item)),item)
    end
    picks=picks+1
end

local leads,counts={},{multi=0,format=0,tier=0}
for id in pairs(specs) do table.insert(leads,id) end
table.sort(leads)
for _,id in ipairs(leads) do
    local spec=specs[id]
    local page=W.routes[id].object.name
    W:Open(page)
    local initial=read(spec)
    local b=menu(spec)
    counts[spec.kind]=counts[spec.kind]+1
    for _,key in ipairs(spec.ids) do
        assert(DFUI.gui.SettingRows[key]==DFUI.gui.SettingRows[id] and W.routes[key].object.name==page,key)
    end
    if spec.kind=="multi" then
        if spec.master then
            for _,on in ipairs({false,true}) do
                local expected=read(spec)
                expected[id]=on
                local box=W.rows[id].input
                operate(spec,expected,function()
                    box:SetChecked(on)
                    click(box)
                    assert((b.dfChoiceDisabled==true)==not on,id)
                    if not on then click(b) assert(not b.popup:IsShown()) end
                end)
            end
        end
        if id=="Assist.autoQuestAccept" then
            click(entry(b,id))
            assert(W.modal:IsShown())
            W.modal:Hide()
            check(spec,initial)
        end
        for _,item in ipairs(spec.items) do pick(spec,item) pick(spec,item) end
        DFUI.tools.CloseDropDown()
    else
        local original=assert(b.selectedValue,id)
        if spec.kind=="tier" then
            -- Set every column away from its default, including disabled sliders.
            for _,key in ipairs(spec.ids) do
                local r,v=S.entries[key],initial[key]
                if type(v)=="boolean" then v=not v else v=v-DFUI.defaults[r.m][r.k][3][3] end
                DFUI.tempDB[r.m][r.k]=v
            end
            local custom=read(spec)
            S.elements:RefreshDependencies()
            W:Open(page)
            assert(caption(menu(spec))==L("自定义") and not b.selectedValue,id)
            click(W.sharedRows[id].line.button)
            for _,key in ipairs(spec.ids) do assert(W.rows[key]:IsShown() and W.rows[key].input,key) end
            click(W.sharedRows[id].line.button)
            check(spec,custom)
            for _,key in ipairs(spec.ids) do assert(spec.values[original][key]==initial[key],key) end
        end
        for _,item in ipairs(spec.items) do if item~=original then pick(spec,item) end end
        pick(spec,original)
    end
    check(spec,initial)
    -- Expanding exposes all original controls and their individual actions.
    click(W.sharedRows[id].line.button)
    for _,key in ipairs(spec.ids) do
        local r=W.rows[key]
        assert(r:IsShown() and r.input and r.input:IsShown() and r.star:IsShown(),key)
    end
    click(W.sharedRows[id].line.button)
    menu(spec)
    DFUI_CUR_PROFILE.__simple=nil
    W:Open(page)
    assert(not W.basicPage and not W.rows[id].combo:IsShown())
    for _,key in ipairs(spec.ids) do
        local row=W.rows[key]
        assert(row:IsShown() and row.input:IsShown() and row.label:GetText()==S:Title(S.entries[key]),key)
    end
    check(spec,initial)
    DFUI_CUR_PROFILE.__simple=true
end
assert(table.getn(leads)==33 and confirmed==2)
print("PASS combos",GetLocale(),counts.multi,counts.format,counts.tier,"picks",picks,"callbacks",changes,"confirmed",confirmed)

-- A legitimate hidden bar with hover preference retained has no format.
-- Neither viewing nor expanding it may normalize any saved key.
local id="Bags.showBags"
local spec=specs[id]
local before=read(spec)
DFUI.tempDB.Bags.showBags=false
DFUI.tempDB.Bags.hoverShow=true
local saved=DFUI.Tweaks.Clone(DFUI.tempDB)
local function same(a,b)
    if type(a)~="table" then return a==b end
    if type(b)~="table" then return false end
    for k,v in pairs(a) do if not same(v,b[k]) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function fallback()
    W:Open(W.routes[id].object.name)
    local info=assert(W.sharedRows[id])
    assert(not info.combo and not info.open and not W.rows[id].combo:IsShown())
    assert(W.rows[id].label:GetText()==S:Title(S.entries[id]))
    click(info.line.button)
    assert(W.rows[spec.ids[2]]:IsShown())
    click(W.sharedRows[id].line.button)
end
fallback()
assert(same(saved,DFUI.tempDB),"fallback changed profile")
DFUI.tempDB.Bags.showBags=before[id]
DFUI.tempDB.Bags.hoverShow=before["Bags.hoverShow"]
S.elements:RefreshDependencies()
W.narrow=true
fallback()
W.narrow=false
local layout=W.Layout
function W:Layout() layout(self) self.listWidth=477 end
fallback()
W.Layout=layout
W:Open(W.routes[id].object.name)
menu(spec)
check(spec,before)
DFUI.tempDB.Bags.rememberStock=false
S.elements:RefreshDependencies()
W:Open("物品提示")
assert(not W.sharedRows["Items.vendorPrice"].combo,"stock prerequisite bypass")
print("PASS unmatched format, custom tiers, full view, narrow layout and external prerequisite")
