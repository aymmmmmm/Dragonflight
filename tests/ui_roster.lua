-- Reuse the TOC and widget fixtures, then exercise production events, with no game data.
local log=print
local f=assert(io.open("tests/ui_interaction.lua"))
local src=f:read("*a") f:close()
local start=assert(string.find(src,"local log=print",1,true))
local stop=assert(string.find(src,"local function click(label",1,true))
local prepare=assert(loadstring(string.sub(src,start,stop-1).." return frames,call,run"))
local frames,call,run=prepare()
local originalTexture=UIParent.CreateTexture
function UIParent:CreateTexture(name,layer)
    local t=originalTexture(self,name,layer)
    function t:SetTexture(path) self.path=path end
    function t:GetTexture() return self.path end
    return t
end
DFUI:InitTempDB()
local I=DFUI.Interaction
local E,B=I.editor,I.binding
GameTooltip=CreateFrame()
GameTooltip.AddLine=noop
local cursorX,cursorY,combat,shift=0,0,false,false
function GetCursorPosition() return cursorX,cursorY end
function UnitAffectingCombat() return combat end
function IsShiftKeyDown() return shift end
IsAltKeyDown=noop IsControlKeyDown=noop
function GetCVar(k) return k=="gxResolution" and "1280x768" or "1" end
local function fireEvent(frame,name,value)
    event=name call(frame,"OnEvent",value) event=nil
end
local function newFrame(name,x,y,w,h)
    local p=CreateFrame("Frame",name,UIParent)
    p:SetWidth(w) p:SetHeight(h)
    function p:SetPoint(a,parent,c,l,t) self.pt={a,parent,c,l,t} self.x,self.y=l,t end
    function p:GetNumPoints() return 1 end
    function p:GetPoint(i) return unpack(self.pt) end
    function p:GetLeft() return self.x end
    function p:GetRight() return self.x+self.width end
    function p:GetTop() return 768/self:GetScale()+self.y end
    function p:GetBottom() return self:GetTop()-self.height end
    p:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-y)
    return p
end
local function spatial(f)
        local function fraction(p,neg,pos)
            if string.find(p,neg) then return 0 end
            if string.find(p,pos) then return 1 end
            return .5
        end
        function f:GetLeft()
            local w=DFUI:GetScreenSizeFor(self)
            return self.x+fraction(self.pt[1],"LEFT","RIGHT")*(w-self.width)
        end
        function f:GetTop()
            local _,h=DFUI:GetScreenSizeFor(self)
            return self.y+h-fraction(self.pt[1],"TOP","BOTTOM")*(h-self.height)
        end
        function f:GetRight() return self:GetLeft()+self.width end
        return f
    end
    local function near(u,v) assert(math.abs(u-v)<.001,tostring(u).." ~= "..tostring(v)) end

local function frame(name,x,y,w,h)
    local f=spatial(newFrame(name,x,y,w,h))
    function f:SetAlpha(n) self.opacity=n end
    function f:GetAlpha() return self.opacity or 1 end
    return f
end
DFUI_CUR_PROFILE={} DFUI_FRAMEPOS={}
local db=DFUI.tempDB.Raid
-- Reopen the original 82 x 32 enhanced layout with its extra group gutters.
db.dragon=false db.powerSize=4 db.nameSize=11
db.enabled=true db.partyMode=false db.headers=true db.rows=10 db.gap=2 db.width=82 db.height=32
local R=DFUI.Raid
R.raidRoot=frame("DFUIRaidFrame",43,151,24,16)
R.partyRoot=frame("DFUIPartyGrid",43,151,24,16)
R.raidRoot:Hide() R.partyRoot:Hide()
function DFUI.ShowRaidPreview() error("should not touch live raid roster") end
function DFUI.HideRaidPreview() error("should not touch live raid roster") end
local p=frame("PlayerFrame",142,441,180,62)
local mates={}
for i=1,4 do
    local a=frame("PartyMemberFrame"..i,20+3*i,40+i*60,125,42)
    a:Hide()
    mates[i]=a
end
local bar=frame("DFUI_MainBar",361,680,498,36)
local left=frame("MultiBarBottomLeft",361,625,498,36)
DFUI.mainBar=bar
DFUI.PreviewBarLayout={}
local function simulate(f)
    DFUI.PreviewBarLayout[f]=function(s,g,k)
        local n=DFUI.BarLayouts[k].cols
        f:SetScale(s) f:SetWidth((36+g)*n-g) f:SetHeight((36+g)*12/n-g)
    end
end
simulate(bar) simulate(left)
local first=table.getn(frames)
run("Frames")
fireEvent(frames[first+1],"PLAYER_ENTERING_WORLD")
local function click(b) assert(b:IsShown()) call(b,"OnClick","LeftButton") end
local function open() I:Open("editor") assert(I.mode==E) end
local function clean()
    local n,b,m=E:Check()
    assert(n==0 and not b and not m and not E.history[1])
end
local function checkOriginal()
    for i=1,4 do near(mates[i]:GetLeft(),20+3*i) near(mates[i]:GetTop(),768-40-i*60) end
    near(p:GetLeft(),142)
