-- The editor may move the native notification, but must never show or hide it.
DFUI_TEST_PARTS=true
local E,I,open,find,run,fire,click,frame,frames,screen=dofile("tests/ui_edit_panels.lua")
DFUI_TEST_PARTS=nil
local id="MiniMapMailFrame"
local mail=frame(id,32,32)
local bar=MinimapTopPanel
local function anchor()
    mail:SetPoint("TOPLEFT",bar,"BOTTOMLEFT",-2,-1)
end
local function fx(p) return string.find(p,"LEFT") and 0 or string.find(p,"RIGHT") and 1 or .5 end
local function fy(p) return string.find(p,"TOP") and 0 or string.find(p,"BOTTOM") and 1 or .5 end
function mail:GetLeft()
    if self.relative==bar then return bar:GetLeft()+self.x end
    local w=DFUI:GetScreenSizeFor(self)
    return w*fx(self.point)+self.x-self.w*fx(self.anchor)
end
function mail:GetTop()
    if self.relative==bar then return bar:GetBottom()+self.y end
    local _,h=DFUI:GetScreenSizeFor(self)
    return h*(1-fy(self.point))+self.y+self.h*fy(self.anchor)
end
local function near(a,b) assert(math.abs(a-b)<.001,tostring(a).." ~= "..tostring(b)) end
local mx,my=0,0
function GetCursorPosition() return mx,my end
local show,hide=mail.Show,mail.Hide
local function unexpected() error("editor changed pending mail") end
mail.Show,mail.Hide=unexpected,unexpected
local function drag(a)
    arg1="LeftButton" fire(a.box,"OnMouseDown")
    assert(E.drag and E.selected==a)
    mx,my=mx-82/E.cursor,my-45/E.cursor
    fire(a.box,"OnMouseUp") arg1=nil
    assert(a.dirty and mail.relative==UIParent)
end
for _,v in ipairs({{1366,768,1},{1920,1080,.8},{2560,1440,.87},{3440,1440,.64}}) do
    screen(v[1],v[2],v[3])
    DFUI_FRAMEPOS[id]=nil
    bar:SetPoint("TOPLEFT",UIParent,"TOPLEFT",990,-150)
    anchor() hide(mail)
    I:Open("editor")
    local a=assert(E.byId[id])
    local b=a.box
    assert(a.category==5 and b:IsShown() and b.example:IsShown() and not mail:IsShown())
    assert(string.find(b.example.art[1].path,"minimap\\mail.tga",1,true))
    local map=E.byId.Minimap
    local function level(f,l) f.level=l end
    map.box.SetFrameLevel,b.SetFrameLevel=level,level
    E:Select(map)
    assert(b.level>map.box.level)
    local x,y=a.x,a.y
    E:Select(E.byId.MinimapTopPanel)
    E:Change(bar.x-42,-bar.y+36)
    near(a.x,x-42) near(a.y,y+36) assert(not a.dirty)
    E:Undo() near(a.x,x) near(a.y,y)
    drag(a)
    local dx,dy=a.x,a.y
    assert(dx~=x and dy~=y and not mail:IsShown())
    E:Undo() near(a.x,x) near(a.y,y) assert(mail.relative==bar)
    E:Undo(true) near(a.x,dx) near(a.y,dy)
    I:Close()
    assert(mail.relative==bar and not DFUI_FRAMEPOS[id] and not mail:IsShown() and not b:IsShown())
    show(mail)
    I:Open("editor")
    a=E.byId[id]
    E:Panel("list") E.categoryIndex=5
    for _,q in ipairs({"信封","邮件",DFUI.L(a.name)}) do
        E.search:SetText(q) E:Filter()
        assert(E.rows[1]:IsShown() and E.rows[1].item==a,q)
    end
    click(E.rows[1])
    assert(E.selected==a and not b.example:IsShown())
    drag(a)
    I:Close()
    assert(mail:IsShown() and mail.relative==bar and not DFUI_FRAMEPOS[id])
    hide(mail)
    I:Open("editor")
    a=E.byId[id]
    drag(a)
    dx,dy=a.x,a.y
    E:Commit()
    assert(DFUI_FRAMEPOS[id] and not DFUI_FRAMEPOS.Minimap and not DFUI_FRAMEPOS.MinimapTopPanel,DEFAULT_CHAT_FRAME.last)
    assert(not mail:IsShown() and not b:IsShown())
    anchor() DFUI:RestoreFramePositions()
    assert(mail.relative==UIParent)
    I:Open("editor")
    a=E.byId[id]
    near(a.x,dx) near(a.y,dy)
    show(mail) arg1=.6 fire(E.view,"OnUpdate")
    assert(mail:IsShown() and b:IsShown() and not b.example:IsShown())
    hide(mail) arg1=.6 fire(E.view,"OnUpdate") arg1=nil
    assert(not mail:IsShown() and b.example:IsShown())
    near(a.x,dx) near(a.y,dy)
    I:Close()
end
print("PASS HUD mail, live/preview, map priority, search, drag, undo, cancel and replay",GetLocale(),arg[2])
