-- Page tiers: every setting has one, and the common-options view never
-- leaves a setting without a visible route.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
-- Home lists settings to change in place without building whole tabs first.
do
    local function pending()
        local n=0
        for _,r in pairs(S.entries) do if r.pendingKind then n=n+1 end end
        return n
    end
    W:Open("信息")
    local before=pending()
    W:Open("概览")
    assert(W.homeStarter and table.getn(W.homePicks)==8,"starter list")
    for _,id in ipairs(W.homePicks) do assert(S.entries[id] and DFUI.gui.SettingTiers[id]=="main",id) end
    assert(pending()==before,"home built settings tabs: "..before.." "..pending())
    local id="Player.textShow"
    for _,key in ipairs(W.homePicks) do
        local row=W.rows[key]
        assert(row and row:IsShown() and row.input and row.input:IsShown(),"cold home "..key)
    end
    W:Open("玩家")
    W:Open("概览")
    assert(W.rows[id] and W.rows[id]:IsShown(),"visited setting is not editable on home")
    S:Favorite("Raid.width",true)
    W:Open("概览")
    assert(not W.homeStarter and W.homePicks[1]=="Raid.width" and W.rows["Raid.width"]:IsShown())
    S:Favorite("Raid.width",true)
    W:Open("概览")
    assert(W.homeStarter)
    print("PASS home starter list",before)
end
local tiers=DFUI.gui.SettingTiers
local count={main=0,edit=0,more=0,global=0,keep=0}
local total=0
for id,tier in pairs(tiers) do
    assert(count[tier],id)
    assert(W.routes[id],"tier for unknown setting "..id)
    count[tier]=count[tier]+1
    total=total+1
end
for id in pairs(W.routes) do assert(tiers[id],"setting without tier "..id) end
assert(count.main==206 and count.edit==162 and count.more==197 and count.global==52 and count.keep==81,
    count.main.." "..count.edit.." "..count.more.." "..count.global.." "..count.keep)
print("PASS tiers cover every route",total)

assert(DFUI.Presets.common["Target.colorClass"] and not DFUI.Presets.common["Target.classColor"])
for id in pairs(DFUI.Presets.common) do assert(S.entries[id],"common list names a missing setting "..id) end

DFUI_CUR_PROFILE.__simple=true
local pages,rowsShown,folded=0,0,0
local combined,combinedRows,largest=0,0,0
local names={}
for name in pairs(W.objects) do table.insert(names,name) end
table.sort(names)
for _,name in ipairs(names) do
    local obj=W.objects[name]
    if not obj.tab and obj.groups and obj.groups[1] and name~="完整姓名板" then
        W.expandedPage=nil
        W:Open(name)
        if W.basicPage and W.current==obj then
            pages=pages+1
            local eligible,shown,rest=0,0,0
            for _,g in ipairs(obj.groups) do
                for _,id in ipairs(g.ids) do
                    local r=S.entries[id]
                    if r and not r.field then
                        eligible=eligible+1
                        local tier=DFUI.gui.CommonTiers[id]
                        if tier=="main" or tier=="keep" then shown=shown+1 end
                    end
                end
            end
            for tier,line in pairs(W.restLines) do
                assert(line.row:IsShown() and line.row.button:IsShown(),name.." "..tier)
                assert(DFUI.gui.CommonTiers[line.first]==tier,name.." "..line.first)
                rest=rest+line.n
            end
            assert(eligible>0 and shown+rest==eligible,name.." "..shown.." "..rest.." "..eligible)
            assert(W.otherRows==0,name)
            for _,row in ipairs(W.visible) do
                if row.id then assert(W.routes[row.id].object==obj,name.." includes "..row.id) end
            end
            local folder=W.folders[name]
            if folder and folder[1]==name then
                combined,combinedRows=combined+1,combinedRows+shown
                largest=math.max(largest,shown)
            end
            rowsShown,folded=rowsShown+shown,folded+rest
            -- Open and close each group in place. Check every member and
            -- ensure the other groups stay folded, including the skin groups.
            for tier,line in pairs(W.restLines) do
                local total=0
                for i,part in ipairs(line.parts) do
                    fire(W.restLines[tier].parts[i].row.button,"OnClick")
                    assert(W.basicPage and W.current==obj,name.." "..tier)
                    for _,id in ipairs(part.ids) do
                        total=total+1
                        local row=W.rows[id]
                        local found=row and row:IsShown()
                        for _,f in ipairs(W.visible) do
                            if f.linkEntry and f.linkEntry.id==id then found=true end
                        end
                        assert(found,name.." hidden "..id)
                    end
                    for _,other in pairs(W.restLines) do
                        for _,section in ipairs(other.parts) do
                            if part.name~=section.name then
                                for _,id in ipairs(section.ids) do assert(not W.rows[id] or not W.rows[id]:IsShown(),id) end
                            end
                        end
                    end
                    fire(W.restLines[tier].parts[i].row.button,"OnClick")
                    for _,id in ipairs(part.ids) do assert(not W.rows[id] or not W.rows[id]:IsShown(),id) end
                end
                assert(total==line.n)
            end
        end
    end