end
-- Exercise sequences that are easy to miss when testing each control alone.
-- These cases share only mock frames, never the client's saved variables.
do
    local oldParty,oldRaid=GetNumPartyMembers,GetNumRaidMembers
    local profile=DFUI_CUR_PROFILE
    local saved={roster="party",raidSize=40}
    DFUI_CUR_PROFILE={__editPreview=saved}
    GetNumPartyMembers=function() return 1 end
    R.root=R.raidRoot R.root:Show()
    R.grid=CreateFrame("Frame",nil,R.root)
    R.toggle=CreateFrame("Button",nil,R.root)
    R.active=true
    do
        local f=mates[1]
        local pet=frame("PartyMemberFrame1PetFrame",43,141,70,12)
        function f:EnableMouse(on) self.mouse=on end
        function f:IsMouseEnabled() return self.mouse end
        pet.EnableMouse,pet.IsMouseEnabled=f.EnableMouse,f.IsMouseEnabled
        pet:EnableMouse(true) pet:SetAlpha(.82)
        f:Show() f:EnableMouse(true) f:SetAlpha(.63)
        GetNumRaidMembers=function() return 2 end
        open()
        assert(f:GetAlpha()==0 and not f:IsMouseEnabled(),"transparent party frame accepts mouse")
        assert(pet:GetAlpha()==0 and not pet:IsMouseEnabled() and DFUI.editorHidesParty)
        assert(E.previewLabel:GetText()==DFUI.L("模拟成员不可选中"))
        local box=E.byId.DFUIRaidFrame.box
        local a=E.byId.DFUIRaidFrame
        db.dragon=true
        E:UpdateTeam(a) E:Draw(a)
        assert(a.plan.dragon and box.cells[1].role:IsShown() and box.cells[1].name:GetWidth()==a.plan.w-18)
        db.dragon=false
        E:UpdateTeam(a) E:Draw(a)
        assert(not a.plan.dragon and not box.cells[1].role:IsShown())
        call(box,"OnMouseDown","LeftButton")
        assert(E.drag)
        cursorX,cursorY=cursorX+45,cursorY-34
        E:Drag()
        assert(E.drag.moved)
        GetNumRaidMembers=function() return 0 end
        E:RosterChanged()
        fireEvent(I.root,"PLAYER_REGEN_DISABLED")
        call(box,"OnMouseUp","LeftButton")
        assert(not I.mode and not E.drag and not I.root:IsShown() and not box:IsVisible())
        assert(f:GetAlpha()==.63 and f:IsMouseEnabled() and not R.editorMuted)
        assert(pet:GetAlpha()==.82 and pet:IsMouseEnabled() and not DFUI.editorHidesParty)
        assert(not E.paused and not next(DFUI_FRAMEPOS))
        cursorX,cursorY=0,0
        fireEvent(I.root,"PLAYER_REGEN_ENABLED")
        assert(not I.mode)
        f:EnableMouse(false)
        open() E:Raid(10) E:Party(true,true)
        assert(E.byId.PartyMemberFrame1.box.example:IsVisible() and f:GetAlpha()==0)
        I:Close()
        assert(not f:IsMouseEnabled() and f:GetAlpha()==.63)
        f:Hide() f:SetAlpha(1) f:EnableMouse(true)
        PartyMemberFrame1PetFrame=nil
        for _,phase in ipairs({"slide","trial","exit","clean"}) do
            open() E:Raid(10)
            if phase=="slide" then
                E:BeginSlide(E.sliders[1],true) E:Slide(85)
                assert(E.slide and E.prefs.Raid.width==85)
            elseif phase=="trial" then
                local layout=E:CopyLayout()
                layout.options.Raid.width=90
                E:TryLayout(layout,"preview")
                assert(E.trial)
            elseif phase=="exit" then
                E:Key("RIGHT") E:Exit()
                assert(E.page=="exit")
            else E:Preview(true) end
            combat=true
            fireEvent(I.root,"PLAYER_REGEN_DISABLED")
            assert(not I.mode and not E.drag and not E.slide and not E.trial and not E.shield:IsVisible())
            assert(not R.editorMuted and not DFUI.editorHidesParty and db.width==82 and not next(DFUI_FRAMEPOS))
            I:Open("editor") assert(not I.mode)
            combat=false
            fireEvent(I.root,"PLAYER_REGEN_ENABLED")
            assert(not I.mode)
            E.paused=nil
        end
        open() E:Raid(10) E:Key("RIGHT")
        local copy=E.CopyLayout
        E.CopyLayout=function() error("interrupted draft") end
        local ok,reason=pcall(fireEvent,I.root,"PLAYER_REGEN_DISABLED")
        E.CopyLayout=copy event=nil
        assert(not ok and string.find(reason,"interrupted draft",1,true))
        assert(not I.mode and not I.root:IsShown() and not R.editorMuted and not DFUI.editorHidesParty,
            "draft error blocked combat cleanup")
        assert(not next(DFUI_FRAMEPOS) and f:IsMouseEnabled())
        open() E:Raid(10)
        local layout=R.Layout
        R.layoutPending=true
        R.Layout=function() error("interrupted roster") end
        ok,reason=pcall(fireEvent,I.root,"PLAYER_REGEN_DISABLED")
        R.Layout=layout event=nil
        assert(not ok and string.find(reason,"interrupted roster",1,true))
        assert(not I.mode and not R.editorMuted and R.layoutPending and not E.items and f:IsMouseEnabled()
            and not DFUI.editorHidesParty,"roster error blocked combat cleanup")
        R.layoutPending=nil
        log("PASS: combat interruption during drag, slider, proposal, confirmation, clean preview and failed draft or rebind")
    end
    for _,pair in ipairs({{2,10},{10,10},{11,20},{20,20},{21,25},{25,25},{26,40},{40,40}}) do
        GetNumRaidMembers=function() return pair[1] end
        open()
        local raid=E.byId.DFUIRaidFrame
        assert(not E.party and E.raid==pair[2] and raid.box:IsShown())
        assert(not R.grid:IsShown() and not R.toggle:IsShown())
        E:Preview(true)
        assert(R.grid:IsShown() and R.toggle:IsShown())
        E:Preview(false)
        assert(not R.grid:IsShown() and not R.toggle:IsShown())
        call(raid.box,"OnMouseDown","LeftButton")
        assert(E.drag and E.selected==raid)
        E:EndDrag(true)
        E:Party(true,true)
        assert(E.party and E.selected.party and not raid.box:IsShown())
        assert(not R.grid:IsShown())
        if pair[1]==2 then fireEvent(I.root,"PLAYER_REGEN_DISABLED") else I:Close() end
        assert(not I.mode and R.grid:IsShown() and R.toggle:IsShown())
        assert(saved.roster=="party" and saved.raidSize==40)
    end
    saved.roster="raid"
    GetNumRaidMembers=function() return 0 end
    open() assert(E.party and E.raid==0 and saved.roster=="raid") I:Close()
    saved.roster="off"
    GetNumRaidMembers=function() return 2 end
    open() assert(not E.party and E.raid==0 and E.byId.DFUIRaidFrame.box:IsShown()) I:Close()
    R.root:Hide() R.root=nil
    R.grid,R.toggle,R.active,R.editorMuted=nil,nil,nil,nil
    GetNumPartyMembers,GetNumRaidMembers=oldParty,oldRaid
    DFUI_CUR_PROFILE=profile
    log("PASS: live party and raid routing, drag, manual switch and saved preview preferences")
