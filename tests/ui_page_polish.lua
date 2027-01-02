-- Offline geometry in UI units. Font estimates exercise wrapping and overflow,
-- they do not claim pixel identity with the live font rasterizer.
function DFUI_TEST_STRING_WIDTH(fs)
    local _,size=fs:GetFont()
    local width=0
    local text=string.gsub(string.gsub(fs.text or "","|c%x%x%x%x%x%x%x%x",""),"|r","")
    for ch in string.gfind(text,"[%z\1-\127\194-\244][\128-\191]*") do
        local n=string.byte(ch)
        width=width+(n>=224 and 1 or n>=192 and .66 or n==32 and .32 or .56)
    end
    return width*(size or 13)
end
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
local function click(b)
    assert(b and b:IsShown() and b:GetScript("OnClick"))
    fire(b,"OnClick")
end
local function fits(b,space)
    assert(DFUI.MeasureWidth(b.text:GetText(),b.text)<=space+.1,b.text:GetText().." / "..space)
end
local function check(name)
    local prev,items=0,0
    assert(W.viewportHeight>0,name)
    assert(base.scrollRange==math.max(0,W.content:GetHeight()-W.viewportHeight),name.." range")
    assert((base.scrollRange>0)==(not not base.slider:IsShown()),name.." scrollbar")
    assert(DFUI.MeasureWidth(W.scope:GetText(),W.scope)<=216.1,name.." footer")
    if name=="概览" then
        for key,b in pairs(W.objectButtons) do
            local _,size=b.text:GetFont()
            assert(size+3<=b:GetHeight() and b:GetHeight()==20,key)
            fits(b,150)
        end
    end
    local left
    for _,row in ipairs(W.visible) do
        local id=row.id or name
        assert(row:IsShown() and row.x>=0 and row.x+row:GetWidth()<=W.listWidth,id)
        if row.homeCell and row.x>0 then
            assert(left and row.yTop==left.yTop and left.x+left:GetWidth()+12<=row.x,id)
            left=nil
        else
            assert(row.yTop>=prev,id)
            left=row.homeCell and row
        end
        prev=math.max(prev,row.yTop+row:GetHeight())
        if row.homeCell then
            assert(name=="概览" and row.input and row.input:IsShown(),id)
            local b=row.input
            if b.text then assert(b.x+b:GetWidth()+(b.StepChoice and 31 or 0)<=row:GetWidth()-70,id) end
            if b.valueText then assert(b.x+b:GetWidth()+23+76<=row:GetWidth()-70,id) end
            if row.paired then
                assert(b.x+30+14+row.partner:GetWidth()<=row:GetWidth()-70,id)
            end
        end
        if row.group and row.title then assert(row.title.justification=="LEFT",name) end
        if row.id then
            items=items+1
            if W.unitSide and row.input and not (row.combo and row.combo:IsShown()) then
                local b=row.input
                if row.paired then assert(b.x+30+14+row.partner:GetWidth()<=row:GetWidth()-70,id) end
                if b.text then assert(b.x+b:GetWidth()+(b.StepChoice and 31 or 0)<=row:GetWidth()-70,id) end
                if b.valueText then assert(b:GetWidth()>=52 and b.x+b:GetWidth()+23+76<=row:GetWidth()-70,id) end
            end
            if W.unitSide and row.combo and row.combo:IsShown() then
                local menu=row.combo.menu
                assert(menu.x+menu:GetWidth()<=row:GetWidth() and menu:GetWidth()>=150,id)
            end
            assert(row.label.x+row.label:GetWidth()<=row:GetWidth(),id)
            assert(-row.label.y+W:TextHeight(row.label,row.label:GetWidth())<=row:GetHeight(),id)
            if row.star and row.star:IsShown() then assert(row.star.x+row.star:GetWidth()<=row.label.x,id) end
            if row.input and not row.stacked and row.input:IsShown() then
                assert(row.input:GetHeight()<=row:GetHeight(),id.." control")
                if row.input.dfCheck and row.input.hit then
                    local box=row.input
                    local l,r,t,b=box:GetHitRectInsets()
                    local center=row:GetHeight()/2-box.y
                    assert(center-box:GetHeight()/2+t>=0 and center+box:GetHeight()/2-b<=row:GetHeight(),id.." vertical hit")
                    assert(box.x+l>=30 and box.x+box:GetWidth()-r<=row:GetWidth()-70,id.." horizontal hit")
                end
            end
        elseif row.open and row.button and row.other then
            if row.indicator and row.indicator:IsShown() then
                local caption=row.button.text.dfFullCaption or row.button.text:GetText()
                assert(row.indicator:GetText()==(caption==DFUI.L("展开") and "+" or "-"),name)
            end
            if row.open:IsShown() then
                assert(row.open:GetScript("OnClick")==row.button:GetScript("OnClick"),name)
                assert(row.open.x+row.open:GetWidth()<= (row.other:IsShown() and row.other.x or row.button.x),name)
            else assert(not row.open:GetScript("OnClick")) end
            for _,b in ipairs({row.button,row.other}) do
                if b:IsShown() then
                    assert(b.x+b:GetWidth()<=row:GetWidth() and -b.y+b:GetHeight()<=row:GetHeight(),name)
                    fits(b,b:GetWidth()-10)
                end
            end
        end
    end
    assert(prev<=W.content:GetHeight(),name)
    local bar=W.categories
    if bar:IsShown() then
        local current=W.current.name=="完整姓名板" and "姓名板" or W.current.name
        local folder=W.folders[current]
        local n=table.getn(folder)
        local slots=DFUI_CUR_PROFILE.__simple and 5 or 4
        local edge,count,selected=0,0,0
        for i,b in ipairs(bar.buttons) do
            if b:IsShown() then
                assert(b.x>=edge and b.target==folder[bar.first+i-1],name)
                fits(b,b:GetWidth()-4)
                edge=b.x+b:GetWidth()
                count=count+1
                if b.dfSelected then selected=selected+1 assert(b.target==current,name) end
            end
        end
        assert(count==math.min(slots,n) and selected==1,name)
        if n>slots then
            assert(bar.menu.selectedValue==current and bar.menu:GetWidth()==107,name)
            for _,b in ipairs({bar.previous,bar.next,bar.menu}) do
                assert(b:IsShown() and b:GetScript("OnClick"),name)
                assert(-b.y+b:GetHeight()/2==15 and -b.y+b:GetHeight()<=bar:GetHeight(),name)
            end
            local gap=bar.buttons[1].x-bar.previous:GetWidth()
            assert(bar.previous.x==0 and gap>0 and bar.next.x-edge==gap,name)
            assert(bar.next.x+bar.next:GetWidth()<bar.menu.x,name)
            assert(bar.menu.x+bar.menu:GetWidth()==bar:GetWidth(),name)
            fits(bar.menu,bar.menu:GetWidth()-40)
        else
            assert(bar.buttons[1].x==0,name)
            assert(not bar.previous:IsShown() and not bar.next:IsShown() and not (bar.menu and bar.menu:IsShown()),name)
        end
        assert(edge<=bar:GetWidth(),name)
    end
    if arg[5]=="pages" then
        print("PAGE",DFUI_CUR_PROFILE.__simple and "common" or "full",name,table.getn(W.visible),items,W.viewportHeight,prev)
    end
