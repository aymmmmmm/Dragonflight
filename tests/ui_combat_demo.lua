-- Lua 5.0.3, from an isolated addon copy. Use the real slash handler and TOC.
local log=print
DFUI_TEST_TOC=arg[4] or DFUI_TEST_TOC
local file=assert(io.open("tests/ui_interaction.lua"))
local src=file:read("*a")
file:close()
local frames,call=assert(loadstring(string.sub(src,1,assert(string.find(src,"DFUI.gui.Base=",1,true))-1).."\nreturn frames,call"))()
DFUI:InitTempDB()
DFUI.tempDB["GUI-Dragonflight"].guiFontScale=tonumber(arg[2]) or 1
local create=CreateFrame
function CreateFrame(kind,name,parent)
    local f=create(kind,name,parent)
    function f:CreateTexture() return CreateFrame("Texture",nil,self) end
    function f:CreateFontString() return CreateFrame("FontString",nil,self) end
    function f:SetTexture(path) self.path=path end
    function f:GetTexture() return self.path end
    function f:SetTexCoord(...) self.uv=arg end
    function f:SetAlpha(a) self.opacity=a end
    function f:SetVertexColor(...) self.tint=arg end
    function f:UnregisterEvent(k) self[k]=false end
    return f
end
local inCombat=true
function UnitAffectingCombat() return inCombat end
-- Preview failures and channels must not depend on a live character or input.
function UnitIsDeadOrGhost() error("preview queried player life") end
function DFUI_Libs.libpredict:IsRejectedRepeat() error("preview queried live spell attempt") end
local A=DFUI.Assist
local config=DFUI.tempDB.Assist
config.enabled=false
config.masterOn=false
local style=config.targetArrowStyle
local swing=A.AttackBarState
local liveCast,liveAlert,liveAttack=DFUI.castbar,DFUIAssistCombatAlert,A.AttackBarFrame
local active=DFUI.activeScripts and DFUI.activeScripts.CastbarScript
local cmd=assert(SlashCmdList.DFUICOMBATDEMO)
assert(SLASH_DFUICOMBATDEMO1=="/dftest")
cmd("")
assert(not DFUICombatDemo)
inCombat=false
cmd("invalid")
assert(not DFUICombatDemo)
UIParent:SetWidth(1366)
UIParent:SetHeight(768)
cmd("")
local f=assert(DFUICombatDemo)
local function tick(dt) call(f,"OnUpdate",dt) end
local function click(b) call(b,"OnClick") end
local function near(a,b) assert(math.abs(a-b)<.001,tostring(a).." ~= "..tostring(b)) end
do
    -- Exercise the production UTF-8 truncation with a fixed ten-unit glyph.
    local make=UIParent.CreateFontString
    function UIParent:CreateFontString()
        local fs=make(self)
        function fs:GetStringWidth()
            local _,n=string.gsub(self:GetText(),"[^\128-\191]","")
            return 10*n
        end
        return fs
    end
    local line=UIParent:CreateFontString()
    line:SetFont("TestNotice",10,"")
    DFUI.Motion.noticeText(line,"丛林大杂烩特制配方珍藏版",50)
    assert(line:GetText()=="丛林大杂\n烩特制配…",line:GetText())
    DFUI.Motion.noticeText(line,"Winter Crystal",100)
    assert(line:GetText()=="Winter\nCrystal")
    DFUI.Motion.noticeText(line,"Short",100)
    assert(line:GetText()=="Short")
    UIParent.CreateFontString=make
end
assert(f.index==1 and f:IsShown() and f:GetScript("OnUpdate"))
assert(f.once and table.getn(f.motions)==29 and string.find(f.heading:GetText(),"1 / 29",1,true))
click(f.mode)
assert(not f.once and f.index==1 and string.find(f.heading:GetText(),"1 / 4",1,true))
click(f.mode)
assert(f.once and f.index==1)
cmd("") assert(not f:IsShown())
cmd("1")
local first=f.pages[1].banner
tick(.25) near(first.opacity,.5)
tick(1.75) near(first.opacity,1)
tick(.01) near(first.opacity,2.99/3)
click(f.pause)
assert(f.paused and not f:GetScript("OnUpdate"))
click(f.pause)
tick(2.99) assert(f.pages[1].phase==2 and first.opacity==0)
tick(1) near(first.opacity,1)
tick(4) assert(f.pages[1].phase==3 and first.opacity==0)
tick(1.01) assert(not first:IsShown() and first.opacity==0)
click(f.next)
for i,s in ipairs(A.TargetArrowStyles) do
    local arrow=f.pages[2].arrow
    local size,x,y=A.TargetArrowLayout(s.name)
    near(arrow:GetWidth(),size) near(arrow:GetHeight(),size)
    near(arrow.x,x) near(arrow.y,y)
    assert(arrow.dfStyle==s.name and string.find(arrow.path,s.name,1,true))
    local row=f.pages[2].attack
    local fraction=math.mod(f.elapsed,2.6)/2.6
    near(row.bar.uv[2],fraction)
    near(row.bar:GetWidth(),math.max(.1,200*fraction))
    assert(row.bar.spark:IsShown()==(fraction>0 and fraction<1))
    near(row.bar.spark:GetWidth(),3)
    assert(row.border.path==A.AttackBarArt.border and row.bg.path==A.AttackBarArt.background)
    local v=arrow.uv[3]
    tick(.4)
    assert(arrow.uv[3]~=v and arrow.x==x and arrow.y==y)
    tick(3.6)