end
do
    local profile=DFUI_CUR_PROFILE
    DFUI_CUR_PROFILE={}
    open() E:Party(true,true)
    E.meta.locks.PartyMemberFrame3=true
    E:PartyStyle(true)
    assert(not E.prefs.Raid.partyMode and not E.history[1])
    E.meta.locks.PartyMemberFrame3=nil
    E:PartyStyle(true)
    local grid=E.byId.DFUIPartyGrid
    E:Select(E.byId.PartyMemberFrame1)
    assert(E.selected==grid and grid.box:IsShown())
    click(E.expand) click(E.listToggle)
    assert(E.list:IsVisible())
    E.search:SetText("队友") E.offset=8 E:Filter()
    assert(E.total==1 and E.rows[1].item==grid and E.offset==0)
    click(E.rows[1])
    assert(not E.list:IsVisible() and E.selected==grid and grid.box:IsVisible())
    E.search:SetText("")
    E.meta.locks[grid.id]=true E:PartyStyle(false)
    assert(E.prefs.Raid.partyMode)
    E.meta.locks[grid.id]=nil
    E:TeamStep("pets",true)
    E:ChooseRaid(40,true) E:Undo()
    assert(E.party and E.selected==grid)
    E:Undo(true)
    assert(not E.party and E.raid==40 and not E.selected)
    E:ChooseRaid(0)
    click(E.listToggle) E.search:SetText("团队框体") E:Filter()
    local raidRow
    for _,row in ipairs(E.rows) do
        if row:IsVisible() and row.item==E.byId.DFUIRaidFrame then raidRow=row end
    end
    click(assert(raidRow))
    assert(E.raid==40 and table.getn(E.selected.plan.cells)==40)
    assert(DFUI_CUR_PROFILE.__editPreview.roster=="off")
    I:Close() checkOriginal()
    open() E:Preview(true)
    mates[1]:SetPoint("TOPLEFT",UIParent,"TOPLEFT",101,-205) mates[1]:Show()
    E:RosterChanged()
    assert(not E.boxes[mates[1]]:IsVisible())
    E:Key("ESCAPE")
    local member=E.byId.PartyMemberFrame1
    near(member.x,101) near(member.y,205)
    assert(member.box:IsVisible()) clean()
    I:Close()
    mates[1]:Hide() mates[1]:SetPoint("TOPLEFT",UIParent,"TOPLEFT",23,-100)
    DFUI_CUR_PROFILE=profile
    log("PASS: party locks, visible list entry, roster context on redo and remembered raid size")
end
do
    for i,v in ipairs(mates) do v:SetPoint("TOPLEFT",UIParent,"TOPLEFT",20,-(100+(i-1)*45)) end
    open() E:Party(true,true)
    for _,member in ipairs(mates) do
        local visual=E.boxes[member].example
        assert(not member:IsVisible() and visual:IsVisible() and visual.art.used==4 and visual.labels.used==2)
    end
    E:TeamStep("partyScale",130)
    local list,h,gap=E:RowInfo()
    assert(not h and gap==3)
    for i=2,4 do near(list[i].y-list[i-1].y-list[i-1].h,3) end
    E:Change(1080,100)
    E:TeamStep("horizontal",true)
    local r=E:PartyBounds()
    assert(r.x+r.w<=E.sw+.01)
    list,h,gap=E:RowInfo()
    assert(h and gap==3)
    I:Close()
    -- A single-slot edit temporarily detaches the stock child. Restoring its
    -- parent must release the child and leave no new position to save.
    mates[2]:SetPoint("TOPLEFT",mates[1],"BOTTOMLEFT",0,-10)
    open() E:Party(true,true) click(E.minor)
    E:Key("RIGHT") E:Restore(E.selected)
    local n,bad,m=E:Check()
    assert(n==0 and not bad and not m and mates[2].pt[2]==mates[1])
    I:Close()
    for i,v in ipairs(mates) do v:SetPoint("TOPLEFT",UIParent,"TOPLEFT",20+3*i,-40-i*60) end
    checkOriginal()
    open() E:Party(true,true)
    E.meta.locks.PartyMemberFrame3=true
    E:TeamStep("horizontal",true) E:TeamStep("partyScale",130)
    checkOriginal() assert(not E.history[1])
    E.meta.locks.PartyMemberFrame3=nil
    E:PartyStyle(true) E:Undo()
    assert(E.selected.party and not E.prefs.Raid.partyMode)
    E:Undo(true)
    assert(E.selected.id=="DFUIPartyGrid" and E.selected.box:IsShown())
    I:Close()
    log("PASS deep: party gap, edge translation, chained restore, lock and style redo")
