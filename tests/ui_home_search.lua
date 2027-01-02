-- Offline only. The shared manifest may still be awaiting integration.
DFUI_TEST_V2_FIXTURE=true
local base,W,S,A,P,frames,run,fire=dofile("tests/ui_settings_v2.lua")
DFUI_TEST_V2_FIXTURE=nil
if not DFUI.gui.HomeLabel then dofile("data/home_locale.lua") end
local label=DFUI.gui.HomeLabel
local function click(b)
    assert(b and b:GetScript("OnClick"))
    local p=b
    while p and p~=UIParent do assert(p:IsShown(),"hidden control") p=p:GetParent() end
    fire(b,"OnClick")
end
local function step() fire(W.body,"OnUpdate") end
local function value(id) return (S:Values(S.entries[id])) end
local function row(id)
    local f=assert(W.rows[id],id)
    assert(f:IsShown() and f.input,id)
    return f
end
local function tick(id)
    local w=row(id).input
    assert(not w.dfParentOff and not w.isDisabled and not w.dfExternal,id)
    w:SetChecked(not w:GetChecked())
    click(w)
    step()
end
local function caption(b) return b.text.dfFullCaption or b.text:GetText() end
local function recent(id)
    local start
    for _,f in ipairs(W.visible) do
        if f.text and f.button then
            local text=f.text:GetText()
            if text==DFUI.Presets.L("最近修改") then start=true
            elseif start and string.find(text,S:Title(S.entries[id]),1,true) then return f end
        end
    end
    error("missing recent "..id)
end
for _,key in ipairs({"上级设置","无法单独撤销"}) do
    assert(label(key) and label(key)~="")
    if GetLocale()~="zhCN" then assert(label(key)~=key,key) end
end

-- Full view keeps its existing tab order, controls and search behavior.
W:Open("玩家")
assert(not W.basicPage and W.categories.buttons[4]:GetWidth()==113 and not W.categories.buttons[5]:IsShown())
local order={}
for _,g in ipairs(W.current.groups) do for _,id in ipairs(g.ids) do table.insert(order,id) end end
local i=0
for _,f in ipairs(W.visible) do
    if f.id then i=i+1 assert(f.id==order[i]) end
end
assert(i==table.getn(order))
W:Search("Player.healthSize")
assert(not A.shown and table.getn(W.visible)==1 and row("Player.healthSize"))
W:ExitSearch()
DFUI_CUR_PROFILE.__simple=true
local initial=DFUI.Tweaks.Clone(DFUI.tempDB)
local history=S:HistoryCopy()

-- Every page owns its common rows. An all-folded tab must still be usable.
local pages,foldOnly=0,0
for name,obj in pairs(W.objects) do
    if not obj.tab and obj.groups[1] and name~="姓名板" and name~="完整姓名板" and name~="模块开关" and not obj.extension then
        W:Open(name)
        assert(W.current==obj and W.basicPage and W.otherRows==0,name)
        local expected={edit=0,more=0,global=0}
        local main=0
        for _,g in ipairs(obj.groups) do
            for _,id in ipairs(g.ids) do
                local tier=DFUI.gui.SettingTiers[id]
                if expected[tier] then expected[tier]=expected[tier]+1 else main=main+1 end
            end
        end
        for tier,n in pairs(expected) do
            local f=W.restLines[tier]
            assert((f and f.n or 0)==n,name.." "..tier)
        end
        for _,f in ipairs(W.visible) do
            if f.id then
                local tier=DFUI.gui.SettingTiers[f.id]
                assert(W.routes[f.id].object==obj and (tier=="main" or tier=="keep"),name.." "..f.id)
            end
        end
        if main==0 then assert(next(W.restLines),name) foldOnly=foldOnly+1 end
        pages=pages+1
    end
