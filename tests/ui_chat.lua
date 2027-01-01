-- Lua 5.0.3, isolated mock frames. Optional second argument: extracted 1.12 FrameXML.
local log=print
local file=assert(io.open("tests/ui_interaction.lua","r"))
local src=file:read("*a")
file:close()
local prefix=string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1)
local frames,run,call=assert(loadstring(prefix.."\nreturn frames,run,call"))()
local create=CreateFrame
function CreateFrame(kind,name,parent)
    local f=create(kind,name,parent)
    function f:SetPoint(a,b,c,x,y) self.point={a,b,c,x,y} end
    function f:SetAllPoints(target) self.allPoints=target end
    function f:GetFrameStrata() return self.strata or "BACKGROUND" end
    function f:SetFrameStrata(v) self.strata=v end
    function f:GetFrameLevel() return self.level or 2 end
    function f:SetFrameLevel(v) self.level=v end
    function f:GetPoint() return unpack(self.point) end
    function f:GetNumPoints() return self.point and 1 or 0 end
    function f:ClearAllPoints() self.point=nil end
    function f:GetLeft() return self.left or 35 end
    function f:GetRight() return self:GetLeft()+self:GetWidth() end
    function f:GetTop() return self.top or 220 end
    function f:GetBottom() return self:GetTop()-self:GetHeight() end
    function f:SetAlpha(a) self.alpha=a end
    function f:GetAlpha() return self.alpha or 1 end
    function f:SetTexture(...) self.tex=arg end
    function f:SetFont(p,s,k) if p~=nil and s~=nil then self._needsFont=false end; self.font={p,s,k} end
    function f:GetFont() return unpack(self.font or {"User.ttf",14,""}) end
    if kind=="EditBox" then function f:SetSpacing(v) self.gap=v end end
    function f:SetFocus() self.focused=true end
    function f:ClearFocus() self.focused=false end
    function f:HighlightText(a,b)
        if a==0 and b==0 then self.selected=nil else self.selected=self:GetText() end
    end
    function f:SetVerticalScroll(n) self.offset=n end
    function f:GetVerticalScroll() return self.offset or 0 end
    function f:GetVerticalScrollRange() return self.range or 0 end
    function f:CreateTexture() return CreateFrame("Texture",nil,self) end
    function f:CreateFontString() return CreateFrame("FontString",nil,self) end
    function f:IsMouseEnabled() return self.mouse end
    function f:EnableMouse(v) self.mouse=v end
    function f:AtBottom() return self.index==0 end
    function f:AtTop() return self.index==90 end
    function f:GetCurrentScroll() return self.index end
    function f:GetNumMessages() return 100 end
    function f:GetNumLinesDisplayed() return 10 end
    function f:ScrollToBottom() self.index=0 end
    function f:ScrollToTop() self.index=90 end
    function f:SetScrollFromBottom(n) self.index=n end
    function f:AddMessage(s) self.msg=s end
    return f
end
UIParent=CreateFrame("Frame","UIParent")
UIParent:SetWidth(1366) UIParent:SetHeight(768)
local screenSize=DFUI.GetScreenSizeFor
function DFUI:GetScreenSizeFor() return UIParent:GetWidth(),UIParent:GetHeight() end
NUM_CHAT_WINDOWS=7
for i=1,NUM_CHAT_WINDOWS do
    local key="ChatFrame"..i
    local f=CreateFrame("ScrollingMessageFrame",key,UIParent)
    f:SetWidth(430) f:SetHeight(120) f:SetID(i)
    f.isDocked=i<3
    f.index=0
    local t=CreateFrame("Button",key.."Tab",UIParent)
    t:SetWidth(78)
    for _,part in ipairs({"TabLeft","TabMiddle","TabRight","Background","UpButton","DownButton","BottomButton"}) do
        CreateFrame("Frame",key..part,f):EnableMouse(true)
    end
    local bg=_G[key.."Background"]
    bg.points={{"TOPLEFT",f,"TOPLEFT",-2,3},{"TOPRIGHT",f,"TOPRIGHT",2,3},
        {"BOTTOMLEFT",f,"BOTTOMLEFT",-2,-6},{"BOTTOMRIGHT",f,"BOTTOMRIGHT",3,-6}}
    function bg:GetNumPoints() return table.getn(self.points) end
    function bg:GetPoint(i) return unpack(self.points[i]) end
    function bg:SetPoint(p,ref,rel,x,y)
        for i,a in ipairs(self.points) do
            if a[1]==p then self.points[i]={p,ref,rel,x,y} return end
        end
        error("unexpected background anchor")
    end
end
-- Model the patch-9 anchor chain: tabs and resize borders both follow
-- the native background, while messages are drawn by the frame itself.
local function place(left)
    ChatFrame1.point={"BOTTOMLEFT",UIParent,"BOTTOMLEFT",left,95}