end
do
    local function unchanged()
        local n,bad,m=E:Check()
        assert(n==0 and not bad and not m)
    end
    open() E:Raid(40)
    local a=E.selected
    E:BeginSlide(E.sliders[1],true) E:Slide(85)
    assert(a.box.displayed.w==85 and db.width==82)
    E:EndSlide(true) unchanged()
    E:TeamStep("width",93)
    assert(not E:HasOptions(E.byId.DFUIPartyGrid))
    E:Restore(a) unchanged()
    E:TeamStep("width",91) E:TeamStep("width",82) unchanged()
    E:Key("RIGHT") E:Party(true,true) E:Undo()
    assert(E.selected==a and E.raid==40 and not E.party)
    E.meta.locks.DFUIRaidFrame=true E.original.locks.DFUIRaidFrame=true
    local layout=E:CopyLayout()
    layout.options.Raid.width=93
    E:TryLayout(layout,"locked")
    assert(not E.trial and E.prefs.Raid.width==82)
    I:Close()
    db.partyMode=true db.pets=true db.headers=false
    R.root=R.raidRoot R.root:Show()
    local oldParty,oldRaid=GetNumPartyMembers,GetNumRaidMembers
    GetNumPartyMembers=function() return 4 end
    GetNumRaidMembers=function() return 0 end
    open()
    local box=E.byId.DFUIRaidFrame.box
    call(box,"OnMouseDown","LeftButton") call(box,"OnMouseUp","LeftButton")
    assert(E.party and E.raid==0 and E.selected.id=="DFUIPartyGrid")
    local old=R:Plan(db,R:SampleGroups(5,true),db.compact,db.headers)
    near(E.selected.plan.width,old.width) near(E.selected.plan.height,old.height)
    E:TeamStep("width",96) E:TeamStep("width",82) unchanged()
    E:Raid(20) E:TeamStep("headers",true)
    E:Party(true,true) E:Restore(E.selected)
    assert(not E:TeamDB(E.selected).headers)
    E:Raid(20) assert(E:TeamDB(E.selected).headers)
    I:Close()
    R.root:Hide() R.root=nil
    GetNumPartyMembers,GetNumRaidMembers=oldParty,oldRaid
    DFUI_FRAMEPOS.DFUIRaidFrame={point="TOPLEFT",ox=43,oy=-151}
    open() E:Raid(10) E:Change(80,180) E:Commit()
    assert(not I.mode and not E:PartyOptions().petLane)
    near(DFUI_FRAMEPOS.DFUIPartyGrid.ox,43) near(DFUI_FRAMEPOS.DFUIPartyGrid.oy,-151)
    near(DFUI_FRAMEPOS.DFUIRaidFrame.ox,80) near(DFUI_FRAMEPOS.DFUIRaidFrame.oy,-180)
    R.raidRoot:SetPoint("TOPLEFT",UIParent,"TOPLEFT",43,-151)
    DFUI_FRAMEPOS={} DFUI_CUR_PROFILE={}
    db.pets=false db.headers=true
    open() E:Party(true,true) E:TeamStep("pets",true)
    local w=E.selected.plan.width
    E:Commit() assert(not I.mode)
    local live=setmetatable(E:PartyOptions(),{__index=db})
    assert(live.petLane and db.pets)
    near(R:Plan(live,R:SampleGroups(5,true),db.compact,db.headers).width,w)
    DFUI_FRAMEPOS={} DFUI_CUR_PROFILE={}
    db.partyMode=false db.pets=false
    log("PASS deep: live party routing, raid anchors, pet placement, locks and preview history")