end

local names={}
for name,obj in pairs(W.objects) do
    if not obj.tab and obj.groups[1] and name~="完整姓名板" and name~="姓名板" then table.insert(names,name) end
end
table.sort(names)
local opened=0
for _,common in ipairs({false,true}) do
    DFUI_CUR_PROFILE.__simple=common
    for _,name in ipairs(names) do
        W.expandedPage=nil
        W:Open(name)
        check(name)
        if W.basicPage then
            local folds=0
            for tier,info in pairs(W.restLines) do
                local b=info.row.open
                assert(b:IsShown() and info.row.rule:IsShown(),name.." "..tier)
                folds=folds+1
            end
            if W.pageLinks then
                local buttons={W.pageLinks.button,W.pageLinks.other}
                for i,b in ipairs(buttons) do
                    if b:IsShown() then
                        local label=b.text.dfFullCaption or b.text:GetText()
                        click(b)
                        assert(W.current.name~=name and W:TabLabel(W.current.name)==label,name.." > "..label)
                        opened=opened+1
                        W:Open(name)
                    end
                end
            end
        end
    end
    for _,name in ipairs({"概览","我的收藏","文字与缩放"}) do W:Open(name) check(name) end
    W:Open("姓名板")
    for i,tab in ipairs(W.tabs) do
        click(tab)
        assert(W.plateTab==i)
        check("姓名板 "..i)
    end