end
function ChatFrame1:GetLeft() return self.point[4] end
function ChatFrame1:GetBottom() return self.point[5] end
function ChatFrame2:GetLeft() return ChatFrame1:GetLeft() end
function ChatFrame1Background:GetLeft() return ChatFrame1:GetLeft()+self.points[1][4] end
function ChatFrame1Tab:GetLeft() return ChatFrame1Background:GetLeft()+2 end
local function borderLeft() return ChatFrame1Background:GetLeft()-2 end
place(35)
function ChatFrame1:GetSpacing() return self.gap or 0 end
function ChatFrame1:SetSpacing(gap) self.gap=gap end
ChatFrame2.GetSpacing,ChatFrame2.SetSpacing,ChatFrame2.gap=ChatFrame1.GetSpacing,ChatFrame1.SetSpacing,4
ChatFrame2:Hide()
DEFAULT_CHAT_FRAME=ChatFrame1
SELECTED_DOCK_FRAME=ChatFrame1
ChatFrameMenuButton=CreateFrame("Button","ChatFrameMenuButton",UIParent)
ChatFrameMenuButton:SetWidth(32) ChatFrameMenuButton:SetHeight(32)
ChatFrame1UpButton:SetWidth(32)
function ChatFrameMenuButton:GetBottom() return ChatFrame1UpButton:GetTop() end
local bubble=ChatFrameMenuButton:CreateTexture()
function ChatFrameMenuButton:GetNormalTexture() return bubble end
ChatFrameMenuButton:SetPoint("BOTTOM",ChatFrame1UpButton,"TOP",0,0)
ChatFrameEditBox=CreateFrame("EditBox","ChatFrameEditBox",UIParent)
local edit=ChatFrameEditBox
edit:SetWidth(430) edit.top=90
edit.lastTell={}
edit:SetText("draft |Hitem:1|h[item]|h")
local draft=edit:GetText()
ChatFrame1.editBox=edit
-- Use the client's original Tab script when supplied. A later replacement
-- models an independently loaded channel bar.
local function complete() end
if arg[2] then
    local f=assert(io.open(arg[2].."/patch-9-ChatFrame.lua","r"))
    local s=f:read("*a") f:close()
    local start=assert(string.find(s,"function ChatEdit_OnTabPressed(",1,true))
    local stop=assert(string.find(s,"function ChatEdit_OnTextChanged(",start,true))
    assert(loadstring(string.sub(s,start,stop-1)))()
    complete=ChatEdit_OnTabPressed
    strsub=string.sub
end
edit:SetScript("OnTabPressed",complete)
ChatTypeInfo={WHISPER={},CHANNEL={},OFFICER={},RAID_WARNING={}}
local hover=true
function IsShiftKeyDown() return false end
function MouseIsOver() return hover end
function SendChatMessage() error("unexpected message") end
function ChatFrame_RemoveMessageGroup() error("subscription removed") end
function SetItemRef() end
-- Turtle's spell handler consumes these before SetItemRef can see them.
function ChatFrame_OnHyperlinkShow(link,text,button)
    if string.sub(link,1,6)=="spell:" then return "spell",link,text,button end
    return "ref",link,text,button
end
local scrollbar,opts=DFUI.CreateMinimalScrollbar
function DFUI.CreateMinimalScrollbar(p,f,o)
    opts=o
    return scrollbar(p,f,o)
end
DFUI_CharacterDB={keep=true}
local reopened,links,downs=0,0,0
local box=CreateFrame("Frame","ChatFrame1ScrollBox",ChatFrame1)
box:EnableMouse(true)
local wheel=function() end
box:SetScript("OnMouseWheel",wheel)
ChatFrame1:SetScript("OnHyperlinkClick",function() links=links+1 end)
ChatFrame1:SetScript("OnMouseDown",function() downs=downs+1 end)
ChatFrame7:SetScript("OnShow",function()
    reopened=reopened+1
    ChatFrame7UpButton:Show()
    ChatFrame7DownButton:Show()
    ChatFrame7BottomButton:Show()
end)
-- Error #132 can occur inside GetPoint itself, before Lua can validate the
-- returned relative frame. Catch even attempted calls hidden behind pcall.
local anchorCalls,writes,clears=0,0,0
local function unsafeAnchor()
    anchorCalls=anchorCalls+1
    error("unsafe native chat anchor access")
end
for _,method in ipairs({"GetPoint","GetNumPoints"}) do
    ChatFrame1[method]=unsafeAnchor
end
edit.GetPoint=unsafeAnchor
ChatFrameMenuButton.GetPoint=unsafeAnchor
function ChatFrame1:ClearAllPoints()
    assert(MOVING_CHATFRAME~=self and not self.resizing)
    clears=clears+1
    self.point=nil
end
function ChatFrame1:SetPoint(p,ref,rel,x,y)
    assert(not self.point and p=="BOTTOMLEFT" and ref==UIParent and rel==p)
    assert(type(x)=="number" and type(y)=="number")
    writes=writes+1
    self.point={p,ref,rel,x,y}
end
place(2)
run("Chat")
event="PLAYER_LOGIN"
for _,f in ipairs(frames) do
    if rawget(f,"PLAYER_LOGIN") then call(f,"OnEvent") end
