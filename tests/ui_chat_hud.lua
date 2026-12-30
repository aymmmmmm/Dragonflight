-- Exercise the production HUD and chat dock using the editor's isolated fixture.
local log=print
local file=assert(io.open("tests/ui_edit_modes.lua"))
local src=file:read("*a") file:close()
local stop=assert(string.find(src,"local function checkCloseButtons()",1,true))
local I,E,call,fireEvent,move=assert(loadstring(string.sub(src,1,stop-1)..[[
return I,E,call,fireEvent,function(x,y) cursorX,cursorY=x,y end
]]))()
local d=DFUI.ChatDock
local f=CreateFrame("ScrollingMessageFrame","ChatFrame1",UIParent)
DEFAULT_CHAT_FRAME,SELECTED_DOCK_FRAME=f,f
ChatFrame1Tab=CreateFrame("Frame","ChatFrame1Tab",UIParent)
ChatFrame1Tab:SetHeight(32)
d.rail=CreateFrame("Frame") d.rail:SetWidth(26)
d.holder=CreateFrame("Frame") d.holder:SetWidth(17)
local opt=DFUI.tempDB.Chat
opt.dockStyle,opt.showButtons,opt.blizzardButtons=true,true,false
local unsafe,writes,placed,updates=0,0,0,0
function f:GetPoint() unsafe=unsafe+1 error("unsafe native anchor") end
f.GetNumPoints=f.GetPoint
function f:GetLeft() return self.left end
function f:GetBottom() return self.bottom end
function f:GetRight() if self.left then return self.left+self.width end end
function f:GetTop() return self.bottom+self.height end
function f:SetPoint(p,ref,rel,x,y)
    assert(ref==UIParent and p=="BOTTOMLEFT" and rel==p)
    writes=writes+1
    self.left,self.bottom=x,y
end
function f:SetUserPlaced(v) assert(v) placed=placed+1 end
function FCF_DockUpdate() updates=updates+1 end
function f:AddMessage(text) self.msg=text end
local function near(a,b) assert(math.abs(a-b)<.001,tostring(a).." ~= "..tostring(b)) end
local function open()
    I:Open("editor")
    local a=assert(E.byId.ChatFrame1)
    assert(a.box:IsShown() and a.chat and a.common and not a.scale)
    E:Select(a)
    assert(E.quick:IsShown() and E.grip:IsShown() and E.sliders[2].def[1]=="chatHeight")
    return a
end
local function grip(x,y)
    move(100,100) call(E.grip,"OnMouseDown","LeftButton")
    move(100+x,100-y) call(E.grip,"OnMouseUp","LeftButton")
    assert(not E.slide)
end
local function original()
    near(f.left,60) near(f.bottom,110) near(f.width,400) near(f.height,150)
    assert(not d.hud and not DFUI_FRAMEPOS.ChatFrame1 and placed==0 and unsafe==0)
end
f.left,f.bottom,f.width,f.height=nil,110,400,150
I:Open("editor") assert(not E.byId.ChatFrame1) I:Close()
f.left=60
for _,mode in ipairs({"move","resize","simple","scale"}) do
    MOVING_CHATFRAME=mode=="move" and f or nil
    f.resizing=mode=="resize"
    SIMPLE_CHAT=mode=="simple" and "1" or "0"
    f:SetScale(mode=="scale" and 0 or 1)
    I:Open("editor") assert(not E.byId.ChatFrame1) I:Close()
