-- Same tracker and Lua 5.0 callbacks as the panel suite, isolated from later scenarios.
local log=print
local function read(file)
    local f=assert(io.open(file,"r"))
    local s=f:read("*a")
    f:close()
    return s
end
local source=read("tests/ui_panels.lua")
local cut=assert(string.find(source,'local prof = assert(DFUI_ProfessionFrame)',1,true))
local call,tick,send,find,labeled=assert(loadstring(string.sub(source,1,cut-1)..
    'return call,tick,send,find,labeled'))()
local prof=assert(DFUI_ProfessionFrame)
DFUI_SpellBookFrame:Hide()
function GetNumTradeSkills() return 10 end
function GetTradeSkillNumReagents(i) return i==6 and 8 or i==5 and 2 or 1 end
function GetTradeSkillReagentInfo(i,j) return "Item"..j,"Icon",2,20 end
function GetTradeSkillReagentItemLink(i,j) return "|Hitem:"..j..":0|h[Item"..j.."]|h" end
function GetContainerNumSlots(i) return i==0 and 2 or 0 end
function GetContainerItemLink(i,j) return GetTradeSkillReagentItemLink(i,j) end
function GetContainerItemInfo() return "Icon",2 end
function GetTradeSkillTools() end
function DoTradeSkill() error("unexpected craft") end
send(prof,"TRADE_SKILL_SHOW")
local function pin(i)
    call(find(function(b) return b.recipeIndex==i end),"OnClick","LeftButton")
    call(labeled("追踪配方"),"OnClick","LeftButton")
end
pin(1)
pin(5)
local close=labeled("取消追踪")
local box=close.parent
local W,H=1366,768
UIParent:SetScale(1)
local function bounds(f,x,y,w,h,scale)
    f.rect={x=x,y=y,w=w,h=h}
    f:SetScale(scale or UIParent:GetEffectiveScale())
    function f:GetLeft() return self.rect.x*DFUI:UIParentToFrameScale(self) end
    function f:GetRight() return (self.rect.x+self.rect.w)*DFUI:UIParentToFrameScale(self) end
    function f:GetTop() return (H-self.rect.y)*DFUI:UIParentToFrameScale(self) end
    function f:GetBottom() return (H-self.rect.y-self.rect.h)*DFUI:UIParentToFrameScale(self) end
    return f
end
local function block(x,y,w,h,s)
    return bounds(CreateFrame("Frame",nil,UIParent),x,y,w,h,s)
end
local function interferes(x,y,w,h,b,g)
    g=g or 0
    return x<b.x+b.w+g and b.x<x+w+g and y<b.y+b.h+g and b.y<y+h+g
end
assert(box:GetWidth()==350 and box:GetHeight()==214)
local originX,originY=W+box.x-box:GetWidth(),-box.y
assert(originX==958 and originY==180)
local anchor=DFUI.defaultFramePos.DFUI_questframe
local left,top=W+anchor.ox-170,-anchor.oy
QuestWatchFrame=block(left,top,170,5)
MAX_QUESTWATCH_LINES=30
for i=1,30 do
    local line=block(left,top+13+(i-1)*18,205,18)
    line:Hide()
    _G["QuestWatchLine"..i]=line
end
function GetNumQuestWatches() return 3 end
function GetQuestIndexForWatch(i) return i end
function GetNumQuestLeaderBoards() return 2 end
function GetQuestLogTitle(i) return "Mission "..i end
function GetQuestLogLeaderBoard(i,j) return "Item "..i.."-"..j,nil,false end
QuestLogTrackTracking=CreateFrame("Frame")
HIGHLIGHT_FONT_COLOR,NORMAL_FONT_COLOR={r=1,g=1,b=1},{r=1,g=.8,b=0}
UIParent_ManageFramePositions=noop
if arg[3] then
    local stock=read(arg[3])
    local first=assert(string.find(stock,"function QuestWatch_Update()",1,true))
    local last=assert(string.find(stock,"\nend",first,true))
    assert(loadstring(string.sub(stock,first,last+3)))()
    QuestWatch_Update()
else
    for i=1,9 do _G["QuestWatchLine"..i]:Show() end