end
local d=DFUI.ChatDock
assert(ChatFrame1:GetLeft()==28 and ChatFrame1.point[5]==95 and anchorCalls==0)
assert(d.rail.point[3]=="BOTTOMLEFT" and d.rail.point[4]==-2)
d:Refresh()
assert(ChatFrame1:GetLeft()==28 and writes==1 and clears==1)
place(35) d:Refresh()
local function set(k,v) DFUI:SetTempDB("Chat",k,v) end
do
    local savedQuest,savedDB,rich=pfQuest,pfDB,DFUI.tempDB.Chat.richLinks
    pfQuest={}
    pfDB={quests={data={[19]={lvl=25},[169]={lvl=26}}}}
    local function check(raw,title,button,route,expected)
        local text="|cffffff00|H"..raw.."|h["..title.."]|h|r"
        local dest,link,caption,key=ChatFrame_OnHyperlinkShow(raw,text,button)
        assert(dest==route and link==(expected or raw) and caption==text and key==button,raw)
    end
    local first="spell:19:fquest:Teacher:0:"
    for _,enabled in ipairs({false,true}) do
        set("richLinks",enabled)
        for _,button in ipairs({"LeftButton","RightButton"}) do
            check(first,"Tharil'zun",button,"ref","quest:19:25")
            check("spell:169:fquest:Teacher:0:","Wanted: Gath'Ilzogg",button,"ref","quest:169:26")
            check("spell:19:spell:Teacher:0:","Spell",button,"spell")
            check("spell:0:fquest:Teacher:0:","Invalid",button,"spell")
            check("spell:19:fquest::0:","Incomplete",button,"spell")
            check("spell:19:fquest_extra:Teacher:0:","Other",button,"spell")
            check("quest:19:25","Tharil'zun",button,"ref")
            check("item:2447:0:0:0","Item",button,"ref")
            check("player:Teacher","Teacher",button,"ref")
        end
    end
    local shift,visible=IsShiftKeyDown,edit.IsVisible
    IsShiftKeyDown=function() return true end
    edit.IsVisible=IsShiftKeyDown
    check(first,"Tharil'zun","LeftButton","spell")
    IsShiftKeyDown,edit.IsVisible=shift,visible
    pfDB=nil
    check(first,"Tharil'zun","RightButton","ref","quest:19:0")
    pfQuest=nil
    check(first,"Tharil'zun","RightButton","ref","quest:19:0")
    set("richLinks",false)
    check(first,"Tharil'zun","RightButton","spell")
    pfQuest,pfDB=savedQuest,savedDB
    set("richLinks",rich)
    log("PASS: fquest links before Turtle spell dispatch, native links and optional quest providers")
end
do
    local menu=ChatFrameMenuButton
    set("dockStyle",false)
    local left,bottom,right=menu.GetLeft,menu.GetBottom,menu.GetRight
    local scale=menu:GetEffectiveScale()
    function menu:GetLeft() return self:GetRight()-self:GetWidth() end
    function menu:GetBottom() return ChatFrame1:GetTop()/scale end
    function menu:GetRight() return ChatFrame1:GetRight()/scale+5 end
    set("dockStyle",true)
    set("dockStyle",false)
    assert(menu.point[1]=="BOTTOMRIGHT" and menu.point[2]==ChatFrame1)
    assert(math.abs(menu.point[4]-5)<.01 and math.abs(menu.point[5])<.01)
    menu.GetLeft,menu.GetBottom,menu.GetRight=left,bottom,right
    set("dockStyle",true)
    local original=edit.SetPoint
    local seen={}
    function edit:SetPoint(p,b,c,x,y)
        seen[p]={b,c,x,y}
        original(self,p,b,c,x,y)
    end
    function edit:GetNumPoints() return 2 end
    function edit:GetLeft() return ChatFrame1:GetLeft()-5 end
    edit:SetHeight(32)
    edit.top=ChatFrame1:GetBottom()-2
    edit:SetWidth(440)
    set("centerInput",true)
    assert(edit:GetWidth()==340)
    set("centerInput",false)
    assert(edit:GetWidth()==440 and seen.TOPLEFT[3]==-5 and seen.TOPRIGHT[3]==5 and seen.TOPLEFT[4]==-2)
    edit.top=ChatFrame1:GetTop()+20+32
    set("centerInput",true)
    set("centerInput",false)
    assert(seen.BOTTOMLEFT[2]=="TOPLEFT" and seen.BOTTOMLEFT[4]==20)
    edit.SetPoint=original
    edit.top=90
    edit:SetWidth(430)
    assert(anchorCalls==0)
    log("PASS: ChatMOD menu and input restore without reading native anchors")