end
open()
clean()
assert(E.party and E.raid==0 and not E.selected and not next(DFUI_CUR_PROFILE))
click(E.choices[3]) assert(not E.party)
I:Close() open() assert(not E.party and E.raid==0)
click(E.choices[3]) assert(E.party and not E.selected)
I:Close() open() assert(E.party and not E.selected) clean()
local a=E.byId.PartyMemberFrame2
assert(a.box:IsShown())
call(a.box,"OnMouseDown","LeftButton") call(a.box,"OnMouseUp","LeftButton")
assert(E.tools:GetHeight()==58 and E.selected==a and E.expand:IsShown())
assert(not E.snapCheck:IsShown() and E.position:IsShown())
assert(E.previewButton.x+E.previewButton:GetWidth()<=E.back.x)
E:Key("RIGHT")
for i=1,4 do near(mates[i]:GetLeft(),21+i*3) end
E:Undo() checkOriginal()
click(E.minor) assert(E.single)
E:Key("UP")
for i=1,4 do near(mates[i]:GetTop(),768-40-i*60+(i==2 and 1 or 0)) end
E:Undo() checkOriginal()
click(E.minor) assert(not E.single)
click(E.pick[2][2])
local list,h,gap=E:RowInfo()
assert(h and gap==8)
click(E.sliders[2].more)
list,h,gap=E:RowInfo() assert(gap==9)
E:Undo() E:Undo() checkOriginal()
click(E.sliders[1].more) near(mates[4]:GetScale(),1.01)
E:Undo() near(mates[4]:GetScale(),1)
E.meta.locks.PartyMemberFrame4=true
E:Key("LEFT") checkOriginal()
E.meta.locks.PartyMemberFrame4=nil
click(E.pick[1][2])
assert(E.party and E.selected.virtual and E.prefs.Raid.partyMode and not db.partyMode)
assert(table.getn(E.selected.plan.cells)==5)
E:SetEditTab("排列")
local teamRows=E.inspector.team.rows
click(teamRows[5].btn) assert(table.getn(E.selected.plan.cells)==7 and not db.pets)
E:SetEditTab("基础")
click(E.sliders[1].more)
assert(E.selected.plan.w==83 and E.prefs.Raid.width==82)
E:Key("RIGHT")
click(E.expand) click(E.choices[4])
assert(E.raid==20 and not E.party and not E.selected)
for j,n in ipairs({10,20,25,40}) do
    assert(E.raidSize:IsShown())
    E.raidSize:StepChoice(j==1 and -1 or 1)
    local team=E.byId.DFUIRaidFrame
    assert(E.raid==n and table.getn(team.plan.cells)==n)
    near(team.w,math.ceil(n/10)*87-5)
    near(team.h,368)
end
local team=E.byId.DFUIRaidFrame
E:Select(team)
assert(E:SizeRow().def[1]=="scale")
local originalScale=E:TeamDB(team).scale
E:Wheel(team,-1)
near(E:TeamDB(team).scale,originalScale-.05)
E:Undo()
near(E:TeamDB(team).scale,originalScale)
assert(E:TeamConflict(team,team)=="玩家框体")
E:FitTeam()
assert(E.trial and E.trial.kind=="team" and not E:TeamConflict(team,team))
near(team.h,182) near(team.w,691)
click(E.decline) near(team.h,368)
E:FitTeam() click(E.accept) near(team.h,182)
E:Undo() near(team.h,368)
click(E.pick[1][3]) assert(E.raid==25)
click(E.sliders[1].more) near(team.plan.w,83)
assert(db.width==82 and db.rows==10)
E:SetEditTab("排列") assert(E.inspector.team:IsVisible())
click(teamRows[3].btn)
assert(team.plan.h==12 and team.plan.rows==40 and not team.plan.power)
E:Undo() assert(team.plan.h==32)
E:Preview(true) assert(not team.box:IsShown() and mates[1]:GetAlpha()==1)
E:Key("ESCAPE") assert(team.box:IsShown())
I:Close()
checkOriginal()
assert(not next(DFUI_FRAMEPOS) and not DFUI_CUR_PROFILE.__layouts)
assert(DFUI_CUR_PROFILE.__editPreview.roster=="raid" and DFUI_CUR_PROFILE.__editPreview.raidSize==25)
assert(not db.partyMode and not db.pets and db.width==82)
log("PASS: party rigid movement, single slot, style, pets, 10/20/25/40, fit, cancel and compact")
open()
assert(E.raid==25 and not E.party and not E.selected)
click(E.choices[4]) assert(E.raid==0 and not E.party)
I:Close() open() assert(E.raid==0 and not E.party)
click(E.choices[4]) assert(E.raid==25) clean()
E:Select(E.byId.DFUIRaidFrame)
click(E.sliders[1].more)
local live=db.width
db.width=91 E:Commit() assert(I.mode==E and db.width==91)
db.width=live
fireEvent(I.root,"PLAYER_REGEN_DISABLED")
assert(not I.mode and E.paused and db.width==82 and mates[2]:GetAlpha()==1)
open()
assert(E.raid==25 and not E.party)
click(E.layoutButton) click(E.actions[1].btn)
assert(E.prefs.Raid.width==83)
E:Commit() assert(not I.mode and db.width==83 and not next(DFUI_FRAMEPOS))
local oldHide=db.hideParty
db.hideParty=false
open() E:Party(true,true) click(E.pick[1][2])
assert(E.prefs.Raid.hideParty==false)
click(E.sliders[1].less)
E:Change(75,90) E:Commit()
assert(not I.mode and db.width==83 and db.partyMode and db.hideParty==false)
db.hideParty=oldHide
near(DFUI_FRAMEPOS.DFUIPartyGrid.ox,75)
assert(not DFUI_FRAMEPOS.DFUIRaidFrame)
assert(E:PartyOptions().width==81)
open() E:Party(true,true) near(E.selected.plan.w,81)
E:Raid(40) near(E.selected.plan.w,83)
I:Close()
log("PASS: external conflict, combat resume, independent raid and party saves, reopen")
do
    local savedHeaders,savedWidth=db.headers,E:PartyOptions().width
    open() E:Raid(10)
    assert(E.prefs.Raid.groupSortBy=="姓名" and not E:MergeOptions({Raid={groupSortBy="bad"}}))
    E:TeamStep("groupSortBy","团队名单")
    E:TeamStep("combineGroups",true) E:TeamStep("sortBy","姓名")
    assert(E:HasOptions(E.selected) and not E:MergeOptions({Raid={sortBy="unknown"}}))
    E:Restore(E.selected)
    assert(not E:HasOptions(E.selected) and E.prefs.Raid.sortBy=="职责" and E.prefs.Raid.groupSortBy=="姓名")
    E:TeamStep("groupSortBy","团队名单")
    E:TeamStep("combineGroups",true) E:TeamStep("sortBy","姓名")
    E:Commit()
    assert(not I.mode and db.combineGroups and db.sortBy=="姓名" and db.headers==savedHeaders)
    open() E:Party(true,true)
    assert(E:PartyOptions().width==savedWidth and E.selected.plan.cells[2].member.name=="成员2")
    E:Raid(10)
    assert(E.selected.plan.cells[2].member.name=="成员10")
    E:TeamStep("sortBy","职责") E:TeamStep("combineGroups",false)
    assert(E.prefs.Raid.groupSortBy=="团队名单" and E.selected.plan.cells[6].member.name=="成员6")
    E:TeamStep("groupSortBy","姓名")
    assert(E.selected.plan.cells[6].member.name=="成员10")
    E:Commit()
    assert(not I.mode and not db.combineGroups and db.sortBy=="职责" and db.headers==savedHeaders)
    log("PASS: raid sort restore, commit, reopen, independent party and saved title")
