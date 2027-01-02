-- Use the real registrations and drafts with the disposable UI fixture.
DFUI_TEST_HUD_SETTINGS=true
local E,I,parts,find,fire,click,screen=dofile("tests/ui_hud_parts.lua")
DFUI_TEST_HUD_SETTINGS=nil
-- Generic Settings mock widgets only implement IsShown. Editor hit tests
-- also check ancestor visibility.
local function visible(f) return f:IsShown() and E.quick:IsShown() end
local function inspect(a)
    E:Select(a)
    local p=E.inspector
    assert(E.panelOwner==a and p:IsVisible() and E.quick:IsShown(),a.id)
    assert(not E.inspectButton and not E.propsToggle and not E.props and not p.location)
    local keys={}
    for _,row in ipairs(p.rows) do
        for _,id in ipairs(row.keys) do
            assert(not keys[id],a.id.." repeats "..id)
            keys[id]=true
            assert(not string.find(id,"^Shield%.") and not string.find(id,"^HealPredict%."),id)
        end
    end
    local n=table.getn(p.order)
    assert(n>0 and n<=5,a.id)
    local count=0
    for i,tab in ipairs(p.order) do
        local b=p.tabs[i]
        assert(b.section==tab and b:IsShown()==(n>1),a.id.." tab "..tab)
        if n>1 then
            click(b)
            assert(b.x>=16 and b.x+b.w<=321 and (i==1 or b.x>=p.tabs[i-1].x+p.tabs[i-1].w))
        end
        assert(p.tab==tab and p:IsVisible() and E.panelOwner==a,a.id)
        local bind=E.quickBind
        assert((not not bind:IsShown())==(tab=="基础" and a.prefix~=nil),a.id.." quick binding")
        if bind:IsShown() then
            assert(bind.x==16 and bind.x+bind.w<=320 and -bind.y+bind.h<=-p.back.y,a.id.." quick binding bounds")
            for _,control in ipairs(p.controls) do
                if control:IsShown() then assert(-bind.y+bind.h<=-control.y,a.id.." quick binding overlap") end
            end
        end
        assert((tab=="锚点")==p.anchors:IsShown(),a.id)
        if tab=="锚点" then
            assert(not a.chat and not a.meter and not a.panelOnly)
            assert(not p.host:IsShown() and not p.note:IsShown() and E.dot:IsShown())
            for j,pin in ipairs(p.anchors.pins) do assert(pin.x+pin.w<=304) end
        end
        if not a.panelOnly and tab=="基础" and a.localScale then
            assert(E.sliders[1]:IsShown() and E.sliders[1].def[1]=="zoom",a.id.." overall scale")
        end
        if a.panelOnly or tab~="基础" then assert(not E.position:IsShown(),a.id)
        else assert(E.position:IsShown() and p.lock:IsShown(),a.id) end
        assert(tab=="基础" or tab=="锚点" or p.team:IsShown() or p.lines[1],a.id.." empty "..tab)
        for _,line in ipairs(p.lines) do
            assert(E:EditTab(line.data)==tab)
            count=count+1
        end
        for _,c in ipairs(p.controls) do
            if c:IsShown() then
                assert(c.x==16 and c.x+c.w<=320 and -c.y+c.h<=-p.back.y,a.id.." row")
            end
        end
        local right=16
        for _,c in ipairs({p.lock,p.reset,p.settings,p.back}) do
            if c:IsShown() then
                assert(c.x>=right and c.y==p.back.y and -c.y+c.h<=E.quick.h,a.id.." footer")
                right=c.x+c.w
            end
        end
        assert(right<=321)
        local q=E.quick
        local z=q:GetScale()
        assert(q.x>=0 and -q.y>=0 and (q.x+q.w)*z<=E.sw+.01 and (-q.y+q.h)*z<=E.sh+.01,a.id.." bounds")
    end
    assert(count==table.getn(p.rows) and not E.history[1],a.id.." draft")
    click(p.back)
    assert(not E.panelOwner and not E.selected and not E.panelSample and not E.quick:IsShown())
    return n
end
local count,tabs=0,0
for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,z in ipairs({1,.8}) do
        screen(res[1],res[2],z)
        I:Open("editor")
        E.quick.IsVisible=E.quick.IsShown
        E.inspector.IsVisible=visible
        E.grip.IsVisible=E.grip.IsShown
        for _,list in ipairs({E.items,E.panelSamples}) do
            for _,a in ipairs(list) do
                if not (a.id=="DFUIPartyGrid" and not E.prefs.Raid.partyMode) then
                    tabs=tabs+inspect(a)
                    count=count+1
                end
            end
        end
        I:Close()
    end
end
print("PASS unified single selection, unique rows, tabs, footer, clean draft",GetLocale(),arg[2],count,tabs)
screen(1366,768,1)
I:Open("editor")
local a,p=E.byId.PlayerFrame,E.inspector
E.position.IsVisible=visible
E:Select(a)
local x=a.x
click(E.position.xMore)
assert(math.abs(a.x-x-E.pixel)<.001)
E:SetEditTab("文字")
assert(E.grip:IsVisible() and not E.position:IsVisible())
local scale=a.value
E:Wheel(a,1)
assert(a.value>scale)
E:Undo()
assert(a.value==scale and p.tab=="文字")
click(find(p,"Player.healthSize",false).label)
local group=p.open
click(p.links[1])
assert(E.panelOwner==parts.playerBuffs)
click(p.back)
assert(E.panelOwner==a and p.tab=="文字" and p.open==group and group)
E:SetEditTab("锚点")
local old=a.pin
click(p.anchors.pins[old=="BOTTOMRIGHT" and 1 or 9])
assert(a.pin~=old)
E:Undo()
assert(a.pin==old)
E:Undo()
assert(a.x==x and not E.history[1])
local focus=E.byId.DFUIFocusFrame
E:Select(focus)
E:SetEditTab("锚点")
click(p.anchors.rows[4].btn)
assert(E.meta.links[focus.id].parent==a.id)
click(p.anchors.rows[5].btn)
assert(not E.meta.links[focus.id])
I:Close()
I:Open("editor")
E:Select(E.byId.DFUI_MainBar)
assert(not E.decor:IsShown())
click(E.minor)
assert(E.panelOwner==E.gryphons and E.decor:IsShown())
E:Key("ESCAPE")
assert(E.panelOwner==E.byId.DFUI_MainBar)
E:SetEditTab("文字")
assert(p.down:IsShown() and p.offset==0)
arg1=-1 fire(p,"OnMouseWheel")
assert(p.offset==1)
click(p.up)
assert(p.offset==0 and not E.history[1])
local id="Bars.multiBarOneShow"
local bar=E:FocusSetting("MultiBarBottomLeft",id)
local row=find(p,"HUD.MultiBarBottomLeft.visibility",false)
assert(E:PanelEntry(row.keys[1]).switch==id)
local start=E:PanelValue(bar,id)
for i=1,4 do
    click(start and row.more or row.less)
    if E:PanelValue(bar,id)~=start then break end
end
assert(E:PanelValue(bar,id)~=start and DFUI.tempDB.Bars.multiBarOneShow==start)
click(p.reset)
assert(E:PanelValue(bar,id)==start)
I:Close()
print("PASS position, wheel, child return, pin, link, scroll, merged visibility reset")