end
assert(d.rail and not rawget(DFUI,"ChatChannels") and not DFUI_ChatBar)
assert(not DFUI.defaults.Chat.quickBar and not DFUI.defaults.Chat.cycleChannels)
assert(not DFUI_CharacterDB.chatBar and DFUI_CharacterDB.keep)
assert(edit:GetScript("OnTabPressed")==complete)
call(edit,"OnTabPressed")
assert(edit:GetText()==draft)
local called=0
local function independentTab() called=called+1 end
edit:SetScript("OnTabPressed",independentTab)
assert(d.skins[ChatFrame1].bg.tex[4]==.25 and not ChatFrame1Background:IsShown())
assert(ChatFrame3Background:IsShown() and ChatFrame3UpButton:IsMouseEnabled())
assert(not ChatFrame1UpButton:IsMouseEnabled() and ChatFrame1UpButton:GetAlpha()==0)
do
    local clock,oldOpen=GetTime,ChatFrame_OpenChat
    local now,x,modified=2,100,false
    function GetTime() return now end
    function GetCursorPosition() return x,200 end
    function IsControlKeyDown() return modified end
    function IsAltKeyDown() return false end
    function ChatFrame_OpenChat() error("selection opened the chat input") end
    edit.chatType="GUILD"
    edit:Hide()
    set("copyButton",false)
    ChatFrame1:AddMessage("|cff00ff00|Hplayer:Test|h[Test]|h|r 拖选复制")
    local function click(button,drag)
        now=now+.1
        call(ChatFrame1,"OnMouseDown",button or "LeftButton")
        if drag then x=x+30 end
        call(ChatFrame1,"OnMouseUp",button or "LeftButton")
    end
    local function tick()
        if d.clickDriver:IsShown() then call(d.clickDriver,"OnUpdate",.016) end
    end
    assert(not ChatFrame1:IsMouseEnabled() and not ChatFrame3:IsMouseEnabled())
    local target=d.clickTarget
    assert(target.kind=="Button" and target:IsShown() and target.allPoints==ChatFrame1)
    assert(target:GetFrameLevel()<ChatFrame1:GetFrameLevel())
    click() tick() assert(not d.selection and downs==1)
    now=now+1 click() tick() assert(not d.selection)
    click() call(ChatFrame1,"OnHyperlinkClick","player:Test") tick()
    click() call(ChatFrame1,"OnHyperlinkClick","item:1") tick()
    click() call(ChatFrame1,"OnHyperlinkClick","url:test") tick()
    assert(links==3 and not d.selection)
    click("RightButton") click("RightButton") tick()
    modified=true click() click() tick() modified=false
    click(nil,true) click(nil,true) tick()
    click() x=x+25 click() tick() assert(not d.selection)
    now=now+1 click() click() tick()
    local s=d.selection
    assert(s:IsShown() and s.source==ChatFrame1 and s.point[2]==ChatFrame1)
    local _,fontSize=ChatFrame1:GetFont()
    assert(s.edit:GetWidth()==ChatFrame1:GetWidth() and s.edit.font[2]==fontSize)
    assert(s.edit.gap==2 and s.line==fontSize+2)
    assert(s.edit.focused and not s.edit.selected and not edit:IsShown() and not d.copyPanel)
    assert(s.edit:GetText()=="[Test] 拖选复制" and edit:GetText()==draft)
    ChatFrame1:AddMessage("new")
    assert(s.edit:GetText()=="[Test] 拖选复制")
    s.edit:SetText("typing") call(s.edit,"OnTextChanged")
    assert(s.edit:GetText()=="[Test] 拖选复制")
    s.range=280 call(s,"OnUpdate",.016)
    assert(s.offset==280)
    call(s,"OnMouseWheel",1) assert(s.offset==280-s.line)
    opts.onScrollAbs(.5) assert(s.offset==140 and ChatFrame1.index==0)
    call(d.last,"OnClick","LeftButton") assert(s.offset==280)
    call(s.edit,"OnEscapePressed")
    assert(not s:IsShown() and s.edit:GetText()=="" and not edit:IsShown())
    assert(s:GetFrameStrata()=="MEDIUM" and not s.empty:IsShown())
    -- Do not assume a mouse-disabled message frame receives down AND up.
    local function release(frame,script)
        now=now+.2
        call(frame,script,"LeftButton")
    end
    release(target,"OnClick") tick() assert(not s:IsShown())
    release(target,"OnDoubleClick") tick() assert(s:IsShown())
    s:Hide()
    release(target,"OnClick") release(target,"OnClick") tick() assert(s:IsShown())
    s:Hide()
    release(ChatFrame1,"OnMouseUp") release(ChatFrame1,"OnMouseUp") tick() assert(s:IsShown())
    s:Hide()
    release(box,"OnMouseUp") release(box,"OnMouseUp") tick()
    assert(s:IsShown() and box:GetScript("OnMouseWheel")==wheel)
    s:Hide()
    release(target,"OnDoubleClick") call(ChatFrame1,"OnHyperlinkClick","player:Test") tick()
    assert(not s:IsShown() and links==4)
    click() click() set("doubleClick",false) tick()
    assert(not s:IsShown() and not ChatFrame1:IsMouseEnabled() and not target:IsShown())
    set("doubleClick",true)
    release(target,"OnDoubleClick") tick()
    assert(s:IsShown() and s.empty:IsShown() and s.edit:GetText()=="")
    s:Hide()
    click() click()
    ChatFrame1:Hide() ChatFrame2:Show() SELECTED_DOCK_FRAME=ChatFrame2
    d:Refresh() tick() assert(not s:IsShown())
    ChatFrame2:Hide() ChatFrame1:Show() SELECTED_DOCK_FRAME=ChatFrame1
    d:Refresh()
    ChatFrame1:AddMessage("再试")
    ChatFrame1.index=3
    click() click() tick() call(s,"OnUpdate",.016)
    assert(s:IsShown() and s.offset==280-3*s.line)
    ChatFrame1.index=0
    call(s.edit,"OnEditFocusLost") assert(not s:IsShown())
    click() click() tick() assert(s:IsShown())
    set("doubleClick",false) assert(not s:IsShown())
    set("doubleClick",true) set("copyButton",true)
    edit:Show()
    assert(edit:GetScript("OnTabPressed")==independentTab and edit:GetText()==draft)
    GetTime,ChatFrame_OpenChat=clock,oldOpen
    log("PASS: inline selection, no chat input, link cancellation, frozen text, scroll, Esc, focus and toggles")