end
MultiBarRight=block(1282,210,74,476)
QuestTimerFrame=block(873,92,254,34)
assert(QuestWatchLine9:IsVisible() and not QuestWatchLine10:IsVisible())
assert(interferes(originX,originY,350,214,QuestWatchLine1.rect))
assert(interferes(originX,originY,350,214,MultiBarRight.rect))
log("PASS: baseline overlap at 1366x768, 9 quest lines, timer, right bar",originX,originY,left,top,box:GetHeight())
assert(box.placement,"tracker has no avoidance controller")
local state=box.placement
local driver=state.driver
local resolution,zoom="1366x768",1
function GetCVar(key)
    if key=="gxResolution" then return resolution end
    if key=="uiScale" then return tostring(zoom) end
    return "1"
end
local points=0
local originalPoint=box.SetPoint
function box:SetPoint(a,b,c,x,y)
    points=points+1
    originalPoint(self,a,b,c,x,y)
end
local function position()
    local k=box:GetEffectiveScale()/UIParent:GetEffectiveScale()
    return (box.anchorPoint=="TOPRIGHT" and W-350*k or 0)+box.x*k,-box.y*k
end
function box:GetLeft() return position() end
function box:GetTop() local x,y=position(); return H-y end
function box:GetRight() return self:GetLeft()+350 end
function box:GetBottom() return self:GetTop()-self:GetHeight() end
local function expect(x,y,height)
    local a,b=position()
    assert(box:IsShown() and math.abs(a-x)<.01 and math.abs(b-y)<.01 and box:GetHeight()==height,
        "got "..a..","..b.." height "..box:GetHeight().." expected "..x..","..y.." height "..height)
end
local function step(dt) tick(driver,dt or .4) end
local function unchanged() error("layout must not touch an obstacle or its config") end
local function protect(f)
    f.SetPoint,f.ClearAllPoints,f.SetFrameStrata,f.SetFrameLevel,f.SetScale=unchanged,unchanged,unchanged,unchanged,unchanged
    return f
end
local positions=DFUI_FRAMEPOS
DFUI_FRAMEPOS=setmetatable({},{__newindex=unchanged})
bounds(prof,30,88,819,559,.85)
step()
assert(state.last,"no geometry")
local bottom=QuestWatchLine9.rect.y+18
expect(922,bottom+10,214)
assert(not box.dfMoved and not state.folded and not state.conflict)
local before=points
for i=1,10 do
    send(box,"BAG_UPDATE"); tick(box,.016); step(.05)