end
-- Check the object, not only whether the preview panel is visible.
do
    local saved=DFUI.Tweaks.Clone(DFUI.tempDB)
    for _,v in ipairs({{"下方动作条","Bars",2},{"侧边动作条","Bars",4},{"宠物与姿态","Bars",6},
        {"战斗提示","Cooldown",1},{"距离提示","Cooldown",2},{"连击点","Bars",9},{"战斗与休息","Unit",9},
        {"危险警报","Assist",3},{"物品提示","Tips",1},{"辅助拾取","Loot",1},{"声望条","Xprep",4}}) do
        W:Open(v[1])
        assert(A.shown and A.kind==v[2] and A.mode==v[3],v[1])
        if W.side then
            assert(W.viewportHeight>=500 and A.panel.x>W.listWidth)
            click(A.resize)
            assert(A.large and W.listWidth==645 and not W.side)
            click(A.resize)
            assert(not A.large and W.side and W.content:GetWidth()==W.listWidth)
        end
    end
    for _,n in ipairs({"公会播报","接受与交还任务","背包与商人","英文链接","技能与配方","世界地图"}) do
        W:Open(n)
        assert(not A.shown and not A.toggle:IsShown() and W.listWidth==645 and W.viewportHeight>=500,n)
    end
    W:Open("迁移与恢复")
    local f=W.sheet
    local top=-f.y*f:GetScale()
    assert(top>=52+W.categoryHeight and top+f:GetHeight()*f:GetScale()<=W.body:GetHeight())
    click(f.next)
    local title=W.objectTitle:GetText()
    for _,query in ipairs({"Player.healthSize","unknown_config_xyz"}) do
        W:Search(query)
        assert(W.searching and not W.categories:IsShown())
        W:Escape()
        assert(not W.searching and W.sheet==f and f.page==2 and f:IsShown())
        assert(W.categories:IsShown() and W.objectTitle:GetText()==title)
        assert(not base.scrollFrame:IsShown() and not base.slider:IsShown())
    end
    for _,n in ipairs({"小地图","辅助拾取","团队工具"}) do
        W:Open(n)
        local kind,mode=A.kind,A.mode
        for _,q in ipairs({"unknown_config_xyz","Player.healthSize",""}) do
            W:Search(q)
            if q=="Player.healthSize" then assert(A.shown and A.kind=="Unit")
            else assert(not A.shown and not A.toggle:IsShown() and W.viewportHeight==544,n) end
        end
        W:ExitSearch()
        assert(W.current.name==n and A.shown and A.kind==kind and A.mode==mode,n)
    end
    W:Open("小地图")
    assert(W.side and W.SameSnapshot(saved,DFUI.tempDB))
end
assert(table.getn(names)>=70 and opened>=18)
W:Open("玩家")
assert(W.unitSide and W.unitGrid:IsShown() and W.viewportHeight>=500)
assert(A.panel.x>=W.listWidth+22 and A.panel.x+A.panel:GetWidth()<=W.room)
assert(W.groupPicker.dfMenuArrow and W.categories.menu.dfMenuArrow)
click(A.resize)
assert(not W.unitSide and not W.unitGrid:IsShown() and W.listWidth==645)
click(A.resize)
assert(W.unitSide)
click(W.visible[1].button)
assert(not W.basicPage and not W.unitSide and W.listWidth==645)
W:Open("共用配色")
assert(not W.unitSide and A.panel:GetWidth()>=645)
W:Open("团队")
local feedback=DFUI.tempDB.Raid.feedback
for _,enabled in ipairs({true,false}) do
    DFUI.tempDB.Raid.feedback=enabled
    A:Select("Raid",3)
    local found=0
    for i=1,A.nf do
        if A.texts[i]:GetText()=="+86" then found=found+1 end
    end
    assert(found==(enabled and 1 or 0),found)
end
DFUI.tempDB.Raid.feedback=feedback
W:Open("聊天")
local groups,seen,duplicates=W.current.groups,{},0
for i,g in ipairs(groups) do
    if seen[g.name] then
        assert(seen[g.name]~=g.pick)
        W:Go(g)
        assert(W.groupPicker.selectedValue==g.pick and g.header.title:GetText()==g.pick)
        W:StepGroup(-1)
        assert(W.groupPicker.selectedValue==groups[i-1].pick)
        W:StepGroup(1)
        assert(W.groupPicker.selectedValue==g.pick)
        duplicates=duplicates+1
    end
    seen[g.name]=g.pick
end
assert(duplicates>=2)
W:Open("动作条")
local link=W.restLines.edit
assert(string.find(link.row.text:GetText(),S:Title(S.entries[link.first]),1,true))
click(link.row.open)
assert(W.expandedPage=="动作条" and W.rows[link.first]:IsShown())
-- The skill alert manager can precede the expanded settings section.
local collapse
for _,row in ipairs(W.visible) do
    if row.button and row.button:IsShown() and row.button.text:GetText()==DFUI.Presets.L("收起高级") then
        collapse=row.open
    end