end
do
    local grip,main=d.grip,ChatFrame1
    local starts,stops,updates=0,0,0
    local savedTip=GameTooltip
    GameTooltip=CreateFrame("GameTooltip")
    function GameTooltip:AddLine(s) self.tip=s end
    function FCF_Get_ChatLocked() return CHAT_LOCKED=="1" end
    function FCF_DockUpdate() updates=updates+1 end
    function main:StartSizing(anchor)
        assert(anchor=="BOTTOMRIGHT" and self.resizing and not self.drag)
        self.drag=true
        starts=starts+1
    end
    function main:StopMovingOrSizing()
        assert(self.drag)
        self.drag=nil
        stops=stops+1
    end
    assert(grip.kind=="Button" and grip.point[2]==d.holder and grip:GetWidth()==16)
    assert(d.last.point[5]>=grip:GetHeight())
    local function down(button) call(grip,"OnMouseDown",button or "LeftButton") end
    local function up() call(grip,"OnMouseUp","LeftButton") end
    down("RightButton") up()
    CHAT_LOCKED="1"
    call(grip,"OnEnter") assert(string.find(GameTooltip.tip,"全局锁定",1,true))
    down() up()
    CHAT_LOCKED=nil main.isLocked=1
    call(grip,"OnEnter") assert(string.find(GameTooltip.tip,"右键",1,true))
    down() up()
    main.isLocked=nil
    main.resizing=1 down() up() assert(main.resizing) main.resizing=nil
    assert(starts==0 and stops==0 and updates==0)
    down() down()
    hover=false d:Refresh()
    assert(grip:IsVisible() and main.drag and starts==1)
    up() up()
    assert(not main.resizing and stops==1 and updates==1)
    hover=true
    main:Hide() ChatFrame2:Show() SELECTED_DOCK_FRAME=ChatFrame2
    d:Refresh()
    down() assert(main.drag and not ChatFrame2.resizing)
    set("showButtons",false)
    assert(not main.drag and not d.sizing and updates==2)
    set("showButtons",true)
    down() call(grip,"OnHide") up()
    assert(not main.resizing and starts==3 and stops==3 and updates==3)
    main:Show() ChatFrame2:Hide() SELECTED_DOCK_FRAME=main
    d:Refresh()
    GameTooltip=savedTip
    log("PASS: bottom-right sizing, docked tabs, locks, pointer exit and interrupted drag")
end
-- ChatMOD's per-frame fade can race the dock refresh even when the cursor
-- stays still. Optionally exercise the installed helper in isolation.
do
    local menu=ChatFrameMenuButton
    local over,clock=MouseIsOver,GetTime
    local now,at=0,nil
    function GetTime() return now end
    function MouseIsOver(f) return at==f or (f==menu.hover and at==menu) end
    if arg[3] then
        local file=assert(io.open(arg[3],"r"))
        local s=file:read("*a") file:close()
        local first=assert(string.find(s,"function EnableAutohide(",1,true))
        local stop=assert(string.find(s,"function SCCN_ChatFrame_OnLoad(",first,true))
        assert(loadstring(string.sub(s,first,stop-1)))()
        EnableAutohide(menu,.5)
    else
        menu.hover=CreateFrame("Frame","ChatFrameMenuButtonAutohide",menu)
        menu.hover:SetScript("OnUpdate",function()
            if MouseIsOver(this) then menu:SetAlpha(1)
            elseif menu:GetAlpha()>0 then menu:SetAlpha(menu:GetAlpha()-.1) end
        end)
    end
    local fade=menu.hover
    local script=fade:GetScript("OnUpdate")
    local function steady(where,alpha)
        at=where
        d:Refresh()
        for i=1,90 do
            now=now+1/60
            if fade:IsVisible() then call(fade,"OnUpdate",1/60) end
            assert(menu:GetAlpha()==alpha,"menu flicker at frame "..i..": "..menu:GetAlpha())
            assert(d.rail:GetAlpha()==alpha,"rail hover disagrees with menu")
            if math.mod(i,6)==0 then d:Refresh() end
        end
    end
    steady(nil,.2)
    steady(menu,1)
    steady(d.rail,1)
    steady(ChatFrame1,1)
    steady(nil,.2)
    set("blizzardButtons",true)
    assert(fade:IsVisible() and fade:GetScript("OnUpdate")==script)
    fade:Hide()
    set("blizzardButtons",false)
    set("dockStyle",false)
    assert(not fade:IsShown(),"previously hidden helper was enabled")
    fade:Show()
    set("dockStyle",true)
    steady(menu,1)
    set("dockStyle",false)
    assert(fade:IsVisible() and fade:GetScript("OnUpdate")==script)
    MouseIsOver,GetTime=over,clock
    set("dockStyle",true)
    log("PASS: chat menu idle, hover, ChatMOD fade, style and button restore")
end
set("dockOpacity",.6) assert(d.skins[ChatFrame1].bg.tex[4]==.6)
set("showButtons",false) assert(not d.rail:IsShown() and not ChatFrameMenuButton:IsShown())
set("showButtons",true)
set("largeChat",true) assert(ChatFrame1.font[2]==16)
set("largeChat",false) assert(ChatFrame1.font[2]==14 and ChatFrame1.font[1]=="User.ttf")
do
    local S,f,other=DFUI.gui.Settings,ChatFrame1,ChatFrame2
    local base,read,original=S.base,f.GetFont,other.font
    local row=S:Add("Chat","largeChat",10)
    S.base={mainFrame=CreateFrame("Frame")}
    S.base.mainFrame:Hide()
    -- A client font height need not round-trip exactly through SetFont/GetFont.
    function f:GetFont()
        local path,size,flags=read(self)
        if size==16 then size=15.999999 end
        return path,size,flags
    end
    other:SetFont("Other.ttf",12.5,"THICKOUTLINE")
    for i=1,3 do
        assert(S:Write("Chat","largeChat",true))
        assert(f.font[2]==16 and other.font[2]==14.5)
        if i==1 then assert(S:Write("Chat","largeChat",false))
        else assert(S:ResetOne(row)) end
        assert(not S:Different(row) and f.font[2]==14,"chat size stuck after disabling large text")
        assert(other.font[2]==12.5 and other.font[3]=="THICKOUTLINE")
    end
    set("largeChat",true)
    set("outline",true)
    assert(f.font[2]==16 and f.font[3]=="OUTLINE","outline enlarged chat twice")
    assert(S:ResetOne(row))
    assert(f.font[2]==14 and f.font[3]=="OUTLINE")
    set("outline",false)
    assert(f.font[3]=="" and other.font[3]=="THICKOUTLINE")
    set("largeChat",true)
    other:SetFont("Other.ttf",13.5,"THICKOUTLINE")
    set("largeChat",false)
    assert(other.font[2]==13.5 and f.font[2]==14,"manual chat size overwritten")
    S.base,f.GetFont,other.font=base,read,original
    log("PASS: chat font readback, toggle, reset, outline and manual resize")