end
assert(pages>=70 and foldOnly>0)
click(W.objectButtons["玩家"])
local bar=W.categories
assert(bar.previous.x+bar.previous:GetWidth()<bar.buttons[1].x)
assert(bar.buttons[5].target=="宠物" and bar.buttons[5].x+bar.buttons[5]:GetWidth()<bar.next.x)
assert(bar.next.x+bar.next:GetWidth()<bar.menu.x)
click(bar.buttons[2])
assert(W.current.name=="目标" and row("Target.textShow") and not W.rows["Player.textShow"]:IsShown())
click(bar.buttons[5])
assert(W.current.name=="宠物" and not W.rows["Target.textShow"]:IsShown())
click(bar.next)
assert(W.current.name=="目标的目标" and bar.buttons[5].target==W.current.name)
assert(bar.buttons[1].target=="目标" and bar.menu.selectedValue==W.current.name)
click(bar.previous)
assert(W.current.name=="宠物" and bar.buttons[4].target==W.current.name)
click(bar.buttons[1])
assert(W.current.name=="目标" and bar.buttons[1].target=="目标")
click(bar.previous)
assert(W.current.name=="玩家" and bar.buttons[1].target=="玩家")
click(W.objectButtons["动作条"])
local pages=W.folders["动作条"]
click(bar.previous)
assert(W.current.name==pages[table.getn(pages)] and bar.buttons[5].dfSelected)
click(bar.next)
assert(W.current.name=="动作条" and bar.buttons[1].dfSelected and bar.menu.selectedValue=="动作条")
local link=assert(W.restLines.edit)
click(link.row.button)
assert(W.current.name=="动作条" and not W.basicPage and row(link.first))
assert(W.SameSnapshot(initial,DFUI.tempDB) and W.SameSnapshot(history,S:HistoryCopy()))
print("PASS object tabs, fold-only pages, full view",GetLocale(),pages,foldOnly)

-- The displayed title must find all its original controls, including
-- repeated captions that can be qualified by the localized object name.
do
    local groups={}
    for _,spec in pairs(DFUI.gui.SettingCombos) do
        local title=DFUI.gui.ComboLabel(spec.title)
        groups[title]=groups[title] or {}
        for _,id in ipairs(spec.ids) do groups[title][id]=true end
    end
    local count=0
    for title,ids in pairs(groups) do
        local hits=S:Find(title)
        assert(hits[1] and ids[hits[1].id],title)
        for _,r in ipairs(hits) do ids[r.id]=nil end
        assert(not next(ids),title.." "..tostring(next(ids)))
        count=count+1
    end
    for _,id in ipairs({"Player.textShow","Target.textShow"}) do
        local title=DFUI.gui.ComboLabel("生命值与资源值")
        local unit=W:TabLabel(W.routes[id].object.name)
        assert(S:Find(unit.." "..title)[1].id==id,unit)
        assert(S:Find(title..unit)[1].id==id,unit)
    end
    local page=DFUI.gui.GlobalLook
    W:Open("玩家")
    W:Search(DFUI.L(page.name))
    click(W.resultRows[1].button)
    assert(W.current.name==page.name and not W.searching and W.origin=="玩家")
    click(W.back) click(W.resultBack)
    IsShiftKeyDown=function() return false end
    for _,group in ipairs(page.groups) do
        W:Search(DFUI.L(group.title))
        assert(S.results[1].group==group,group.title)
        fire(S.edit,"OnTabPressed") fire(S.edit,"OnEnterPressed")
        assert(W.current.name==page.name and S.glow:GetParent()==group.row.input)
        click(W.back) click(W.resultBack)
        assert(W.current.name=="玩家" and not W.searching)
    end
    assert(W.SameSnapshot(initial,DFUI.tempDB) and W.SameSnapshot(history,S:HistoryCopy()))
    print("PASS combo captions, qualified titles and global destinations",GetLocale(),count)
end