end
-- Settings sharing a row: one stays visible, the rest open beneath it and close again.
local shared=DFUI.gui.SettingRows
for id,page in pairs({["Raid.dragon"]="团队",["Raid.greenHealth"]="状态"}) do
    W.expandedPage=nil
    W:Open(page)
    assert(not shared[id] and W.basicPage and W.routes[id].object.name==page,id)
    local row=W.rows[id]
    assert(row:IsShown() and row.input:IsShown() and not row.paired and not W.sharedRows[id],id)
    assert(row.label:GetText()==S:Title(S.entries[id]),id)
end
assert(S.entries["Raid.greenHealth"].dep=="dragon")
print("PASS separate raid style controls")
local openRows,hiddenRows,groups=0,0,0
for _,name in ipairs(names) do
    local obj=W.objects[name]
    if not obj.tab and obj.groups and obj.groups[1] and name~="完整姓名板" then
        W.expandedPage=nil
        W:Open(name)
        if W.basicPage and W.current==obj then
            local leads={}
            for lead in pairs(W.sharedRows) do table.insert(leads,lead) end
            table.sort(leads)
            for _,g in ipairs(obj.groups) do
                for _,id in ipairs(g.ids) do
                    local r=S.entries[id]
                    local tier=DFUI.gui.CommonTiers[id]
                    -- A setting without a live control is listed as a plain line.
                    if r and not r.field and r.widget and (tier=="main" or tier=="keep") then
                        local row=W.rows[id]
                        local visible=row and row:IsShown()
                        if visible then openRows=openRows+1 else
                            hiddenRows=hiddenRows+1
                            assert(shared[id],name.." hides "..id.." without a shared row")
                        end
                    end
                end
            end
            for _,lead in ipairs(leads) do
                groups=groups+1
                local mates={}
                for _,g in ipairs(obj.groups) do
                    for _,id in ipairs(g.ids) do
                        local r=S.entries[id]
                        if id~=lead and shared[id]==shared[lead] and r and not r.field and DFUI.gui.CommonTiers[id]=="main" then
                            table.insert(mates,id)
                        end
                    end
                end
                local info=W.sharedRows[lead]
                assert(info.n==table.getn(mates) and info.n>0 and not info.open,name.." "..lead)
                assert(W.rows[lead]:IsShown() and info.line:IsShown(),lead)
                local live={}
                for _,id in ipairs(mates) do
                    if S.entries[id].widget then table.insert(live,id) end
                    assert(not (W.rows[id] and W.rows[id]:IsShown()),id)
                end
                fire(info.line.button,"OnClick")
                assert(W.basicPage and W.current==obj and W.sharedRows[lead].open,lead)
                for _,id in ipairs(live) do assert(W.rows[id] and W.rows[id]:IsShown(),name.." cannot open "..id) end
                fire(W.sharedRows[lead].line.button,"OnClick")
                assert(not W.sharedRows[lead].open,lead)
                for _,id in ipairs(live) do assert(not W.rows[id]:IsShown(),id) end
            end
        end
    end
end
-- A tick box and the one choice it governs share a row.
do
    local found=0
    for _,name in ipairs(names) do
        local obj=W.objects[name]
        if not obj.tab and obj.groups and obj.groups[1] and name~="完整姓名板" then
            W.expandedPage=nil
            W:Open(name)
            if W.basicPage and W.current==obj then
                local list={}
                for lead,mate in pairs(W.pairs) do list[lead]=mate end
                for lead,mate in pairs(list) do
                    found=found+1
                    local row=W.rows[lead]
                    local b=row.partner
                    assert(row:IsShown() and b and b:IsShown() and row.paired==mate,lead)
                    assert(not W.sharedRows[lead] and not (W.rows[mate] and W.rows[mate]:IsShown()),lead)
                    local r,choice=S.entries[lead],S.entries[mate]
                    assert(type(S:Values(r))=="boolean" and b.selectedValue==S:Values(choice),lead)
                    -- The choice follows its switch.
                    local was=S:Values(r)
                    if not row.input.isDisabled then
                        row.input:SetChecked(not was)
                        fire(row.input,"OnClick")
                        if W.modal:IsShown() then W.modal:Hide() else
                            assert(S:Values(r)==not was,lead)
                            assert((b.dfChoiceDisabled==true)==was,lead.." choice state")
                            if not was then
                                local old=S:Values(choice)
                                b:StepChoice(1)
                                assert(S:Values(choice)~=old,lead.." first choice after enabling")
                                S:Write(choice.m,choice.k,old)
                            end
                            row.input:SetChecked(was)
                            fire(row.input,"OnClick")
                            assert(S:Values(r)==was,lead)
                        end
                    end
                    -- Picking another value on the shared row stores it.
                    local items=b.dfItems
                    local before=S:Values(choice)
                    if S:Values(r) and not b.dfChoiceDisabled and items and items[2] then
                        b:StepChoice(1)
                        if W.modal:IsShown() then W.modal:Hide() else
                            assert(S:Values(choice)~=before,lead.." choice not stored")
                            S:Write(choice.m,choice.k,before)
                        end
                    end
                end
            end
        end
    end
    assert(found==5,found)
    print("PASS paired rows",found)
