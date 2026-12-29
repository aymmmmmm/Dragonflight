-- Run with Lua 5.0.3 from the addon root.
-- Estimate UI units using the same glyph weights as ui_installer_cards.
function DFUI_TEST_STRING_WIDTH(fs)
    local _,size=fs:GetFont()
    local width=0
    for ch in string.gfind(fs.text or "","[%z\1-\127\194-\244][\128-\191]*") do
        local n=string.byte(ch)
        width=width+(n>=224 and 1 or n>=192 and .66 or n==32 and .32 or .56)
    end
    return width*(size or 13)
end
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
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
        assert(spec.ids[1]=="Assist.autoQuestAccept" or spec.ids[1]=="Assist.autoRoll")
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

-- Expected menu state is independent of the production prerequisite lookup.
local parents={
    ["Shield.shieldShowText"]="Player.textShow",["Shield.shieldTextShort"]="Shield.shieldShowText",
    ["Raid.pets"]="Raid.partyMode",["Xprep.hoverRep"]="Xprep.showRepText",
    ["Xprep.showRepOnGain"]="Xprep.showRepText",
}
for _,unit in ipairs({"pet","party","player","target"}) do
    local p="Auras."..unit
    parents[p.."ShowBuffTimer"]=p.."Buffs"
    parents[p.."ShowDebuffTimer"]=p.."Debuffs"
    parents[p.."ShowSpiral"]=p.."ShowDebuffTimer"
end
local function enabled(id)
    while parents[id] do
        if string.find(id,"^Auras%.party") and DFUI.PartyArt and DFUI.PartyArt.active
            and not value("Auras.partyEnhanced") then return false end
        id=parents[id]
        if not value(id) then return false end
    end
    return true
end

local blocked={}
local function verifyMulti(spec,open)
    local names,b={},menu(spec)
    for _,id in ipairs(spec.items) do
        local active=enabled(id)
        if active and value(id) then table.insert(names,L(spec.labels[id])) end
        if open then
            local f=entry(b,id)
            assert(f.dfMenuCheck:IsShown()==value(id),id)
            assert((not f.disabled)==active and (f:GetAlpha()==1)==active,id)
            if not active then
                -- Force the script even though the client would suppress the click.
                operate(spec,read(spec),function() click(f) end)
                assert(b.popup:IsShown() and f.disabled and f.dfOff,id)
                blocked[id]=true
            end
        end
    end
    local n=table.getn(names)
    local summary=n>3 and string.format(L("已选 %d 项"),n) or n==0 and L("无") or table.concat(names,", ")
    if spec.master and value(spec.master) then
        local m=S.entries[spec.master].m
        summary="850"..(value(m..".textMaxShow") and "/1000" or "")..(value(m..".noPercent") and "" or "   85%")
    end
    assert(localized(caption(b))==summary,spec.title.." "..caption(b).." / "..summary)
end
local function pick(spec,item)
    local b=menu(spec)
    local f=entry(b,item)
    local multi=spec.kind=="multi"
    local expected=read(spec)
    assert(not f.disabled,item)
    if multi then
        assert(f.dfMenuCheck:IsShown()==expected[item],item)
        expected[item]=not expected[item]
    else
        for id,v in pairs(spec.values[item]) do expected[id]=v end
    end
    local guard=string.find(item,"^Assist%.auto") and expected[item]
    operate(spec,expected,function() click(f) end)
    if multi then
        if not guard then assert(b.popup:IsShown() and DFUI.tools.DropDownOpen(),"closed "..item) end
        verifyMulti(spec,not guard)
    else
        assert(not b.popup:IsShown() and menu(spec).selectedValue==item,item)
        assert(caption(b)==localized(L(item)),item)
    end
    picks=picks+1
end