end
assert(f.index==3)
local hp=f.pages[3].hp
near(hp.absorb.fill.x,120)
tick(2) near(hp.absorb.fill.x,180)
assert(hp.predictCap:IsShown())
tick(2) near(hp.absorb.fill.x,120)
tick(2) assert(hp.absorb.glow:IsShown())
tick(2) near(hp.absorb.fill.x,123)
tick(2.03) near(hp.fill.tint[4],1)
tick(.3) near(hp.fill.tint[4],.82)
cmd("4")
local cast=f.pages[4].cast
for i=1,4 do
    assert(cast.state.mode==(i==4 and "channeling" or "casting"))
    assert(not cast.flashTex:IsShown())
    tick(1)
    near(cast.barTexture:GetWidth(),100)
    local glow=cast.glow.layers
    assert(glow[1].edgeKey==(i==4 and "tail-channel" or "tail-cast") and glow[1]:IsShown())
    assert(glow[1]:GetHeight()<cast.frame:GetHeight() and cast.spark:GetWidth()==3)
    near(cast.spark.opacity,.82)
    near(cast.spark2:GetWidth(),3)
    near(cast.spark2.opacity,.82)
    assert((glow[1].uv[1]>glow[1].uv[2])==(i==2))
    if i==3 then assert(glow[2]:IsShown() and glow[2].uv[1]>glow[2].uv[2]) end
    for _,p in ipairs({.01,.99,1,0,.5}) do
        cast:UpdateBarVisual(p)
        if p==0 or p==1 then
            assert(not glow[1]:IsShown() and not cast.spark:IsShown())
        else
            local span=cast.frame:GetWidth()/(i==3 and 2 or 1)
            local x=(i==2 or i==3) and span*(1-p) or span*p
            near(cast.spark.x,x)
            if i==3 then near(cast.spark2.x,span*(1+p)) end
            assert(glow[1]:GetWidth()<=span*p and glow[1]:GetWidth()<=37)
            assert(glow[1].uv[1]>=0 and glow[1].uv[2]<=1)
        end
    end
    tick(1.25)
    assert(not glow[1]:IsShown() and (not glow[2] or not glow[2]:IsShown()))
    if i==2 or i==3 then
        assert(cast.state.mode=="hold" and cast.barTexture.tint[2]==0 and not cast.flashTex:IsShown())
    else
        assert(cast.state.mode=="flash" and cast.barTexture.tint[2]==1 and cast.flashTex:IsShown())
    end
    tick(.75)
end
assert(f.index==1)
click(f.prev) assert(f.index==4)
tick(2) click(f.replay) assert(f.elapsed==0 and not cast.flashTex:IsShown())
local total=table.getn(frames)
local function closed()
    assert(not f:IsShown() and not f:GetScript("OnUpdate"))
    assert(not f.PLAYER_REGEN_DISABLED and not f.PLAYER_LEAVING_WORLD)
end
call(f,"OnEvent") closed()
for _,screen in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440},{480,300}}) do
    UIParent:SetWidth(screen[1]) UIParent:SetHeight(screen[2])
    cmd("2")
    assert(f.index==2 and f:GetWidth()*f:GetScale()<=screen[1] and f:GetHeight()*f:GetScale()<=screen[2])
    for i=1,480 do tick(.125) end
    cmd("stop") closed()