end
assert(points==before and not state.dirty)
-- The clickable target's hit rectangle can reach farther than the visible text.
QuestWatchLine9:Hide()
local hit=block(970,204,277,210,.75)
function hit:GetHitRectInsets() return -3,-4,-3,-11/.75 end
function QuestWatchFrame:GetChildren() return hit end
step()
expect(922,435,214)
local old=hit.GetTop
hit.GetTop=function() return nil end
MultiBarRight:Hide()
step()
expect(922,435,214)
hit.GetTop=old
MultiBarRight:Show()
local pf=protect(block(970,204,288,254,1.25))
pfQuestMapTracker=pf
pfQuest={tracker=pf,questlog={}}
pfQuest_config=setmetatable({},{__newindex=unchanged})
pf.Hide,pf.Show,pf.SetScript=unchanged,unchanged,unchanged
local click=function() return 17 end
pf._scripts.OnClick=click
step()
expect(922,468,214)
pfQuest.questlog[42]={qlogid=1}
step()
expect(922,468,214)
assert(pf:GetScript("OnClick")==click and not next(pfQuest_config))
pfQuest.tracker={}
step()
expect(922,435,214)
pfQuest.tracker=pf
QuestWatchFrame:Hide()
step()
expect(922,468,214)
pfQuest,pfQuestMapTracker=nil,nil
step()
expect(922,186,214)
MultiBarRight:Hide()
step()
expect(958,180,214)
assert(box.anchorPoint=="TOPRIGHT")
log("PASS: native lines, scaled hit areas, unresolved bounds, 435/468, concurrent providers, no mutation, stable BAG updates")
-- Press, scroll, edit and drag all freeze pure movement.
local up=box.buttons[1].up
call(up,"OnMouseDown","LeftButton")
MultiBarRight:Show()
step()
expect(958,180,214)
call(up,"OnMouseUp","LeftButton")
call(up,"OnClick","LeftButton")
step()
expect(922,186,214)
call(box,"OnMouseWheel",-1)
MultiBarRight:Hide()
step(.06)
expect(922,186,214)
step(.4)
expect(958,180,214)
DFUI.Interaction.mode=DFUI.Interaction.editor
MultiBarRight:Show()
step()
expect(958,180,214)
DFUI.Interaction.mode=nil
step(.02)
expect(922,186,214)
call(box,"OnDragStart")
box:SetPoint("TOPLEFT",UIParent,"TOPLEFT",970,-205)
step()
expect(970,205,214)
call(box,"OnDragStop")
step()
assert(box.dfMoved and state.conflict and state.move:IsVisible())
expect(970,205,214)
call(state.move,"OnClick")
step()
expect(922,186,214)
MultiBarRight:Hide()
step()
expect(970,205,214)
assert(box.dfMoved and not state.once and not state.conflict)
log("PASS: held stepper, wheel debounce, edit exit, manual conflict, one-shot move and return")
-- Reset only this fixture's drag ownership for the automatic scenarios.
box.dfMoved,state.home=nil,nil
box:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-58,-180)
WorldMapFrame=block(0,0,W,690)
send(driver,"ZONE_CHANGED_NEW_AREA")
step()
assert(state.folded and not state.userFold and box:GetHeight()==40 and state.summary:IsVisible())
assert(not box.body:IsVisible() and not close:IsVisible() and string.find(state.summary:GetText(),DFUI.L("追踪").." 2",1,true))
WorldMapFrame:Hide()
step()
expect(958,180,214)
call(state.toggle,"OnClick")
step()
expect(958,180,40)
WorldMapFrame:Show()
step()
WorldMapFrame:Hide()
step()
assert(state.userFold and not box.body:IsVisible())
call(state.toggle,"OnClick")
step()
expect(958,180,214)
WorldMapFrame.rect.h=H
WorldMapFrame:Show()
step()
local oldEntry=box.entries[1]
assert(state.parked and not box:IsShown() and oldEntry and driver:IsShown())
local bag=GetContainerItemInfo
function GetContainerItemInfo() return "Item",nil end
send(box,"BAG_UPDATE")
step()
assert(box.items[1].unknown and state.parked)
GetContainerItemInfo=bag
WorldMapFrame:Hide()
SlashCmdList.DFUIRECIPEPOSITION()
expect(958,180,214)
assert(box.entries[1]==oldEntry and not state.parked and box.body:IsVisible())
assert(string.find(box.status:GetText(),DFUI.L("待确认"),1,true))
log("PASS: temporary summary, user fold, full obstruction, stock updates while parked and explicit recovery")
-- Moving a single timer / combat frame is sufficient even without quest data.
local function atOrigin(f)
    f.rect={x=1000,y=240,w=120,h=24}
    step()
    local x,y=position()
    assert(not interferes(x,y,350,box:GetHeight(),f.rect,8))
    f:Hide()
    step()
    expect(958,180,214)
end
atOrigin(QuestTimerFrame)
-- Spellbook buttons extend below and to the right of the paper frame.
-- On return the tracker must not cover them or the docked chat window.
do
    local oldBook,oldChat,oldTab=DFUI_SpellBookFrame,ChatFrame1,ChatFrame1Tab
    local book=block(945,46,400,120,.85)
    DFUI_SpellBookFrame=book
    local tab=block(960,153,85,41,.85)
    book.Tabs={tab}
    local function outside(f)
        step()
        local x,y=position()
        assert(box:IsShown() and not interferes(x,y,350,box:GetHeight(),f.rect,7.99),"tracker covered "..f.kind)
    end
    tab.kind="spellbook tab"
    outside(tab)
    tab:Hide()
    book.rect={x=478,y=80,w=468,h=320}
    local right=block(946,197,32,32,.85)
    right.kind="skill tab"
    book.rightTabs={right}
    outside(right)
    book:Hide()
    ChatFrame1=block(1020,355,290,140)
    ChatFrame1.kind="chat"
    outside(ChatFrame1)
    ChatFrame1.rect.y=406
    ChatFrame1Tab=block(1020,379,92,27)
    ChatFrame1Tab.kind="chat tab"
    outside(ChatFrame1Tab)
    DFUI_SpellBookFrame,ChatFrame1,ChatFrame1Tab=oldBook,oldChat,oldTab
    step()
    expect(958,180,214)
    log("PASS: spellbook lower and side tabs, chat and chat tab, release on hide")