end
open()
local m=E.byId.DFUI_MainBar
E:Select(m)
for i=1,6 do
    local horiz=i<=3
    click(E.pick[1][horiz and 1 or 2])
    click(E.pick[2][horiz and i or 7-i])
    assert(m.grid==i and DFUI.BarLayouts[i].cols*DFUI.BarLayouts[i].rows==12)
    near(m.y+m.h,716) near(m.x+m.w/2,610)
    near(left.y,-625)
end
click(E.sliders[1].more)
near(m.value,37/36)
local old=DFUI.tempDB.Bars.showGryphoon
click(E.decor) assert(E.prefs.Bars.showGryphoon~=old and old==DFUI.tempDB.Bars.showGryphoon)
I:Close() near(bar:GetScale(),1)
do
    local saved=DFUI_CUR_PROFILE.__presets
    local name=DFUI_CUR_PROFILE[UnitName("player")] or "Default"
    DFUI_CUR_PROFILE.__presets={[name]={plainBar=true,autoBar=true}}
    open() E:Select(E.byId.DFUI_MainBar)
    assert(not E.prefs.Bars.showGryphoon and not E.decor:GetChecked())
    click(E.decor) I:Close()
    assert(DFUI.Presets:State().plainBar and DFUI.tempDB.Bars.showGryphoon)
    open() E:Select(E.byId.DFUI_MainBar)
    click(E.decor)
    local oldTrigger,attempts=DFUI.TriggerCallback,0
    function DFUI:TriggerCallback(key,value)
        if key=="Bars_showGryphoon_changed" then
            attempts=attempts+1
            return attempts>1
        end
        return oldTrigger(self,key,value)
    end
    E:Commit()
    DFUI.TriggerCallback=oldTrigger
    assert(attempts==2 and DFUI.tempDB.Bars.showGryphoon and DFUI.Presets:State().plainBar)
    assert(DFUI.Presets:State().autoBar and not DFUI:ControlValue("Bars","showGryphoon"))
    if I.mode then I:Close() end
    DFUI_CUR_PROFILE.__presets=saved
end
log("PASS: six grid choices, single step, preserved custom neighbour, staged decoration")
local count=0
for i,v in ipairs(mates) do
    v:SetWidth(120) v:SetHeight(53)
    v:SetPoint("TOPLEFT",UIParent,"TOPLEFT",23,-(100+(i-1)*63))