end
f:SetScale(1)
local legacy={point="TOPLEFT",ox=777,oy=-555}
DFUI_FRAMEPOS.ChatFrame1=legacy
DFUI:RestoreFramePositions()
assert(writes==0 and DFUI_FRAMEPOS.ChatFrame1==legacy)
DFUI_FRAMEPOS.ChatFrame1=nil
local a=open()
near(a.x,32) near(a.y,473) near(a.w,447) near(a.h,191)
I:Close() original() assert(writes==0)
local other=CreateFrame("Frame","ChatFrame2",UIParent)
other.isDocked=true
SELECTED_DOCK_FRAME=other f:Hide()
a=open()
move(100,100) call(a.box,"OnMouseDown","LeftButton")
move(69,100) call(a.box,"OnMouseUp","LeftButton")
near(a.x,0) near(f.left,28)
E:Undo() original()
E:Undo(true) near(f.left,28)
E:RevertMoves() original()
E:Select(a)
E:SetGrid(true)
local gridX=E.sw/2-E.cell*E.pixel*5-a.w/2
move(100,100) E:BeginDrag(a)
move(100+gridX-a.x+2,100) E:Drag()
near(a.x,gridX) assert(E.gx:IsShown())
E:Key("ESCAPE") original()
E:SetGrid(false)
call(E.inspector.lock,"OnClick") E:Key("RIGHT") original()
assert(not E.grip:IsShown()) call(E.freeze,"OnClick")
grip(0,15) near(f.height,165) near(f.width,400) near(f.bottom,95)
assert(E:Check()==1)
E:Undo() original()
grip(50,10) near(f.width,450) near(f.height,160)
E:Step(E.sliders[2],1) near(f.height,161) near(f.width,450)
local copy=E:CopyLayout(false,true)
call(E.minor,"OnClick")
near(f.width,430) near(f.height,120) near(f.left,32) near(f.bottom,95)
call(E.inspector.reset,"OnClick") original()
assert(E:Load(copy)) near(f.width,450) near(f.height,161)
fireEvent(I.root,"PLAYER_REGEN_DISABLED") original() assert(E.paused)
fireEvent(I.root,"PLAYER_REGEN_ENABLED")
I:Open("editor") E:ResumeMoves() near(f.width,450) near(f.height,161)
I:Close() original()
assert(SELECTED_DOCK_FRAME==other and not f:IsShown())
SELECTED_DOCK_FRAME=f f:Show()
a=open() E:Change(75,325)
move(0,0) E:BeginDrag(a) move(50,50) E:Drag()
fireEvent(I.root,"PLAYER_LEAVING_WORLD") original()
a=open() E:Change(75,325) f.left=f.left+50 E:Commit()
assert(not I.mode) original()
a=open()
assert(E:Load({items={}})) original()
assert(not E:Load({items={ChatFrame1={pin="BOTTOMLEFT",x=0,y=0,chatWidth=0,chatHeight=100}}}))
original()
E:Change(120,300)
local refresh=FCF_DockUpdate
FCF_DockUpdate=function() error("simulated native dock failure") end
E:Commit() assert(not I.mode) original()
FCF_DockUpdate=refresh
f.width=160 opt.showButtons=false
a=open() near(a.w,165)
E:Key("UP") near(f.width,160)
I:Close() near(f.width,160)
f.width=400 opt.showButtons=true
local mode,scale,count="1366x768",1,0
function GetCVar(key)
    if key=="gxResolution" then return mode end
    if key=="uiScale" then return tostring(scale) end
    return "1"
end
local ui=DFUI.tempDB["GUI-Dragonflight"]
for _,res in ipairs({"1366x768","1920x1080","2560x1440","3440x1440"}) do
    for _,k in ipairs({.8,1}) do
        mode,scale=res,k
        UIParent:SetScale(k)
        f:SetScale(k*.9)
        for step=7,15 do
            ui.guiFontScale=step/10
            a=open()
            near(a.x,26) near(a.w,407)
            E:Key("RIGHT") near(f.left,60+E.pixel/.9)
            E:Undo() original()
            grip(20*k*.9,10*k*.9) near(f.width,420) near(f.height,160)
            near(f.bottom,100) near(f:GetScale(),k*.9)
            assert(ui.guiFontScale==step/10 and E.quick:IsShown())
            I:Close() original()
            count=count+1
        end
    end
end
f:SetScale(1)
a=open()
grip(-500,-500) near(f.width,296) near(f.height,75)
E:Undo() original()
E:Change(100,100)
grip(800,800) near(f.width,608) near(f.height,400)
-- Optional extracted FrameXML. Run the client's actual tab positioning code
-- with the combat log selected, without installing or launching a client.
if arg[2] then
    local xml=assert(io.open(arg[2].."/patch-9-FloatingChatFrame.lua"))
    local body=xml:read("*a") xml:close()
    local function loadPart(first,last)
        local i=assert(string.find(body,"function "..first.."(",1,true))
        local j=assert(string.find(body,"function "..last.."(",i+1,true))
        assert(loadstring(string.sub(body,i,j-1)))()
    end
    loadPart("FCF_DockUpdate","FCF_DockFrame")
    loadPart("FCF_SetTabPosition","FCF_GetActiveDockRegion")
    DOCKED_CHAT_FRAMES={f,other}
    SELECTED_DOCK_FRAME=other f:Hide() other:Show()
    getn=table.getn
    ChatFrame2Tab=CreateFrame("Frame","ChatFrame2Tab",UIParent)
    for i=1,2 do
        local name="ChatFrame"..i.."Tab"
        _G[name]:SetID(i)
        CreateFrame("Frame",name.."DockRegion",UIParent)
    end
    function PanelTemplates_TabResize(_,tab) tab:SetWidth(82) end
    local native=FCF_DockUpdate
    function FCF_DockUpdate() updates=updates+1 native() end
end
E:Commit()
assert(not I.mode and placed==1 and updates==1 and not DFUI_FRAMEPOS.ChatFrame1)
if arg[2] then
    assert(other:IsShown() and not f:IsShown() and other.anchorTarget==f)
    assert(ChatFrame2Tab.anchorTarget=="ChatFrame2Background" and ChatFrame2Tab.x==84)
end
assert(not d.hud and not E.lib.positions.ChatFrame1)
a=open() near(a.x,100) near(a.y,100)
assert(E:Load(E.lib.previous)) near(f.width,400) near(f.height,150)
I:Close() near(f.width,608) near(f.height,400)
assert(unsafe==0 and placed==1)
a=open()
E:Step(E.sliders[1],-1)
near(f.width,607) near(a.x,100) near(a.y,100)
E:Commit()
assert(not I.mode and placed==2 and updates==2 and unsafe==0)
near(f.width,607) near(f.height,400)
log("PASS: chat HUD",GetLocale(),count,"cases, 0 unsafe reads, drag, grip, rollback, combat, save")