local function dependencies(spec,initial)
    local items=spec.items
    verifyMulti(spec,true)
    -- Enable in dependency order, then close each parent over saved true
    -- children. Re-enabling must restore the ticks in the same open popup.
    for _,id in ipairs(items) do if not value(id) then pick(spec,id) end end
    for _,id in ipairs(items) do pick(spec,id) pick(spec,id) end
    for i=table.getn(items),1,-1 do
        local id=items[i]
        if not initial[id] then pick(spec,id) end
    end
    DFUI.tools.CloseDropDown()
    local old,player=DFUI.PartyArt.active,DFUI.tempDB.Player.textShow
    if items[1]=="Shield.shieldShowBar" then
        DFUI.tempDB.Player.textShow=false
    elseif items[1]=="Auras.partyBuffs" then
        DFUI.PartyArt.active=true
        assert(not value("Auras.partyEnhanced"))
    else return end
    local page=W.routes[items[1]].object.name
    for _,restore in ipairs({false,true}) do
        if restore then DFUI.PartyArt.active=old DFUI.tempDB.Player.textShow=player end
        S.elements:RefreshDependencies()
        W:Open(page)
        verifyMulti(spec,true)
        check(spec,initial)
        DFUI.tools.CloseDropDown()
    end
end

local function tiers(spec)
    local glow=spec.ids[1]=="Player.combatGlow"
    local labels=glow and {"关","柔和","明显"} or {"关","血量 ≤ 35%","血量 ≤ 50%","血量 ≤ 70%"}
    local levels=glow and {{false,nil,nil,false},{true,.7,.5,true,.7,.5},{true,1,1,true,1,1}}
        or {{false},{true,35},{true,50},{true,70}}
    assert(spec.title==(glow and "战斗与休息特效" or "低血量红框"))
    assert(table.getn(spec.items)==table.getn(labels))
    for i,label in ipairs(labels) do
        assert(spec.items[i]==label)
        if not glow and i>1 then
            local text=DFUI.gui.ComboLabel(label)
            assert(not string.find(text,"≤",1,true) and string.find(text,levels[i][2].."%",1,true))
        end
        for j,key in ipairs(spec.ids) do
            local v=spec.values[label][key]
            local r=S.entries[key]
            local d=DFUI.defaults[r.m][r.k]
            assert(v==levels[i][j],key)
            if i==table.getn(labels) then assert(v==d[1],key) end
            if type(v)=="number" then
                local range=d[3]
                local ticks=(v-range[1])/range[3]
                assert(v>=range[1] and v<=range[2] and math.abs(ticks-math.floor(ticks+.5))<.000001,key)
                if glow and i==2 then assert(v==d[1]*(string.find(key,"Speed") and .7 or .5)) end
            end
        end
    end
end

local function expandedSwitch(spec)
    local id=spec.ids[1]
    local before=read(spec)
    local expected=read(spec)
    expected[id]=not before[id]
    local box=W.rows[id].input
    operate(spec,expected,function() box:SetChecked(expected[id]) click(box) end)
    for _,key in ipairs(spec.ids) do
        if parents[key]==id or spec.kind=="tier" and type(expected[key])=="number" and
            S.entries[key].dep==S.entries[id].k then
            assert(W.rows[key].input.isDisabled==before[id],key)
        end
    end
    click(W.sharedRows[id].line.button)
    if spec.dependent then
        verifyMulti(spec,true)
        pick(spec,id)
        DFUI.tools.CloseDropDown()
    else
        local b=menu(spec)
        if id=="Player.combatGlow" then assert(caption(b)==L("自定义") and not b.selectedValue)
        else assert(b.selectedValue=="关") end
        pick(spec,spec.items[table.getn(spec.items)])
    end
    check(spec,before)
end