end
cmd("2") click(f.close) closed()
cmd("3") click(f.pause) cmd("stop") closed()
assert(total==table.getn(frames) and not config.enabled and not config.masterOn and style==config.targetArrowStyle)
inCombat=true
cmd("all") closed()
inCombat=false
local enabled=DFUI.Motion.enabled
DFUI.Motion.enabled=false
local play=DFUI.Motion.play
DFUI.Motion.play=function() error("Preview scheduled a live animation") end
cmd("edges")
assert(f.once and table.getn(f.order)==9)
for _,i in ipairs({19,5,20,21,6,25,11,13,24}) do
    local page=f.motionPages[i]
    assert(f.current==page)
    tick(.75)
    if i==5 then
        local e=page.effects[2]
        assert(e.host.xpDisplay.join:IsShown() and not page.effects[1].host.xpDisplay.join:IsShown())
        near(e.layers[1]:GetHeight(),e.host.xpDisplay.bg:GetHeight())
        local s=e.host.xpDisplay
        local cur,rest=s.value,s.rest
        for _,p in ipairs({.5,.99,.001,1,0}) do
            s.value,s.rest=s.cap*p,s.cap*.35
            DFUI.XPTracker.Paint(s)
            if s.join:IsShown() then
                near(s.join.x+s.join:GetWidth()/2,s.fill:GetWidth())
                assert(s.join.x>=0 and s.join.x+s.join:GetWidth()<=s.width+.001)
            else assert(p==0 or p==1 or p==.001) end
        end
        s.value,s.rest=cur,rest
        DFUI.XPTracker.Paint(s)
    elseif i==6 then
        local e=page.effects[1]
        local t=e.layers[1]
        near(t.x+t:GetWidth()/2,e.host:GetWidth()*.25+1)
    elseif i==25 then
        assert(page.effects[1].layers[2].edgeKey=="rank")
    elseif i==13 then
        assert(page.effects[1].layers[2].edgeKey=="target")
    elseif i==24 then
        for _,effect in ipairs(page.effects) do
            near(effect.host.icon.opacity,.55)
            assert(not effect.active)
        end
        tick(1.5)
        assert(page.effects[1].layers[2].edgeKey=="aura")
    elseif i==19 or i==20 or i==21 then
        tick(.95)
        local light=page.effects[1].layers[1]
        assert(light.edgeKey==(i==20 and "finish-channel" or i==21 and "finish-craft" or "finish-standard"))
        assert(light:GetHeight()<page.effects[1].host:GetHeight())
    end
    tick(page.duration-f.elapsed)
end
closed()
cmd("alerts")
assert(f.once and table.getn(f.order)==5)
for _,i in ipairs({9,10,14,26,27}) do
    assert(f.current==f.motionPages[i])
    if i~=27 then click(f.next) end