end
click(assert(collapse,"missing collapse action"))
assert(W.basicPage)
W:Open("概览")
assert(not W.binding and not W.back:IsShown() and S.edit:GetWidth()==350)
for i,id in ipairs(W.homePicks) do
    local row=W.rows[id]
    assert(row.homeCell and row.input:IsShown() and (row.x>0)==(math.mod(i,2)==0),id)
end
W:Open("姓名板")
click(W.tabs[1])
assert(W.grid:IsShown() and W.originalSize:IsShown() and W.plateSide)
assert(A.panel.x>=W.listWidth+22 and W.viewportHeight>450)
assert(-A.panel.y>=-W.tabStrip.y+W.tabStrip:GetHeight())
assert(-W.originalSize.y> -A.pickers.Plate.y+A.pickers.Plate:GetHeight())
click(A.resize)
assert(not W.plateSide and W.listWidth==645 and A.panel:GetWidth()==645)
click(A.resize)
assert(W.plateSide)
click(W.visible[2].button)
assert(not W.plateSide and W.listWidth==645)
click(W.visible[2].button)
assert(W.plateSide)
W:Search("怪物读条")
if GetLocale()=="zhCN" then assert(W.castResults) end
if W.castResults then
    assert(W.plateSide and A.panel.x>=W.listWidth+22 and W.content:GetWidth()==W.listWidth)
    assert(not W.originalSize:IsShown() and not W.grid:IsShown())
    click(A.resize)
    assert(not W.plateSide and W.listWidth==645 and W.content:GetWidth()==645)
    click(A.resize)
    assert(W.plateSide)
end
W:ExitSearch()
W:Search("Player.healthSize")
assert(A.kind=="Unit" and not W.grid:IsShown() and not W.originalSize:IsShown() and not W.singleButton:IsShown())
click(A.toggle)
W:Search("TargetCast.showBar")
click(A.toggle)
assert(A.shown and A.kind=="Cast" and A.mode==4)
click(A.toggle)
W:Search("Player.healthSize")
click(A.toggle)
assert(A.shown and A.kind=="Unit" and A.mode==1)
W:ExitSearch()
assert(A.kind=="Plate" and W.grid:IsShown() and W.originalSize:IsShown())
W:Open("概览")
local before=DFUI.Tweaks.Clone(DFUI.tempDB)
S:RestoreHistory({"Player.textShow","Player.healthSize","Loot.autoloot","Chat.history","Bags.inventoryMode"})
W:Refresh()
local function recent()
    local count,start=0
    for _,row in ipairs(W.visible) do
        if start and row.open and row.open:IsShown() then return count,row.open end
        if start then count=count+1 end
        if row.text and row.text:GetText()==DFUI.Presets.L("最近修改") then start=true end
    end
end
local n,b=recent()
assert(n==3) click(b)
n,b=recent()
assert(n==5) click(b)
assert(recent()==3 and table.getn(S:HistoryCopy())==5)
W:Search("Player.healthSize")
assert(A.shown and A.kind=="Unit")
IsShiftKeyDown=function() return false end
fire(S.edit,"OnTabPressed")
local mark=W.resultHighlight
assert(mark:IsShown() and mark:GetParent()==W.resultRows[1])
W:Refresh()
assert(mark:IsShown() and mark:GetParent()==W.resultRows[1])
local row=W.rows["Player.healthSize"]
local parent=W.rows["Player.textShow"]
assert(parent.label.rgb[2]==DFUI.Typography.gold[2] and W.visible[1].text.rgb[2]==1)
fire(parent.input,"OnEnter") assert(GameTooltip:IsOwned(parent.input))
fire(parent.input,"OnLeave") assert(not GameTooltip:IsOwned(parent.input))
fire(row,"OnEnter") assert(GameTooltip:IsOwned(row))
fire(row,"OnLeave") assert(not GameTooltip:IsOwned(row))
W:Search("Chat.timestampFormat")
assert(not mark:IsShown() and A.shown and A.kind=="Chat")
W:Search("nomatch_xyz_987")
assert(not S.results[1])
click(W.visible[1].button)
assert(S.results[1] and S.edit:GetText()=="")
W:ExitSearch()
assert(W.current.name=="概览" and not mark:IsShown())
assert(W.SameSnapshot(DFUI.tempDB,before))
print("PASS page geometry, folds, links, home history, live search, hover, focus",GetLocale(),arg[2],table.getn(names),opened)