local function arrow(spec)
    local id,switch="Assist.targetArrowStyle","Assist.uiTargetArrow"
    local initial=read(spec)
    local row=W.rows[switch]
    local original=S.entries[switch].widget
    local parent=original:GetParent()
    local box=row.input
    assert(box==S.entries[switch].workspaceControl and box~=original and box:GetParent()==row)
    local b=S.entries[id].widget
    local page=W.routes[id].object.name
    assert(W.pairs[switch]==id and row.partner==b and b:GetParent()==row and b.relative==row.input)
    assert(row.label:GetText()==localized(L("目标箭头")) and not initial[switch])
    local applied=0
    local apply=DFUI.Assist.ApplyTargetArrowStyle
    DFUI.Assist.ApplyTargetArrowStyle=function() applied=applied+1 apply() end
    local function toggle(on)
        local expected=read(spec)
        expected[switch]=on
        operate(spec,expected,function()
            row.input:SetChecked(on)
            click(row.input)
            assert((not not original:GetChecked())==on and original:GetParent()==parent)
            assert((not b.dfChoiceDisabled)==on)
        end)
        assert(row.partner==b and (not b.disabled)==on and b.selectedValue==expected[id])
        if not on then click(b) assert(not b.popup:IsShown()) end
    end
    toggle(true)
    local styles=DFUI.Assist.TargetArrowStyles
    assert(table.getn(b.dfItems)==table.getn(styles) and styles[1].name==initial[id])
    for i=2,table.getn(styles)+1 do
        local key=styles[i] and styles[i].name or initial[id]
        local expected=read(spec)
        expected[id]=key
        operate(spec,expected,function() click(entry(b,key)) end)
        assert(applied==i-1 and b.selectedValue==key and not b.popup:IsShown(),key)
        assert(caption(b)==DFUI.Assist.L.taStyle..": "..DFUI.Assist.GetTargetArrowStyleLabel(),key)
        assert(DFUI.MeasureWidth(b.text:GetText(),b.text)<=b:GetWidth()-20,key)
        if i==2 then toggle(false) toggle(true) end
        picks=picks+1
    end
    toggle(false)
    DFUI.Assist.ApplyTargetArrowStyle=apply
    W:Open("玩家")
    assert(b:GetParent()==b.dfHome[2] and b.anchor==b.dfHome[1] and not b.dfChoiceDisabled and b:GetAlpha()==1)
    assert(not b.dfFitChoice and not b.text.dfFullCaption)
    DFUI_CUR_PROFILE.__simple=nil
    W:Open(page)
    assert(W.rows[id].input==b and b:GetParent()==W.rows[id] and not b.disabled and not row.partner)
    assert(row.input==box and box:IsShown() and box:GetParent()==row and original:GetParent()==parent)
    assert(row.label:GetText()==S:Title(S.entries[switch]))
    DFUI_CUR_PROFILE.__simple=true
    W:Open(page)
    assert(row.partner==b and b.disabled)
    check(spec,initial)
end

local leads,counts,groups={},{multi=0,format=0,tier=0,pair=0},{}
for id in pairs(specs) do table.insert(leads,id) end
table.sort(leads)
for _,id in ipairs(leads) do
    local spec=specs[id]
    local page=W.routes[id].object.name
    W:Open(page)
    local initial=read(spec)
    groups[DFUI.gui.SettingRows[id]]=true
    counts[spec.kind]=counts[spec.kind]+1
    for _,key in ipairs(spec.ids) do
        assert(DFUI.gui.SettingRows[key]==DFUI.gui.SettingRows[id] and W.routes[key].object.name==page,key)
    end
    if spec.kind=="pair" then arrow(spec)
    elseif spec.dependent then dependencies(spec,initial)
    elseif spec.kind=="multi" then
        local b=menu(spec)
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
        local b=menu(spec)
        local original=assert(b.selectedValue,id)
        if spec.kind=="tier" then
            tiers(spec)
            -- Change the sliders while leaving effects on. Off ignores slider values.
            for _,key in ipairs(spec.ids) do
                local r,v=S.entries[key],initial[key]
                if type(v)=="number" then v=v-DFUI.defaults[r.m][r.k][3][3] end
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
    if spec.kind~="pair" then
        -- Expanding exposes all original controls and their individual actions.
        click(W.sharedRows[id].line.button)
        for _,key in ipairs(spec.ids) do
            local r=W.rows[key]
            assert(r:IsShown() and r.input and r.input:IsShown() and r.star:IsShown(),key)
        end
        if id=="Shield.shieldShowBar" then
            local format="Shield.shieldTextFormat"
            assert(table.getn(spec.items)==3 and not spec.labels[format])
            local b=W.rows[format].input
            assert(b.dfSettingChoices and table.getn(b.dfItems)==3)
            for _,v in ipairs({"(N)","N","+N"}) do
                local expected=read(spec)
                expected[format]=v
                operate(spec,expected,function() click(entry(b,v)) end)
                assert(b.selectedValue==v)
            end
        end
        if spec.dependent or spec.kind=="tier" then expandedSwitch(spec)
        else click(W.sharedRows[id].line.button) end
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
end