end
local units=DFUI_Libs.libunitscan
units.facts.Alice={level=28,player=true,time=GetTime()}
local function hasLevel()
    return string.find(DFUI.Tweaks.Chat:Transform("|Hplayer:Alice|h[Alice]|h",{}),"[28]",1,true)
end
assert(hasLevel())
SCCN_SHOWLEVEL,SCCN_colornicks=1,1
assert(not hasLevel())
SCCN_SHOWLEVEL,SCCN_colornicks=nil,nil
set("showLevels",false) assert(not hasLevel())
ChatFrame1:Hide() ChatFrame2:Show() SELECTED_DOCK_FRAME=ChatFrame2
ChatFrame2.index=30 d:Refresh()
assert(d.scroll.lastOffset==60 and d.last:IsShown() and d.skins[ChatFrame2].active)
opts.onScrollAbs(.5) assert(ChatFrame2.index==45 and ChatFrame1.index==0)
opts.onScrollAbs(0) assert(ChatFrame2.index==90)
opts.onScrollAbs(1) assert(ChatFrame2.index==0)
assert(opts.textures and opts.textures==DFUI.MinimalScrollAtlas and opts.disabledAlpha==.6)
ChatFrame2.index=30
call(d.last,"OnClick","LeftButton") assert(ChatFrame2.index==0)
hover=false d:Refresh() assert(not d.holder:IsShown() and ChatFrame2Tab.alpha==.4 and ChatFrame1Tab.alpha==.2)
set("dockStyle",false)
assert(ChatFrame1Background:IsShown() and ChatFrame1UpButton:IsMouseEnabled() and ChatFrameMenuButton.point[2]==ChatFrame1UpButton)
assert(ChatFrame1:GetSpacing()==0 and ChatFrame2:GetSpacing()==4)
assert(ChatFrameMenuButton:GetWidth()==32 and bubble.point[4]==0)
set("dockStyle",true)
assert(ChatFrame1:GetSpacing()==2 and ChatFrame2:GetSpacing()==4)
do
    ChatFrame1:SetHeight(75) ChatFrame1:SetScale(.8) d:Refresh()
    assert(d.buttonSize==19 and d.copyButton:GetHeight()-d.copyButton.point[5]<=69)
    assert(d.menuSocket.point[5]==-24 and d.menuSocket:GetHeight()==19)
    ChatFrame1:SetHeight(120) ChatFrame1:SetScale(1) d:Refresh()
end
local function checkControls(expected)
    local rail,menu=d.rail,ChatFrameMenuButton
    assert(rail.point[2]==ChatFrame1 and d.soundButton.point[2]==rail and menu.point[2]==rail)
    local left=ChatFrame2:GetLeft()
    assert(ChatFrame1Tab:GetLeft()==left and borderLeft()==left-4,"native border or tab detached from text")
    assert(math.abs(left-expected)<.01 and ChatFrame1.point[5]==95)
    local scale=ChatFrame1:GetEffectiveScale()/UIParent:GetEffectiveScale()
    assert(rail:GetWidth()==26 and anchorCalls==0)
    assert(rail.point[1]=="BOTTOMRIGHT" and rail.point[3]=="BOTTOMLEFT")
    assert(rail.point[4]==-2 and left*scale-2-rail:GetWidth()>=-.01)
    assert(writes==clears)
    local k=menu:GetEffectiveScale()/rail:GetEffectiveScale()
    assert(d.soundButton.point[1]=="TOP" and menu.point[3]=="TOP" and math.abs(menu.point[5]*k+29)<.01)
    assert(math.abs(menu:GetWidth()*k-24)<.01 and math.abs(menu:GetHeight()*k-24)<.01)
    assert(math.abs(bubble.point[4]*k-3)<.01 and d.menuSocket.point[5]==-29)
    assert(d.soundButton.point[5]==-2 and d.soundButton:GetHeight()==24)
    for _,bg in ipairs({ChatFrame1Background,ChatFrame2Background}) do
        assert(bg.points[1][4]==-2 and bg.points[3][4]==-2)
        assert(bg.points[2][4]==2 and bg.points[4][4]==3)
    end
    assert(ChatFrame3Background.points[1][4]==-2)