end
cmd("stop") closed()
cmd("cast")
assert(f.once and f.current==f.motionPages[11] and table.getn(f.order)==1)
tick(1)
assert(f.current.effects[1].active and not f.current.effects[2].active)
tick(1)
assert(f.current.effects[1].active and f.current.effects[2].active)
tick(1)
closed()
cmd("all")
assert(f.index==1 and f.once and f.pages==f.motionPages and f:IsShown())
click(f.prev) assert(f.index==1)
tick(.65) click(f.pause) assert(not f:GetScript("OnUpdate"))
click(f.replay) assert(f.elapsed==0 and not f.paused)
click(f.next) assert(f.index==2)
cmd("2") assert(not f.once and f.pages==f.normalPages and not f.motionPages[2]:IsShown())
cmd("") assert(f.once and f.index==1)
cmd("all") call(f,"OnEvent") closed()
cmd("all") cmd("stop") closed()
local reused
for _,scale in ipairs({.8,1}) do
for _,screen in ipairs({{1366,768},{1920,1080},{2560,1440},{3440,1440}}) do
    local effective=scale*screen[2]/768
    UIParent:SetWidth(screen[1]/effective) UIParent:SetHeight(screen[2]/effective)
    cmd("")
    assert(f:GetWidth()*f:GetScale()*effective<=screen[1] and f:GetHeight()*f:GetScale()*effective<=screen[2])
    local seconds=0
    for i=1,29 do
        local page=assert(f.pages[i])
        assert(f:IsShown() and page:IsShown() and f.index==i and f.elapsed==0)
        if i>1 then assert(not f.pages[i-1]:IsShown()) end
        for n=1,page.duration*32-1 do
            tick(1/32)
            if i==10 and n==32 then
                local e=page.effects[1]
                assert(e.host.count:GetText()=="2" and e.host.title:GetText()~="")
                assert(e.layers[1].motionID==609618 and e.layers[2]:GetWidth()==52 and e.layers[3]:GetWidth()==58)
            elseif i==26 and n==32 then
                local b=page.effects[1].host
                assert(b.icon.path=="Interface\\Icons\\INV_Misc_Food_15" and b.icon:GetWidth()==64)
                if GetLocale()=="zhCN" then assert(b.nameLine:GetText()=="丛林大杂烩") end
            elseif i==27 and n==32 then
                assert(page.effects[1].host.iconRim.opacity==.65)
            elseif i==11 and n==32 then
                local t=page.effects[1].layers[1]
                assert(table.getn(page.effects)==2 and t:IsShown() and string.find(t.path,"15812-0-0.tga",1,true))
                assert(page.effects[1].layers[2]:IsShown())
            elseif i==11 and n==64 then
                assert(page.effects[2].layers[1].edgeKey=="finish-standard" and page.effects[1].layers[1].opacity<1)
            elseif i==11 and n==72 then
                assert(not page.effects[1].layers[1]:IsShown() and not page.effects[1].layers[2]:IsShown())
            elseif i==22 and n==56 then
                local t=page.effects[1].layers[1]
                assert(t.path=="Interface\\Cooldown\\star4" and t.opacity==.8)
                assert(t.tint[1]==.3 and t.tint[2]==.6 and t.tint[3]==1)
            elseif i==22 and n==67 then
                assert(not page.effects[1].layers[1]:IsShown())
            elseif i==15 and n==80 then
                local b=page.effects[1].host
                assert(b:GetWidth()==418 and b:GetHeight()==72 and b.reached.opacity==1 and b.number.opacity==1)
                assert(page.effects[1].layers[1].motionID==397908)
                if GetLocale()=="zhCN" then
                    assert(b.reached.fontSize==17 and b.number.fontSize==38 and b.number:GetText()=="40级")
                end
            end
            for _,e in ipairs(page.effects) do
                if e.active then
                    assert(e.preview and e.layers[1] and not e.host.dfEffects)
                    e.testSeen=true
                end
            end
        end
        for _,e in ipairs(page.effects) do assert(e.testSeen) e.testSeen=nil end
        if i==14 then
            local roll=page.effects[1].host
            assert(not roll.dice:IsShown() and roll.number:GetText()=="87")
            click(f.replay) assert(roll.dice:IsShown() and roll.number.opacity==0)
            tick(2.5) assert(not roll.dice:IsShown())
            tick(page.duration-2.5)
        else tick(1/32) end
        seconds=seconds+page.duration
    end
    closed()
    assert(f.index==29 and seconds==95 and not DFUI.Motion.enabled)
    cmd("new")
    assert(string.find(f.heading:GetText(),"1 / 6",1,true))
    for j,id in ipairs({6,25,26,27,28,29}) do
        assert(f.index==j and f.current==f.motionPages[id])
        tick(.6)
        local fx=f.current.effects
        if id==6 then
            for i,v in ipairs({20886,20888,20882}) do assert(fx[2*i-1].layers[1].motionID==v) end
        elseif id==25 then assert(fx[3].layers[1].rankPage==0)
        elseif id==26 then assert(fx[1].layers[1].motionID==5518)
        elseif id==27 then
            local b=fx[1].host
            assert(fx[1].layers[2].motionID==397908)
            assert((-b.y-129)*b:GetScale()>75 and (-b.y+62)*b:GetScale()<231)
        elseif id==28 then assert(fx[1].layers[1].motionIndex==7)
        else assert(fx[1].layers[1].motionID==23552) end
        click(f.replay) tick(f.current.duration)
    end
    closed()
    cmd("batch2")
    assert(string.find(f.heading:GetText(),"1 / 11",1,true))
    for j,id in ipairs({15,16,17,18,19,20,3,21,22,23,24}) do
        assert(f.index==j and f.current==f.motionPages[id] and f.current:IsShown())
        tick(.6) click(f.replay)
        assert(f.elapsed==0)
        tick(f.current.duration)
    end
    closed()
    if reused then assert(reused==table.getn(frames)) end
    reused=table.getn(frames)
end
end
DFUI.Motion.play=play
DFUI.Motion.enabled=enabled
cmd("4") assert(f.pages==f.normalPages and f.index==4) cmd("stop") closed()
assert(liveCast==DFUI.castbar and liveAlert==DFUIAssistCombatAlert and liveAttack==A.AttackBarFrame)
assert(swing==A.AttackBarState and not swing.isAttacking and not swing.isRangedAttacking)
assert(active==(DFUI.activeScripts and DFUI.activeScripts.CastbarScript))
log("PASS: /dftest 4 scenes + 29 once + 6 new + 11 batch2, playback, combat exit, resize, repeat, no live frame or setting writes")