-- Parent rows are not search hits. Keyboard navigation must still select
-- the real result, including after a refresh or a page of additional hits.
W:Open("玩家")
base:SyncScrollRange(50)
local scroll=base.currentScroll
A:Select("Unit",2)
local function preview(kind)
    assert(A.shown and A.kind==kind and A.panel:IsShown() and A.toggle:IsShown())
    assert(-A.panel.y+A.panel:GetHeight()+12<=base.mainFrame:GetHeight()-48-W.viewportHeight)
    assert(A.toggle.x+A.toggle:GetWidth()<=W.resultBack.x and W.viewportHeight>0)
end
local size,master="Player.healthSize","Player.textShow"
W:Search(size)
preview("Unit")
assert(A.mode==2 and S.results[1].id==size and W.resultRows[1]==row(size))
assert(row(master).yTop<row(size).yTop and W.visible[1].text:GetText()==label("上级设置"))
IsShiftKeyDown=function() return false end
fire(S.edit,"OnTabPressed")
assert(S.glow:GetParent()==row(size))
tick(master)
assert(not value(master) and row(size).input.isDisabled and row(size).action.destination==master)
click(row(size).action)
assert(W.searching and S.glow:GetParent()==row(master).input)
tick(master)
assert(value(master) and not row(size).input.isDisabled and not row(size).action.destination)
preview("Unit")
click(A.resize) preview("Unit")
click(A.toggle) assert(not A.shown and W.searching)
click(A.toggle) preview("Unit")
click(W.resultBack)
assert(W.current.name=="玩家" and A.mode==2 and not A.large and base.currentScroll==scroll)
W:Search("Auras.playerShowSpiral")
assert(row("Auras.playerDebuffs").yTop<row("Auras.playerShowDebuffTimer").yTop)
assert(row("Auras.playerShowDebuffTimer").yTop<row("Auras.playerShowSpiral").yTop)
W:Search("Chat.timestampFormat")
local stamp="Chat.chatTimestamps"
assert(row("Chat.timestampFormat").input.dfChoiceDisabled)
tick(stamp)
local dropdown=row("Chat.timestampFormat").input
local old=value("Chat.timestampFormat")
dropdown:StepChoice(1) step()
assert(W.searching and value("Chat.timestampFormat")~=old)
dropdown:StepChoice(-1) step()
tick(stamp)
assert(value("Chat.timestampFormat")==old)
W:Search("Player.")
assert(table.getn(S.results)>24)
click(W.visible[table.getn(W.visible)].button)
for i,r in ipairs(S.results) do assert(W.resultRows[i].id==r.id,r.id) end
W:Search(size)
fire(S.edit,"OnTabPressed") fire(S.edit,"OnEnterPressed")
assert(not W.searching and W.current.name=="玩家" and S.selected==S.entries[size])
click(W.back) click(W.resultBack)
W:Search("Assist.autoRepair")
tick("Assist.autoRepair")
assert(W.modal:IsShown() and not value("Assist.autoRepair"))
W:Escape()
assert(W.searching and not value("Assist.autoRepair"))
W:Search("DFUI-no-such-option")
assert(table.getn(S.results)==0 and not next(W.resultRows))
assert(not A.shown and not A.toggle:IsShown() and W.viewportHeight==544)
W:Search(size)
preview("Unit")
W:Search("")
W.limit=table.getn(S.results)
W:Results(true)
local live,unavailable,seen=0,0,{}
for _,f in ipairs(W.visible) do
    if f.id then assert(not seen[f.id],f.id) seen[f.id]=true end
end
for i,r in ipairs(S.results) do
    local f=assert(W.resultRows[i],r.id)
    if f.id then
        assert(f.id==r.id and (f.input or r.extension and r.lock) and f:IsShown(),r.id)
        live=live+1
    else
        assert(r.m=="SuperWoW" and not r.widget and f.button:IsShown(),r.id)
        unavailable=unavailable+1
    end
end
assert(live+unavailable==703+61)
W:ExitSearch()
print("PASS search controls, unavailable links, dependencies, keyboard, preview",live,unavailable)

