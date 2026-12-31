-- Exercise the real tooltip module, HUD gestures and settings routes in the disposable UI.
DFUI_TEST_PARTS=true
local E,I,open,find,run,fire,click,frame,frames,screen=dofile("tests/ui_edit_panels.lua")
DFUI_TEST_PARTS=nil
local W,S=DFUI.gui.Workspace,DFUI.gui.Settings
local id,anchor="DFUITooltipAnchor",DFUITooltipAnchor
local function near(x,y) assert(math.abs(x-y)<.001,tostring(x).." ~= "..tostring(y)) end
local function shown(row) return row and row:IsShown() end
local mx,my=0,0
function GetCursorPosition() return mx,my end
local function drag(a,x,y)
    mx,my=0,0
    arg1="LeftButton"
    fire(a.box,"OnMouseDown")
    assert(E.drag and E.selected==a)
    mx,my=x/E.cursor,-y/E.cursor
    fire(a.box,"OnMouseUp")
    arg1=nil
    assert(not E.drag and a.dirty)
end
local function wheel(a)
    local z=a.value
    arg1=1
    fire(a.box,"OnMouseWheel")
    arg1=nil
    near(a.value,z+.05)
    near(a.w,anchor.w*a.value)
    near(a.h,anchor.h*a.value)
end
local function fixed()
    local a=assert(E.byId[id])
    E.quick.IsVisible=E.quick.IsShown
    assert(a==E.selected and E.panelOwner==a and a.localScale and not a.panelOnly)
    assert(shown(a.box) and shown(a.box.example) and not shown(anchor))
    assert(a.box.example.labels.used==5 and not E.byId.GameTooltip)
    assert(not E.inspector.rows[1] and not shown(E.inspector.host))
    assert(shown(E.position) and shown(E.sliders[1]) and E.sliders[1].def[1]=="zoom")
    local q=E.quick
    assert(q.x>=0 and -q.y>=0 and (q.x+q.w)*q:GetScale()<=E.sw+.01 and (-q.y+q.h)*q:GetScale()<=E.sh+.01)
    return a
end
DFUI:SetTempDB("Tooltip","toolTipMouse",false)
DFUI:SetTempDB("Tooltip","toolTipX",-20)
DFUI:SetTempDB("Tooltip","toolTipY",10)
DFUI_CUR_PROFILE.__simple=false
W:Open("鼠标提示")
local function shortcut()
    assert(W.current.name=="鼠标提示" and shown(W.hudLinks))
    for _,key in ipairs({"Tooltip.toolTipMouse","Tooltip.showDistance","Tooltip.showTargetTarget","Tooltip.unitDetails"}) do
        assert(shown(W.rows[key]) and not W:HUDTarget(key),key)
    end
    for _,key in ipairs({"Tooltip.toolTipX","Tooltip.toolTipY"}) do
        assert(W:HUDTarget(key)==id and not shown(W.rows[key]),key)
    end
    local button
    for _,b in ipairs(W.hudLinks.buttons) do
        if shown(b) and b.target==id then
            assert(not button and b.title==DFUI.Presets.L("大小与位置"))
            button=b
        end
    end
    click(assert(button))
end
for _,size in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for _,ui in ipairs({1,.8}) do
        screen(size[1],size[2],ui)
        W:Clamp(4,4)
        shortcut()
        local a=fixed()
        near(E.sw-a.x-a.w,77)
        near(E.sh-a.y-a.h,78)
        local x,y=a.x,a.y
        E.snap=false
        drag(a,-205,-112)
        near(a.x,x-205) near(a.y,y-112)
        wheel(a)
        E:Undo()
        near(a.value,1) near(a.x,x-205)
        E:Undo()
        near(a.x,x) near(a.y,y)
        E:Undo(true)
        near(a.x,x-205)
        I:Close()
        assert(not I.mode and not DFUI_FRAMEPOS[id] and anchor:GetScale()==1 and not shown(a.box))
    end
end
print("PASS tooltip HUD shortcut, fixed controls, drag, wheel, undo, redo and cancel, 4 sizes x 2 UI scales",GetLocale(),arg[2])
screen(1366,768,1)
DFUI:SetTempDB("Tooltip","toolTipX",200)
DFUI:SetTempDB("Tooltip","toolTipY",-200)
DFUI:SetTempDB("Tooltip","showDistance",false)
DFUI:SetTempDB("Tooltip","showTargetTarget",false)
DFUI:SetTempDB("Tooltip","unitDetails",false)
shortcut()
local clipped=E.selected
assert(clipped.box.example.labels.used==2 and clipped.h==62)
near(clipped.x+clipped.w,E.sw) near(clipped.y+clipped.h,E.sh)
assert(DFUI.tempDB.Tooltip.toolTipX==200 and DFUI.tempDB.Tooltip.toolTipY==-200)
I:Close()
DFUI:SetTempDB("Tooltip","toolTipX",-20)
DFUI:SetTempDB("Tooltip","toolTipY",10)
DFUI:SetTempDB("Tooltip","showDistance",true)
DFUI:SetTempDB("Tooltip","showTargetTarget",true)
DFUI:SetTempDB("Tooltip","unitDetails",true)
W:Locate(S.entries["Tooltip.toolTipX"])
local a=fixed()
E.snap=false
drag(a,-193,-154)
wheel(a)
local x,y=a.x,a.y
click(E.saveButton)
assert(not I.mode and DFUI_FRAMEPOS[id] and not DFUI_FRAMEPOS.GameTooltip)
local saved=DFUI_FRAMEPOS[id]
assert(saved.point=="BOTTOMRIGHT")
near(saved.ox,-270) near(saved.oy,232)
anchor:SetScale(1)
anchor:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
DFUI:RestoreFramePositions()
near(anchor:GetScale(),1.05)
near(anchor:GetLeft()*1.05,x) near(768-anchor:GetTop()*1.05,y)
GameTooltip_SetDefaultAnchor(GameTooltip,UIParent)
assert(GameTooltip.relative==anchor and GameTooltip.anchor==saved.point)
near(GameTooltip:GetScale(),1.05)
GameTooltip:SetOwner(UIParent,"ANCHOR_RIGHT")
near(GameTooltip:GetScale(),1)
DFUI:SetTempDB("Tooltip","toolTipMouse",true)
W:Locate(S.entries["Tooltip.toolTipY"])
assert(E.selected==E.byId[id] and shown(E.inspector.host))
local c=find(E.inspector,"Tooltip.toolTipY",true)
click(c.more)
click(E.saveButton)
assert(not I.mode and DFUI.tempDB.Tooltip.toolTipY==11 and DFUI_FRAMEPOS[id]==saved)
DFUI:SetTempDB("Tooltip","toolTipMouse",false)
W:Locate(S.entries["Tooltip.toolTipY"])
a=fixed()
near(a.x,x) near(a.y,y) near(a.value,1.05)
I:Close()
print("PASS tooltip HUD save, layout replay, native owner handoff and independent cursor offsets")
-- A profile without a saved HUD tooltip must fall back to its own old settings.
DFUI_FRAMEPOS={}
DFUI:RestoreFramePositions()
near(anchor:GetScale(),1)
GameTooltip_SetDefaultAnchor(GameTooltip,UIParent)
assert(GameTooltip.relative==UIParent and GameTooltip.anchor=="BOTTOMRIGHT")
near(GameTooltip.x,-77) near(GameTooltip.y,79)
assert(not next(DFUI_FRAMEPOS))
print("PASS tooltip HUD compact preview, extreme offsets, profile reset and fallback")