end
do
    local f=ChatFrame1
    -- Recreate the two coordinates from the dumps, including a tiny
    -- rounding difference at the 28 UI unit threshold.
    local ref=setmetatable({},{__index=unsafeAnchor})
    f.point={"TOPLEFT",ref,"TOPLEFT",2,-659}
    local left,right,bottom=f.GetLeft,f.GetRight,f.GetBottom
    local before=writes
    function f:GetBottom() return nil end
    d:Refresh(true)
    assert(writes==before and f:GetLeft()==2)
    function f:GetLeft() return nil end
    function f:GetRight() return nil end
    d:Refresh()
    assert(writes==before)
    f.GetLeft,f.GetRight=left,right
    function f:GetBottom() return UIParent:GetHeight()-659-self:GetHeight() end
    d:Refresh()
    f.GetBottom=bottom
    assert(f:GetLeft()==28 and f:GetBottom()==-11 and f:GetHeight()==120 and f:GetWidth()==430)
    set("showButtons",false)
    assert(f:GetLeft()==2 and f:GetBottom()==-11)
    place(27.99999863225521)
    before=writes
    set("showButtons",true)
    d:Refresh()
    assert(writes==before and anchorCalls==0)
    checkControls(28)
    log("PASS: login, unavailable bounds, invalid relative object, subpixel tolerance and zero anchor reads")
end
place(0) d:Refresh()
checkControls(28)
set("blizzardButtons",true)
assert(ChatFrame1:GetLeft()==0 and ChatFrameMenuButton.point[2]==ChatFrame1UpButton)
set("blizzardButtons",false)
checkControls(28)
set("showButtons",false)
assert(ChatFrame1:GetLeft()==0 and ChatFrame2Background.points[3][4]==-2)
set("showButtons",true)
set("dockStyle",false)
assert(ChatFrame1:GetLeft()==0 and ChatFrame2Background.points[1][4]==-2)
set("dockStyle",true)
checkControls(28)
MOVING_CHATFRAME=ChatFrame1
place(5) d:Refresh() assert(ChatFrame1:GetLeft()==5)
MOVING_CHATFRAME=nil
do
    local before=writes
    for i=1,60 do d:Refresh() checkControls(28) end
    assert(writes==before+1)
end
ChatFrame1:SetScale(.8) d:Refresh() checkControls(35)
ChatFrame1:SetScale(1) d:Refresh() checkControls(28)
set("dockStyle",false) assert(ChatFrame1:GetLeft()==5)
set("dockStyle",true)
place(27) d:Refresh() checkControls(28)
place(48) set("showButtons",false) assert(ChatFrame1:GetLeft()==48)
set("showButtons",true)
place(28) d:Refresh() checkControls(28)
place(0)
ChatFrame1:SetWidth(1338) d:Refresh() checkControls(28)
assert(d.holder.point[4]==-17 and ChatFrame1:GetWidth()==1338)
ChatFrame1:SetWidth(1366) d:Refresh() checkControls(28)
assert(d.holder.point[4]==-17 and ChatFrame1:GetWidth()==1338)
set("showButtons",false)
assert(ChatFrame1:GetWidth()==1366 and ChatFrame1:GetLeft()==0)
ChatFrame1:SetWidth(430)
set("showButtons",true)
ChatFrame1.resizing=1
ChatFrame1:SetWidth(500) ChatFrame1.point[5]=85
d:Refresh()
ChatFrame1.resizing=nil
d:Refresh()
set("showButtons",false)
assert(ChatFrame1:GetWidth()==500 and ChatFrame1:GetBottom()==85 and ChatFrame1:GetLeft()==0)
ChatFrame1:SetWidth(430)
set("showButtons",true)
place(930) d:Refresh()
assert(d.holder.point[3]=="BOTTOMRIGHT" and d.holder.point[4]==-11)
place(936) d:Refresh()
assert(d.holder.point[3]=="BOTTOMRIGHT" and d.holder.point[4]==-17)
place(35)
assert(DFUI:CreateProfile("ChatTest"))
local alt=DFUI_PROFILES.ChatTest.Chat
alt.largeChat,alt.dockStyle=true,false
assert(DFUI:SwitchProfile("ChatTest"))
-- The profile picker calls ReloadUI. Exercise a live settings refresh too.
DFUI:TriggerAllCallbacks()
assert(ChatFrame1.font[2]==16 and ChatFrame1Background:IsShown())
assert(edit:GetScript("OnTabPressed")==independentTab)
assert(DFUI:SwitchProfile("Default"))
DFUI:TriggerAllCallbacks()
assert(ChatFrame1.font[2]==14 and not ChatFrame1Background:IsShown())
assert(edit:GetScript("OnTabPressed")==independentTab and edit:GetText()==draft)
call(edit,"OnTabPressed")
assert(called==1 and not DFUI_CharacterDB.chatBar)
do
    set("blizzardButtons",false)
    set("showButtons",false)
    call(ChatFrame7,"OnShow")
    assert(reopened==1)
    for i=6,7 do
        for _,part in ipairs({"UpButton","DownButton","BottomButton"}) do
            local b=_G["ChatFrame"..i..part]
            assert(not b:IsShown() and b:GetScale()==.8)
        end
    end
    set("showButtons",true)
    call(ChatFrame7,"OnShow")
    assert(reopened==2 and ChatFrame7UpButton:IsShown())
    log("PASS: seven chat windows, hidden buttons on reopen and native handler retained")