end
for _,spec in ipairs({{"1366x768",1},{"1920x1080",.8},{"2560x1440",.87},{"3440x1440",.64}}) do
    GetCVar=function(k) return k=="gxResolution" and spec[1] or k=="uiScale" and tostring(spec[2]) or "1" end
    for j=7,15 do
        DFUI.tempDB["GUI-Dragonflight"].guiFontScale=j/10
        -- Settings text scales independently of the unit's 11-point name and raid scale.
        for _,policy in ipairs({"完整优先","姓名优先"}) do
            local config={buffLayout=policy,buffs=true,dispel=true}
            for _,scale in ipairs({.8,1,1.2}) do
                local effective=scale*spec[2]
                local plan=R:IndicatorPlan(64,12,10,nil,true,3,6,config)
                assert(plan.count==(policy=="完整优先" and 6 or 1))
                local x=R:BuffPoint(plan,plan.cols)
                assert((x+plan.size)*effective<=58*effective and plan.x>=30)
                if plan.count==1 then assert(plan.width>=20 and plan.x>=x+plan.size+1) end
            end
        end
        open()
        E:Party(true,true)
        assert(E.quick:GetHeight()<=E.sh and E.quick.x>=0)
        click(E.pick[1][1])
        for _,v in ipairs(mates) do
            local sample=E.boxes[v].example
            assert(sample:IsVisible() and sample.art.used==4 and sample.labels.used==2)
            local k=sample.art[2]:GetWidth()/120
            assert(k>0)
            near(sample.art[1]:GetWidth(),37*k) near(sample.art[2]:GetHeight(),49*k)
            near(sample.art[3].x,45*k) near(sample.art[3].y,-19*k)
            near(sample.art[4].x,41*k) near(sample.art[4].y,-30*k)
            near(sample.labels[1].x,46*k) near(sample.labels[1].y,-DFUI.PartyArt.nameY*k)
        end
        E:Undo() clean()
        E:Raid(40)
        assert(E.quick.x+E.quick:GetWidth()<=E.sw and -E.quick.y+E.quick:GetHeight()<=E.sh)
        E:SetEditTab("排列")
        click(teamRows[5].more)
        assert(E.prefs.Raid.groupSortBy=="团队名单" and db.groupSortBy=="姓名")
        click(teamRows[5].more)
        assert(E.prefs.Raid.groupSortBy=="职责" and E.prefs.Raid.sortBy=="职责")
        E:Panel(nil)
        E:Undo() E:Undo() clean()
        E:TeamStep("combineGroups",true)
        assert(E.prefs.Raid.combineGroups and not db.combineGroups and not next(E.selected.plan.titles))
        E:SetEditTab("排列")
        click(teamRows[5].more)
        assert(E.prefs.Raid.sortBy=="小队" and db.sortBy=="职责")
        click(teamRows[5].more)
        assert(E.prefs.Raid.sortBy=="姓名" and E.selected.plan.cells[2].member.name=="成员10")
        E:Panel(nil)
        E:Undo() E:Undo() E:Undo() clean()
        E:Key("RIGHT") E:Undo() clean()
        I:Close() count=count+1
    end
end
log("PASS roster matrix",GetLocale(),count)

-- Exercise the actual six layouts and both sets of twelve main-bar buttons.
do
    local f=assert(io.open("modules/bars/bars.lua"))
    local src=f:read("*a") f:close()
    local start=assert(string.find(src,"DFUI.PreviewBarLayout = {}",1,true))
    local stop=assert(string.find(src,"callbacks.gryphoonScale =",start,true))
    local init=assert(loadstring("return function(bg) local Setup,callbacks={layouts=DFUI.BarLayouts},{mainBarBG=bg}\n"..
        string.sub(src,start,stop-1).."\nend"))()
    DFUI.actionBarFrame=CreateFrame()
    local keys={"ActionButton","BonusActionButton","MultiBarBottomLeftButton","MultiBarBottomRightButton","MultiBarLeftButton","MultiBarRightButton"}
    for _,k in ipairs(keys) do
        for i=1,12 do
            local b=frame(k..i,0,0,36,36)
            b:SetID(i) b:SetScript("OnClick",noop)
        end
    end
    MultiBarBottomRight=frame("MultiBarBottomRight",0,0,498,36)
    MultiBarLeft=frame("MultiBarLeft",0,0,36,498)
    MultiBarRight=frame("MultiBarRight",0,0,36,498)
    local backgroundGrid
    init(function(show,grid)
        assert(show==DFUI.tempDB.Bars.mainBarBG)
        backgroundGrid=grid
    end)
    for grid,layout in ipairs(DFUI.BarLayouts) do
        for j,owner in ipairs({bar,bar,left,MultiBarBottomRight,MultiBarLeft,MultiBarRight}) do
            DFUI.PreviewBarLayout[owner](1,4,grid)
            assert(backgroundGrid==grid)
            for i=1,12 do
                local button=_G[keys[j]..i]
                local seq=j>4 and 12-i or i-1
                assert(button:GetID()==i and button:GetScript("OnClick")==noop)
                near(button.pt[4],math.mod(seq,layout.cols)*40)
                near(button.pt[5],math.floor(seq/layout.cols)*40)
            end
        end
    end
    log("PASS: 432 production main, bonus, bottom and reversed side button placements, IDs and scripts")
    MultiBarBottomRight=nil MultiBarLeft=nil MultiBarRight=nil
    DFUI.PreviewBarLayout[bar](1,6,1)
    DFUI.PreviewBarLayout[left](1,6,1)
end
do
    local mode="1366x768"
    GetCVar=function(k) return k=="gxResolution" and mode or "1" end
    DFUI_CUR_PROFILE={} DFUI_FRAMEPOS={}
    for _,b in ipairs({bar,left}) do
        local id=b:GetName()
        local pos=DFUI:CopyFramePos(DFUI.defaultFramePos[id])
        DFUI_FRAMEPOS[id]=pos
        DFUI:ApplyFramePos(b,pos)
    end
    local previous=left:GetTop()
    DFUI.freshLayout=DFUI_FRAMEPOS
    open()
    E:Select(E.byId.DFUI_MainBar)
    click(E.pick[2][2])
    near(left:GetTop(),previous+42)
    E:BarGrid(3) near(left:GetTop(),previous+84)
    E:BarGrid(1) near(left:GetTop(),previous)
    E:Undo() E:Undo() E:Undo() near(left:GetTop(),previous)
    E:Key("DOWN") E:Restore(E.selected) near(left:GetTop(),previous)
    E:BarGrid(2) E:Restore(E.selected) near(left:GetTop(),previous)
    E:BarGrid(2)
    E:Select(E.byId.MultiBarBottomLeft) E:Key("UP")
    local pinned=left:GetTop()
    E:Select(E.byId.DFUI_MainBar) E:BarGrid(3)
    near(left:GetTop(),pinned)
    I:Close()
    open() E:Select(E.byId.DFUI_MainBar)
    E:Key("RIGHT")
    mode="3440x1440"
    E:Viewport()
    E:Undo() clean()
    E:Undo(true)
    assert(E:Check()==1)
    I:Close() near(left:GetTop(),previous)
    DFUI.freshLayout=nil
    open() E:Select(E.byId.DFUI_MainBar)
    click(E.pick[2][2]) near(left:GetTop(),previous)
    I:Close()
    log("PASS: default-only reflow, lookalike old coordinates protected, viewport rebasing")