end
PlayerFrame=block(0,0,120,24,.72)
TargetFrame=block(0,0,120,24,.82)
DFUI.castbar=block(0,0,120,24,1.2)
PlayerFrame:Hide()
TargetFrame:Hide()
DFUI.castbar:Hide()
for _,f in ipairs({PlayerFrame,TargetFrame,DFUI.castbar}) do
    f:Show()
    atOrigin(f)
end
-- Both wheel offsets and the same recipe objects survive forced folding.
pin(2); pin(3); pin(6)
step()
assert(box:GetHeight()==414 and table.getn(box.entries)==5 and table.getn(box.items)==8)
local first=box.first
local entry=box.buttons[1].entry
WorldMapFrame.rect.h=690
WorldMapFrame:Show()
step()
assert(state.folded and not box.edges[1]:IsShown())
WorldMapFrame:Hide()
step()
assert(not state.folded and box.edges[1]:IsShown() and box:GetHeight()==414)
assert(box.first==first and box.buttons[1].entry==entry)
call(box.buttons[1].remove,"OnMouseDown","LeftButton")
call(box,"OnMouseWheel",1)
call(box.buttons[1].remove,"OnMouseUp","LeftButton")
call(box.buttons[1].remove,"OnClick","LeftButton")
assert(table.getn(box.entries)==5)
step()
log("PASS: timer-only, moved combat frames, maximum height and stale input after wheel")
-- Matrix operates on the production tracker. Boundaries are projected UI units,
-- not a claim that a given locale's glyphs were rendered by a 1.12 client.
local cases,folds=0,0
local cfg=DFUI.tempDB["GUI-Dragonflight"]
local saved=cfg.guiFontScale
local minimap=block(0,0,149,149)
Minimap=minimap
local bottomBar=block(0,0,520,67)
MultiBarBottomLeft=bottomBar
function QuestWatchFrame:GetChildren() end
for i=1,30 do _G["QuestWatchLine"..i]:Hide() end
local function shown(f,active)
    if active then f:Show() else f:Hide() end
end
for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    resolution=res[1].."x"..res[2]
    for _,z in ipairs({.8,1}) do
        zoom=z
        H=768/z
        W=H*res[1]/res[2]
        local scale=res[2]/768*z
        UIParent:SetScale(scale)
        box:SetScale(scale)
        minimap.rect.x,minimap.rect.y=W-186,22
        bottomBar.rect.x,bottomBar.rect.y=W/2-260,H-77
        MultiBarRight.rect.x=W-84
        QuestTimerFrame.rect={x=W-493,y=92,w=254,h=34}
        QuestTimerFrame:Show()
        WorldMapFrame.rect={x=90,y=139,w=850,h=540}
        QuestWatchFrame.rect={x=W-396,y=204,w=170,h=5}
        local line=QuestWatchLine1
        for stepSize=7,15 do
            cfg.guiFontScale=stepSize/10
            assert(DFUI.tools.ScaledSize(20)==stepSize*2)
            local height=181+5*(stepSize-7)
            line.rect={x=W-396,y=204,w=277,h=height}
            pf.rect={x=W-396,y=204,w=288,h=height+33}
            for mode=1,4 do
                if mode==1 then pfQuest,pfQuestMapTracker=nil,nil
                else pfQuest,pfQuestMapTracker={tracker=pf,questlog=mode==2 and {[42]={qlogid=1}} or {}},pf end
                shown(QuestWatchFrame,mode==1 or mode==4)
                shown(line,QuestWatchFrame:IsVisible())
                for flags=0,7 do
                    shown(MultiBarRight,math.mod(flags,2)==1)
                    shown(WorldMapFrame,math.mod(math.floor(flags/2),2)==1)
                    shown(prof,flags>=4)
                    send(driver,"CVAR_UPDATE")
                    step()
                    assert(not state.parked and state.last and math.abs(state.last.w-W)<.001 and math.abs(state.last.h-H)<.001,
                        resolution.." "..zoom.." mode "..mode.." flags "..flags.." cases "..cases)
                    local x,y=position()
                    local h=box:GetHeight()
                    assert(h==40 or h==414)
                    if h==40 then folds=folds+1 end
                    assert(x>=7.999 and y>=7.999 and x+350<=W-7.999 and y+h<=H-7.999)
                    local function clear(r)
                        assert(not interferes(x,y,350,h,r,7.999),"unsafe "..x.."/"..y.." vs "..r.x.."/"..r.y)
                    end
                    clear({x=W/2-229,y=176,w=458,h=390})
                    for _,f in ipairs({minimap,bottomBar,QuestTimerFrame,line,MultiBarRight,WorldMapFrame,prof}) do
                        if f:IsVisible() then clear(f.rect) end
                    end
                    if mode>1 then clear(pf.rect) end
                    cases=cases+1
                end
            end
        end
    end