end
do
    assert(d.copyButton:IsVisible() and d.copyButton.point[2]==d.rail)
    assert(d.copyButton.point[5]==-56 and d.copyButton:GetHeight()==24)
    assert(d.clickTarget.allPoints==ChatFrame2 and not ChatFrame1:IsMouseEnabled())
    local expected={}
    for i=1,105 do
        ChatFrame2:AddMessage("row "..i)
        if i>6 then table.insert(expected,"row "..i) end
    end
    ChatFrame1:AddMessage("other tab")
    ChatFrame2:AddMessage("|CFF33CCFF|Hezc:old|h[12:00]|h|r |Hplayer:云|h[云]|h |cffffffff|Hitem:1|h[面包]|h|r |Hurl:https://df.test|h[https://df.test]|h ||")
    table.insert(expected,"[12:00] [云] [面包] [https://df.test] |")
    local function open() call(d.copyButton,"OnClick","LeftButton") end
    open()
    local p=d.copyPanel
    assert(p:IsShown() and p.edit:GetText()==table.concat(expected,"\n"))
    assert(p.edit.focused and p.edit.selected==p.edit:GetText())
    p.scroll.range=900
    call(p,"OnUpdate",.016) assert(p.scroll.offset==900)
    call(p.scroll,"OnMouseWheel",1) assert(p.scroll.offset==858)
    ChatFrame2:AddMessage("newer")
    assert(p.edit:GetText()==table.concat(expected,"\n"))
    call(p.edit,"OnEscapePressed")
    assert(not p:IsShown() and p.edit:GetText()=="" and not p.edit.focused)
    assert(edit:GetText()==draft and edit.focused)
    ChatFrame2:Hide() ChatFrame1:Show() SELECTED_DOCK_FRAME=ChatFrame1
    d:Refresh() open()
    assert(p.edit:GetText()=="other tab")
    call(p.close,"OnClick") assert(not p:IsShown())
    open() set("copyButton",false)
    assert(not d.copyButton:IsShown() and not p:IsShown())
    set("doubleClick",false)
    ChatFrame1:AddMessage("disabled")
    set("copyButton",true) open()
    assert(p.edit:GetText()=="")
    p:Hide()
    set("doubleClick",true)
    ChatFrame1:Hide() ChatFrame2:Show() SELECTED_DOCK_FRAME=ChatFrame2
    d:Refresh()
    log("PASS: clipboard button, active tab, 100 rows, plain text, selection, scroll, Esc and cache removal")
end
do
    local old=GetCVar
    function GetCVar(k)
        if k=="gxResolution" then return "1366x768" end
        if k=="uiScale" then return ".8" end
        if k=="useUiScale" then return "1" end
        return old(k)
    end
    UIParent:SetScale(.8) ChatFrame1:SetScale(.8)
    DFUI.GetScreenSizeFor=screenSize
    ChatFrame1:SetWidth(430)
    place(1366/.8-430)
    d:Refresh()
    assert(math.abs(d.holder.point[4]+d.holder:GetWidth())<.01,"chat grip left the right edge")
    GetCVar=old
    function DFUI:GetScreenSizeFor() return UIParent:GetWidth(),UIParent:GetHeight() end
end
local checks=0
for _,res in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    for scale=7,15 do
        DFUI.tempDB["GUI-Dragonflight"].guiFontScale=scale/10
        for _,ui in ipairs({.8,1}) do
            UIParent:SetScale(ui) ChatFrame1:SetScale(ui)
            UIParent:SetWidth(res[1]/ui) UIParent:SetHeight(res[2]/ui)
            for _,width in ipairs({160,296,430}) do
                ChatFrame1:SetWidth(width)
                place(35)
                d:Refresh()
                checkControls(35)
                assert(d.holder.point[3]=="BOTTOMRIGHT" and d.holder.point[4]==2)
                assert(d.grip.point[2]==d.holder and d.grip.point[3]=="BOTTOMRIGHT")
                place(0)
                d:Refresh()
                checkControls(28)
                assert(ChatFrame1:GetWidth()==width and ChatFrame1:GetHeight()==120)
                assert(d.holder.point[3]=="BOTTOMRIGHT" and d.holder.point[4]==2)
                place(UIParent:GetWidth()-width)
                d:Refresh()
                checkControls(UIParent:GetWidth()-width)
                assert(d.holder.point[3]=="BOTTOMRIGHT" and d.holder.point[4]==-d.holder:GetWidth())
                assert(d.grip.point[2]==d.holder and d.grip.point[3]=="BOTTOMRIGHT")
                assert(ChatFrame1:GetWidth()==width and ChatFrame1:GetHeight()==120)
                assert(edit:GetScript("OnTabPressed")==independentTab and not DFUI_ChatBar)
                checks=checks+1
            end
        end
    end
end
place(5) d:Refresh() checkControls(28)
-- The dock refresh must not forget the original left inset during a HUD
-- preview, including when its logout handler runs before the editor's.
do
    local f=ChatFrame1
    function f:GetTop() return self:GetBottom()+self:GetHeight() end
    local m=assert(d:HUDMetrics())
    local a={f=f,chat=m,x=80,y=0,w=420*m.scale+m.extraW,h=165*m.scale+m.extraH}
    a.y=768-a.h-95*m.scale+m.bottom
    for pass=1,2 do
        d:PreviewHUD(a,768)
        for i=1,60 do d:Refresh() end
        assert(d.hud and f:GetWidth()==420 and f:GetHeight()==165 and anchorCalls==0)
        checkControls(108)
        if pass==1 then
            d:FinishHUD(false)
            d:Refresh()
            checkControls(28)
            set("showButtons",false) assert(f:GetLeft()==5)
            set("showButtons",true) checkControls(28)
        end
    end
end
event="PLAYER_LOGOUT"
for _,f in ipairs(frames) do
    if rawget(f,event) and f:GetScript("OnUpdate") then call(f,"OnEvent") end
end
assert(not d.hud and ChatFrame1:GetLeft()==5 and ChatFrame1.point[5]==95 and anchorCalls==0)
log("PASS: chat "..arg[1].." native border, text, tabs, left rail, logout restore without anchor reads and "..checks.." geometry checks")
