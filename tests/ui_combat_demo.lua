-- Lua 5.0.3, from an isolated addon copy. Use the real slash handler and TOC.
local log=print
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
assert(f.index==1 and f:IsShown() and f:GetScript("OnUpdate"))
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
    tick(1.25)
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
    cmd("") closed()
end
cmd("2") click(f.close) closed()
cmd("3") click(f.pause) cmd("stop") closed()
assert(total==table.getn(frames) and not config.enabled and not config.masterOn and style==config.targetArrowStyle)
assert(liveCast==DFUI.castbar and liveAlert==DFUIAssistCombatAlert and liveAttack==A.AttackBarFrame)
assert(swing==A.AttackBarState and not swing.isAttacking and not swing.isRangedAttacking)
assert(active==(DFUI.activeScripts and DFUI.activeScripts.CastbarScript))
log("PASS: /dftest 4 scenes, playback, combat exit, resize, repeat, no live frame or setting writes")