end
assert(groups>30 and hiddenRows>60,groups.." "..hiddenRows)
print("PASS shared rows open and close",groups,openRows,hiddenRows)
assert(pages>20,pages)
print("PASS common view keeps every setting reachable",pages,rowsShown,folded)
assert(combined>=7 and largest<=40,combined.." "..largest)
print("PASS entry pages only show their own rows",combined,combinedRows,largest)
DFUI_CUR_PROFILE.__simple=nil
W.expandedPage=nil

if GetLocale()=="zhCN" then
    for _,case in ipairs({{"怪物读条","TargetCast.showBar"},{"团队框体宽度","Raid.width"},{"只看能驱散","Raid.dispel"}}) do
        local hit
        for _,r in ipairs(S:Find(case[1])) do if r.id==case[2] then hit=true end end
        assert(hit,"search "..case[1])
    end
    print("PASS task phrases")
end

-- Twelve entries on the rail. Former top-level pages open inside a broader one.
local n=0
for _ in pairs(W.objectButtons) do n=n+1 end
assert(n==13,n)
local L=DFUI.Presets.L
for _,case in ipairs({{"团队","玩家","头像与团队"},{"布局","玩家","头像与团队"},{"微型菜单","动作条","动作条"},
    {"声望条","动作条","动作条"},{"聊天","小地图","地图与聊天"},{"时间戳","小地图","地图与聊天"},
    {"SuperWoW","模块开关","模块与扩展"},{"拾取与投骰","背包","背包与拾取"},{"鼠标提示","背包","背包与拾取"},
    {"辅助功能","辅助功能","自动操作"},{"通用界面","通用界面","界面"}}) do
    W:Open(case[1])
    assert(W.current.name==case[1],case[1])
    assert(W.folders[case[1]][1]==case[2] and W.objectButtons[case[2]].marker:IsShown(),case[1])
    assert(W.objectTitle:GetText()==L(case[3]),case[1].." "..tostring(W.objectTitle:GetText()))
    assert(W.categories:IsShown(),case[1])
end
-- Tabs that came from another page say so, and no two tabs of a page read alike.
for name,names in pairs(W.folders) do
    if names[1]==name then
        local seen={}
        for _,tab in ipairs(names) do
            local path=W.objects[tab].breadcrumb
            -- 信息 and 关于 already share one Korean caption on the old page.
            if tab~="关于" then
                assert(path and not seen[path],tostring(path))
                seen[path]=true
            end
        end
    end
end
assert(string.find(W.objects["布局"].breadcrumb,L("团队框体"),1,true))
print("PASS merged navigation",n)

-- Size and position rows lead to the editor with the page's frame. The editor
-- itself is covered by ui_edit_modes; this fixture has no unit frames.
DFUI_CUR_PROFILE.__simple=true
local I=DFUI.Interaction
local opened
local openAt=I.OpenAt
assert(type(openAt)=="function")
I.OpenAt=function(_,frame) opened=frame end
local had=PlayerFrame
PlayerFrame=PlayerFrame or CreateFrame("Frame")
W.expandedPage=nil
W:Open("玩家")
local line=assert(W.basicPage and W.restLines.edit)
assert(line.frame==PlayerFrame and line.row.other:IsShown() and line.row.button:IsShown())
fire(line.row.other,"OnClick")
assert(opened==PlayerFrame)
-- A page whose frame is not loaded keeps only the expand button.
W:Open("目标")
line=W.restLines.edit
assert(line and (line.frame==TargetFrame) and (TargetFrame or not line.row.other:IsShown()))
I.OpenAt=openAt
PlayerFrame=had
DFUI_CUR_PROFILE.__simple=nil
W.expandedPage=nil
print("PASS editor links")
print("PASS tiers")