end
cfg.guiFontScale=saved
assert(cases==2304 and folds>0)
-- Independent packing check: enumerate x/y edge combinations in seeded scenes.
-- The implementation instead sweeps occupied intervals. No fallback is allowed
-- while a full rectangle still fits, even away from the five preferred positions.
do
    pfQuest,pfQuestMapTracker=nil,nil
    QuestWatchLine1:Hide()
    QuestWatchFrame:Hide()
    prof:Hide()
    resolution,zoom,W,H="1366x768",1,1366,768
    UIParent:SetScale(1)
    box:SetScale(1)
    local seed=4103
    local function rand(n)
        seed=math.mod(48271*seed,2147483647)
        return math.mod(seed,n)
    end
    local function fits(blocks,x,y,h)
        if x<8 or y<8 or x+350>W-8 or y+h>H-8 then return false end
        for _,a in ipairs(blocks) do
            if interferes(x,y,350,h,a,8) then return false end
        end
        return true
    end
    local function possible(blocks,h)
        local xs,ys={8},{8}
        for _,a in ipairs(blocks) do
            table.insert(xs,a.x+a.w+8)
            table.insert(ys,a.y+a.h+8)
        end
        for _,x in ipairs(xs) do
            for _,y in ipairs(ys) do
                if fits(blocks,x,y,h) then return true end
            end
        end
    end
    local full,compact,parked=0,0,0
    for round=1,400 do
        local blocks={{x=W/2-229,y=176,w=458,h=390}}
        for _,f in ipairs({PlayerFrame,TargetFrame,DFUI.castbar,WorldMapFrame,MultiBarRight,minimap,bottomBar,QuestTimerFrame}) do
            f:SetScale(1)
            f.rect={x=rand(W-60),y=rand(H-60),w=50+rand(470),h=25+rand(385)}
            if f==WorldMapFrame and math.mod(round,17)==0 then f.rect={x=0,y=0,w=W,h=H} end
            shown(f,f==WorldMapFrame or rand(3)~=0)
            if f:IsVisible() then table.insert(blocks,f.rect) end
        end
        send(driver,"ZONE_CHANGED_NEW_AREA")
        step()
        if state.parked then
            parked=parked+1
            assert(not possible(blocks,40) and not box:IsShown())
        else
            local x,y=position()
            assert(fits(blocks,x,y,box:GetHeight()),"collision in scene "..round)
            if state.folded then
                compact=compact+1
                assert(not possible(blocks,414) and box:GetHeight()==40,"premature fold in scene "..round)
            else
                full=full+1
                assert(box:GetHeight()==414)
                if fits(blocks,958,180,414) then expect(958,180,414) end
            end
        end
    end
    assert(parked>0 and compact>0 and full>0)
    log("PASS: independent space check, 400 scenes, full / summary / parked",full,compact,parked)
end
assert(next(DFUI_FRAMEPOS)==nil)
DFUI_FRAMEPOS=positions
local savedEntry=box.entries[1]
call(close,"OnClick")
assert(not driver:IsShown() and not box:IsShown() and not box.entries[1])
-- The client may return a fractional height for a 40-unit strip at non-unit scale.
for _,f in ipairs({PlayerFrame,TargetFrame,DFUI.castbar,WorldMapFrame,MultiBarRight,minimap,bottomBar,QuestTimerFrame}) do
    f:Hide()
end
box:Pin(savedEntry)
step()
local expanded=box:GetHeight()
assert(expanded>40 and not state.folded)
call(state.toggle,"OnClick")
step()
assert(state.folded and state.summary:IsVisible() and not box.body:IsVisible())
local height=box.GetHeight
function box:GetHeight() return height(self)+.000004 end
box:Clear()
box.GetHeight=height
assert(box:GetHeight()==expanded and not driver:IsShown() and not state.active,
    "clearing the folded tracker left its height at "..box:GetHeight())
log("PASS: clearing a folded tracker restores full height despite fractional readback")
log("PASS: recipe placement matrix",cases,folds,GetLocale())