-- Optional layout sweep. The V2 fixture exposes the simulated resolution
-- through the same CVar and UIParent methods as the workspace.
if arg[5]=="matrix" then
    local cvar=GetCVar
    local width,height,effective=UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale
    for _,scale in ipairs({1,.8}) do
        for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
            local sw,sh=size[1],size[2]
            function GetCVar(k)
                if k=="gxResolution" then return sw.."x"..sh end
                if k=="uiScale" then return tostring(scale) end
                return cvar(k)
            end
            function UIParent:GetWidth() return sw end
            function UIParent:GetHeight() return sh end
            function UIParent:GetEffectiveScale() return scale*sh/768 end
            W:Clamp(99999,99999)
            local main=base.mainFrame
            local factor=UIParent:GetEffectiveScale()*main:GetScale()
            assert((main.x+920)*factor<sw and (main.y+724)*factor<sh)
            for _,id in ipairs(leads) do
                local spec=specs[id]
                W:Open(W.routes[id].object.name)
                if spec.kind=="pair" then
                    local row=W.rows["Assist.uiTargetArrow"]
                    local b=row.partner
                    assert(b==S.entries[id].widget and b.relative==row.input and b.x>0)
                    assert(row.input.x+row.input.w+b.x+b.w<=row.w-70 and b.h<=row.h)
                    assert(row.label.x+row.label.w<=row.input.x)
                else
                    local row,b=W.rows[id],menu(spec)
                    assert(row.label.x+row.label.w<=(row.input or b).x,id)
                    if row.input then assert(row.input.x+row.input.w<=b.x,id) end
                end
            end
            print("VIEW",sw,sh,GetLocale(),arg[2],scale,main:GetScale(),factor,table.getn(leads))
        end
    end
    GetCVar=cvar
    UIParent.GetWidth,UIParent.GetHeight,UIParent.GetEffectiveScale=width,height,effective
    W:Clamp(0,0)
end
local covered=0
for n=1,53 do
    local excluded=n==5 or n==7 or n==8 or n==38 or n==46 or n==51 or (n>=23 and n<=30)
    assert((not groups[n])==excluded,n)
    if groups[n] then covered=covered+1 end
end
for id in pairs(parents) do assert(blocked[id],id) end
assert(covered==39 and counts.multi==25 and counts.format==13 and counts.tier==2 and counts.pair==1)
print("PASS groups",covered,"rows",table.getn(leads),"dependent menus, shield format, arrow styles and tier values")
assert(table.getn(leads)==41 and confirmed==2)
print("PASS combos",GetLocale(),counts.multi,counts.format,counts.tier,"picks",picks,"callbacks",changes,"confirmed",confirmed)

-- Loot decisions stay separate. Enabling automation still asks first.
do
    local id="Assist.autoRoll"
    local spec={ids={id,"Assist.rollGray","Assist.rollGreen","Assist.rollBlue","Assist.rollEpic"}}
    W:Open(W.routes[id].object.name)
    local initial=read(spec)
    local info=W.sharedRows[id]
    assert(not initial[id] and info.n==4 and not info.combo and not W.pairs[id])
    for _,key in ipairs(spec.ids) do
        assert(DFUI.gui.SettingRows[key]==51 and not specs[key],key)
    end
    local function toggle()
        local box=W.rows[id].input
        box:SetChecked(not value(id))
        click(box)
    end
    toggle()
    assert(W.modal:IsShown())
    W.modal:Hide()
    check(spec,initial)
    local on=read(spec)
    on[id]=true
    operate(spec,on,toggle)
    assert(confirmed==3)
    click(W.sharedRows[id].line.button)
    for i=2,5 do
        local key=spec.ids[i]
        local b=W.rows[key].input
        assert(b==S.entries[key].widget and b:IsShown() and table.getn(b.dfItems)==4,key)
        for delta=1,4 do
            local expected=read(spec)
            expected[key]=math.mod(initial[key]+delta,4)
            local choice=tostring(expected[key])
            operate(spec,expected,function() click(entry(b,choice)) end)
            assert(b.selectedValue==choice,key)
        end
        check(spec,on)
    end
    operate(spec,initial,toggle)
    click(W.sharedRows[id].line.button)
    print("PASS auto-roll confirmation, 4 qualities x 4 modes, isolated callbacks and restore")
end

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