W:Open("姓名板")
W:Search("full.nameplates.heightcast")
preview("Plate")
local cast="full.nameplates.showcastbar"
local child="full.nameplates.heightcast"
assert(row(cast).yTop<row(child).yTop)
local active=DFUI.Tweaks.Clone(P.active.config)
tick(cast)
assert(W.draft and row(child).input.dfParentOff and W.searching)
tick(cast)
assert(not W.draft and not row(child).input.dfParentOff)
row(child).slide:SetValue(10)
assert(W.draft and W.draft.config.castHeight==10 and W.SameSnapshot(active,P.active.config))
preview("Plate")
W:Search("full.nameplates.enemyclassc")
assert(row("Nameplates.classColor").yTop<row("full.nameplates.enemyclassc").yTop)
W:ExitSearch()
assert(W.draft and W.current.name=="完整姓名板")
click(W.bar[2])
assert(not W.draft and W.SameSnapshot(active,P.active.config))
print("PASS plate draft, parent switch, discard")

-- Two unrelated changes can be undone out of order. A drag is one change.
S:RestoreHistory({})
W:Open("玩家")
W:Search(size)
local w=row(size).input
local start=value(size)
local calls=0
local cb=DFUI.callbacks.Player_healthSize_changed
DFUI.callbacks.Player_healthSize_changed={function(v) calls=calls+1 end}
fire(w,"OnMouseDown")
w:SetValue(start+1) w:SetValue(start+2)
fire(w,"OnMouseUp") step()
assert(calls==2 and value(size)==start+2)
tick(master)
W:Open("概览")
local line=recent(size)
assert(string.find(line.text:GetText(),start.."  →  "..(start+2),1,true))
assert(caption(line.other)==DFUI.Presets.L("撤销"))
assert(string.find(recent(master).text:GetText(),DFUI.L("开").."  →  "..DFUI.L("关"),1,true))
assert(W.undo.record.id==master)
local saved=S:HistoryCopy()
assert(saved[1]==master and saved[2]==size and not saved[3])
click(line.other)
assert(calls==3 and value(size)==start and not value(master) and W.undo.record.id==master)
assert(not recent(size).other:IsShown())
click(recent(master).other)
assert(value(master) and not W.undo and W.SameSnapshot(initial,DFUI.tempDB))
tick(master)
assert(not value(master) and recent(master).other:IsShown())
click(recent(master).other)
assert(value(master))
W:Search(size)
row(size).input:SetValue(start+3)
W:Open("概览")
local stale=recent(size).other:GetScript("OnClick")
DFUI.tempDB.Player.healthSize=start+4
stale()
assert(value(size)==start+4 and calls==4 and not recent(size).other:IsShown())
S:Shortcut("Player","healthSize",start)
DFUI.callbacks.Player_healthSize_changed=cb
-- Changes outside the row, a profile switch and external ownership all
-- invalidate captured click handlers. Batch and destructive edits stay links.
local function capture(id)
    W:Search(id)
    tick(id)
    W:Open("概览")
    local line=recent(id)
    assert(line.other:IsShown(),id)
    return line.other:GetScript("OnClick")
end
local plate="Nameplates.matchScale"
local cancel=capture(plate)
local owner=DFUI_Libs.libnameplate.Mode
DFUI_Libs.libnameplate.Mode=function() return "external" end
local edited=value(plate)
cancel()
assert(value(plate)==edited and not recent(plate).other:IsShown())
DFUI_Libs.libnameplate.Mode=owner
local switched=capture(master)
local who=UnitName("player")
local name=DFUI_CUR_PROFILE[who]
DFUI_CUR_PROFILE[who]="Temporary"
W:ProfileChanged()
switched()
assert(not value(master) and not W.undo)
DFUI_CUR_PROFILE[who]=name
W.batch=true S:Write("Player","textShow",true) W.batch=nil
S:Write("Chat","history",true)
W:Open("概览")
assert(not recent(master).other:IsShown() and not recent("Chat.history").other:IsShown())
assert(string.find(recent("Chat.history").text:GetText(),label("无法单独撤销"),1,true))
print("PASS recent undo, drag, callbacks, stale values, profile, external and unsafe guards")