end
-- A saved layout with three bars spaced 42 UI units apart. All frames are mocks.
do
    local upper=frame("MultiBarBottomRight",0,0,498,36)
    simulate(upper)
    GetCVar=function(k) return k=="gxResolution" and "2560x1440" or k=="uiScale" and ".87" or "1" end
    local function seat(f,y)
        local pos={point="BOTTOM",ox=0,oy=y}
        DFUI_FRAMEPOS[f:GetName()]=pos DFUI:ApplyFramePos(f,pos)
    end
    seat(bar,32) seat(left,74) seat(upper,116)
    p:SetWidth(232) p:SetHeight(100)
    p:SetPoint("LEFT",UIParent,"LEFT",330,-138)
    open() E:Select(E.byId.PlayerFrame)
    local q=E.quick
    assert(q.x+q.width<=E.sw*.43 or q.x>=E.sw*.57 or -q.y+q.height<=E.sh*.39 or -q.y>=E.sh*.72)
    I:Close()
    local stance=frame("DFUI_ShapeshiftBar",0,0,108,28)
    local cast=frame("DFUICastbar",0,0,200,16)
    local swing=frame("DFUIAssistAttackBar",0,0,200,16)
    DFUI.newShapeshiftBar=stance DFUI.castbar=cast
    GetNumShapeshiftForms=function() return 3 end
    seat(stance,156) seat(cast,204) seat(swing,258)
    cast:Hide() swing:Hide()
    local l,u=left:GetTop(),upper:GetTop()
    for rows=2,3 do
        open() E:Select(E.byId.DFUI_MainBar) E:BarGrid(rows)
        near(left:GetTop(),l) near(upper:GetTop(),u)
        assert(E.saveButton.dfDisabled and E.room:IsShown(),"cannot save over another bar")
        E:Commit() assert(I.mode==E)
        click(E.room)
        assert(E.trial and E.trial.kind=="clearance")
        near(left:GetTop(),l+(rows-1)*42) near(upper:GetTop(),u+(rows-1)*42)
        near(cast:GetBottom()-stance:GetTop(),20)
        near(swing:GetBottom()-cast:GetTop(),38)
        assert(not cast:IsShown() and not swing:IsShown())
        click(E.decline)
        near(cast:GetBottom(),204) near(swing:GetBottom(),258)
        near(left:GetTop(),l) near(upper:GetTop(),u)
        assert(E.saveButton.dfDisabled)
        click(E.room) click(E.accept)
        assert(not E.saveButton.dfDisabled)
        E:Undo() assert(E.saveButton.dfDisabled)
        E:Undo() near(left:GetTop(),l) near(upper:GetTop(),u)
        E:Undo(true) E:Undo(true) assert(not E.saveButton.dfDisabled)
        I:Close() near(left:GetTop(),l) near(upper:GetTop(),u)
        assert(DFUI_FRAMEPOS.MultiBarBottomLeft.oy==74)
    end
    open() E:Select(E.byId.DFUI_MainBar)
    E.meta.locks.MultiBarBottomRight=true
    E:BarGrid(2) click(E.room)
    assert(not E.trial and E.saveButton.dfDisabled)
    near(left:GetTop(),l) near(upper:GetTop(),u)
    I:Close()
    log("PASS: custom two/three rows, conflict, fit, reject, accept, undo, redo and locked neighbour")
    open()
    if E.samples[2] then click(E.choices[2]) end
    if E.samples[8] then click(E.choices[8]) end
    local timer=E.byId.DFUIAssistAttackBar
    assert(E:TeamConflict(E.byId.DFUIRaidFrame,timer)==timer.name)
    E:Select(E.byId.DFUI_MainBar)
    local c,s=E.boxes[cast],E.boxes[swing]
    E:Arrange()
    assert(E.trial and c:IsVisible() and not cast:IsShown())
    click(E.decline)
    near(cast:GetBottom(),204) clean()
    E:BarGrid(3)
    assert(not c:IsShown() and not s:IsShown())
    click(E.room)
    assert(E.trial and c:IsShown() and s:IsShown() and not cast:IsShown() and not swing:IsShown())
    E:Key("ESCAPE")
    assert(not E.trial and not c:IsShown() and not s:IsShown())
    near(cast:GetBottom(),204) near(swing:GetBottom(),258)
    click(E.room) click(E.accept)
    near(cast:GetBottom()-stance:GetTop(),20)
    near(swing:GetBottom()-cast:GetTop(),38)
    assert(not c:IsShown() and not s:IsShown() and not E.saveButton.dfDisabled)
    click(E.expand) click(E.choices[2]) click(E.choices[8])
    assert(c:IsShown() and s:IsShown() and not E.saveButton.dfDisabled)
    E:Undo() E:Undo() I:Close()
    near(cast:GetBottom(),204) near(swing:GetBottom(),258)
    log("PASS: reserve hidden timers, reveal only during proposal, restore on Escape and undo")
end
